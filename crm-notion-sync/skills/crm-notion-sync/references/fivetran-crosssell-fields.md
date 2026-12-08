# Fivetran cross-sell check

> **Optional. Needs the AgentContext connector.** These fields may not be
> permanent.

The Fivetran cross-sell check finds which of the SA's accounts are already
Fivetran customers, who owns them at Fivetran, what they pay, and how good a
Fivetran cross-sell each of the others looks. It is its own job: it runs
only when the SA asks ("Run Fivetran check", "Check Fivetran cross-sell",
"Set up my Fivetran fields"). Full Sync adds one read-only line from it (see
the end of this file). Job 1, Job 2 and Maintenance Check never write these
fields.

It writes to **Notion only**, never Salesforce, and only after the SA
confirms.

**AgentContext is the source of truth** for whether an account is a Fivetran
customer, its Fivetran owner and its Fivetran ARR. Don't use old exports,
snapshots or dashboards in its place.

## Notion properties

| Notion property | Type | Meaning | Comes from |
|---|---|---|---|
| `Fivetran Customer` | Checkbox | Checked when any account in the Fivetran account family is a current customer | AgentContext |
| `Fivetran Owner` | Text | Fivetran account owner of the paying account with the highest ARR in the family | AgentContext |
| `Fivetran ARR` | Number (dollars) | Sum of ARR across the family's current-customer accounts (`model_usage_arr_c`, falling back to `bookings_arr_c`) | AgentContext |
| `Fivetran Fit Tier` | Select: `Strong`, `Maybe`, `Not a fit` | How good a Fivetran cross-sell this is | Proposed by the check, decided by the SA |

`Fivetran Owner` is text, not a person field: the owner usually isn't in the
SA's Notion workspace, and person fields can't be written here anyway.

A missing property never blocks the check. Skip it, say which one is
missing, and tell the SA they can add it to their hub (types above).

## Step 0: make sure AgentContext is connected

AgentContext is Fivetran's internal data and knowledge connector (an MCP
server). It exposes a SQL tool over a BigQuery warehouse that holds
Fivetran's Salesforce, dbt Labs' Salesforce, Gong for both companies, and
more.

1. Look for the AgentContext connector's SQL tool. Its first required query
   is `SELECT * FROM AGENTS.ROOT ORDER BY provider, key`. Run it, and follow
   the guidance it returns. That guidance wins if it disagrees with this
   file (for example, a table moved).
