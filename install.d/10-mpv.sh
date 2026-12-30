#!/usr/bin/env bash
# Moduł: mpv (własny fork rem421/mpv-anime-build z Wayland/thumbfast, ArtCNN i natywnym UI TensorRT)
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

MPV_DIR="$HOME/.config/mpv"
MPV_REPO="https://github.com/rem421/mpv-anime-build.git"
MPV_UPSTREAM="https://github.com/Chinna95P/mpv-anime-build.git"

log "[mpv] Instalacja/aktualizacja własnego forka mpv-anime-build..."
if [ -d "$MPV_DIR/.git" ]; then
    current_origin="$(git -C "$MPV_DIR" remote get-url origin 2>/dev/null || true)"
    if [ "$current_origin" != "$MPV_REPO" ]; then
        log "[mpv] Przepinanie remote origin na $MPV_REPO (upstream -> Chinna95P)..."
        if ! git -C "$MPV_DIR" remote get-url upstream >/dev/null 2>&1 && [ -n "$current_origin" ]; then
            run git -C "$MPV_DIR" remote rename origin upstream
            run git -C "$MPV_DIR" remote add origin "$MPV_REPO"
        else
            run git -C "$MPV_DIR" remote set-url origin "$MPV_REPO"
        fi
    fi
    run git -C "$MPV_DIR" pull --ff-only || warn "Nie udało się wykonać fast-forward pull dla $MPV_DIR (zostawiam lokalną wersję)."
else
    if [ -d "$MPV_DIR" ]; then
        run rm -rf "$MPV_DIR"
    fi
    run git clone --depth 1 "$MPV_REPO" "$MPV_DIR"
    run git -C "$MPV_DIR" remote add upstream "$MPV_UPSTREAM" || true
fi

ok "[mpv] Gotowe."
