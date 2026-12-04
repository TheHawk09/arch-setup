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

1. **Clone the repo:**
   ```bash
   git clone https://github.com/TheHawk09/arch-setup.git ~/arch-setup
   ```

2. **Reinstall all packages** (after installing `paru`):
   ```bash
   paru -S --needed - < ~/arch-setup/pkglist.txt
   ```

3. **Symlink configs with `stow`:**
   ```bash
   cd ~/arch-setup
   stow bash espanso fish gtk hypr kitty mako mime rofi starship vscode waybar
   ```

4. **Restore `/etc/` files & enable services:**
   ```bash
   sudo cp -r ~/arch-setup/etc/* /etc/
   sudo locale-gen
   sudo systemctl enable --now bluetooth power-profiles-daemon ufw paccache.timer fstrim.timer
   sudo ufw enable
   systemctl --user enable --now pipewire pipewire-pulse wireplumber hyprpolkitagent
   ```

## Keybinds
- `Super + Q` — Kitty terminal
- `Super + R` — App launcher (Rofi)
- `Super + X` — Power menu (Rofi)
- `Super + L` — Lock screen (`hyprlock`)
- `Super + E` — File manager (`thunar`)
- `Super + F` — Fullscreen
- `Print` (`Fn + F11`) — Area screenshot
- `Super + Shift + V` — Clipboard history (Rofi)
- `Super + .` — Emoji picker (`rofimoji`)
- `Super + N` — Toggle night light (`hyprsunset`)