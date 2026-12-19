#!/usr/bin/env bash
# Moduł: ryoku-colors (synchronizacja palety Ryoku -> MPV + Obsidian)
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

log "[ryoku-colors] Instalacja update-colors.sh oraz mpv-colors.{path,service}..."
link_bin "update-colors.sh"
install_systemd_user "mpv-colors.path"
install_systemd_user "mpv-colors.service"

if [ "$DRY_RUN" = "true" ]; then
    printf '[DRY-RUN] systemctl --user daemon-reload && systemctl --user enable --now mpv-colors.path\n'
    printf '[DRY-RUN] %s/.local/bin/update-colors.sh\n' "$HOME"
else
    reload_systemd_user
    if command -v systemctl >/dev/null 2>&1 && systemctl --user status >/dev/null 2>&1; then
        systemctl --user enable --now mpv-colors.path
    fi
    if [ -f "$HOME/.config/fastfetch/ryoku-colors.json" ] || [ -f "$HOME/.cache/ryoku/colors.json" ]; then
        "$HOME/.local/bin/update-colors.sh" || warn "Pierwsza synchronizacja kolorów zwróciła błąd."
    else
        warn "Brak jeszcze palety Ryoku — kolory zsynchronizują się automatycznie przy starcie Ryoku."
    fi
fi
ok "[ryoku-colors] Gotowe."
