# arch-setup

My complete Arch Linux + Hyprland setup — configs, packages, and system overrides.

## Stack
- **WM:** Hyprland (Lua config)
- **Bar:** Waybar
- **Launcher / Power / Clipboard:** Rofi (`rofi-wayland`) + `cliphist`
- **Notifications:** Mako
- **Lock / Idle:** `hyprlock` + `hypridle`
- **Terminal & Shell:** Kitty (`JetBrainsMono Nerd Font`) + Fish + Starship
- **Theme:** `Orbitron` + `#89b4fa` + frosted glass blur (`Papirus-Dark` icons)

## Fresh Install Restore

```bash
git clone https://github.com/TheHawk09/arch-setup.git ~/arch-setup
cd ~/arch-setup
./install.sh
```

## Keybinds
- `Super + Q` — Kitty terminal
- `Super + B` — Browser (`librewolf`)
- `Super + R` — App launcher (Rofi)
- `Super + X` — Power menu (Rofi)
- `Super + L` — Lock screen (`hyprlock`)
- `Super + E` — File manager (`thunar`)
- `Super + F` — Fullscreen
- `Super + Ctrl + C` — Force-kill focused window
- `Print` (`Fn + F11`) — Area screenshot
- `Super + Shift + V` — Clipboard history (Rofi)
- `Super + .` — Emoji picker (`rofimoji`)
- `Super + N` — Toggle night light (`hyprsunset`)