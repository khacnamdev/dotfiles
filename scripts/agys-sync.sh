#!/usr/bin/env bash
# Export, apply, and sync Antigravity (agy) configuration across devices and agys profiles.
#
# Usage:
#   ./scripts/agys-sync.sh export [--profile <name>]
#   ./scripts/agys-sync.sh apply  [--dry-run] [--update-plugins]
#   ./scripts/agys-sync.sh sync   [--dry-run]
#
# Safe to re-run (idempotent). Never exports OAuth credentials, tokens, or conversation history.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
EXPORT_DIR="$REPO_DIR/agy"

# Resolve the real home directory even when run from inside an agys profile shell.
REAL_HOME="${AGYS_REAL_HOME:-${HOME%%/.agys/profiles/*}}"
GEMINI_DIR="$REAL_HOME/.gemini"
PROFILES_DIR="$REAL_HOME/.agys/profiles"
AGYS_DIR="$REAL_HOME/.agys"

usage() {
  cat <<'EOF'
Usage: agys-sync.sh <command> [options]

Commands:
  export [--profile <name>]        Export current agy settings, userSettings, plugins manifest,
                                   and custom global rules/skills into dotfiles/agy/.
                                   Defaults to ~/.gemini; use --profile <name> to read
                                   settings.json from a specific agys profile instead.
  apply [--dry-run] [--update-plugins]
                                   Apply dotfiles/agy/ to ~/.gemini, install missing marketplace
                                   and git plugins, and sync into all agys profiles.
  sync [--dry-run]                 Sync ~/.gemini config and plugins into every agys profile.
  -h, --help                       Show this help message.

Examples:
  # On source machine:
  ./scripts/agys-sync.sh export
  git add agy/ && git commit -m "Update agy config" && git push

  # On another machine:
  git pull
  ./scripts/agys-sync.sh apply
EOF
}

require_python3() {
  if ! command -v python3 >/dev/null 2>&1; then
    echo "Error: python3 is required." >&2
    exit 1
  fi
}

run_base_agy() {
  # Unset agys profile overrides so `agy` operates on the real ~/.gemini directory.
  env \
    -u ANTIGRAVITY_APP_DATA_DIR \
    -u ANTIGRAVITY_DIR \
    -u ANTIGRAVITY_GEMINI_DIR \
    -u GEMINI_CLI_DIR \
    -u GEMINI_DIR \
    HOME="$REAL_HOME" \
    agy "$@"
}

