#!/usr/bin/env bash
# ✝ Vendetta OS — one-command installer
#   curl -fsSL https://raw.githubusercontent.com/delorenzino/vendetta-os/main/bootstrap.sh | bash
#   with flags:  curl -fsSL https://raw.githubusercontent.com/delorenzino/vendetta-os/main/bootstrap.sh | bash -s -- --hacker
#   update:      … | bash -s -- --update   (keeps your monitors, own keys, weather city, style)
#   clean:       … | bash -s -- --clean    (old version and ALL its configs go to ~/vendetta-old-DATE,
#                                           then a fresh install — exactly the owner's setup)
set -euo pipefail
REPO="https://github.com/delorenzino/vendetta-os.git"
DIR="${XDG_DATA_HOME:-$HOME/.local/share}/furry-niri-rice"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
command -v git >/dev/null || sudo pacman -S --needed --noconfirm git

CLEAN=0
ARGS=()
for a in "$@"; do
  if [[ "$a" == --clean ]]; then CLEAN=1; else ARGS+=("$a"); fi
done

if ((CLEAN)); then
  OLD="$HOME/vendetta-old-$(date +%Y%m%d-%H%M%S)"
  echo "✝ Чистая установка: старая версия и все её настройки переезжают в $OLD"
  # old auto-update / auto-publish timers must not bring the old version back
  for t in furry-niri-update furry-niri-autopublish; do
    systemctl --user disable --now "$t.timer" >/dev/null 2>&1 || true
  done
  mkdir -p "$OLD/config" "$OLD/bin" "$OLD/systemd"
  for d in niri noctalia kitty alacritty fastfetch fuzzel furry-niri; do
    [[ -e "$CFG/$d" ]] && mv "$CFG/$d" "$OLD/config/"
  done
  if [[ -e "$CFG/quickshell/noctalia-shell" ]]; then
    mkdir -p "$OLD/config/quickshell"; mv "$CFG/quickshell/noctalia-shell" "$OLD/config/quickshell/"
  fi
  for f in "$CFG"/systemd/user/furry-niri-*; do [[ -e "$f" ]] && mv "$f" "$OLD/systemd/"; done
  systemctl --user daemon-reload >/dev/null 2>&1 || true
  for f in "$HOME"/.local/bin/furry-niri-* "$HOME"/.local/bin/furry-record-* "$HOME"/.local/bin/vendetta-* \
           "$HOME"/.local/bin/vendetta_ui.py "$HOME"/.local/bin/noctalia "$HOME"/.local/bin/noctalia-fastfetch-sync \
           "$HOME"/.local/bin/copy-image "$HOME"/.local/bin/ffmpeg-downloader; do
    [[ -e "$f" ]] && mv "$f" "$OLD/bin/"
  done
  for d in "${XDG_CACHE_HOME:-$HOME/.cache}/noctalia" "${XDG_STATE_HOME:-$HOME/.local/state}/noctalia"; do
    [[ -e "$d" ]] && mv "$d" "$OLD/$(basename "$(dirname "$d")")-noctalia"
  done
  [[ -e "$DIR" ]] && mv "$DIR" "$OLD/furry-niri-rice"
  echo "✝ Старое убрано (твои обои в ~/Pictures не тронуты). Ставлю свежую версию…"
fi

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
exec "$DIR/install.sh" "${ARGS[@]+"${ARGS[@]}"}"
