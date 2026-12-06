#!/usr/bin/env bash
# ✝ Vendetta OS — one-command installer
#   curl -fsSL https://raw.githubusercontent.com/delorenzino/vendetta-os/main/bootstrap.sh | bash
#   with flags:  curl -fsSL https://raw.githubusercontent.com/delorenzino/vendetta-os/main/bootstrap.sh | bash -s -- --hacker
set -euo pipefail
REPO="https://github.com/delorenzino/vendetta-os.git"
DIR="${XDG_DATA_HOME:-$HOME/.local/share}/furry-niri-rice"
command -v git >/dev/null || sudo pacman -S --needed --noconfirm git
if [[ -d "$DIR/.git" ]]; then
  if git -C "$DIR" remote get-url origin >/dev/null 2>&1; then
    git -C "$DIR" remote set-url origin "$REPO"
  else
    git -C "$DIR" remote add origin "$REPO"
  fi
  git -C "$DIR" fetch -q origin main
  git -C "$DIR" reset -q --hard origin/main
else
  rm -rf "$DIR"
  git clone --depth 1 "$REPO" "$DIR"
fi
exec "$DIR/install.sh" "$@"
