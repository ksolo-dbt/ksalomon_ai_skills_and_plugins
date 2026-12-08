# Changelog

## 0.6.0

- The Fivetran cross-sell check is now its own job ("Run Fivetran check",
  "Check Fivetran cross-sell" or "Set up my Fivetran fields") and uses the
  AgentContext connector as the source of truth.
- Removed the 2026-10-12 West cross-sell dashboard snapshot as a data source.
  The Hex dashboard stays as a manual backup.
- Matches accounts to Fivetran's Salesforce by website domain and checks
  every account under the match, so a paying subsidiary (for example a
  Disney child account) counts.
- New optional Notion properties `Fivetran Owner` (text) and `Fivetran ARR`
  (number: usage ARR, `model_usage_arr_c`, falling back to bookings ARR,
  summed across the family's paying accounts). Bookings ARR alone is 0 for
  self-service customers and some contract customers.
- Matching accepts subdomains (`lplfinancial.lpl.com` matches `lpl.com`)
  and uses the parent account's website for dbt team accounts that have
  none. Parent companies are shown as hints and never counted, so
  Activision doesn't inherit Microsoft's customer status.
- Gong evidence is found by call title, and each excerpt is checked to be
  about the account before it's cited.
- `Fivetran Fit Tier` can now be proposed as Strong or Maybe, with evidence
  from dbt Labs and Fivetran Gong calls and Fivetran opportunities and
  trials. The SA still confirms every write.
- If AgentContext isn't connected, the skill gives setup steps for each AI
  tool and skips only the Fivetran check.
- Full Sync adds one read-only line when AgentContext disagrees with the
  Notion Fivetran fields.

## 0.5.0

- Works across AI tools, not just Claude: Claude, ChatGPT, Codex, Gemini CLI
  and Antigravity. The skill itself is unchanged in behavior.
- Added a Codex plugin manifest (`.codex-plugin/plugin.json`) alongside the
  Claude one.
- Replaced Claude-only wording. The save-the-link tip now names the right
  place for each tool's saved instructions, `describe_object` is described as
  "or your connector's equivalent", and the Fivetran fields starter says what
  to do when a claude.ai artifact link can't be opened.
- README: install steps for every tool now live in the repo README.

## 0.4.0

- New stage alignment check (Job 1, Full Sync, or "Check stage alignment").
  Read-only alert when Salesforce `StageName` is Scope, Technical Validation
  or later but the SA's Notion Technical Sales Process is behind, so the SA
  can talk to the opp owner or update Notion. Never writes to Salesforce or
  Notion. Mapping in `references/stage-alignment.md`; switchable with the
  optional `stage_alignment.enabled` setting (default on, schema_version
  still 1).
- New optional Fivetran cross-sell fields guide
  (`references/fivetran-crosssell-fields.md`) and a "Set up my Fivetran
  fields" starter. `Fivetran Customer` and `Fivetran Fit Tier` are
  Notion-only, SA-maintained, and never touched by the sync jobs. Schema
  check lists them as optional.
- Job 1 summary notes accounts with a blank Fivetran Fit Tier when the
  property exists.

## 0.3.1

- README: added a "Before you start" section covering the Notion customer hub
  prerequisite (with a duplicable template and example page) and that notes
  must live in Notion; other note apps aren't supported.

## 0.3.0

- Settings discovery no longer searches Notion for the "CRM sync settings"
  page. Search is semantic and unreliable, and a missed result sent users into
  first-time setup, re-asking confirmed values and creating duplicate pages.
- New pointer-or-ask flow: fetch a known link directly (preferences, memory, or
  command arguments); otherwise ask the user to paste the link or confirm they
  need setup. Nothing runs or writes until they answer.
- Added a save-the-link tip after first-time setup or a pasted link, so the
  page is found automatically next time.
- setup-guide.md gains a step 0 confirming no page exists, and ends by
  displaying the tip.

## 0.2.0

- Baseline: per-SA settings on a Notion page, Jobs 1 and 2, maintenance check,
  field review, and the technical-owner safety rule.
