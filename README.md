# Dotfiles

Personal development environment configuration files managed with GNU Stow.

## Requirements

* Git
* GNU Stow
* Zsh
* WezTerm

## Clone Repository

```bash
git clone https://github.com/namkndev86/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

## Stow Packages

### Zsh

```bash
stow zsh
```

### WezTerm

```bash
stow wezterm
```

## Repository Structure

```text
dotfiles/
├── README.md
├── zsh/
│   └── .zshrc
└── wezterm/
    └── .config/
        └── wezterm/
            └── wezterm.lua
```

## Verify Symlinks

```bash
ls -l ~/.zshrc
ls -l ~/.config/wezterm
```

Expected output:

```text
~/.zshrc -> ~/dotfiles/zsh/.zshrc
~/.config/wezterm -> ~/dotfiles/wezterm/.config/wezterm
```

## Antigravity (`agy` / `agys`) Sync

Export portable `agy` settings, `userSettings`, plugin manifest (marketplace + git repos + import overlays), and custom global rules/skills into `agy/` (no credentials, tokens, or conversation history are exported).

### Export on current device

```bash
./scripts/agys-sync.sh export
# Or export settings.json from a specific agys profile:
./scripts/agys-sync.sh export --profile conankudo

git add agy/ scripts/agys-sync.sh
git commit -m "Update agy config"
git push
```

### Apply on another device

```bash
# 1. Install agy (and login so marketplace plugins can install)
agy login

# 2. Pull dotfiles and apply config + install plugins + sync agys profiles
git pull
./scripts/agys-sync.sh apply

# Optional: preview changes first or also update existing plugins
./scripts/agys-sync.sh apply --dry-run
./scripts/agys-sync.sh apply --update-plugins
```

If you create new `agys` profiles later (`agys add`), run `./scripts/agys-sync.sh sync` to sync shared plugins and settings into them.