cmd_export() {
  local profile_name=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --profile)
        if [ $# -lt 2 ]; then
          echo "Error: --profile requires a profile name." >&2
          exit 1
        fi
        profile_name="$2"
        shift 2
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        echo "Unknown option for export: $1" >&2
        exit 1
        ;;
    esac
  done

  local settings_gemini_dir="$GEMINI_DIR"
  if [ -n "$profile_name" ]; then
    settings_gemini_dir="$PROFILES_DIR/$profile_name/.gemini"
    if [ ! -d "$settings_gemini_dir" ]; then
      echo "Error: profile '$profile_name' not found at $settings_gemini_dir" >&2
      exit 1
    fi
  fi

  if [ ! -d "$GEMINI_DIR" ]; then
    echo "Error: $GEMINI_DIR not found." >&2
    exit 1
  fi

  require_python3
  mkdir -p "$EXPORT_DIR"

  python3 - "$GEMINI_DIR" "$settings_gemini_dir" "$AGYS_DIR" "$EXPORT_DIR" <<'PY'
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

base_gemini = Path(sys.argv[1])
settings_gemini = Path(sys.argv[2])
agys_dir = Path(sys.argv[3])
export_dir = Path(sys.argv[4])

SETTINGS_EXCLUDE_KEYS = {"trustedWorkspaces", "statusLine"}
USER_SETTINGS_EXCLUDE_KEYS = {"cliRemoteControlHostname", "remoteControlHostname"}
SKIP_PLUGINS = {"agys-profile-switch"}
OVERLAY_CANDIDATES = ("plugin.json", "hooks.json", "mcp_config.json")
CUSTOM_ITEMS = ("GEMINI.md", "AGENTS.md", "hooks.json", "rules", "skills")


def load_json(path: Path) -> dict:
    if not path.is_file() or path.stat().st_size == 0:
        return {}
    with path.open("r", encoding="utf-8") as f:
        data = json.load(f)
    return data if isinstance(data, dict) else {}


def write_json(path: Path, data: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, sort_keys=True, ensure_ascii=False)
        f.write("\n")


def remove_if_exists(path: Path) -> None:
    if path.is_symlink() or path.is_file():
        path.unlink()
    elif path.is_dir():
        shutil.rmtree(path)


def git_output(repo: Path, *args: str) -> str:
    res = subprocess.run(
        ["git", "-C", str(repo), *args],
        capture_output=True,
        text=True,
        check=False,
    )
    return res.stdout.strip() if res.returncode == 0 else ""


# 1. Export portable settings.json
src_settings = settings_gemini / "antigravity-cli" / "settings.json"
settings_data = load_json(src_settings)
portable_settings = {
    k: v for k, v in settings_data.items() if k not in SETTINGS_EXCLUDE_KEYS
}
if portable_settings:
    write_json(export_dir / "settings.json", portable_settings)
    print(f"Exported: {export_dir / 'settings.json'} (from {src_settings})")
else:
    remove_if_exists(export_dir / "settings.json")

# 2. Export optional keybindings.json
src_keybindings = settings_gemini / "antigravity-cli" / "keybindings.json"
dst_keybindings = export_dir / "keybindings.json"
if src_keybindings.is_file() and src_keybindings.stat().st_size > 0:
    shutil.copy2(src_keybindings, dst_keybindings)
    print(f"Exported: {dst_keybindings}")
else:
    remove_if_exists(dst_keybindings)

# 3. Export portable userSettings from config.json
config_path = base_gemini / "config" / "config.json"
config_data = load_json(config_path)
raw_user_settings = config_data.get("userSettings", {})
portable_user_settings = {
    k: v
    for k, v in raw_user_settings.items()
    if k not in USER_SETTINGS_EXCLUDE_KEYS
}
if portable_user_settings:
    write_json(export_dir / "user-settings.json", portable_user_settings)
    print(f"Exported: {export_dir / 'user-settings.json'}")
else:
    remove_if_exists(export_dir / "user-settings.json")

# 4. Export plugins manifest + untracked overlays (for imported git plugins)
plugins_dir = base_gemini / "config" / "plugins"
config_plugins = config_data.get("plugins", {})
overlays_root = export_dir / "plugin-overlays"
remove_if_exists(overlays_root)

manifest_plugins = []
seen = set()

if plugins_dir.is_dir():
    for entry in sorted(plugins_dir.iterdir(), key=lambda p: p.name):
        if not entry.is_dir():
            continue
        name = entry.name
        if name in SKIP_PLUGINS:
            continue
        seen.add(name)

        cfg = config_plugins.get(name, {})
        enabled = cfg.get("enabled", True) if isinstance(cfg, dict) else True
        installed_from = cfg.get("installedFrom", {}) if isinstance(cfg, dict) else {}

        if isinstance(installed_from, dict) and installed_from.get("marketplace"):
            marketplace = installed_from["marketplace"]
            manifest_plugins.append(
                {
                    "name": name,
                    "type": "marketplace",
                    "marketplace": marketplace,
                    "target": f"{name}@{marketplace}",
                    "enabled": enabled,
                }
            )
            continue

        git_url = git_output(entry, "remote", "get-url", "origin") if (entry / ".git").exists() else ""
        if git_url:
            untracked = set(
                filter(
                    None,
                    git_output(entry, "ls-files", "--others", "--exclude-standard").splitlines(),
                )
            )
            overlay_files = [f for f in OVERLAY_CANDIDATES if f in untracked and (entry / f).is_file()]
            if overlay_files:
                dst_overlay = overlays_root / name
                dst_overlay.mkdir(parents=True, exist_ok=True)
                for fname in overlay_files:
                    shutil.copyfile(entry / fname, dst_overlay / fname)
            item = {
                "name": name,
                "type": "git",
                "repo": git_url,
                "enabled": enabled,
            }
            if overlay_files:
                item["overlay"] = True
            manifest_plugins.append(item)
            continue

        manifest_plugins.append(
            {
                "name": name,
                "type": "local",
                "enabled": enabled,
            }
        )
        print(
            f"Warning: plugin '{name}' has no marketplace metadata or git remote; recorded as local only.",
            file=sys.stderr,
        )

# Config-only plugins (e.g., built-in toggles like "swarm")
for name in sorted(config_plugins.keys()):
    if name in seen or name in SKIP_PLUGINS:
        continue
    cfg = config_plugins.get(name, {})
    enabled = cfg.get("enabled", True) if isinstance(cfg, dict) else True
    manifest_plugins.append(
        {
            "name": name,
            "type": "builtin",
            "enabled": enabled,
        }
    )

write_json(export_dir / "plugins.json", {"plugins": manifest_plugins})
print(f"Exported: {export_dir / 'plugins.json'} ({len(manifest_plugins)} entries)")

# 5. Export MCP configs if non-empty
mcp_src = base_gemini / "config" / "mcp_config.json"
mcp_dst = export_dir / "mcp_config.json"
mcp_data = load_json(mcp_src)
if mcp_data.get("mcpServers"):
    write_json(mcp_dst, mcp_data)
    print(f"Exported: {mcp_dst} (review for API keys before committing!)")
else:
    remove_if_exists(mcp_dst)

agys_mcp_src = agys_dir / "mcp_shared.json"
agys_mcp_dst = export_dir / "agys-mcp-shared.json"
agys_mcp_data = load_json(agys_mcp_src)
if agys_mcp_data:
    write_json(agys_mcp_dst, agys_mcp_data)
    print(f"Exported: {agys_mcp_dst} (review for API keys before committing!)")
else:
    remove_if_exists(agys_mcp_dst)

# 6. Export custom global rules/skills/hooks if present
custom_dst = export_dir / "custom"
remove_if_exists(custom_dst)
copied_custom = []
for item_name in CUSTOM_ITEMS:
    src_item = base_gemini / "config" / item_name
    if not src_item.exists():
        continue
    if src_item.is_file() and src_item.stat().st_size > 0:
        custom_dst.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src_item, custom_dst / item_name)
        copied_custom.append(item_name)
    elif src_item.is_dir() and any(src_item.iterdir()):
        custom_dst.mkdir(parents=True, exist_ok=True)
        shutil.copytree(src_item, custom_dst / item_name)
        copied_custom.append(item_name)

