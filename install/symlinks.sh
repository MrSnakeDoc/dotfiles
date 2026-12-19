#!/usr/bin/env bash
set -euo pipefail
trap 'echo "❌ Error on line $LINENO"; exit 1' ERR

# ==================================================
# Options
# ==================================================

BACKUP_EXISTING="${BACKUP_EXISTING:-false}"
LINK_GHOSTTY="${LINK_GHOSTTY:-auto}"

while getopts "b" opt; do
  case "$opt" in
  b) BACKUP_EXISTING=true ;;
  *)
    echo "Usage: $0 [-b]"
    exit 1
    ;;
  esac
done

# ==================================================
# Paths
# ==================================================

DOTFILES="${DOTFILES:-$HOME/dotfiles}"
CONFIG="${CONFIG:-$HOME/.config}"

mkdir -p "$CONFIG"

# ==================================================
# Helpers
# ==================================================

log() {
  printf "%b\n" "$1"
}

should_link_ghostty() {
  case "$LINK_GHOSTTY" in
  true) return 0 ;;
  false) return 1 ;;
  auto) ;;
  *)
    log "⚠ Invalid LINK_GHOSTTY value: $LINK_GHOSTTY"
    return 1
    ;;
  esac

  # Exclude WSL
  if [[ -n "${WSL_DISTRO_NAME:-}" || -n "${WSL_INTEROP:-}" ]]; then
    return 1
  fi

  # Exclude virtual machines and containers
  if command -v systemd-detect-virt >/dev/null 2>&1; then
    if systemd-detect-virt --quiet; then
      return 1
    fi
  fi

  # Require an active graphical environment
  [[ -n "${WAYLAND_DISPLAY:-}" || -n "${DISPLAY:-}" ]]
}

create_symlink() {
  local source="$1"
  local destination="$2"

  if [[ ! -e "$source" ]]; then
    log "⚠ Missing source: $source"
    return 1
  fi

  mkdir -p "$(dirname "$destination")"

  # Already correct → noop
  if [[ -L "$destination" && "$(readlink "$destination")" == "$source" ]]; then
    log "✔ already linked: $destination"
    return 0
  fi

  # Remove existing destination (surgical)
  if [[ -L "$destination" ]]; then
    log "↺ removing old symlink: $destination"
    rm "$destination"

  elif [[ -e "$destination" ]]; then
    if [[ "$BACKUP_EXISTING" == "true" ]]; then
      local backup="${destination}.backup.$(date +%s)"
      log "⚠ backup $destination → $backup"
      mv "$destination" "$backup"
    else
      log "✘ removing existing file/dir: $destination"
      rm -rf "$destination"
    fi
  fi

  log "➜ linking $destination → $source"
  ln -s "$source" "$destination"
}

# ==================================================
# Managed links (single source of truth)
# ==================================================

declare -A LINKS=(
  ["$DOTFILES/.zshrc"]="$HOME/.zshrc"
  ["$DOTFILES/.gitconfig"]="$HOME/.gitconfig"
  ["$DOTFILES/.config/zsh"]="$HOME/.zsh"
  ["$DOTFILES/.config/atuin/config.toml"]="$CONFIG/atuin/config.toml"
  ["$DOTFILES/.config/starship.toml"]="$CONFIG/starship.toml"
  ["$DOTFILES/.config/keg"]="$CONFIG/keg"
  ["$DOTFILES/.config/nvim"]="$CONFIG/nvim"
  ["$DOTFILES/.config/zellij"]="$CONFIG/zellij"
)

if should_link_ghostty; then
  LINKS["$DOTFILES/.config/ghostty"]="$CONFIG/ghostty"
else
  log "↷ skipping Ghostty: unsupported environment or disabled"
fi

# ==================================================
# Execution
# ==================================================

log "🔗 Creating symlinks..."

for src in "${!LINKS[@]}"; do
  create_symlink "$src" "${LINKS[$src]}"
done

log "✅ Symlinks created successfully."
