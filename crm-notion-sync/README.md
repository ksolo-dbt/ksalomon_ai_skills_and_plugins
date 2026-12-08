# CRM ↔ Notion Sync

Keeps a dbt Labs Solutions Architect's Salesforce opportunities and personal
Notion customer hub in sync — pulling pipeline/ARR data into Notion, pushing
your "Technical Sales Process" notes (next steps, POV health, deployment
details, etc.) back into Salesforce, and auditing for drift in between.

## Before you start

You need three things in place before the plugin is useful:

1. **A Notion customer hub.** The plugin reads and writes a Notion database
   with one page per customer account, using specific property names and
   types. Duplicate the template hub, then replace its sample accounts with
   your own customers:
   [Customer Hub template](https://app.notion.com/p/dbtlabs/34e42e75046c4b139dc0ea7828663b38?v=3f2bb38ebda78007804f000ce7d2dba6).
   It's filtered to one fake example page showing a fully filled-out
   customer note:
   [Example customer page](https://app.notion.com/p/dbtlabs/Template-Page-3f0bb38ebda781399d4ef024d4051a7f?v=3f2bb38ebda78007804f000ce7d2dba6&source=copy_link).
   If you build your own database instead, it must match the properties
   listed in `skills/crm-notion-sync/references/setup-guide.md` (section 2)
   and `skills/crm-notion-sync/references/field-mappings.md`. Setup checks
   the schema and tells you what's missing, and jobs that use a missing
   property fail.
2. **Your notes in Notion.** Notion is the system of record for your
   Technical Sales Process fields and SA Next Steps. This plugin doesn't read
   notes from Google Drive or any other note-taking app.
3. **Salesforce and Notion access.** Both connectors, as described below.

**Optional: Fivetran cross-sell check.** The "Run Fivetran check" job finds
which of your accounts are already Fivetran customers and proposes a
Fivetran cross-sell fit for the rest. It needs:

- The **AgentContext** connector, signed in with your `@fivetran.com` Google
  account. In Claude, it's under Settings > Connectors. In other tools, add
  it as a remote MCP server; ask in `#prj_fivetran_ai` for the address. If
  it isn't connected, the skill tells you how to set it up and skips only
  this check.
- Four optional hub properties: `Fivetran Customer` (checkbox),
  `Fivetran Owner` (text), `Fivetran ARR` (number) and `Fivetran Fit Tier`
  (select: Strong, Maybe, Not a fit).

They're Notion-only and the regular sync jobs never write them. See
`skills/crm-notion-sync/references/fivetran-crosssell-fields.md`.

## Install

Works in Claude, ChatGPT, Codex, Gemini CLI and Antigravity.

1. Connect the **Salesforce** and **Notion** connectors (also called apps or
   MCP servers) in your AI tool. The plugin doesn't bundle its own
   connectors.
2. Install the skill using the steps for your tool in the
   [repo README](../README.md#installing). Upload tools (ChatGPT, claude.ai)
   take `dist/crm-notion-sync.zip` or `dist/crm-notion-sync.plugin`, built
   with `scripts/package.sh`.

## First-run setup

Your settings live on a Notion page in your own workspace, titled exactly
**CRM sync settings**, as a single JSON code block. They aren't stored in the
plugin, so the plugin stays the same for every SA and you never need to edit
it.

Each time you say a trigger phrase, unless your settings link is saved in
your AI tool's saved instructions (see below), the skill asks whether you've already
created that page. It never searches Notion for it, because search can
miss the page and send you back into setup. If you have a page, paste its link
and the skill loads it. If you don't, it walks you through setup:

- finds your technical owner field and the exact way your name appears on
  your opps
- looks up your Salesforce User Id
- asks you to pick your churn-risk field (it never guesses — some orgs have
  two similarly named ones)
- finds your Notion customer-tracking database
- asks about fields that aren't your responsibility, known account
  aggregations, and coverage reassignments

It confirms every value with you before creating the page. You can also
create the page yourself: copy
`skills/crm-notion-sync/references/settings.example.json`, fill it in using
`skills/crm-notion-sync/references/settings-template.md`, and paste it into
a JSON code block on a page titled **CRM sync settings**.

To skip the question on future runs, add this to your AI tool's saved
instructions: "My crm-notion-sync settings page is <URL>. Fetch it directly;
don't search." Where that lives:

| Tool | Where to save it |
|---|---|
| Claude | Settings > Profile (preferences) |
| ChatGPT | Settings > Personalization > Custom instructions |
| Gemini app | Saved info |
| Codex, Antigravity | `AGENTS.md` (in `~/.codex/` for Codex, or the workspace) |
| Gemini CLI | `~/.gemini/GEMINI.md` |

The skill shows this tip after setup or after you paste a link, and never
edits your saved instructions itself.

If settings can't be loaded or are incomplete, no job runs.

Then say **"Run Job 1"** to do a first read-mostly sync and confirm your
account matching looks right before anything writes to Salesforce.

## Trigger phrases

| Say this | It runs |
|---|---|
| "Run Job 1" | Salesforce → Notion sync, stage alignment alert, plus optional coverage-reassignment detection |
| "Run Job 2" | Notion → Salesforce sync for your Technical Sales Process fields |
| "Run maintenance" / "Check my system" | POV document link check + Salesforce/Notion picklist drift check |
| "Review my fields" | Guided, one-by-one field review (no automated diffing) |
| "Check stage alignment" | Read-only alert when Salesforce shows Scope, Technical Validation or later but your Notion Technical Sales Process is behind |
| "Run Fivetran check" / "Check Fivetran cross-sell" / "Set up my Fivetran fields" | Fivetran customer status, owner, ARR and cross-sell fit from AgentContext (Notion-only writes) |
| "Full sync" / "Run everything" | Job 1 (including stage alignment), maintenance check and Job 2 in sequence, one combined summary, plus a read-only Fivetran line |
| "Run my sync" / "Check my opps" | Job 1 + maintenance check |

## The one rule that never bends

This plugin will never write to a Salesforce opportunity unless your name is
the one in the technical-owner field, checked fresh immediately before every
single write. No exceptions, regardless of how the job is run.

## Customizing for your book of business

Everything specific to you lives on your **CRM sync settings** Notion page —
your name, your Notion database, excluded fields, known multi-entity account
aggregations, and (optionally) a temporary coverage-reassignment tracker.
When a run confirms something new, like an account aggregation, the skill
updates that page after you approve the change. The skill logic itself
(`SKILL.md` and its `references/`) stays generic across SAs.

## Layout

```
crm-notion-sync/
├── .claude-plugin/plugin.json      Claude manifest
├── .codex-plugin/plugin.json       Codex manifest
├── README.md
└── skills/crm-notion-sync/
    ├── SKILL.md
    └── references/
        ├── field-mappings.md
        ├── fivetran-crosssell-fields.md
        ├── settings-template.md
        ├── settings.example.json
        ├── setup-guide.md
        └── stage-alignment.md
```

Everything the skill reads at runtime is inside `skills/crm-notion-sync/`,
because that's the only part upload tools (ChatGPT, claude.ai) load.