if copied_custom:
    print(f"Exported custom global items: {', '.join(copied_custom)}")
PY
}

cmd_sync() {
  local dry_run="0"
  while [ $# -gt 0 ]; do
    case "$1" in
      --dry-run)
        dry_run="1"
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        echo "Unknown option for sync: $1" >&2
        exit 1
        ;;
    esac
  done

  if [ ! -d "$PROFILES_DIR" ]; then
    echo "Info: $PROFILES_DIR not found; skipping agys profile sync (run 'agys add' first, then re-run sync)."
    return 0
  fi

  require_python3

  python3 - "$GEMINI_DIR" "$PROFILES_DIR" "$dry_run" <<'PY'
import json
import os
import shutil
import sys
from pathlib import Path

base_gemini = Path(sys.argv[1])
profiles_dir = Path(sys.argv[2])
dry_run = sys.argv[3] == "1"

SETTINGS_LOCAL_KEYS = {"trustedWorkspaces", "statusLine"}
USER_SETTINGS_LOCAL_KEYS = {"cliRemoteControlHostname", "remoteControlHostname"}
PROFILE_LOCAL_PLUGINS = {"agys-profile-switch"}
CUSTOM_ITEMS = ("GEMINI.md", "AGENTS.md", "hooks.json", "rules", "skills")


def load_json(path: Path) -> dict:
    if not path.is_file() or path.stat().st_size == 0:
        return {}
    with path.open("r", encoding="utf-8") as f:
        data = json.load(f)
    return data if isinstance(data, dict) else {}


def write_private_json(path: Path, data: dict) -> None:
    if path.is_symlink():
        path.unlink()
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".tmp")
    with tmp.open("w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, sort_keys=True, ensure_ascii=False)
        f.write("\n")
    os.chmod(tmp, 0o600)
    tmp.replace(path)


def ensure_symlink(src: Path, target: Path) -> None:
    if not src.exists():
        return
    if target.is_symlink() and os.readlink(target) == str(src):
        return
    if dry_run:
        print(f"[dry-run] Link: {target} -> {src}")
        return
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.is_symlink() or target.is_file():
        target.unlink()
    elif target.is_dir():
        shutil.rmtree(target)
    os.symlink(src, target)
    print(f"Linked: {target} -> {src}")


base_settings = load_json(base_gemini / "antigravity-cli" / "settings.json")
portable_settings = {
    k: v for k, v in base_settings.items() if k not in SETTINGS_LOCAL_KEYS
}

base_config = load_json(base_gemini / "config" / "config.json")
base_plugins = base_config.get("plugins", {})
base_user_settings = {
    k: v
    for k, v in base_config.get("userSettings", {}).items()
    if k not in USER_SETTINGS_LOCAL_KEYS
}

base_plugins_dir = base_gemini / "config" / "plugins"
base_keybindings = base_gemini / "antigravity-cli" / "keybindings.json"

profile_geminis = sorted(
    p / ".gemini" for p in profiles_dir.iterdir() if p.is_dir() and (p / ".gemini").is_dir()
)

if not profile_geminis:
    print(f"Info: no agys profiles with .gemini found in {profiles_dir}.")
    sys.exit(0)

for prof_gemini in profile_geminis:
    prof_name = prof_gemini.parent.name

    # 1. Symlink plugins directory
    if base_plugins_dir.is_dir():
        ensure_symlink(base_plugins_dir, prof_gemini / "config" / "plugins")

    # 2. Symlink optional keybindings.json and custom global items
    if base_keybindings.is_file():
        ensure_symlink(base_keybindings, prof_gemini / "antigravity-cli" / "keybindings.json")
    for item in CUSTOM_ITEMS:
        src_item = base_gemini / "config" / item
        if src_item.exists():
            ensure_symlink(src_item, prof_gemini / "config" / item)

    # 3. Merge portable settings.json (preserving profile statusLine & trustedWorkspaces)
    if portable_settings:
        prof_settings_path = prof_gemini / "antigravity-cli" / "settings.json"
        existing = load_json(prof_settings_path)
        merged = dict(existing)
        merged.update(portable_settings)
        if merged != existing or prof_settings_path.is_symlink():
            if dry_run:
                print(f"[dry-run] Merge settings -> profile '{prof_name}' ({prof_settings_path})")
            else:
                write_private_json(prof_settings_path, merged)
                print(f"Synced settings -> profile '{prof_name}'")

    # 4. Merge plugin enable states and portable userSettings into profile config.json
    prof_config_path = prof_gemini / "config" / "config.json"
    prof_config = load_json(prof_config_path)
    updated_config = json.loads(json.dumps(prof_config))

    if base_plugins:
        prof_plugins = updated_config.setdefault("plugins", {})
        for name, cfg in base_plugins.items():
            if name in PROFILE_LOCAL_PLUGINS:
                continue
            enabled = cfg.get("enabled", True) if isinstance(cfg, dict) else True
            entry = prof_plugins.get(name)
            if isinstance(entry, dict):
                entry["enabled"] = enabled
            else:
                prof_plugins[name] = {"enabled": enabled}

    if base_user_settings:
        prof_us = updated_config.setdefault("userSettings", {})
        for k, v in base_user_settings.items():
            prof_us[k] = v

    if updated_config != prof_config:
        if dry_run:
            print(f"[dry-run] Merge config.json -> profile '{prof_name}' ({prof_config_path})")
        else:
            write_private_json(prof_config_path, updated_config)
            print(f"Synced config.json -> profile '{prof_name}'")
PY
}

