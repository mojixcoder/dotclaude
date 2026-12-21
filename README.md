# dotclaude

My personal [Claude Code](https://claude.com/claude-code) setup.

## Skills

| Skill | Purpose |
| --- | --- |
| [go-conventions](skills/go-conventions/SKILL.md) | Go conventions, preferred stack and project templates |
| [git-conventions](skills/git-conventions/SKILL.md) | Commit messages, branches, PR descriptions and version tags |

### Install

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

### Use

Claude loads a skill by itself when the task matches its description. To load one
yourself, type `/go-conventions`. Start a new session if it doesn't show up.

### Update

```sh
npx skills update --global --source mojixcoder/dotclaude
```

This updates only the skills installed from this repo. To also get skills added to it
since then, run the install command again.

If you installed from a local clone, run `git pull` and then `./install.sh`.

### Remove

```sh
npx skills remove go-conventions git-conventions --global
```

### Add a skill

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

## Status line

![Status line preview](statusline/preview.svg)

[statusline.sh](statusline/statusline.sh) shows, on one line:

- the model and effort level
- how full the context window is
- 5-hour and 7-day usage, and the time until each resets (🔄)

Bars are green, yellow from 50% and red from 80%. In a narrow terminal the bars get
shorter, then the reset times are hidden.

### Install the status line

1. Install [`jq`](https://jqlang.org) if you don't have it, for example with
   `sudo apt install jq` or `brew install jq`.

2. Download the script:

   ```sh
   curl -fsSL https://raw.githubusercontent.com/mojixcoder/dotclaude/main/statusline/statusline.sh -o ~/.claude/statusline.sh
   chmod +x ~/.claude/statusline.sh
   ```

3. Add this to `~/.claude/settings.json`, next to your existing settings:

   ```json
   {
     "statusLine": {
       "type": "command",
       "command": "~/.claude/statusline.sh",
       "refreshInterval": 20
     }
   }
   ```

It appears after your next message. If it doesn't, restart Claude Code.

To update the script, run step 2 again. To turn it off, remove `statusLine` from the
settings.

### Notes

- `--` means there is no data yet. Usage appears after the first reply in a session,
  and only on Pro, Max and Ultra plans.
- Usage comes from Claude's last reply in that session. The refresh every 20 seconds
  keeps the reset times current, but doesn't fetch new usage.

## Other tools I use

These aren't part of this repo. Install them separately on a new machine.

| Tool | What it does |
| --- | --- |
| [Superpowers](https://github.com/obra/superpowers) | Skills for a full development workflow: planning, TDD, debugging and review |
| [RTK](https://github.com/rtk-ai/rtk) | Shortens command output before Claude reads it, to save tokens |
| [grill-me](https://github.com/mattpocock/skills/tree/main/skills/productivity/grill-me) | `/grill-me` makes Claude question you about a plan until it is clear |

**Superpowers**, inside Claude Code:

```
/plugin install superpowers@claude-plugins-official
```

**RTK**, then restart Claude Code:

```sh
curl -fsSL https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh | sh
rtk init -g --agent claude
```

Run `rtk gain` to check it. It should show your token savings; if it doesn't, you may
have a different tool with the same name.

**grill-me**, which needs the `grilling` skill too:

```sh
npx skills add mattpocock/skills --global --agent claude-code --skill grill-me --skill grilling
```
