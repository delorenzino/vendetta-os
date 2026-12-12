#!/usr/bin/env bash
# ✝ VENDETTA OS — installer for CachyOS / Arch
# Niri 26.04 + Noctalia on Quickshell (own patched copy), binds from AngelOS-Dotfiles, wallpaper-driven colors.
#
#   ./install.sh               interactive (choose skin)
#   ./install.sh --hacker      hacker skin (matrix crosses), no questions
#   ./install.sh --vendetta    Vendetta look, no questions
#   ./install.sh --nuclear     ☢ Nuclear Red style, no questions
#   ./install.sh --no-packages only copy configs
#   ./install.sh --dry-run     show what would happen, change nothing
#   ./install.sh --update      reapply configs while keeping display.kdl/user.kdl
#   ./install.sh --login       own login screen (greetd) instead of SDDM / Plasma Login — no KDE needed

set -euo pipefail
# fd 9 is reserved for installer synchronization; background helpers must not inherit it.
exec 9>&- 2>/dev/null || true

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN="$HOME/.local/bin"
APPS="$HOME/.local/share/applications"
WALL_DIR="$HOME/Pictures/Wallpapers/Furry"
BACKUP="$HOME/.config-backup-furry-niri-$(date +%Y%m%d-%H%M%S)"
[[ " $* " == *" --update "* ]] && BACKUP="$HOME/.config-backup-furry-niri-before-update"

SKIN=""
DO_PKGS=1
DRY=0
UPDATE=0
LOGIN=0
STATE_DIR="$CFG/furry-niri"
for a in "$@"; do
  case "$a" in
    --hacker) SKIN=hacker; SKIN_FROM_FLAG=1 ;;
    --vendetta|--furry) SKIN=furry; SKIN_FROM_FLAG=1 ;;
    --nuclear) SKIN=nuclear; SKIN_FROM_FLAG=1 ;;
    --no-packages) DO_PKGS=0 ;;
    --dry-run) DRY=1 ;;
    --update) UPDATE=1 ;;
    --login) LOGIN=1 ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "unknown option: $a"; exit 1 ;;
  esac
done

# ── hacker style ────────────────────────────────────────────
G=$'\e[1;32m'; g=$'\e[0;32m'; R=$'\e[1;31m'; W=$'\e[1;37m'; D=$'\e[2;32m'; N=$'\e[0m'

matrix_rain() {
  [[ -t 1 ]] || return 0
  local cols chars="01アイウエオカキク†ケコサシスセソ✝" i j line
  cols=$(tput cols 2>/dev/null || echo 80)
  for ((i = 0; i < 6; i++)); do
    line=""
    for ((j = 0; j < cols; j++)); do
      if ((RANDOM % 4 == 0)); then line+="${chars:RANDOM%${#chars}:1}"; else line+=" "; fi
    done
    printf '%s%s%s\n' "$D" "$line" "$N"
    sleep 0.04
  done
}

banner() {
  clear 2>/dev/null || true
  matrix_rain
  cat <<EOF
${G}
        ✝                 ███╗   ██╗██╗██████╗ ██╗                 ✝
       ✝✝✝                ████╗  ██║██║██╔══██╗██║                ✝✝✝
        ✝     ${W}┌──────┐${G}    ██╔██╗ ██║██║██████╔╝██║    ${W}┌──────┐${G}     ✝
        ✝     ${W}│ root │${G}    ██║╚██╗██║██║██╔══██╗██║    ${W}│ 0xFF │${G}     ✝
        ✝     ${W}└──────┘${G}    ██║ ╚████║██║██║  ██║██║    ${W}└──────┘${G}     ✝
                          ╚═╝  ╚═══╝╚═╝╚═╝  ╚═╝╚═╝
${R}      ✚ ━━━━━━━━━━━━  F U R R Y   N I R I   R I C E  ━━━━━━━━━━━━ ✚${N}
${g}          niri + noctalia · quickshell · wallpaper colors${N}

EOF
}

log()  { printf '%s[ ✝ ]%s %s\n' "$G" "$N" "$*"; }
ok()   { printf '%s[ OK ]%s %s\n' "$G" "$N" "$*"; }
warn() { printf '%s[ !! ]%s %s\n' "$R" "$N" "$*"; }
run()  { if ((DRY)); then printf '%s  > %s%s\n' "$D" "$*" "$N"; else "$@"; fi; }

hack_progress() {
  local msg="$1" i bar=""
  [[ -t 1 ]] && ((!DRY)) || { log "$msg"; return; }
  for ((i = 0; i <= 20; i++)); do
    bar=$(printf '%*s' "$i" '' | tr ' ' '█')
    printf '\r%s[ ✝ ]%s %-34s %s[%-20s]%s %3d%%' "$G" "$N" "$msg" "$g" "$bar" "$N" $((i * 5))
    sleep 0.015
  done
  printf '\n'
}

# ── checks ──────────────────────────────────────────────────
if ((UPDATE)); then
  printf '%s✚ ━━━━━━━━━━━  VENDETTA OS · UPDATE  ━━━━━━━━━━━ ✚%s\n\n' "$R" "$N"
  [[ -z "$SKIN" && -f "$STATE_DIR/skin" ]] && SKIN="$(cat "$STATE_DIR/skin")"
  [[ -z "$SKIN" ]] && SKIN=furry
else
  banner