cmd_apply() {
  local dry_run="0"
  local update_plugins="0"

  while [ $# -gt 0 ]; do
    case "$1" in
      --dry-run)
        dry_run="1"
        shift
        ;;
      --update-plugins)
        update_plugins="1"
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        echo "Unknown option for apply: $1" >&2
        exit 1
        ;;
    esac
  done

  if [ ! -d "$EXPORT_DIR" ]; then
    echo "Error: export directory $EXPORT_DIR not found. Run './scripts/agys-sync.sh export' first." >&2
    exit 1
  fi

  require_python3

  # 1. Apply settings.json, keybindings.json, user-settings.json, mcp, and custom files to base ~/.gemini
  python3 - "$EXPORT_DIR" "$GEMINI_DIR" "$AGYS_DIR" "$dry_run" <<'PY'
import json
import os
import shutil
import sys
from pathlib import Path

export_dir = Path(sys.argv[1])
base_gemini = Path(sys.argv[2])
agys_dir = Path(sys.argv[3])
dry_run = sys.argv[4] == "1"

SETTINGS_LOCAL_KEYS = {"trustedWorkspaces", "statusLine"}
USER_SETTINGS_LOCAL_KEYS = {"cliRemoteControlHostname", "remoteControlHostname"}


def load_json(path: Path) -> dict:
    if not path.is_file() or path.stat().st_size == 0:
        return {}
    with path.open("r", encoding="utf-8") as f:
        data = json.load(f)
    return data if isinstance(data, dict) else {}


