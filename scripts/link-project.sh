#!/usr/bin/env bash
# Link this checkout's skills and OpenCode agents into a project.
# Linux and macOS: symlinks. On Windows use scripts/link-project.ps1 instead.

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET="$PWD"
INCLUDE_IN_PROGRESS=0
SKIP_AGENTS=0
FORCE=0

usage() {
  cat <<'EOF'
Usage: link-project.sh [options] [project-directory]

Link this checkout's skills and OpenCode agents into a project.

Options:
  --include-in-progress  Also link skills from skills/in-progress
  --skip-agents          Do not link opencode/agents
  --force                Replace real directories or files that block a link
  -h, --help             Show this help

The default project directory is the current directory.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --include-in-progress) INCLUDE_IN_PROGRESS=1 ;;
    --skip-agents) SKIP_AGENTS=1 ;;
    --force) FORCE=1 ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "unknown option: $1" >&2; usage >&2; exit 1 ;;
    *) TARGET="$1" ;;
  esac
  shift
done

mkdir -p "$TARGET/.agents/skills"

link_dir() {
  local source="$1" destination="$2"

  if [ -L "$destination" ]; then
    local current
    current="$(readlink "$destination")"
    if [ "$current" = "$source" ]; then
      echo "unchanged $destination"
      return 1
    fi
    rm -f "$destination"
  elif [ -e "$destination" ]; then
    if [ "$FORCE" -eq 1 ]; then
      rm -rf "$destination"
    else
      echo "skip (exists, not a symlink): $destination" >&2
      return 1
    fi
  fi

  ln -s "$source" "$destination"
  echo "linked $destination -> $source"
  return 0
}

buckets=(engineering productivity)
if [ "$INCLUDE_IN_PROGRESS" -eq 1 ]; then
  buckets+=(in-progress)
fi

linked=0
skipped=0
for bucket in "${buckets[@]}"; do
  for skill_md in "$REPO/skills/$bucket"/*/SKILL.md; do
    [ -e "$skill_md" ] || continue
    source="$(dirname "$skill_md")"
    name="$(basename "$source")"
    if link_dir "$source" "$TARGET/.agents/skills/$name"; then
      linked=$((linked + 1))
    else
      skipped=$((skipped + 1))
    fi
  done
done

if [ "$SKIP_AGENTS" -eq 0 ] && [ -d "$REPO/opencode/agents" ]; then
  mkdir -p "$TARGET/.opencode"
  if link_dir "$REPO/opencode/agents" "$TARGET/.opencode/agents"; then
    linked=$((linked + 1))
  else
    skipped=$((skipped + 1))
  fi
fi

echo
echo "Linked $linked item(s) into $TARGET; $skipped unchanged or skipped."
echo "Next: add .agents/skills/ and .opencode/agents/ to .gitignore, and remove any duplicate implementer/reviewer entries from opencode.jsonc."
