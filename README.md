# dotclaude

My personal [Claude Code](https://claude.com/claude-code) skills.

| Skill | Purpose |
| --- | --- |
| [go-conventions](skills/go-conventions/SKILL.md) | Go conventions, preferred stack and project templates |
| [git-conventions](skills/git-conventions/SKILL.md) | Commit messages, branches, PR descriptions and version tags |

## Install

You need Node.js 22.20 or newer. Skills are installed with the
[`skills`](https://github.com/vercel-labs/skills) CLI through `npx`.

From GitHub, for all your projects:

```sh
npx skills add mojixcoder/dotclaude --global --agent claude-code
```

From a local clone, to install everything without prompts:

```sh
./install.sh
```

Skills go to `~/.claude/skills`. Useful variations:

| Goal | Change to the `npx skills add` command |
| --- | --- |
| Install into the current project only (`.claude/skills`) | Remove `--global` |
| Install one skill | Add `--skill go-conventions` |
| See what is available without installing | Add `--list` |

The CLI sends anonymous usage telemetry. Set `DISABLE_TELEMETRY=1` to turn it off.

## Use

Claude loads a skill by itself when the task matches its description. To load one
yourself, type `/go-conventions`. Start a new session if it doesn't show up.

## Update

```sh
npx skills update --global --source mojixcoder/dotclaude
```

This updates only the skills installed from this repo. To also get skills added to it
since then, run the install command again.

If you installed from a local clone, run `git pull` and then `./install.sh`.

## Remove

```sh
npx skills remove go-conventions git-conventions --global
```

## Add a skill

Create `skills/<name>/SKILL.md`:

```markdown
---
name: my-skill
description: What it covers and when Claude should use it.
---

Instructions for Claude.
```

Put supporting files next to `SKILL.md`, link to them from it, and add the skill to
the table above.
