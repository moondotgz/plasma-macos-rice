# macOS rice for KDE Plasma 6

A menu bar, a dock and the small behaviours that make Plasma feel like a Mac. Built and tested on Plasma 6.8 (Wayland, Arch/CachyOS). Labels are English, or Portuguese on a Portuguese system.

![Plasma desktop with a macOS-style menu bar on top and a floating dock with Downloads and Trash below](screenshot.jpg)

*Orange folders and accents: [adachi-rei-plasma](https://github.com/moondotgz/adachi-rei-plasma). The glass app icons are a personal set and not part of this repo. Wallpaper: Adachi Rei (by Missile39), illustrated by [katorea](https://x.com/katorea_0139), from the [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3342890148).*

| Piece | What you get |
|---|---|
| **Apple menu** | About, Settings, App Store (Discover), Force Quit, Sleep, Restart, Shut Down, Lock, Log Out |
| **Control Centre** | Wi-Fi, Bluetooth, Focus, now playing, brightness, volume, shortcuts |
| **Spotlight** | Opens [Vicinae](https://vicinae.com) |
| **Downloads** | Files fan out of the dock, with live progress |
| **Trash** | Full-colour empty and full icons, drop files on it, right-click to empty |
| **Quick Look** | Space in Dolphin previews images, video, audio, PDF and text |
| **Login screen** | Repaired Apple Tahoe SDDM theme with a working session switcher, optional video wallpaper |

## Install

### 1. The base theme

These are by [vinceliuice](https://github.com/vinceliuice); follow their READMEs:

1. [MacTahoe-kde](https://github.com/vinceliuice/MacTahoe-kde): Plasma theme, window decorations, colours
2. [MacTahoe-icon-theme](https://github.com/vinceliuice/MacTahoe-icon-theme): icons and cursors
3. Pick **MacTahoe-Dark** in System Settings > Colours & Themes > Global Theme

Fonts: get SF Pro from [Apple](https://developer.apple.com/fonts/), or use Inter, and set it in System Settings > Fonts.

### 2. Optional extras

- `kdeplasma-addons`: the fullscreen app grid and the big-icon Super+Tab
- [Window Title Reborn](https://github.com/ShrekBytes/window-title-reborn): bold app name in the menu bar
- [Better Blur DX](https://github.com/xarblu/kwin-effects-better-blur-dx): blur that follows rounded corners
- [Panel Colorizer](https://github.com/luisbocanegra/plasma-panel-colorizer): choose its *Transparent* preset for a clear menu bar
- [Plasma Integration](https://addons.mozilla.org/firefox/addon/plasma-integration/) browser add-on plus the `plasma-browser-integration` package: browser download progress

### 3. This repo

```sh
./install.sh --dry-run   # see what it would do
./install.sh             # asks before each step
./install.sh panel       # adds the menu bar and dock, offers to remove your old panels
```

Run single steps by name, for example `./install.sh widgets quicklook`. `./install.sh --help` lists them. Changed config files are copied to `~/.local/state/plasma-macos-rice/` first. Nothing runs from this folder afterwards, so you can move or delete it.

### 4. Login screen (SDDM)

```sh
sudo sddm/install.sh               # theme only
sudo sddm/install.sh --waywallen   # also follow Waywallen's video wallpaper
sudo sddm/install.sh --remove
```

Put your own `background.webp` in `local/` first if you want one. Preview without installing: `sddm-greeter-qt6 --test-mode --theme sddm/theme`.

If the login screen breaks: Ctrl+Alt+F3, log in, run the `--remove` line, then `sudo systemctl restart sddm`.

## By hand

- **Tidy tray:** right-click the tray arrow > Configure, and hide everything but Wi-Fi, Bluetooth and sound
- **Clear bar:** Better Blur > turn off blur for docks (the `kwin` step does this)
- **Wallpaper:** [Waywallen](https://github.com/waywallen/waywallen) plays Wallpaper Engine videos

## Troubleshooting

- **AppImages and shortcuts open in Dolphin instead of running.** `~/.config/mimeapps.list` contains `x-scheme-handler/file=`, which sends every file to one app. `./install.sh check` finds it and offers a fix.
- **Square blurred corners behind rounded windows.** Set Better Blur's corner radius to the theme's: 24 for MacTahoe.
- **Space does nothing in Dolphin.** Close every Dolphin window; only new ones load the shortcut.
- **New widgets don't show up.** `systemctl --user restart plasma-plasmashell`.
- **No brightness slider.** Plasma can't control that monitor. Try enabling DDC/CI in the monitor's own menu.
- **No download progress.** Only apps that report to Plasma show it. For browsers, see the add-on above.
- **Restore your old panels.** Quit Plasma (`systemctl --user stop plasma-plasmashell`), copy `plasma-org.kde.plasma.desktop-appletsrc` from the backup to `~/.config/`, start it again.

## Changing things

Edit under `widgets/`, then run `./install.sh widgets`. Handy spots: `entries` in `apple-menu` (menu items), and `step`, `maxItems` and `1.15` (curve, appears twice) in `downloads/contents/ui/Fan.qml`.

## Credits and licence

GPL-3.0-or-later, except where a folder says otherwise.

- `sddm/theme` is based on [zayronxio](https://github.com/zayronxio)'s Apple Tahoe / Sonoma SDDM theme; see its `AUTHORS` and `LICENSE`
- `kwin/floating-dock-gap` is MIT
- Sounds are downloaded from [macos-bigsur-sound-theme-linux](https://github.com/gxanshu/macos-bigsur-sound-theme-linux). They are Apple's, for personal use, and aren't included here. Neither are Apple's fonts and wallpapers.

Not affiliated with Apple.