def write_private_json(path: Path, data: dict) -> None:
    if path.is_symlink():
        path.unlink()
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".tmp")
    with tmp.open("w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, sort_keys=True, ensure_ascii=False)
        f.write("\n")
    os.chmod(tmp, 0o600)
    tmp.replace(path)


# settings.json
src_settings = export_dir / "settings.json"
if src_settings.is_file():
    exported = {
        k: v for k, v in load_json(src_settings).items() if k not in SETTINGS_LOCAL_KEYS
    }
    dst_settings = base_gemini / "antigravity-cli" / "settings.json"
    existing = load_json(dst_settings)
    merged = dict(existing)
    merged.update(exported)
    if merged != existing:
        if dry_run:
            print(f"[dry-run] Apply settings.json -> {dst_settings}")
        else:
            write_private_json(dst_settings, merged)
            print(f"Applied: {dst_settings}")
    else:
        print(f"Up-to-date: {dst_settings}")

# keybindings.json
src_kb = export_dir / "keybindings.json"
if src_kb.is_file():
    dst_kb = base_gemini / "antigravity-cli" / "keybindings.json"
    if dry_run:
        print(f"[dry-run] Copy keybindings.json -> {dst_kb}")
    else:
        dst_kb.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src_kb, dst_kb)
        print(f"Applied: {dst_kb}")

# user-settings.json -> config.json
src_us = export_dir / "user-settings.json"
if src_us.is_file():
    exported_us = {
        k: v for k, v in load_json(src_us).items() if k not in USER_SETTINGS_LOCAL_KEYS
    }
    dst_cfg = base_gemini / "config" / "config.json"
    cfg = load_json(dst_cfg)
    updated_cfg = json.loads(json.dumps(cfg))
    us = updated_cfg.setdefault("userSettings", {})
    us.update(exported_us)
    if updated_cfg != cfg:
        if dry_run:
            print(f"[dry-run] Apply userSettings -> {dst_cfg}")
        else:
            write_private_json(dst_cfg, updated_cfg)
            print(f"Applied userSettings: {dst_cfg}")
    else:
        print(f"Up-to-date userSettings: {dst_cfg}")

