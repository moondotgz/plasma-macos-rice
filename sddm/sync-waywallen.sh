#!/bin/bash
# Keeps the login screen's wallpaper the same as Waywallen's. Run by a user timer.
#   sync-waywallen.sh        sync once the same wallpaper has been seen twice in a row
#   sync-waywallen.sh --now  sync straight away
#   sync-waywallen.sh --off  stop syncing and use the theme's own picture (--now turns it back on)
set -euo pipefail
dir=${SYNC_DIR:-/var/lib/sddm-waywallen}
mode=${1:-}
[ -w "$dir" ] || { [ -z "$mode" ] || echo "$dir isn't set up yet, run: sudo sddm/install.sh --waywallen" >&2; exit 0; }
exec 9> "$dir/.lock"; flock -n 9 || exit 0

case $mode in
  --off) rm -f "$dir"/{video.mp4,background.webp,.current,.seen}; touch "$dir/.off"; echo "Sync off."; exit ;;
  --now) rm -f "$dir/.off" ;;
  *) if [ -e "$dir/.off" ]; then exit 0; fi ;;
esac

src=
for p in $(pgrep -u "$UID" -f waywallen-video-renderer || true); do
  mapfile -d '' -t a 2>/dev/null < "/proc/$p/cmdline" || continue
  for i in "${!a[@]}"; do if [ "${a[$i]}" = --path ]; then src=${a[$((i+1))]:-}; fi; done
  if [ -n "$src" ]; then break; fi
done
# Nothing playing, or a scene/web wallpaper: keep the last video.
[ -f "$src" ] || { [ -z "$mode" ] || echo "Waywallen isn't playing a video wallpaper right now." >&2; exit 0; }

id="$src|$(stat -c '%s %Y' "$src")"
if [ "$(cat "$dir/.current" 2>/dev/null || true)" = "$id" ]; then exit 0; fi
if [ "$mode" != --now ] && [ "$(cat "$dir/.seen" 2>/dev/null || true)" != "$id" ]; then echo "$id" > "$dir/.seen"; exit 0; fi

# 1440p at most, silent, 60 s at most; short clips are repeated so the loop point is rare.
len=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$src")
loops=$(awk -v l="$len" 'BEGIN { print (l > 0 && l < 30) ? int(30 / l) : 0 }')
trap 'rm -f "$dir"/.tmp.*' EXIT
nice -n 19 ffmpeg -nostdin -v error -y -stream_loop "$loops" -i "$src" -t 60 -an -vf "scale=-2:'min(1440,ih)'" \
  -c:v libx264 -preset veryfast -threads 4 -crf 19 -pix_fmt yuv420p -movflags +faststart "$dir/.tmp.mp4"
ffmpeg -nostdin -v error -y -i "$dir/.tmp.mp4" -frames:v 1 "$dir/.tmp.webp"
chmod 644 "$dir"/.tmp.*
mv "$dir/.tmp.webp" "$dir/background.webp"; mv "$dir/.tmp.mp4" "$dir/video.mp4"
echo "$id" > "$dir/.current"
echo "Login screen now uses: $(basename "$src")"