2. If there's no such tool, the query fails with an authorization error, or
   `AGENTS.ROOT` doesn't exist, **stop the Fivetran check** (the rest of
   any other job continues) and tell the SA:

   > The Fivetran cross-sell check needs the **AgentContext** connector,
   > and it isn't connected here. To set it up:
   >
   > - **Claude** (claude.ai, desktop app, Claude Code): open Settings >
   >   Connectors, find **AgentContext**, select **Connect**, and sign in
   >   with your `@fivetran.com` Google account. No API key is needed.
   > - **ChatGPT, Codex, Gemini CLI, Antigravity or another tool**: add
   >   AgentContext as a remote MCP server in your tool's connector or MCP
   >   settings and sign in with your `@fivetran.com` Google account. Ask in
   >   the `#prj_fivetran_ai` Slack channel for the server address.
   > - **Access denied**: make sure you signed in with your `@fivetran.com`
   >   account, not a personal or `@dbtlabs.com` one. If it still fails, ask
   >   in `#prj_fivetran_ai`.
   >
   > Then say "Run Fivetran check" again. Until then, you can check accounts
   > by hand in the [Hex dbt × Fivetran cross-sell dashboard](https://app.hex.tech/fivetran/app/dbt-x-Fivetran-Cross-Sell-033J0RRC0cpdBQ8qX2ctNv/latest?tab=-account-coverage)
   > (Account Coverage tab).

   Don't guess customer status from memory, call notes or company size.

## Step 1: match each account to Fivetran's Salesforce

In AgentContext, `salesforce` is **Fivetran's** Salesforce and
`salesforce_dbt` is **dbt Labs'** Salesforce. Exclude rows where
`_fivetran_deleted` is true.

For each Notion page where `My Account` = YES:

1. **Get the domain.** Find the account in dbt Labs' Salesforce. The
   quickest way is the SA's own accounts: in AgentContext, join
   `salesforce_dbt.opportunity` to `salesforce_dbt.account` where the
   opportunity's or the account's `technical_lead_c` is the SA's
   `salesforce_dbt.user` id. Or use `Account.Website` through the SA's
   Salesforce connector. Reduce the website to a bare domain: lowercase,
   drop `http(s)://`, `www.`, any port and any path
   (`https://www.Disney.com/about` → `disney.com`).
   - Team or project accounts ("Axon 911", "ASU - Action Lab", "Chipotle -
     Data Science") often have no website. Use their parent account's
     website, or the main company account's website if there's no parent.
   - Some companies have more than one domain (`disney.com` and
     `disneystreaming.com`). Use all of them.
   - If there's still no domain, fall back to the name (below) and say so.
2. **Find seed accounts in Fivetran's Salesforce.** A Fivetran account is a
   seed when the bare domain of `salesforce.account.website` equals the
   domain **or ends with `.` + the domain** (LPL's website is
   `lplfinancial.lpl.com`), or when `email_domain_c` equals the domain. If
   nothing matches, fall back to the name with the plugin's normal matching
   logic (strip suffixes and parentheticals, honor
   `known_account_aggregations`). If a name-only match is the only evidence,
   or several unrelated companies match, show the candidates and ask. Never
   pick one yourself.
3. **Expand to the seed's family: the seeds and everything under them.**
   The paying account is often a child (Disney's paying accounts are three
   children of The Walt Disney Company). Collect every descendant of each
   seed through `parent_id` (at most 5 levels) and use `DISTINCT`: seeds
   often overlap, and without it the ARR double-counts.
   - **Don't count parent companies.** Walking up to the top parent pulls in
     unrelated businesses: Activision rolls up to Microsoft, BetMGM to
     Entain, and some hierarchies have bad links. Walk up only to report
     parents as **hints** ("parent Microsoft Corporation is a Fivetran
     customer").
   - If a parent is clearly the same company (same name or domain, like
     loanDepot's two `loanDepot.com, LLC` accounts), ask the SA whether to
     include it. Don't include it on your own.
4. **Read the family.** Use the account `type` field: `Customer`,
   `Previous Customer` or `Prospect`. Join `owner_id` to `salesforce.user`
   for the owner's name.

Example (BigQuery). Replace the domain list:

```sql
WITH RECURSIVE acct AS (
  SELECT id, name, parent_id, type, owner_id, fivetran_account_status_c,
         COALESCE(model_usage_arr_c, bookings_arr_c) AS arr,
         REGEXP_REPLACE(LOWER(website), r'^(https?://)?(www\.)?([^/:]+).*$', r'\3') AS dom,
         LOWER(email_domain_c) AS edom
  FROM salesforce.account
  WHERE NOT COALESCE(_fivetran_deleted, FALSE)
),
domains AS (SELECT d FROM UNNEST(['disney.com', 'disneystreaming.com']) AS d),
seed AS (
  SELECT DISTINCT a.id FROM acct a JOIN domains m
    ON a.dom = m.d OR ENDS_WITH(a.dom, CONCAT('.', m.d)) OR a.edom = m.d
),
down AS (
  SELECT id, 0 AS lvl FROM seed
  UNION ALL
  SELECT c.id, down.lvl + 1
  FROM down JOIN acct c ON c.parent_id = down.id WHERE down.lvl < 5
),
fam AS (SELECT DISTINCT id FROM down)
SELECT a.id, a.name, a.type, a.arr, a.fivetran_account_status_c,
       u.name AS owner_name
FROM fam
JOIN acct a ON a.id = fam.id
LEFT JOIN salesforce.user u ON u.id = a.owner_id
WHERE a.type IN ('Customer', 'Previous Customer')
   OR LOWER(a.fivetran_account_status_c) LIKE '%trial%'
ORDER BY a.arr DESC
```

To batch several accounts, give the domain list a second column with the
Notion page name and carry it through every step. BigQuery rejects
correlated subqueries here, so compute the parent hints in their own CTE
and join them in.

Run it in batches of domains rather than one query per account.

## Step 2: propose the AgentContext fields

- **`Fivetran Customer`**: checked if any account in the family has
  `type` = `Customer`. Name the paying accounts in the reason (for example
  "Disney Streaming Services New York, a child of The Walt Disney
  Company").
  - Only `Previous Customer` accounts: leave unchecked and call it out as a
    **win-back**.
  - Only `Prospect` accounts, or no match: leave unchecked. Mention any open
    Fivetran trial (`fivetran_account_status_c` containing `Trial`) as a
    hint.
- **`Fivetran ARR`**: sum over the family's `Customer` accounts of
  `model_usage_arr_c`, or `bookings_arr_c` when it's empty. Don't use
  `bookings_arr_c` alone: it's 0 for self-service customers and for some
  contract customers (LPL Financial shows 0 bookings and $500k usage ARR).
  Leave it empty for non-customers.
  - A `Customer` with no ARR in either field is often an inactive
    self-service account. Still propose the checkbox, but flag it ("customer
    on record, $0 ARR, self-service") so the SA can decide.
- **`Fivetran Owner`**: owner of the `Customer` account with the highest
  ARR. If other paying accounts in the family have different owners, list
  them in the reason. Queue users such as `Sales Pool` or
  `Self Service User` aren't owners: leave the field empty and say
  "self-service, no named owner".
- Show the family's other paying accounts. Odd accounts sometimes sit in a
  family (an acquired company, a bad parent link). If one looks wrong, say
  so and let the SA decide whether to count it.

These three fields follow AgentContext. When the current Notion value
differs, propose the AgentContext value; on confirmation it overwrites the
old one.

## Step 3: propose a Fit Tier

Only for accounts where `Fivetran Fit Tier` is empty, unless the SA says to
re-score. The SA's judgment is the final word.

**Rubric**

- **Strong**: complex SaaS or ERP sources (Workday, Salesforce, Jira,
  NetSuite and the like) feeding a homegrown pipeline with accuracy or
  consistency pain, plus at least one secondary signal.
- **Maybe**: good sources but ingestion is unknown, or homegrown ingestion
  that works fine today.
- **Not a fit**: already a Fivetran customer; a competing ingestion tool
  signed or renewed in the last 12 months; a strong build-it-ourselves
  culture; or sources Fivetran doesn't serve well.
- **Secondary signals**: small data engineering team with a backlog,
  pipeline breakage or stale dashboards mentioned on calls, warehouse
  migration underway, engineers maintaining connectors they'd rather not
  own, an open Fivetran trial or opportunity, or a win-back.

**Gathering evidence** (all through AgentContext):

1. `Fivetran Customer` checked → propose `Not a fit` (route to the Fivetran
   owner instead). No further research.
2. Search Gong calls for the account in `gongio_dbt.ai_ready__call` (dbt
   Labs calls) and `gongio.ai_ready__call` (Fivetran calls). Ranked search
   with the account name mixed into the terms works poorly. Instead, find
   the account's calls by `title`, then scan their `content` for ingestion
   tools and pain: Airflow, Airbyte, Stitch, Matillion, Informatica, Qlik,
   Mulesoft, custom or Python scripts, homegrown, "pipelines break", "stale
   data", "connector maintenance", "warehouse migration".
   - **Check every excerpt is about this account.** Call titles can be
     misleading: an "Amgen" call can be about another customer. Drop
     excerpts that are about a different company.
   - Fivetran calls also show what Fivetran already knows: a churn risk, a
     competing evaluation, or an earlier trial.
3. Check Fivetran's Salesforce for open opportunities and trials on the
   family.
4. List the SaaS or ERP sources that feed the account's dbt project, from
   the SA's notes or the calls.

Propose a tier only when the evidence supports it, and cite it: the call
title and date, or the Salesforce record. With no evidence, propose
`Maybe` and say "no ingestion evidence found", or leave it empty if the SA
prefers. Never invent a quote.

Report conflicts with values the SA already set, but don't change them:
for example, a Fit Tier of `Strong` on an account that's now a Fivetran
customer. Show the count and the accounts, and let the SA decide.

## Step 4: confirm and write

1. Show one table, one row per account: account, each field's current →
   proposed value, and the reason or evidence.
2. Then list separately: unmatched accounts, ambiguous matches waiting on
   the SA, and win-backs.
3. Write to Notion only after the SA confirms. Never write to Salesforce.
4. Record reasoning for a Fit Tier in the account's regular notes if the SA
   asks; don't create extra fields.

## In Full Sync (read-only)

If AgentContext is connected and the hub has `Fivetran Customer`, run Steps
0–2 without writing and add one line to the summary for accounts where
AgentContext disagrees with Notion. For example: "Fivetran: 2 accounts are
now Fivetran customers and 1 changed owner. Say 'Run Fivetran check' to
update." If AgentContext isn't connected, add one line saying the Fivetran
check was skipped and how to connect it (Step 0). Never write these fields
during Full Sync.
