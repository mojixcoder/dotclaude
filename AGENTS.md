# AGENTS.md

This repo holds a personal Claude Code setup: skills and a status line. It is public,
and `main` is what people install, so only push finished work there.

## Layout

- `skills/<name>/SKILL.md`: one skill per folder, with supporting files next to it.
- `statusline/statusline.sh`: the status line script. `preview.svg` shows its output.
- `install.sh`: sets up everything, including tools from other repos. It downloads this
  repo's files from `main` on GitHub, so unpushed changes aren't installed.

## Rules

- Never commit personal or company details, credentials or local paths.
- Follow `skills/git-conventions/SKILL.md` for commits. This repo has no Jira tickets
  and no version tags.
- Keep `README.md` current when you add, rename or remove a skill, or change how
  something is installed.

## Skills

- The `name` in the frontmatter matches the folder name. The `description` says what
  the skill covers and when to use it, because agents choose skills by it.
- Write short, specific rules. Leave out general advice an agent already follows.
- Rules must not contradict each other. When one changes, check the rest of the file
  and its templates.
- Look up current versions, APIs and commands instead of writing them from memory.
- Before changing a code example or template in `go-conventions`, try it in a
  temporary Go project outside this repo: it must build, pass its tests and lint
  cleanly.

## Install script

- It must be safe to run twice, work when piped to `bash`, never prompt, and keep the
  user's existing settings.
- Test it with `HOME` set to an empty temporary folder, never your real one.

## Status line

- It needs only Bash and `jq`, and must handle missing fields.
- After a change, check a wide and a narrow terminal, with and without data:

  ```sh
  echo '{}' | COLUMNS=120 statusline/statusline.sh
  echo '{"model":{"display_name":"Opus"},"rate_limits":{"five_hour":{"used_percentage":63}}}' | COLUMNS=80 statusline/statusline.sh
  ```

- Update `preview.svg` if the output looks different.
