#!/usr/bin/env bash
set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Installing packages from pkglist.txt..."
paru -S --needed - < "$REPO_DIR/pkglist.txt"

echo "==> Stowing dotfiles..."
cd "$REPO_DIR"
stow bash espanso fish gtk hypr kitty mako mime quickshell rofi starship vscode waybar

echo "==> Restoring /etc/ configs and generating locales..."
sudo cp -r "$REPO_DIR/etc/"* /etc/
sudo sed -i "s/TheHawk/$USER/g" /etc/systemd/system/getty@tty1.service.d/autologin.conf /etc/pacman.d/hooks/pkglist.hook
sudo locale-gen

if ! grep -q "pam_fprintd.so" /etc/pam.d/sudo; then
    sudo sed -i '1i auth       sufficient   pam_fprintd.so' /etc/pam.d/sudo
fi

echo "==> Enabling system & user services..."
sudo systemctl enable --now bluetooth power-profiles-daemon ufw paccache.timer fstrim.timer
sudo ufw enable
systemctl --user enable --now pipewire pipewire-pulse wireplumber hyprpolkitagent espanso

echo "==> Refreshing font cache..."
fc-cache -fv

echo "==> Applying default purple theme..."
"$REPO_DIR/bin/theme" purple

echo "==> Setting Fish as default login shell..."
if command -v fish >/dev/null 2>&1 && [ "$SHELL" != "/usr/bin/fish" ]; then
    chsh -s /usr/bin/fish
fi

echo "==> Silencing boot/shutdown kernel & systemd messages..."
sudo sh -c 'for f in /boot/loader/entries/*.conf; do [ -f "$f" ] && ! grep -q "systemd.show_status=false" "$f" && sed -i "s/^options .*/& quiet loglevel=3 systemd.show_status=false rd.udev.log_level=3 vt.global_cursor_default=0/" "$f"; done'

echo "Done! Reboot to apply everything cleanly."