# mcp_config.json
src_mcp = export_dir / "mcp_config.json"
if src_mcp.is_file():
    dst_mcp = base_gemini / "config" / "mcp_config.json"
    exported_mcp = load_json(src_mcp)
    existing_mcp = load_json(dst_mcp)
    merged_mcp = json.loads(json.dumps(existing_mcp))
    merged_mcp.setdefault("mcpServers", {}).update(exported_mcp.get("mcpServers", {}))
    if merged_mcp != existing_mcp:
        if dry_run:
            print(f"[dry-run] Apply mcp_config.json -> {dst_mcp}")
        else:
            write_private_json(dst_mcp, merged_mcp)
            print(f"Applied: {dst_mcp}")

# agys-mcp-shared.json
src_agys_mcp = export_dir / "agys-mcp-shared.json"
if src_agys_mcp.is_file() and agys_dir.is_dir():
    dst_agys_mcp = agys_dir / "mcp_shared.json"
    exported_shared = load_json(src_agys_mcp)
    existing_shared = load_json(dst_agys_mcp)
    merged_shared = dict(existing_shared)
    merged_shared.update(exported_shared)
    if merged_shared != existing_shared:
        if dry_run:
            print(f"[dry-run] Apply mcp_shared.json -> {dst_agys_mcp}")
        else:
            write_private_json(dst_agys_mcp, merged_shared)
            print(f"Applied: {dst_agys_mcp}")

# custom global items (GEMINI.md, AGENTS.md, hooks.json, rules/, skills/)
custom_src = export_dir / "custom"
if custom_src.is_dir():
    for item in sorted(custom_src.iterdir()):
        dst_item = base_gemini / "config" / item.name
        if dry_run:
            print(f"[dry-run] Copy custom {item.name} -> {dst_item}")
            continue
        dst_item.parent.mkdir(parents=True, exist_ok=True)
        if item.is_dir():
            shutil.copytree(item, dst_item, dirs_exist_ok=True)
        else:
            shutil.copy2(item, dst_item)
        print(f"Applied custom: {dst_item}")
