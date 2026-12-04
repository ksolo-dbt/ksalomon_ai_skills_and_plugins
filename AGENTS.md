# Working on this repo

Instructions for any AI tool (Claude, ChatGPT, Codex, Gemini, Antigravity)
editing this repo. `CLAUDE.md` and `GEMINI.md` point here.

## What this repo is

A library of Agent Skills (`SKILL.md` folders) that must work in Anthropic,
OpenAI and Google AI tools. See `README.md` for the layout and install steps.

## Rules for writing skills

- Keep the skill in `<project>/skills/<skill>/`. Everything the skill reads
  at runtime must be inside that folder: upload tools only load that part.
- `SKILL.md` front matter has `name` (kebab-case, matching the folder) and
  `description` (what it does and the phrases that should trigger it). Don't
  rely on other front matter fields; tools differ in what they read.
- Write instructions any model can follow. Don't name one vendor's features
  (for example "Claude preferences", "the AskUserQuestion tool", "slash
  commands"). Describe the action instead: "ask the user", "your AI tool's
  saved instructions". When a step differs by tool, list each tool.
- Connectors are MCP servers. Name the system (Salesforce, Notion) and the
  action, not a vendor-specific tool name. If a tool name helps, say "or your
  connector's equivalent".
- Don't link to content only one vendor can open (for example a private
  claude.ai artifact) without saying what to do when it can't be opened.
- Settings and personal data stay out of the repo. Use `private/` (ignored)
  or the user's own workspace.

## Releasing a change

Bump `version` in both `<project>/.claude-plugin/plugin.json` and
`<project>/.codex-plugin/plugin.json`, keep them equal, and add a
`CHANGELOG.md` entry. New projects also need an entry in both marketplace
files.