fi
if [[ $EUID -eq 0 ]]; then warn "Запускай НЕ от root (без sudo) — пароль спросят сами."; exit 1; fi
command -v pacman >/dev/null || { warn "Нужен CachyOS / Arch (pacman)."; exit 1; }

if [[ -z "$SKIN" ]]; then
  printf '%sВыбери скин:%s\n' "$W" "$N"
  printf '  %s1)%s 🐾 Vendetta — обои с неоновой сакурой\n' "$G" "$N"
  printf '  %s2)%s ✝  Hacker  — матрица, светящиеся кресты, зелёный/красный неон\n' "$G" "$N"
  printf '  %s3)%s ☢  Nuclear Red — ядерно-красный стиль всей системы\n' "$G" "$N"
  read -rp "$(printf '%sroot@niri:~# %s' "$G" "$N")" choice </dev/tty || choice=1
  case "$choice" in 2) SKIN=hacker ;; 3) SKIN=nuclear ;; *) SKIN=furry ;; esac
fi
ok "Скин: $SKIN"
if ((DRY)); then warn "DRY-RUN: ничего не меняется"; fi

# ── packages ────────────────────────────────────────────────
PKGS=(
  niri xwayland-satellite xdg-desktop-portal-gnome xdg-desktop-portal-gtk
  kitty alacritty fuzzel fastfetch btop cava nautilus firefox qt6ct
  ttf-jetbrains-mono-nerd noto-fonts-cjk breeze-icons adw-gtk-theme wl-clipboard wtype
  imagemagick yt-dlp ffmpeg python-gobject python-cairo gtk4 gtk4-layer-shell libadwaita libnotify
  zenity hyprpicker mpvpaper wf-recorder slurp grim cliphist brightnessctl playerctl swaybg
  # Noctalia on Quickshell: video/sound in panels, monitor brightness, night light, screen list, its font
  qt6-multimedia ddcutil wlsunset wlr-randr ttf-roboto python
)
# ✝ the base of the system itself: on a bare CachyOS / Arch (no desktop installed) nothing of this is there,
# on a system that had KDE Plasma it came with Plasma — Vendetta OS must not depend on that.
BASE_PKGS=(
  # sound
  pipewire pipewire-pulse pipewire-alsa wireplumber sof-firmware alsa-utils
  # network, bluetooth, battery / power modes, permissions
  networkmanager bluez bluez-utils upower polkit
  # passwords (browsers, Telegram, git…) unlocked by the login password
  gnome-keyring libsecret seahorse
  # graphics
  mesa vulkan-icd-loader pciutils
  # desktop basics: home folders, opening files, USB drives / trash / phones in Nautilus, settings storage
  xdg-user-dirs xdg-utils xdg-desktop-portal gvfs gvfs-mtp udisks2 dconf gsettings-desktop-schemas
  qt5-wayland qt6-wayland adwaita-icon-theme adwaita-cursors
  # fonts: Hub, bar and menus are emoji, text in every language
  noto-fonts noto-fonts-emoji ttf-dejavu
  # everyday apps that a desktop usually brings: video, pictures, archives, text
  mpv loupe file-roller gnome-text-editor
)
# power modes: power-profiles-daemon, unless the system already uses TLP / auto-cpufreq
if ! pacman -Q tlp >/dev/null 2>&1 && ! pacman -Q auto-cpufreq >/dev/null 2>&1; then BASE_PKGS+=(power-profiles-daemon); fi

# graphics card → its Vulkan / video decoding driver (NVIDIA: CachyOS's chwd or nvidia-open — see below)
gpu_pkgs() {
  local l
  l="$(lspci -nn 2>/dev/null | grep -Ei 'vga|3d|display' || true)"
  [[ "$l" =~ [Aa][Mm][Dd]|ATI|Radeon ]] && echo vulkan-radeon
  [[ "$l" =~ Intel ]] && printf '%s\n' vulkan-intel intel-media-driver
  return 0
}

# not in the repos (plain Arch: mpvpaper, …) → AUR: paru / yay, or makepkg itself (no AUR helper needed)
aur_install() {
  local p="$1" d
  if command -v paru >/dev/null; then paru -S --needed --noconfirm "$p" && return 0; fi
  if command -v yay >/dev/null; then yay -S --needed --noconfirm "$p" && return 0; fi
  sudo pacman -S --needed --noconfirm base-devel git >/dev/null || return 1
  d="$(mktemp -d)"
  if git clone -q --depth 1 "https://aur.archlinux.org/$p.git" "$d/$p" && [[ -f "$d/$p/PKGBUILD" ]]; then
    (cd "$d/$p" && makepkg -si --needed --noconfirm) && { rm -rf "$d"; return 0; }
  fi
  rm -rf "$d"
  return 1
}

