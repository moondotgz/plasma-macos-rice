#!/bin/bash
# macOS-style rice for KDE Plasma 6. See README.md, or run: ./install.sh --help
set -euo pipefail

repo=$(dirname "$(realpath "$0")")
data=${XDG_DATA_HOME:-$HOME/.local/share}
conf=${XDG_CONFIG_HOME:-$HOME/.config}
state=${XDG_STATE_HOME:-$HOME/.local/state}/plasma-macos-rice
share=$data/plasma-macos-rice
backup=$state/backup-$(date +%Y%m%d-%H%M%S)
yes=0 dry=0 restart=0

usage() { cat <<'U'
Usage: ./install.sh [--yes] [--dry-run] [step...]

Without a step it runs: check widgets quicklook kwin gtk sounds, asking before each.

  check      report what is missing, and spot a known "apps open in Dolphin" bug
  widgets    Trash, Apple menu, Control Centre, Spotlight, Downloads fan
  quicklook  press Space in Dolphin to preview a file
  kwin       genie effect, no wobble, Super+Tab with big icons, buttons on the left
  gtk        MacTahoe Dark for GTK apps (downloads it)
  sounds     Big Sur sounds (downloads them; Apple's, personal use only)
  panel      add the menu bar and dock. Only runs when you name it
  uninstall  remove the widgets and Quick Look

  --yes      don't ask    --dry-run  only say what would happen
The login screen is separate: sudo sddm/install.sh
U
}
say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m !\033[0m  %s\n' "$*" >&2; }
has()  { command -v "$1" >/dev/null; }
ask()  { [ $yes = 1 ] || [ $dry = 1 ] && return 0; local a; read -rp "$1 [Y/n] " a </dev/tty || return 1; [[ ! $a =~ ^[Nn] ]]; }
run()  { if [ $dry = 1 ]; then printf '    would run: %s\n' "$*"; else "$@"; fi; }
save() { # back up a config file once per run
  [ -e "$1" ] && [ ! -e "$backup/$(basename "$1")" ] || return 0
  run mkdir -p "$backup"; run cp -a "$1" "$backup/"
}
script() { qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }

step_check() {
  local v; v=$(plasmashell --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+' | head -1 || true)
  [[ $v == 6.* ]] || { warn "Plasma 6 is needed (found: ${v:-none})"; exit 1; }
  say "Plasma $v"
  local c
  for c in kpackagetool6 kwriteconfig6 qdbus6 kstart kioclient python3; do has $c || { warn "missing command: $c"; exit 1; }; done
  for c in git curl file; do has $c || warn "missing: $c (some steps need it)"; done
  for c in kdialog ktrash6; do has $c || warn "missing: $c (needed to empty the trash from the dock)"; done
  has vicinae || warn "Vicinae not found: the Spotlight button opens it (https://vicinae.com)"
  [ -d /usr/share/plasma/plasmoids/org.kde.plasma.kickerdash ] || warn "kdeplasma-addons not found: no fullscreen app grid"
  [ -d /usr/lib/qt6/qml/QtQuick/Pdf ] || [ -d /usr/lib64/qt6/qml/QtQuick/Pdf ] || warn "Qt PDF not found (Arch: qt6-webengine): Quick Look needs it"
  [ -d /usr/lib/qt6/qml/QtMultimedia ] || [ -d /usr/lib64/qt6/qml/QtMultimedia ] || warn "Qt Multimedia not found: Quick Look needs it"
  [ -d "$data/icons/MacTahoe-dark" ] || [ -d /usr/share/icons/MacTahoe-dark ] || warn "MacTahoe icons not installed, see README step 1"
  [ -d "$data/plasma/look-and-feel/com.github.vinceliuice.MacTahoe-Dark" ] || warn "MacTahoe Plasma theme not installed, see README step 1"
  if grep -qs '^x-scheme-handler/file=' "$conf/mimeapps.list"; then
    warn "Your file associations send every local file to one app, so AppImages and shortcuts open in Dolphin instead of running."
    if ask "    Fix it?"; then save "$conf/mimeapps.list"; run sed -i '/^x-scheme-handler\/file=/d' "$conf/mimeapps.list"; fi
  fi
}

step_widgets() {
  local w id
  for w in "$repo"/widgets/*/; do
    id=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Id"])' "$w/metadata.json")
    if [ -d "$data/plasma/plasmoids/$id" ]; then run kpackagetool6 -t Plasma/Applet -u "$w"; restart=1
    else run kpackagetool6 -t Plasma/Applet -i "$w"; fi
  done
  run install -Dm644 "$repo/assets/apps.svg" "$share/apps.svg"
}

step_quicklook() {
  local rc=$data/kxmlgui5/dolphin/dolphinui.rc menu=$data/kio/servicemenus/quicklook.desktop
  run install -Dm755 "$repo/quicklook/quicklook" "$share/quicklook/quicklook"
  run install -Dm644 "$repo/quicklook/QuickLook.qml" "$share/quicklook/QuickLook.qml"
  save "$menu"
  if [ $dry = 0 ]; then
    mkdir -p "$(dirname "$menu")"
    sed "s|@BIN@|\"$share/quicklook/quicklook\"|" "$repo/quicklook/quicklook.desktop" > "$menu"; chmod +x "$menu"
  fi
  if grep -qs 'quicklookPreview' "$rc"; then :
  elif [ -e "$rc" ]; then warn "Dolphin already has custom shortcuts. Set Space for \"Quick Look\" yourself: Dolphin > Configure Keyboard Shortcuts"
  elif [ $dry = 0 ]; then
    mkdir -p "$(dirname "$rc")"
    cat > "$rc" <<'X'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE gui SYSTEM "kpartgui.dtd">
<gui name="dolphin" version="0">
 <ActionProperties scheme="Default">
  <Action name="servicemenu_quicklook.desktop::quicklookPreview" shortcut="Space"/>
  <Action name="toggle_selection_mode" shortcut=""/>
 </ActionProperties>
</gui>
X
  fi
  say "Close every Dolphin window, then select a file and press Space"
}

step_kwin() {
  save "$conf/kwinrc"
  w() { run kwriteconfig6 --file kwinrc --group "$1" --key "$2" "$3"; }
  w Plugins magiclampEnabled true; w Plugins squashEnabled false; w Plugins wobblywindowsEnabled false
  w TabBox LayoutName big_icons; w TabBox ApplicationsMode 1
  w org.kde.kdecoration2 ButtonsOnLeft XIA; w org.kde.kdecoration2 ButtonsOnRight ""
  # Better Blur draws square corners unless it knows the theme's radius (24 px for MacTahoe).
  w Effect-better-blur-dx CornerRadius 24; w Effect-better-blur-dx BlurDocks false
  if [ $dry = 0 ]; then
    if [ -d "$data/kwin/scripts/floating-dock-gap" ]; then kpackagetool6 -t KWin/Script -u "$repo/kwin/floating-dock-gap" || true
    else kpackagetool6 -t KWin/Script -i "$repo/kwin/floating-dock-gap" || true; fi
  fi
  w Plugins floating-dock-gapEnabled true
  run qdbus6 org.kde.KWin /KWin reconfigure || warn "KWin isn't running, changes apply at next login"
}

step_gtk() {
  local dir=$HOME/.themes tmp css=$conf/gtk-4.0/gtk.css
  if [ ! -d "$dir/MacTahoe-Dark" ]; then
    if [ $dry = 1 ]; then echo "    would download MacTahoe-Dark"; else
      tmp=$(mktemp -d); curl -fL# -o "$tmp/t.tar.xz" https://github.com/vinceliuice/MacTahoe-gtk-theme/raw/main/release/MacTahoe-Dark.tar.xz
      mkdir -p "$dir"; tar -xJf "$tmp/t.tar.xz" -C "$dir"; rm -r "$tmp"
    fi
  fi
  save "$conf/gtk-3.0"; save "$conf/gtk-4.0"
  run qdbus6 org.kde.GtkConfig /GtkConfig org.kde.GtkConfig.setGtkTheme MacTahoe-Dark || warn "Pick MacTahoe-Dark in System Settings > Colours & Themes > Application Style > GTK"
  if ! grep -qs MacTahoe "$css" && [ $dry = 0 ]; then
    mkdir -p "$(dirname "$css")"; { echo "@import url('file://$dir/MacTahoe-Dark/gtk-4.0/gtk-dark.css');"; cat "$css" 2>/dev/null || true; } > "$css.new"; mv "$css.new" "$css"
  fi
}

step_sounds() {
  local tmp
  if [ ! -d "$data/sounds/bigsur" ]; then
    if [ $dry = 1 ]; then echo "    would download the Big Sur sounds"; else
      tmp=$(mktemp -d); git clone -q --depth 1 https://github.com/gxanshu/macos-bigsur-sound-theme-linux "$tmp/s"
      mkdir -p "$data/sounds"; cp -r "$tmp/s/theme/bigsur" "$data/sounds/"; rm -rf "$tmp"
    fi
  fi
  save "$conf/kdeglobals"
  run kwriteconfig6 --notify --file kdeglobals --group Sounds --key Theme bigsur
  run kwriteconfig6 --notify --file kdeglobals --group Sounds --key Enable --type bool true
}

wait_for_widgets() { # seconds
  local i
  for ((i = 0; i < $1; i++)); do
    if [ "$(script 'print(["applemenu","spotlight","controlcentre","downloads","macostrash"].every(w => knownWidgetTypes.indexOf("local.phoenix." + w) !== -1))' 2>/dev/null)" = true ]; then return 0; fi
    sleep 1
  done
  return 1
}

step_panel() {
  local rc=$conf/plasma-org.kde.plasma.desktop-appletsrc js fmt="ddd d MMM" replace=false a
  # Ask Plasma as well: it saves its config file with a delay.
  if grep -qs '^plugin=local.phoenix.applemenu' "$rc" || [ "$(script 'print(panels().some(p => p.widgets("local.phoenix.applemenu").length > 0))' 2>/dev/null)" = true ]; then say "The menu bar is already there, leaving your panels alone"; return; fi
  [ -d "$data/plasma/plasmoids/local.phoenix.applemenu" ] || [ $dry = 1 ] || { warn "Run the widgets step first"; return 1; }
  save "$rc"
  if [ $yes = 0 ] && [ $dry = 0 ]; then read -rp "Remove your current panels? They are backed up first. [y/N] " a </dev/tty; [[ $a =~ ^[Yy] ]] && replace=true; fi
  [[ ${LC_ALL:-${LC_TIME:-${LANG:-}}} == pt* ]] && fmt="ddd d 'de' MMM"
  if [ $dry = 0 ] && ! wait_for_widgets 15; then # Plasma can take a while to notice new widgets
    systemctl --user restart plasma-plasmashell 2>/dev/null || true
    wait_for_widgets 30 || { warn "Plasma doesn't see the new widgets yet. Log out and back in, then run this step again"; return 1; }
  fi
  js=$(<"$repo/scripts/panel.js"); js=${js//@ICON@/$share/apps.svg}; js=${js//@DATEFMT@/$fmt}; js=${js//@REPLACE@/$replace}
  if [ $dry = 1 ]; then echo "    would add a menu bar and a dock"; else script "$js"; fi
}

step_uninstall() {
  local w id
  for w in "$repo"/widgets/*/; do
    id=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Id"])' "$w/metadata.json")
    if [ -d "$data/plasma/plasmoids/$id" ]; then run kpackagetool6 -t Plasma/Applet -r "$id"; fi
  done
  run rm -rf "$share/quicklook" "$share/apps.svg" "$data/kio/servicemenus/quicklook.desktop"
  say "Removed. Remove leftover widgets from your panels by hand. Config backups: $state"
}

steps=()
for a in "$@"; do case $a in
  --yes|-y) yes=1 ;; --dry-run|-n) dry=1 ;; --help|-h) usage; exit ;;
  check|widgets|quicklook|kwin|gtk|sounds|panel|uninstall) steps+=("$a") ;;
  *) warn "unknown: $a"; usage; exit 2 ;;
esac; done
[ "$(id -u)" != 0 ] || { warn "Run this as your normal user, not with sudo"; exit 1; }
if [ ${#steps[@]} = 0 ]; then
  for s in check widgets quicklook kwin gtk sounds; do if [ $s = check ] || ask "Run step: $s?"; then say "$s"; "step_$s"; fi; done
  say "Next: ./install.sh panel   (adds the menu bar and dock)"
else for s in "${steps[@]}"; do say "$s"; "step_$s"; done; fi
if [ $restart = 1 ] && [ $dry = 0 ]; then
  if ask "Restart Plasma so updated widgets load? Panels will blink."; then systemctl --user restart plasma-plasmashell || warn "Log out and back in instead"; fi
fi
[ ! -d "$backup" ] || say "Backups: $backup"
