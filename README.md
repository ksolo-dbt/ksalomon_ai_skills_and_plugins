# AI skills and plugins

AI skills for dbt Labs and Fivetran solutions architects, built to work in
whichever AI tool you use: Claude (Anthropic), ChatGPT and Codex (OpenAI),
and Gemini CLI and Antigravity (Google). Each project lives in its own
top-level folder with its own README and version.

## Projects

| Project | What it does |
|---|---|
| [crm-notion-sync](crm-notion-sync/) | Keeps an SA's Salesforce opportunities and personal Notion customer hub in sync. Per-SA settings live on a Notion page, not in the project. |

## Words used here

- **Skill**: a folder with a `SKILL.md` file (instructions plus a short
  description) and optional `references/` or `scripts/`. This is the open
  [Agent Skills](https://agentskills.io) format, and it's the part that
  works across tools. Every tool listed above reads it.
- **Plugin**: a package of one or more skills that a tool installs from a
  marketplace (this repo). Each tool has its own manifest file, so a project
  folder carries one per tool. The skill inside is the same for all of them.
- **Projects** (ChatGPT, Claude) or **Gems** (Gemini): saved workspaces with
  instructions and files. They aren't portable between tools, so this repo
  doesn't depend on them. You can still use a skill inside one.

## Repo layout

```
.
├── .claude-plugin/marketplace.json     Claude marketplace (lists every project)
├── .agents/plugins/marketplace.json    Codex marketplace (lists every project)
├── AGENTS.md                           How to work on this repo (any AI tool)
├── CLAUDE.md, GEMINI.md                Point Claude and Gemini at AGENTS.md
├── scripts/package.sh                  Builds upload files into dist/
└── <project>/
    ├── .claude-plugin/plugin.json      Claude plugin manifest
    ├── .codex-plugin/plugin.json       Codex plugin manifest
    ├── README.md
    ├── CHANGELOG.md
    └── skills/<skill>/                 The skill itself, the same for every tool
        ├── SKILL.md
        └── references/
```

`dist/` (built upload files) and `private/` (personal values and notes) are
not committed.

## Installing

Every skill here needs the connectors it names (for crm-notion-sync,
Salesforce and Notion). Connect them in your tool first. Tools call these
connectors, apps or MCP servers.

Build upload files with `scripts/package.sh`. It writes `dist/<skill>.zip`
(one skill) and `dist/<project>.plugin` (a whole project, for claude.ai).

### Claude (Anthropic)

- **Claude Desktop:** Customize > Plugins > Add > Add marketplace, and point
  it at this GitHub repo. Install the plugin from the list.
- **Claude Code:** run `/plugin marketplace add ksolo-dbt/ksalomon_ai_skills_and_plugins`,
  then `/plugin install crm-notion-sync@ksalomon-ai-skills-and-plugins`.
- **claude.ai:** upload `dist/<project>.plugin`, or upload `dist/<skill>.zip`
  as a skill.

### ChatGPT (OpenAI)

Skills > Create > Upload from your computer, then pick `dist/<skill>.zip`.
Your workspace admin may need to allow skill uploads.

### Codex (OpenAI)

Run `codex plugin marketplace add ksolo-dbt/ksalomon_ai_skills_and_plugins`,
then install the plugin from the Plugins Directory. To skip the marketplace,
copy or symlink a skill folder into `~/.agents/skills/`.

### Gemini CLI (Google)

```bash
gemini skills install https://github.com/ksolo-dbt/ksalomon_ai_skills_and_plugins.git --path crm-notion-sync/skills/crm-notion-sync
```

### Antigravity (Google)

Copy the skill folder (for example `crm-notion-sync/skills/crm-notion-sync/`)
into `~/.gemini/config/skills/` for every workspace, or into
`<workspace>/.agents/skills/` for one workspace.

## Updating

1. Edit the project, then bump `version` in both of its manifests
   (`.claude-plugin/plugin.json` and `.codex-plugin/plugin.json`) and add a
   `CHANGELOG.md` entry.
2. Commit and push.
3. Claude Desktop: Customize > Plugins > Check for updates. Codex:
   `codex plugin marketplace upgrade`. Upload tools (ChatGPT, claude.ai):
   rebuild with `scripts/package.sh` and upload again. Gemini CLI and
   Antigravity: install or copy the skill again.

Tag releases per project, for example `crm-notion-sync-v0.5.0`, and view one
project's history with `git log -- <project>/`.

## Adding a project

1. Create `<project>/skills/<skill>/SKILL.md` with `name` and `description`
   front matter.
2. Copy both manifests from `crm-notion-sync/` and change their name,
   description and version.
3. Add an entry to `.claude-plugin/marketplace.json` and
   `.agents/plugins/marketplace.json`.
4. Follow the writing rules in `AGENTS.md` so the skill works in every tool.

Tools cloned from other people don't live here. Keep those as their own
clones.