if ((DO_PKGS)); then
  command -v lspci >/dev/null || run sudo pacman -S --needed --noconfirm pciutils || true
  mapfile -t GPU < <(gpu_pkgs)
  mapfile -t MISSING < <(pacman -T "${PKGS[@]}" "${BASE_PKGS[@]}" "${GPU[@]}" || true)
  if ((${#MISSING[@]})); then
    log "Ставлю пакеты: ${MISSING[*]} (pacman спросит пароль)…"
    # a package problem (no password, cancelled, not in repos) must never stop the update: wallpapers & configs still go on
    if ! run sudo pacman -S --needed --noconfirm "${MISSING[@]}"; then
      for p in "${MISSING[@]}"; do
        run sudo pacman -S --needed --noconfirm "$p" && continue
        if ((!DRY)) && [[ -t 0 ]]; then
          log "$p нет в репозиториях — собираю из AUR…"
          aur_install "$p" && continue
        fi
        warn "Не удалось поставить $p — пропускаю"
      done
    fi
  fi
  # 🖥 every driver: graphics (+ 32-bit Vulkan for games; CachyOS → chwd), sound, Wi-Fi, Bluetooth, firmware, microcode
  if ((!DRY)) && [[ -t 0 || -t 1 ]]; then   # also with  curl … | bash  (sudo asks on the terminal itself)
    if bash "$SRC/bin/vendetta-drivers" check-all; then
      ok "Все драйверы на месте"
    else
      log "Ставлю драйверы (видеокарта, звук, Wi-Fi, Bluetooth, прошивки)…"
      bash "$SRC/bin/vendetta-drivers" all || warn "Драйверы: повтори потом в ✝ Hub → 🎮 Игры и драйверы"
    fi
  fi
  # removing KDE Plasma later (pacman -Rns) must not take sound / network / drivers with it
  if ((!DRY)); then
    mapfile -t KEEP_PKGS < <(pacman -Qq "${PKGS[@]}" "${BASE_PKGS[@]}" "${GPU[@]}" 2>/dev/null || true)
    ((${#KEEP_PKGS[@]})) && sudo pacman -D --asexplicit "${KEEP_PKGS[@]}" >/dev/null 2>&1 || true
  fi
  # services the desktop needs (start with the next boot; already running ones are left alone)
  for svc in NetworkManager bluetooth power-profiles-daemon; do
    systemctl cat "$svc.service" >/dev/null 2>&1 || continue
    systemctl is-enabled "$svc.service" >/dev/null 2>&1 && continue
    if [[ "$svc" == NetworkManager ]]; then
      # one network manager only (✝ Wi-Fi menu works through NetworkManager)
      for other in systemd-networkd iwd dhcpcd; do
        if systemctl is-enabled "$other.service" >/dev/null 2>&1; then
          run sudo systemctl disable "$other.service" || true
          log "Сетью после перезагрузки управляет NetworkManager (вместо $other)"
        fi
      done
    fi
    run sudo systemctl enable "$svc.service" && ok "Включено: $svc"
  done
  ok "Пакеты: готово"
fi
# ✝ Noctalia runs on Quickshell: the bar / panels are our own patched copy in ~/.config/quickshell/noctalia-shell,
# it only needs the `qs` runtime (Noctalia's Quickshell fork with blur support; plain quickshell as a fallback)
if ((DO_PKGS)) && ((!DRY)) && ! command -v qs >/dev/null; then
  log "Ставлю Quickshell для панели Noctalia (сборка из AUR, несколько минут)…"
  aur_install noctalia-qs-legacy-v4 || aur_install noctalia-qs || sudo pacman -S --needed --noconfirm quickshell \
    || warn "Quickshell не поставился — панель не запустится. Вручную: paru -S noctalia-qs-legacy-v4"
fi
# ~/Pictures, ~/Music, ~/Downloads… (a bare system has no home folders yet)
if ((!DRY)) && command -v xdg-user-dirs-update >/dev/null; then xdg-user-dirs-update >/dev/null 2>&1 || true; fi
# niri / Noctalia at least as new as the rice owner's: older ones don't know the newer effects and settings
# (niri even ignores the whole config then). Full system upgrade = the safe way on Arch (no partial upgrades).
if ((!DRY)) && [[ -t 0 ]] && [[ -f "$SRC/state/current.env" ]]; then
  NEED_UP=()
  for pk in niri; do
    want="$(sed -n "s/^OWNER_${pk^^}=\"\(.*\)\"/\1/p" "$SRC/state/current.env")"
    have="$(pacman -Q "$pk" 2>/dev/null | awk '{print $2}')"
    if [[ -n "$want" && -n "$have" ]] && (( $(vercmp "$have" "$want") < 0 )); then NEED_UP+=("$pk $have → $want"); fi
  done
  if ((${#NEED_UP[@]})); then
    log "Устарели: ${NEED_UP[*]} — обновляю систему (sudo pacman -Syu), иначе не все эффекты заработают…"
    sudo pacman -Syu --noconfirm || warn "Обновление системы не прошло. Сделай вручную: sudo pacman -Syu"
  fi
fi

# the V intro covers the screen at once as a layer above everything with gtk4-layer-shell (without it: a window)
if ((!DRY)) && [[ -t 0 ]] && [[ ! -e /usr/lib/libgtk4-layer-shell.so ]]; then
  log "Ставлю gtk4-layer-shell для V-интро (нужен пароль)…"
  sudo pacman -S --needed --noconfirm gtk4-layer-shell || warn "gtk4-layer-shell не поставился — интро будет обычным окном"
fi
# live wallpapers need mpvpaper: always make sure it's there (even with --no-packages)
if ((!DRY)) && [[ -t 0 ]] && ! command -v mpvpaper >/dev/null; then
  log "Ставлю mpvpaper для живых обоев (нужен пароль)…"
  # CachyOS has it in its repo; on plain Arch / EndeavourOS it's in the AUR
  sudo pacman -S --needed --noconfirm mpvpaper \
    || aur_install mpvpaper \
    || warn "mpvpaper не поставился — живые обои не будут работать. Вручную: sudo pacman -S --needed --noconfirm mpvpaper (или paru -S mpvpaper)"
fi

# ── backup ──────────────────────────────────────────────────
hack_progress "Бэкап старых конфигов"
if ((UPDATE)) && ((!DRY)); then rm -rf "$BACKUP"; fi
run mkdir -p "$BACKUP"
for d in niri noctalia kitty alacritty fastfetch fuzzel; do
  if [[ -e "$CFG/$d" ]]; then run cp -a "$CFG/$d" "$BACKUP/"; fi
done
if [[ -e "$CFG/quickshell/noctalia-shell" ]]; then run mkdir -p "$BACKUP/quickshell"; run cp -a "$CFG/quickshell/noctalia-shell" "$BACKUP/quickshell/"; fi
ok "Бэкап: $BACKUP"

# Save the current wallpaper before Noctalia sees the new configuration.
LOCAL_WALL=""
if ((UPDATE)); then
  LOCAL_WALL="$("$BIN/noctalia" msg wallpaper-get 2>/dev/null || noctalia msg wallpaper-get 2>/dev/null || true)"
  if [[ ! -f "$LOCAL_WALL" ]]; then
    LOCAL_WALL="$(cat "$STATE_DIR/last-wallpaper" 2>/dev/null || true)"
  fi
fi

# ── configs ─────────────────────────────────────────────────
hack_progress "Внедряю конфиги"
run mkdir -p "$CFG" "$BIN" "$APPS" "$WALL_DIR"
# personal files survive updates: monitor setup, own binds
KEEP=(niri/cfg/display.kdl niri/cfg/user.kdl niri/cfg/keyboard.kdl niri/cfg/mouse.kdl)
KEEP_TMP="$(mktemp -d)"
# your weather city / °C°F, avatar and per-PC wallpaper folders: carry them over
# (settings.json of Noctalia on Quickshell; city from the old Noctalia v5 config.toml when coming from 2.0)
OLD_PLACE="$(python3 - "$CFG/noctalia/settings.json" "$CFG/noctalia/config.toml" <<'PYTHON' 2>/dev/null || true
import json, re, sys
out = {}
try:
    d = json.load(open(sys.argv[1], encoding="utf-8"))
    out["location"] = d.get("location", {})
    out["avatar"] = d.get("general", {}).get("avatarImage", "")
except (OSError, ValueError):
    try:
        s = open(sys.argv[2], encoding="utf-8").read()
        m = re.search(r"(?ms)^\[location\][ \t]*\n(.*?)(?=^\[|\Z)", s)
        a = re.search(r'(?m)^address\s*=\s*"([^"]*)"', m.group(1)) if m else None
        if a and a.group(1):
            out["location"] = {"name": a.group(1), "autoLocate": False}
        if re.search(r'(?m)^unit\s*=\s*"(f|imperial|fahrenheit)"', s, re.I):
            out.setdefault("location", {})["useFahrenheit"] = True
    except OSError:
        pass
print(json.dumps(out) if out else "")
PYTHON
)"
for k in "${KEEP[@]}"; do
  if [[ -f "$CFG/$k" ]]; then mkdir -p "$KEEP_TMP/$(dirname "$k")"; cp -a "$CFG/$k" "$KEEP_TMP/$k"; fi
done
for d in niri noctalia kitty alacritty fastfetch fuzzel; do
  run rm -rf "$CFG/$d"
  run cp -a "$SRC/config/$d" "$CFG/$d"
done
# the bar / panels: our patched Noctalia on Quickshell (other Quickshell configs in ~/.config/quickshell stay)
run mkdir -p "$CFG/quickshell"
run rm -rf "$CFG/quickshell/noctalia-shell"
run cp -a "$SRC/config/quickshell/noctalia-shell" "$CFG/quickshell/noctalia-shell"
if ((!DRY)); then
  cp -a "$KEEP_TMP/." "$CFG/" 2>/dev/null || true
fi
rm -rf "$KEEP_TMP"
# Let the bundled widgets and bar take effect while retaining the local theme on update.
if ((!DRY)); then
  if ((UPDATE)); then
    python3 "$SRC/bin/furry-niri-state-clean" --all --keep-theme --keep-widgets >/dev/null 2>&1 || true
    if [[ -d "$BACKUP/noctalia/palettes" ]]; then
      cp -r --update=none "$BACKUP/noctalia/palettes/." "$CFG/noctalia/palettes/"
    fi
  else
    python3 "$SRC/bin/furry-niri-state-clean" --all >/dev/null 2>&1 || true
  fi
fi
# desktop widgets: put this machine's monitor name and $HOME in (or drop the file if we can't tell)
if [[ -z "${NIRI_SOCKET:-}" ]]; then
  for _s in "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"/niri.*.sock; do
    [[ -S "$_s" ]] && { export NIRI_SOCKET="$_s"; break; }
  done
fi
MON="$(niri msg -j outputs 2>/dev/null | python3 -c 'import json,sys; o=json.load(sys.stdin); print(next(iter(o)) if o else "")' 2>/dev/null || true)"
if [[ -z "$MON" ]]; then
  for _st in /sys/class/drm/card*-*/status; do
    if [[ -r "$_st" && "$(cat "$_st" 2>/dev/null || true)" == connected ]]; then
      MON="$(basename "$(dirname "$_st")" | sed 's/^card[0-9]*-//')"
      break
    fi
  done
fi
for DW in "$CFG/noctalia/settings.json" "$CFG/noctalia/user-templates.toml"; do
  if ((!DRY)) && [[ -f "$DW" ]]; then
    sed -i "s#@HOME@#$HOME#g" "$DW"
    if [[ -n "$MON" ]] && grep -q "@OUTPUT@" "$DW"; then sed -i "s/@OUTPUT@/$MON/g" "$DW"; fi
  fi
done
if ((!DRY)) && [[ -f "$CFG/noctalia/settings.json" ]]; then
  python3 - "$CFG/noctalia/settings.json" "$OLD_PLACE" "$MON" <<'PYTHON' || true
import json, sys
p, old, mon = sys.argv[1], sys.argv[2], sys.argv[3]
d = json.load(open(p, encoding="utf-8"))
if old:
    o = json.loads(old)
    d.setdefault("location", {}).update(o.get("location", {}))
    if o.get("avatar"):
        d.setdefault("general", {})["avatarImage"] = o["avatar"]
# no monitor name known (installing outside niri): the desktop widgets go to every screen's default
if not mon:
    dw = d.get("desktopWidgets", {})
    dw["monitorWidgets"] = [m for m in dw.get("monitorWidgets", []) if m.get("name") != "@OUTPUT@"]
open(p, "w", encoding="utf-8").write(json.dumps(d, indent=4, ensure_ascii=False) + "\n")
PYTHON
fi
run mkdir -p "$CFG/kitty/themes" "$CFG/alacritty/themes"
# empty theme stubs so kitty/alacritty start before noctalia generates colors
((DRY)) || { [[ -f "$CFG/kitty/themes/noctalia.conf" ]] || : > "$CFG/kitty/themes/noctalia.conf"
             [[ -f "$CFG/alacritty/themes/noctalia.toml" ]] || : > "$CFG/alacritty/themes/noctalia.toml"; }

hack_progress "Скрипты и программы"
for f in "$SRC"/bin/*; do if [[ -f "$f" ]]; then run install -m755 "$f" "$BIN/"; fi; done
if [[ -e "$CFG/systemd/user/furry-niri-autopublish.timer" && -f "$SRC/tools/furry-niri-publish" ]]; then
  run install -m755 "$SRC/tools/furry-niri-publish" "$BIN/furry-niri-publish"
fi
# ✝ notifications are Noctalia's own (animated, wallpaper colors): mako must not grab them at login
run install -Dm644 "$SRC/config/dbus/fr.emersion.mako.service" "$HOME/.local/share/dbus-1/services/fr.emersion.mako.service"
if ((!DRY)) && pgrep -x mako >/dev/null 2>&1; then pkill -x mako || true; fi
# empty mode files, so niri never warns about its optional includes
if ((!DRY)); then
  "$BIN/furry-niri-glass" init >/dev/null 2>&1 || true
  [[ -f "$CFG/niri/cfg/gamemode.kdl" ]] || echo "// 🎮 Vendetta OS game mode is off" > "$CFG/niri/cfg/gamemode.kdl"
fi
# Qt apps (KDE Connect, …) without KDE: qt6ct, colored by Noctalia's "qt" template, breeze-dark icons
if ((!DRY)) && [[ ! -f "$CFG/qt6ct/qt6ct.conf" ]]; then
  mkdir -p "$CFG/qt6ct"
  printf '[Appearance]\ncolor_scheme_path=%s\ncustom_palette=true\nicon_theme=breeze-dark\nstandard_dialogs=xdgdesktopportal\nstyle=Fusion\n' \
    "$CFG/qt6ct/colors/noctalia.conf" > "$CFG/qt6ct/qt6ct.conf"
fi
# 📞 Telegram calls crash on niri's Wayland (OpenGL/EGL): Telegram starts through XWayland (furry-niri-telegram off = undo)
if ((!DRY)); then "$BIN/furry-niri-telegram" --quiet || true; fi
# ✝ the Vendetta crest: icon of every rice notification
run install -Dm644 "$SRC/assets/icons/vendetta-niri.png" "$HOME/.local/share/icons/hicolor/256x256/apps/vendetta-niri.png"
for f in "$SRC"/applications/*.desktop; do
  ((DRY)) || sed "s#@HOME@#$HOME#g" "$f" > "$APPS/$(basename "$f")"
done

# Nautilus: right click → Scripts → «Скопировать изображение» (the same as the old Dolphin menu)
if ((!DRY)); then
  mkdir -p "$HOME/.local/share/nautilus/scripts"
  printf '#!/bin/sh\n# Vendetta OS: copy the picture itself into the clipboard (paste with Ctrl+V anywhere)\nset -f\nIFS=\x27\n\x27\nfor f in $NAUTILUS_SCRIPT_SELECTED_FILE_PATHS; do exec "%s/.local/bin/copy-image" "$f"; done\n' "$HOME" \
    > "$HOME/.local/share/nautilus/scripts/Скопировать изображение"
  chmod +x "$HOME/.local/share/nautilus/scripts/Скопировать изображение"
fi
run mkdir -p "$HOME/.local/share/kio/servicemenus"
for f in "$SRC"/servicemenus/*.desktop; do
  if ((!DRY)); then
    d="$HOME/.local/share/kio/servicemenus/$(basename "$f")"
    sed "s#@HOME@#$HOME#g" "$f" > "$d"; chmod +x "$d"
  fi
done

hack_progress "Загружаю обои"
for _w in "$SRC"/wallpapers/*.{png,jpg,jpeg,webp} "$SRC"/wallpapers-hacker/*.{png,jpg,jpeg,webp}; do
  if [[ -f "$_w" ]]; then run cp --update=none "$_w" "$WALL_DIR/"; fi
done
# every picture shows in the picker: forget a wallpaper folder the GUI may have saved over ours
ST="${XDG_STATE_HOME:-$HOME/.local/state}/noctalia/settings.toml"
if ((!DRY)) && [[ -f "$ST" ]]; then
  awk '/^\[/{w=($0=="[wallpaper]")} !(w && /^[ \t]*directory[ \t]*=/)' "$ST" > "$ST.tmp" && mv "$ST.tmp" "$ST"
fi
echo "  обоев: $(find "$WALL_DIR" -maxdepth 1 -type f \( -name '*.png' -o -name '*.jpg' \) | wc -l)"

if [[ "$SKIN" == nuclear ]]; then
  DEFAULT_WALL="$WALL_DIR/18-nuclear-core.png"
elif [[ "$SKIN" == hacker ]]; then
  DEFAULT_WALL="$WALL_DIR/09-blood-code-cross.png"
else
  DEFAULT_WALL="$WALL_DIR/01-twilight-furry-street.png"
fi
if ((!DRY)); then
  # 🔄 wallpaper rotation every 10 min: on, unless THIS PC plays a live video wallpaper (it would change colors under it)
  python3 - "$CFG/noctalia/settings.json" "$([[ -f "$STATE_DIR/live" ]] && echo false || echo true)" <<'PYTHON' || true
import json, sys
p, on = sys.argv[1], sys.argv[2] == "true"
d = json.load(open(p, encoding="utf-8"))
d.setdefault("wallpaper", {})["automationEnabled"] = on
open(p, "w", encoding="utf-8").write(json.dumps(d, indent=4, ensure_ascii=False) + "\n")
PYTHON
  mkdir -p "$STATE_DIR"; echo "$SKIN" > "$STATE_DIR/skin"
fi
# ── same look as the rice owner: wallpaper + color style (state/current.env) ──
OWNER_STYLE=""
if [[ -f "$SRC/state/current.env" ]]; then
  # shellcheck disable=SC1091
  source "$SRC/state/current.env"
  if ((!UPDATE)) && [[ -z "${SKIN_FROM_FLAG:-}" ]]; then
    if [[ -n "${OWNER_WALLPAPER:-}" && -f "$WALL_DIR/$OWNER_WALLPAPER" ]]; then
      DEFAULT_WALL="$WALL_DIR/$OWNER_WALLPAPER"
    fi
    OWNER_STYLE="${OWNER_STYLE_VALUE:-}"
    OWNER_LIVE_FILE="${OWNER_LIVE:-}"
  fi
fi
if [[ -f "$LOCAL_WALL" ]]; then DEFAULT_WALL="$LOCAL_WALL"; fi
if ((!DRY)); then
  # Noctalia on Quickshell keeps the current wallpaper in ~/.cache/noctalia/wallpapers.json
  python3 - "${XDG_CACHE_HOME:-$HOME/.cache}/noctalia/wallpapers.json" "$DEFAULT_WALL" "$UPDATE" <<'PYTHON' || true
import json, os, sys
p, wall, update = sys.argv[1], sys.argv[2], sys.argv[3] == "1"
try:
    d = json.load(open(p, encoding="utf-8"))
except (OSError, ValueError):
    d = {}
d["defaultWallpaper"] = wall
if not update:
    d["wallpapers"] = {}
os.makedirs(os.path.dirname(p), exist_ok=True)
json.dump(d, open(p, "w", encoding="utf-8"), indent=2, ensure_ascii=False)
PYTHON
fi
ok "Обои: $(basename "$DEFAULT_WALL")"

# ── cava: Noctalia colors it, but its hook fails when cava has no config yet ──
if ((!DRY)) && [[ ! -f "$CFG/cava/config" ]]; then
  mkdir -p "$CFG/cava"
  printf '[general]\nbars = 0\n\n[color]\ntheme = "noctalia"\n' > "$CFG/cava/config"
fi

# ── live (video) wallpapers ──
if [[ -d "$SRC/wallpapers-live" ]]; then
  run mkdir -p "$HOME/Pictures/Wallpapers/Live"
  ((DRY)) || cp -r --update=none "$SRC/wallpapers-live/." "$HOME/Pictures/Wallpapers/Live/"
fi

# ── system color style ──────────────────────────────────
if ((!DRY)); then
  mkdir -p "$STATE_DIR"
  # the wallpaper hook must not treat the installer's own wallpaper-set as "user changed the wallpaper"
  echo "$DEFAULT_WALL" > "$STATE_DIR/last-wallpaper"
  if ((UPDATE)) && [[ -s "$STATE_DIR/style" ]]; then
    "$BIN/furry-niri-color" apply >/dev/null 2>&1 || true
  elif [[ -n "$OWNER_STYLE" ]]; then
    echo "$OWNER_STYLE" > "$STATE_DIR/style"
    "$BIN/furry-niri-color" apply >/dev/null 2>&1 || true
  elif [[ "$SKIN" == nuclear ]]; then "$BIN/furry-niri-color" nuclear >/dev/null 2>&1 || true
  else "$BIN/furry-niri-color" wallpaper >/dev/null 2>&1 || true; fi
fi

# ── fastfetch picture right away (otherwise fastfetch shows the plain distro logo) ──
if ((!DRY)); then
  mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}"
  if bash "$BIN/noctalia-fastfetch-sync" >/dev/null 2>&1; then ok "Картинка для fastfetch готова"; fi
fi

# 🎯 Fortnite (Easy Anti-Cheat Linux v2): CachyOS's signed game kernel + Secure Boot keys + Epic Games Launcher.
# Asked, never automatic: it changes Secure Boot keys (BitLocker / TPM-encrypted disks need their recovery keys).
if ((!DRY)) && ((!UPDATE)) && [[ -t 0 || -t 1 ]] && [[ -e /dev/tty ]] \
   && { command -v eac-setup >/dev/null || pacman -Si linux-cachyos-eac >/dev/null 2>&1; } \
   && ! bash "$SRC/bin/vendetta-drivers" fortnite-status >/dev/null 2>&1; then
  printf '\n%s🎯 Подготовить систему к Fortnite?%s (Secure Boot, игровое ядро CachyOS, Epic Games Launcher)\n' "$W" "$N"
  printf '   Меняет ключи Secure Boot: если есть Windows с BitLocker — сначала приготовь ключ восстановления.\n'
  read -rp "$(printf '%sПодготовить сейчас? [y/N] %s' "$G" "$N")" ans </dev/tty || ans=n
  if [[ "$ans" == [yYдД]* ]]; then
    bash "$SRC/bin/vendetta-drivers" fortnite || warn "Fortnite: повтори в ✝ Hub → 🎮 Игры и драйверы"
  else
    log "Fortnite можно подготовить позже: ✝ Hub → 🎮 → «Подготовить к Fortnite»"
  fi
fi

# 🖱 mouse, touchpad & cursor (your settings from ✝ Hub → ⚙ are kept; first time: the defaults)
if ((!DRY)); then
  python3 "$BIN/vendetta-mouse" apply >/dev/null 2>&1 && ok "Мышь и курсор настроены" || warn "Курсор: открой ✝ Hub → ⚙ Настройки системы"
fi

# ── ✝ login screen without KDE (greetd + vendetta-greeter) ─────
# vendetta-login (in ~/.local/bin) finds the greeter files through this
if ((!DRY)); then mkdir -p "$STATE_DIR"; echo "$SRC" > "$STATE_DIR/src"; fi
DM_NOW="$(basename "$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null || echo none)" .service)"
if ((!DRY)); then
  if ((LOGIN)); then
    "$BIN/vendetta-login" install || warn "Экран входа не поставился. Повтори: vendetta-login install"
  elif [[ -f /etc/vendetta-greeter/niri.kdl ]]; then
    # already ours: new wallpaper / colors / code on the login screen too
    if sudo -n true 2>/dev/null || [[ -t 0 ]]; then
      "$BIN/vendetta-login" update >/dev/null || warn "Экран входа не обновился: vendetta-login update"
    else
      warn "Обнови экран входа: vendetta-login update"
    fi
  elif ((!UPDATE)) && [[ "$DM_NOW" == sddm || "$DM_NOW" == plasmalogin* || "$DM_NOW" == plasma-login* ]] && [[ -t 0 || -e /dev/tty ]]; then
    printf '\n%sСейчас экран входа — %s (часть KDE Plasma). Без Plasma после «Завершить сеанс» будет чёрный экран.%s\n' "$W" "$DM_NOW" "$N"
    read -rp "$(printf '%sПоставить экран входа Vendetta вместо него? [y/N] %s' "$G" "$N")" ans </dev/tty || ans=n
    if [[ "$ans" == [yYдД]* ]]; then
      "$BIN/vendetta-login" install || warn "Экран входа не поставился. Повтори: vendetta-login install"
    else
      log "Можно позже: vendetta-login install"
    fi
  elif ((!UPDATE)) && [[ "$DM_NOW" == none || "$DM_NOW" == display-manager ]] && [[ -t 0 || -e /dev/tty ]]; then
    # bare system: no login screen at all yet (you log in on the console)
    printf '\n%sЭкрана входа нет — сейчас вход только через консоль.%s\n' "$W" "$N"
    read -rp "$(printf '%sПоставить экран входа Vendetta? [Y/n] %s' "$G" "$N")" ans </dev/tty || ans=y
    if [[ -z "$ans" || "$ans" == [yYдД]* ]]; then
      "$BIN/vendetta-login" install || warn "Экран входа не поставился. Повтори: vendetta-login install"
    else
      log "Войти в Niri из консоли: niri-session   (экран входа позже: vendetta-login install)"
    fi
  fi
fi

# ── validate / reload ──────────────────────────────────────
if ((!DRY)) && command -v niri >/dev/null; then
  if niri validate -c "$CFG/niri/config.kdl" >/dev/null 2>&1; then
    ok "niri validate: конфиг без ошибок"
  else
    warn "niri validate нашёл ошибку:"; niri validate -c "$CFG/niri/config.kdl" || true
  fi
  # coming from Noctalia v5 (2.0): swap the running v5 bar for Noctalia on Quickshell right away
  if [[ -n "${NIRI_SOCKET:-}" ]] && command -v qs >/dev/null && pgrep -x noctalia >/dev/null && ! pgrep -f "qs -c noctalia-shell" >/dev/null; then
    pkill -x noctalia >/dev/null 2>&1 || true
    sleep 1
    setsid -f env -u LC_ALL LC_TIME=en_US.UTF-8 "$BIN/noctalia" >/dev/null 2>&1 < /dev/null || true
    sleep 3
  fi
  if [[ -n "${NIRI_SOCKET:-}" ]] && pgrep -x noctalia >/dev/null; then
    # Noctalia on Quickshell re-reads settings.json by itself; set the wallpaper and colors now
    sleep 1
    "$BIN/noctalia" msg wallpaper-set "$DEFAULT_WALL" >/dev/null 2>&1 || true
    [[ -f "$STATE_DIR/style" ]] && "$BIN/furry-niri-color" apply >/dev/null 2>&1 || true
    pkill -USR1 -x kitty 2>/dev/null || true
    # same live wallpaper as the owner (or none)
    LIVE="$HOME/Pictures/Wallpapers/Live"
    if [[ "${OWNER_LIVE_FILE:-}" == anim/* && ! -f "$LIVE/$OWNER_LIVE_FILE" ]]; then  # make the owner's one first (~3 s)
      "$BIN/furry-niri-animate" --quiet --only "$(basename "$OWNER_LIVE_FILE" .mp4)" >/dev/null 2>&1 || true
    fi
    if [[ "${OWNER_LIVE_FILE:-}" == shuffle ]]; then
      "$BIN/furry-niri-live" shuffle >/dev/null 2>&1 || true
    elif [[ -n "${OWNER_LIVE_FILE:-}" && -f "$LIVE/$OWNER_LIVE_FILE" ]]; then
      "$BIN/furry-niri-live" "$LIVE/$OWNER_LIVE_FILE" >/dev/null 2>&1 || true
    fi
    ok "Изменения применены сразу — перезаходить не нужно"
  fi
fi

# owner's live wallpaper also when installing outside a running session: started at the next login
if ((!DRY)) && [[ -n "${OWNER_LIVE_FILE:-}" && ! -f "$STATE_DIR/live" ]]; then
  mkdir -p "$STATE_DIR"
  if [[ "$OWNER_LIVE_FILE" == shuffle ]]; then echo shuffle; else echo "$HOME/Pictures/Wallpapers/Live/$OWNER_LIVE_FILE"; fi > "$STATE_DIR/live"
fi

# every wallpaper -> live version, in the background at low priority (≈2 min, only once)
if ((!DRY)); then setsid -f "$BIN/furry-niri-animate" >/dev/null 2>&1 < /dev/null || true; fi
# 🎮 restart the game-mode watcher so the running one uses the new code (only inside a real niri session)
if ((!DRY)) && [[ -S "${NIRI_SOCKET:-}" ]]; then
  pkill -f "furry-niri-game watch" >/dev/null 2>&1 || true
  setsid -f "$BIN/furry-niri-game" watch >/dev/null 2>&1 < /dev/null || true
fi
# 🎞 clean up any stacked/zombie mpvpaper and restart live-wallpaper guard with the new code
if ((!DRY)) && [[ -S "${NIRI_SOCKET:-}" ]] && [[ -f "$STATE_DIR/live" ]]; then
  pkill -f "furry-niri-live guard" >/dev/null 2>&1 || true
  setsid -f "$BIN/furry-niri-live" reload >/dev/null 2>&1 < /dev/null || true
  setsid -f "$BIN/furry-niri-live" guard >/dev/null 2>&1 < /dev/null || true
fi
# ✝ the Hub waits in the background (opens instantly): restart it with the new code
if ((!DRY)) && [[ -S "${NIRI_SOCKET:-}" ]]; then
  pkill -f "bin/furry-niri-h[u]b" >/dev/null 2>&1 || true
  setsid -f "$BIN/furry-niri-hub" daemon >/dev/null 2>&1 < /dev/null || true
fi

cat <<EOF

${R}      ✚ ━━━━━━━━━━━━━━━━━━━━  ACCESS GRANTED  ━━━━━━━━━━━━━━━━━━━━ ✚${N}

${W}Дальше:${N} выйди из сессии → на экране входа выбери ${G}Niri${N} → войди.
Свой экран входа без KDE Plasma: ${G}vendetta-login install${N}  (вернуть старый: ${g}vendetta-login remove${N})
Монитор (частота/разрешение): ${g}~/.config/niri/cfg/display.kdl${N}  (смотри ${g}niri msg outputs${N})

${W}Главные клавиши${N} (Mod = Win):
  ${G}Mod+Space${N}  лаунчер          ${G}Mod+T${N}  терминал        ${G}Mod+B${N} браузер
  ${G}Mod+E${N}      файлы            ${G}Mod+Q${N}  закрыть окно    ${G}Mod+Tab${N} обзор
  ${G}Mod+Ctrl+W${N} выбор обоев (цвета системы подстроятся)  ${G}Mod+V${N} буфер обмена
  ${G}Mod+S${N}      центр управления ${G}Mod+Shift+S${N} скриншот  ${G}Mod+Alt+L${N} блокировка
  ${G}Mod+/${N}      все клавиши
  Картинки: ПКМ по файлу в Nautilus → Сценарии → «Скопировать изображение», ${G}Mod+V${N} — история (и картинки)
  ${G}Mod+Ctrl+P${N} / кнопка 🎨 на панели — цвет системы (любой, пипетка с обоев)
  ${G}Mod+Ctrl+N${N} — ☢ Nuclear Red ↔ цвета из обоев
  ${G}🌐 на панели${N} — языки: переключить, добавить любой, убрать (Alt+Shift — переключение)
  Загрузчик видео: в лаунчере ищи «${G}FFmpeg Загрузчик${N}»
EOF
