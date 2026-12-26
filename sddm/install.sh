#!/bin/bash
# Installs the login theme. Run with sudo.
#   --waywallen  also keep the login wallpaper in sync with Waywallen (video wallpapers only)
#   --remove     undo everything
set -euo pipefail
here=$(dirname "$(realpath "$0")"); dest=/usr/share/sddm/themes/Apple.Tahoe.Fixed; sel=/etc/sddm.conf.d/zz-apple-tahoe.conf; sync=/var/lib/sddm-waywallen
[ "$(id -u)" = 0 ] || { echo "Run with sudo." >&2; exit 1; }
user=${SUDO_USER:-}
as_user() { sudo -u "$user" XDG_RUNTIME_DIR="/run/user/$(id -u "$user")" "$@"; }
if [ "${1:-}" = --remove ]; then
  if [ -n "$user" ]; then as_user systemctl --user disable --now sddm-waywallen-sync.timer 2>/dev/null || true; fi
  rm -rf "$dest" "$sel" "$sync"; echo "Removed."; exit
fi
command -v sddm >/dev/null || { echo "SDDM isn't installed." >&2; exit 1; }
rm -rf "$dest"; mkdir -p "$dest" /etc/sddm.conf.d; cp -r "$here"/theme/. "$dest"/
# Your own wallpaper and font, if you put them in local/ (never committed).
if [ -f "$here/../local/background.webp" ]; then cp "$here/../local/background.webp" "$dest/background.webp"; else cp "$here/background.svg" "$dest/"; sed -i 's/^background=.*/background=background.svg/' "$dest/theme.conf.user"; fi
if [ -f "$here/../local/SFUIText-Semibold.otf" ]; then mkdir -p "$dest/fonts"; cp "$here/../local/SFUIText-Semibold.otf" "$dest/fonts/"; fi
if [ "${1:-}" = --waywallen ] && [ -n "$user" ] && [ "$user" != root ]; then
  echo "syncDir=$sync" >> "$dest/theme.conf.user"
  home=$(getent passwd "$user" | cut -d: -f6); group=$(id -gn "$user")
  install -d -o "$user" -g "$group" -m 755 "$sync"
  as_user install -Dm755 "$here/sync-waywallen.sh" "$home/.local/share/plasma-macos-rice/sync-waywallen.sh"
  as_user install -Dm644 -t "$home/.config/systemd/user" "$here"/sddm-waywallen-sync.{service,timer}
  as_user systemctl --user daemon-reload; as_user systemctl --user enable --now sddm-waywallen-sync.timer
  as_user "$home/.local/share/plasma-macos-rice/sync-waywallen.sh" --now || echo "First sync failed, the timer will try again."
fi
chown -R root:root "$dest"; chmod -R u=rwX,go=rX "$dest"
printf '[Theme]\nCurrent=Apple.Tahoe.Fixed\n' > "$sel"
echo "Installed. It shows at the next login. If it breaks: Ctrl+Alt+F3, log in, then: sudo $here/install.sh --remove && sudo systemctl restart sddm"
