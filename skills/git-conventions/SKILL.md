---
name: git-conventions
description: Git conventions for commit messages, branch names, pull/merge request titles and descriptions, and version tags. Use when committing, creating a branch, opening or editing a PR or MR, or tagging a release.
---

# Git conventions

If a repository documents its own rules, follow those instead.

## Commits

Use Conventional Commits: `type(scope): summary`. The scope is optional.

| Type | Use for |
| --- | --- |
| `feat` | New behavior for users |
| `fix` | Bug fix |
| `refactor` | Code change that doesn't alter behavior |
| `perf` | Performance improvement |
| `test` | Tests only |
| `docs` | Documentation only |
| `build` | Dependencies, Dockerfile, Makefile |
| `ci` | CI configuration |
| `chore` | Anything else |

- Write the summary in the imperative, lower case, with no trailing period, and
  keep the whole line within 72 characters: `fix(config): read nested keys from env`.
- Add a body only when the reason isn't obvious from the summary. Explain why, not
  what.
- Mark breaking changes with `!` (`feat!: drop v1 endpoints`) and say in the body
  what users must change.
- One logical change per commit.

## Branches

Name them `ticket/type-short-description`, all lower case, starting with the Jira
ticket: `sm-1234/feat-add-redis-cache`, `sm-1234/fix-env-override`.

- Use the same types as commits.
- Never invent a ticket number. If it isn't known, ask for it.
- In projects that don't use Jira, leave the ticket out: `feat-add-redis-cache`.

## Pull and merge requests

They are squashed when merged, so the title becomes the commit on the main branch.

- Write the title as a commit message, following the rules above. It describes the
  whole change, not the last commit.
- Keep each one to a single change. Suggest splitting unrelated work.
- Merge with squash: `gh pr merge --squash`.

Always write a description, short enough to read in under a minute:

- Start with one to three sentences: what changes and why.
- Then, only if useful, up to five bullets on what a reviewer can't easily see in
  the diff: decisions, risks, breaking changes, migration steps.
- End with how it was tested, in one line, listing only what was actually run.
- Link the issue if there is one: `Closes #123`.
- Don't list changed files, narrate the diff, or leave empty template sections.

Example:

```markdown
Config values can now be overridden with environment variables, so deployments no
longer need their own YAML file.

- Names are matched against the config struct, because `_` also appears inside keys.
- Unknown variables are ignored.

Tested with `make test` and `make lint`.
```

## Tags

- Use semantic versions with a `v` prefix: `v1.2.3`.
- A breaking change bumps major, `feat` bumps minor, anything else bumps patch.
- Tag only commits on the main branch, and never move or reuse a published tag.
- Always create annotated tags. The message is a bullet list of what changed since the
  previous tag.
- Write one bullet per change, in the imperative, starting with a capital and ending
  with a period. Be specific: name the fields, types, limits and defaults that changed.
- Read the commits and the diff since the previous tag
  (`git log <previous-tag>..HEAD`) instead of copying commit titles.

Example:

```sh
git tag -a v1.3.0 -F - <<'MSG'
- Publish the `score` field as an integer array instead of floats.
- Clamp scores to 0-100 and round to the nearest integer, with halves rounded up.
- Read the request timeout from `HTTP_TIMEOUT`, which defaults to 5s.
MSG
```
