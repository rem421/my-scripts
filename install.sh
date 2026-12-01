#!/usr/bin/env bash

echo "[INFO] Starting MPV and Seanime environment installation..."

# 1. Download clean mpv-anime-build
echo "[INFO] Step 1/4: Downloading mpv-anime-build repository..."
rm -rf ~/.config/mpv
git clone https://github.com/Chinna95P/mpv-anime-build.git ~/.config/mpv

# 2. Install custom scripts & desktop launchers
echo "[INFO] Step 2/4: Installing Ryoku synchronization, Niri, Seanime and RPi5 scripts..."
mkdir -p ~/.local/bin ~/.local/share/applications
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ln -sf "$SCRIPT_DIR/bin/update-colors.sh"  ~/.local/bin/update-colors.sh
ln -sf "$SCRIPT_DIR/bin/rpivnc"            ~/.local/bin/rpivnc
ln -sf "$SCRIPT_DIR/bin/niri-resize-width" ~/.local/bin/niri-resize-width
ln -sf "$SCRIPT_DIR/bin/seanime-launch"    ~/.local/bin/seanime-launch
chmod +x "$SCRIPT_DIR/bin/update-colors.sh" "$SCRIPT_DIR/bin/rpivnc" "$SCRIPT_DIR/bin/niri-resize-width" "$SCRIPT_DIR/bin/seanime-launch"
cp "$SCRIPT_DIR/desktop/"*.desktop ~/.local/share/applications/

# 3. Install and activate systemd services
echo "[INFO] Step 3/4: Configuring systemd background automation..."
mkdir -p ~/.config/systemd/user
# Copy ALL service files (mpv-colors and seanime)
cp "$SCRIPT_DIR/systemd/"* ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now mpv-colors.path
# Seanime pozostaje on-demand (uruchamiane z launchera przez seanime-launch)

# 4. Trigger the first run
echo "[INFO] Step 4/4: Applying initial color synchronization..."
~/.local/bin/update-colors.sh

echo "[SUCCESS] Environment is fully installed and synchronized."