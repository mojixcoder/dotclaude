# dotclaude

My personal [Claude Code](https://claude.com/claude-code) setup.

![Status line preview](statusline/preview.svg)

## Set up everything

You need Claude Code, `curl`, `jq` and Node.js 22.20 or newer, which includes `npx`.

- Ubuntu: `sudo apt install curl jq nodejs npm`
- macOS: `brew install jq node`. [Homebrew](https://brew.sh) is required, because the
  script installs RTK with it.

```sh
curl -fsSL https://raw.githubusercontent.com/mojixcoder/dotclaude/main/install.sh | bash
```

It is written for Linux and macOS. Restart Claude Code afterwards. This installs, for
the current user:

| What | Details |
| --- | --- |
| [go-conventions](skills/go-conventions/SKILL.md) | Skill: Go conventions, preferred stack and project templates |
| [git-conventions](skills/git-conventions/SKILL.md) | Skill: commit messages, branches, PR descriptions and version tags |
| [Status line](#status-line) | Model, effort, context window, 5-hour and 7-day usage |
| [grill-me](https://github.com/mattpocock/skills/tree/main/skills/productivity/grill-me) | Skill: `/grill-me` makes Claude question you about a plan until it is clear. Includes `grilling`, which it needs |
| [Superpowers](https://github.com/obra/superpowers) | Plugin: planning, TDD, debugging and review workflow |
| [RTK](https://github.com/rtk-ai/rtk) | Shortens command output before Claude reads it, to save tokens |

If something is missing, the script says what to install and stops before changing
anything. It keeps your other settings, and keeps your status line if you already have
one.

## Update

Run the setup command again. It updates the skills and the status line, and leaves the
rest alone. To update only the skills from this repo:

```sh
npx skills update --global --source mojixcoder/dotclaude
```

## Install only the skills

```sh
npx skills add mojixcoder/dotclaude --global --agent claude-code
```

Remove `--global` to install into the current project only, or add
`--skill go-conventions` to install one skill.

Claude loads a skill by itself when the task matches its description. To load one
yourself, type `/go-conventions`.

## Status line

It shows, on one line:

- the model and effort level
- how full the context window is
- 5-hour and 7-day usage, and the time until each resets (🔄)

Bars are green, yellow from 50% and red from 80%. In a narrow terminal the bars get
shorter, then the reset times are hidden. `--` means there is no data yet: usage
appears after the first reply in a session, and only on Pro, Max and Ultra plans.

To install only the status line, download the script:

```sh
curl -fsSL https://raw.githubusercontent.com/mojixcoder/dotclaude/main/statusline/statusline.sh -o ~/.claude/statusline.sh
chmod +x ~/.claude/statusline.sh
```

Then add this to `~/.claude/settings.json`, next to your existing settings:

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.claude/statusline.sh",
    "refreshInterval": 20
  }
}
```

## Remove

```sh
npx skills remove go-conventions git-conventions grill-me grilling --global
claude plugin uninstall superpowers@claude-plugins-official
rtk init --global --uninstall
```

For the status line, remove `statusLine` from `~/.claude/settings.json`.

## Add a skill

Create `skills/<name>/SKILL.md`:

```markdown
---
name: my-skill
description: What it covers and when Claude should use it.
---

Instructions for Claude.
```

Put supporting files next to `SKILL.md`, link to them from it, and add the skill to the
table above.
