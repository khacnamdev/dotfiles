#!/usr/bin/env bash
# Symlink shared Gemini CLI config and plugins into every agys profile.
# Safe to re-run.
set -euo pipefail

# Resolve the real home directory when run from inside an agys profile shell.
REAL_HOME="${HOME%%/.agys/profiles/*}"
GEMINI_DIR="$REAL_HOME/.gemini"
PROFILES_DIR="$REAL_HOME/.agys/profiles"

FILES=(
  "antigravity-cli/settings.json"
  "antigravity-cli/keybindings.json"
)

if [ -d "$GEMINI_DIR/config/plugins" ]; then
  PLUGIN_REL="config/plugins"
elif [ -d "$GEMINI_DIR/antigravity-cli/plugins" ]; then
  PLUGIN_REL="antigravity-cli/plugins"
else
  echo "Không tìm thấy thư mục plugins trong $GEMINI_DIR" >&2
  exit 1
fi

if [ ! -d "$PROFILES_DIR" ]; then
  echo "Không tìm thấy thư mục profiles tại $PROFILES_DIR" >&2
  exit 1
fi

link_entry() {
  local rel="$1"
  local prof_gemini="$2"
  local src="$GEMINI_DIR/$rel"
  local target="$prof_gemini/$rel"

  [ -e "$src" ] || return 0
  mkdir -p "$(dirname "$target")"
  if [ ! -L "$target" ]; then
    rm -rf "$target"
  fi
  ln -sfn "$src" "$target"
  echo "Linked: $target -> $src"
}

find "$PROFILES_DIR" -maxdepth 3 -type d -name ".gemini" | while IFS= read -r prof_gemini; do
  for rel in "${FILES[@]}"; do
    link_entry "$rel" "$prof_gemini"
  done
  link_entry "$PLUGIN_REL" "$prof_gemini"
done
