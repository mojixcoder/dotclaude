#!/usr/bin/env bash
# Install every skill in this repo for Claude Code, for the current user.
set -euo pipefail

if ! command -v npx >/dev/null; then
  echo "npx not found: install Node.js 22.20 or newer first (https://nodejs.org)" >&2
  exit 1
fi

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec npx skills add "$repo" --global --agent claude-code --skill '*' --yes