PY

  # 2. Install / update plugins from agy/plugins.json
  local manifest="$EXPORT_DIR/plugins.json"
  local plugins_dir="$GEMINI_DIR/config/plugins"
  if [ "$dry_run" = "0" ]; then
    mkdir -p "$plugins_dir"
  fi

  if [ -f "$manifest" ]; then
    local failed_marketplace=0
    while IFS='|' read -r p_type p_name p_target p_enabled p_overlay; do
      [ -n "$p_name" ] || continue
      local target_dir="$plugins_dir/$p_name"

      case "$p_type" in
        marketplace)
          if [ ! -d "$target_dir" ] || [ "$update_plugins" = "1" ]; then
            if [ "$dry_run" = "1" ]; then
              echo "[dry-run] Install marketplace plugin: agy plugin install $p_target"
            elif ! command -v agy >/dev/null 2>&1; then
              echo "Warning: 'agy' CLI not found; skipping marketplace plugin '$p_target'." >&2
              failed_marketplace=1
            else
              echo "Installing marketplace plugin: $p_target"
              if ! run_base_agy plugin install "$p_target"; then
                echo "Warning: failed to install '$p_target' (make sure you ran 'agy login' first)." >&2
                failed_marketplace=1
              fi
            fi
          else
            echo "Plugin present (marketplace): $p_name"
          fi
          ;;
        git)
          if [ ! -d "$target_dir" ]; then
            if [ "$dry_run" = "1" ]; then
              echo "[dry-run] Clone git plugin: git clone --depth 1 $p_target $target_dir"
            else
              echo "Cloning git plugin: $p_name ($p_target)"
              git clone --depth 1 "$p_target" "$target_dir"
            fi
          elif [ "$update_plugins" = "1" ] && [ -d "$target_dir/.git" ]; then
            if [ "$dry_run" = "1" ]; then
              echo "[dry-run] Update git plugin: git -C $target_dir pull --ff-only"
            else
              echo "Updating git plugin: $p_name"
              git -C "$target_dir" pull --ff-only || echo "Warning: could not fast-forward $p_name" >&2
            fi
          else
            echo "Plugin present (git): $p_name"
          fi

          if [ "$p_overlay" = "1" ] && [ -d "$EXPORT_DIR/plugin-overlays/$p_name" ]; then
            local overlay_needed=0
            for ov_file in "$EXPORT_DIR/plugin-overlays/$p_name"/*; do
              [ -f "$ov_file" ] || continue
              local ov_base
              ov_base="$(basename "$ov_file")"
              if [ ! -f "$target_dir/$ov_base" ] || ! cmp -s "$ov_file" "$target_dir/$ov_base"; then
                overlay_needed=1
                break
              fi
            done
            if [ "$overlay_needed" = "1" ]; then
              if [ "$dry_run" = "1" ]; then
                echo "[dry-run] Apply overlay files for plugin '$p_name' -> $target_dir"
              else
                cp "$EXPORT_DIR/plugin-overlays/$p_name"/* "$target_dir/"
                echo "Applied overlay for plugin: $p_name"
              fi
            fi
          fi
          ;;
        builtin)
          echo "Plugin config toggle (builtin): $p_name (enabled=$p_enabled)"
          ;;
        local)
          if [ ! -d "$target_dir" ]; then
            echo "Warning: local plugin '$p_name' is not installed at $target_dir (not auto-installable)." >&2
          fi
          ;;
      esac
    done < <(python3 - "$manifest" <<'PY'
import json
import sys
from pathlib import Path

data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
for p in data.get("plugins", []):
    p_type = p.get("type", "")
    name = p.get("name", "")
    target = p.get("target") or p.get("repo") or "-"
    enabled = "true" if p.get("enabled", True) else "false"
    overlay = "1" if p.get("overlay") else "0"
    print(f"{p_type}|{name}|{target}|{enabled}|{overlay}")
PY
)

    # Ensure enabled flags in base ~/.gemini/config/config.json match manifest
    python3 - "$manifest" "$GEMINI_DIR/config/config.json" "$dry_run" <<'PY'
import json
import os
import sys
from pathlib import Path

manifest_path = Path(sys.argv[1])
cfg_path = Path(sys.argv[2])
dry_run = sys.argv[3] == "1"

manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
cfg = {}
if cfg_path.is_file() and cfg_path.stat().st_size > 0:
    cfg = json.loads(cfg_path.read_text(encoding="utf-8"))

updated = json.loads(json.dumps(cfg))
plugins = updated.setdefault("plugins", {})
for p in manifest.get("plugins", []):
    name = p.get("name")
    if not name:
        continue
    enabled = bool(p.get("enabled", True))
    entry = plugins.get(name)
    if isinstance(entry, dict):
        if "enabled" in entry or not enabled or "installedFrom" not in entry:
            entry["enabled"] = enabled
    else:
        plugins[name] = {"enabled": enabled}

if updated != cfg:
    if dry_run:
        print(f"[dry-run] Update plugin enabled flags -> {cfg_path}")
    else:
        cfg_path.parent.mkdir(parents=True, exist_ok=True)
        tmp = cfg_path.with_suffix(".json.tmp")
        with tmp.open("w", encoding="utf-8") as f:
            json.dump(updated, f, indent=2, sort_keys=True, ensure_ascii=False)
            f.write("\n")
        os.chmod(tmp, 0o600)
        tmp.replace(cfg_path)
        print(f"Updated plugin states: {cfg_path}")
PY

    if [ "$failed_marketplace" = "1" ]; then
      echo "Note: Some marketplace plugins could not be installed. Run 'agy login' and re-run './scripts/agys-sync.sh apply'." >&2
    fi
  fi

  # 3. Sync base ~/.gemini into all agys profiles
  if [ "$dry_run" = "1" ]; then
    cmd_sync --dry-run
  else
    cmd_sync
  fi
}

main() {
  local cmd="${1:-sync}"
  case "$cmd" in
    export)
      shift
      cmd_export "$@"
      ;;
    apply)
      shift
      cmd_apply "$@"
      ;;
    sync)
      if [ $# -gt 0 ]; then shift; fi
      cmd_sync "$@"
      ;;
    -h|--help|help)
      usage
      ;;
    *)
      echo "Unknown command: $cmd" >&2
      usage >&2
      exit 1
      ;;
  esac
}

main "$@"
