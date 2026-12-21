#!/usr/bin/env bash
# Set up my whole Claude Code environment for the current user:
#   this repo's skills, grill-me, Superpowers, RTK and the status line.
# Safe to run again: it updates the skills and the status line, and leaves what is
# already set up alone.
# Runs on Linux and macOS, so keep it compatible with Bash 3.2.
set -uo pipefail

repo="mojixcoder/dotclaude"
raw="https://raw.githubusercontent.com/$repo/main"
claude_dir="$HOME/.claude"
export PATH="$HOME/.local/bin:$PATH" # where RTK installs itself on Linux
failed=""

is_macos() { [[ "$(uname -s)" == Darwin ]]; }

check_requirements() {
  local cmds="claude curl jq node npx" missing="" cmd
  if is_macos; then cmds="$cmds brew"; fi
  for cmd in $cmds; do
    command -v "$cmd" >/dev/null || missing="$missing $cmd"
  done
  if [[ -n "$missing" ]]; then
    echo "Missing:$missing" >&2
    if is_macos; then
      echo "On macOS: brew install jq node (Homebrew: https://brew.sh)" >&2
    else
      echo "On Ubuntu: sudo apt install curl jq nodejs npm" >&2
    fi
    echo "Claude Code: https://claude.com/claude-code" >&2
    return 1
  fi
  if ! node -e 'const [a, b] = process.versions.node.split(".").map(Number); process.exit(a > 22 || (a === 22 && b >= 20) ? 0 : 1)'; then
    echo "Node.js 22.20 or newer is needed, found $(node --version)" >&2
    return 1
  fi
}

install_skills() { # source, skill...
  local source="$1" args=() skill
  shift
  for skill in "$@"; do args+=(--skill "$skill"); done
  npx --yes skills add "$source" --global --agent claude-code "${args[@]}" --yes
}

install_superpowers() {
  claude plugin install superpowers@claude-plugins-official
}

install_rtk() {
  # "rtk gain" tells it apart from another tool with the same name.
  if ! rtk gain >/dev/null 2>&1; then
    if is_macos; then
      brew install rtk || return 1
    else
      curl -fsSL https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh | sh || return 1
    fi
  fi
  rtk init --global --agent claude --auto-patch
}

install_status_line() {
  local script="$claude_dir/statusline.sh" settings="$claude_dir/settings.json" current updated
  mkdir -p "$claude_dir" || return 1
  curl -fsSL "$raw/statusline/statusline.sh" -o "$script.tmp" || return 1
  chmod +x "$script.tmp" && mv "$script.tmp" "$script" || return 1

  [[ -s "$settings" ]] || echo '{}' >"$settings"
  current="$(jq -r '.statusLine.command // ""' "$settings")" || return 1
  if [[ -n "$current" && "$current" != "~/.claude/statusline.sh" ]]; then
    echo "Kept your current status line: $current"
    return
  fi
  updated="$(jq '.statusLine = {type: "command", command: "~/.claude/statusline.sh", refreshInterval: 20}' "$settings")" || return 1
  printf '%s\n' "$updated" >"$settings"
}

step() { # name, command...
  local name="$1"
  shift
  printf '\n==> %s\n' "$name"
  # No stdin, so that nothing prompts or swallows this script when it is piped to bash.
  "$@" </dev/null || failed="$failed  - $name"$'\n'
}

main() {
  check_requirements || exit 1

  step "Skills from $repo" install_skills "$repo" '*'
  step "grill-me" install_skills mattpocock/skills grill-me grilling
  step "Superpowers" install_superpowers
  step "RTK" install_rtk
  step "Status line" install_status_line

  echo
  if [[ -n "$failed" ]]; then
    printf 'Failed:\n%s' "$failed" >&2
    echo "Fix the errors above and run this again." >&2
    exit 1
  fi
  echo "All done. Restart Claude Code."
}

main
