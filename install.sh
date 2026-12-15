#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_NAME="selfdler-agent-skills"
SKILLS_SOURCE="${REPO_ROOT}/skills"

TARGET="agy-plugin"
UNINSTALL=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [--target <agy-plugin|agy-skills|claude|cursor|codex>] [--uninstall]

Options:
  --target <name>  Destination config target (default: agy-plugin)
  --uninstall      Remove symlinks pointing to this repository
  -h, --help       Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --target)
      [[ $# -ge 2 ]] || { echo "Error: --target requires a value" >&2; exit 1; }
      TARGET="$2"
      shift 2
      ;;
    --uninstall)
      UNINSTALL=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage
      exit 1
      ;;
  esac
done

link_dir() {
  local link_path="$1"
  local target_path="$2"

  mkdir -p "$(dirname "$link_path")"

  if [[ -L "$link_path" ]]; then
    local current
    current="$(readlink "$link_path")"
    if [[ "$current" == "$target_path" ]]; then
      echo "[OK] Already linked: $link_path -> $target_path"
      return
    fi
    echo "[UPDATE] Replacing symlink: $link_path"
    rm "$link_path"
  elif [[ -e "$link_path" ]]; then
    echo "Error: Refusing to overwrite non-symlink path: $link_path" >&2
    exit 1
  fi

  ln -s "$target_path" "$link_path"
  echo "[LINKED] $link_path -> $target_path"
}

unlink_dir() {
  local link_path="$1"
  local expected_target="$2"

  if [[ ! -L "$link_path" ]]; then
    if [[ -e "$link_path" ]]; then
      echo "[WARN] Skipping non-symlink path: $link_path" >&2
    else
      echo "[SKIP] Not present: $link_path"
    fi
    return
  fi

  local current
  current="$(readlink "$link_path")"
  if [[ "$current" != "$expected_target" ]]; then
    echo "[WARN] Skipping symlink pointing elsewhere ($current): $link_path" >&2
    return
  fi

  rm "$link_path"
  echo "[REMOVED] $link_path"
}

case "$TARGET" in
  agy-plugin)
    LINK_PATH="${HOME}/.gemini/config/plugins/${PLUGIN_NAME}"
    if [[ "$UNINSTALL" -eq 1 ]]; then
      unlink_dir "$LINK_PATH" "$REPO_ROOT"
    else
      link_dir "$LINK_PATH" "$REPO_ROOT"
    fi
    exit 0
    ;;
  agy-skills) DEST_BASE="${HOME}/.gemini/config/skills" ;;
  claude)     DEST_BASE="${HOME}/.claude/skills" ;;
  cursor)     DEST_BASE="${HOME}/.cursor/skills" ;;
  codex)      DEST_BASE="${HOME}/.codex/skills" ;;
  *)
    echo "Error: Unsupported target '$TARGET'" >&2
    usage
    exit 1
    ;;
esac

found=0
for dir in "${SKILLS_SOURCE}"/*/; do
  [[ -f "${dir}SKILL.md" ]] || continue
  found=1
  skill_name="$(basename "$dir")"
  src_path="${dir%/}"
  link_path="${DEST_BASE}/${skill_name}"
  if [[ "$UNINSTALL" -eq 1 ]]; then
    unlink_dir "$link_path" "$src_path"
  else
    link_dir "$link_path" "$src_path"
  fi
done

if [[ "$found" -eq 0 ]]; then
  echo "[WARN] No valid skills (containing SKILL.md) found under ${SKILLS_SOURCE}" >&2
fi
