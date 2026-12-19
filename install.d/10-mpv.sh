#!/usr/bin/env bash
# Moduł: mpv (Chinna95P/mpv-anime-build)
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

MPV_DIR="$HOME/.config/mpv"
MPV_REPO="https://github.com/Chinna95P/mpv-anime-build.git"

log "[mpv] Instalacja/aktualizacja mpv-anime-build..."
if [ -d "$MPV_DIR/.git" ]; then
    run git -C "$MPV_DIR" pull --ff-only || warn "Nie udało się wykonać fast-forward pull dla $MPV_DIR (zostawiam lokalną wersję)."
else
    if [ -d "$MPV_DIR" ]; then
        run rm -rf "$MPV_DIR"
    fi
    run git clone --depth 1 "$MPV_REPO" "$MPV_DIR"
fi
ok "[mpv] Gotowe."
