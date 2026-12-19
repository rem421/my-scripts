#!/usr/bin/env bash
# Shared helper functions for ~/my-scripts/install.d/*.sh modules.
# Supports DRY_RUN=true (or passing --dry-run to a module directly).

MY_SCRIPTS_DIR="${MY_SCRIPTS_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
DRY_RUN="${DRY_RUN:-false}"
MASTER_INSTALL="${MASTER_INSTALL:-false}"

for _arg in "$@"; do
    case "$_arg" in
        --dry-run) DRY_RUN=true ;;
    esac
done

log()  { printf '[INFO] %s\n' "$*"; }
ok()   { printf '[OK]   %s\n' "$*"; }
warn() { printf '[WARN] %s\n' "$*" >&2; }

run() {
    if [ "$DRY_RUN" = "true" ]; then
        printf '[DRY-RUN] %s\n' "$*"
    else
        "$@"
    fi
}

link_bin() {
    local name="$1"
    local src="$MY_SCRIPTS_DIR/bin/$name"
    local dst="$HOME/.local/bin/$name"
    if [ ! -f "$src" ]; then
        warn "Brak skryptu: $src"
        return 1
    fi
    run mkdir -p "$HOME/.local/bin"
    run chmod +x "$src"
    run ln -sf "$src" "$dst"
    ok "Symlink: $dst -> $src"
}

install_desktop() {
    local name="$1"
    local src="$MY_SCRIPTS_DIR/desktop/$name"
    local dst="$HOME/.local/share/applications/$name"
    if [ ! -f "$src" ]; then
        warn "Brak launchera: $src"
        return 1
    fi
    run mkdir -p "$HOME/.local/share/applications"
    if [ "$DRY_RUN" = "true" ]; then
        printf '[DRY-RUN] install desktop: %s -> %s\n' "$src" "$dst"
    else
        # Podmień ewentualną ścieżkę /home/rem na aktualny $HOME dla przenośności na inne maszyny
        sed "s|/home/rem|$HOME|g" "$src" > "$dst"
    fi
    ok "Desktop: $dst"
}

install_systemd_user() {
    local unit="$1"
    local src="$MY_SCRIPTS_DIR/systemd/$unit"
    local dst="$HOME/.config/systemd/user/$unit"
    if [ ! -f "$src" ]; then
        warn "Brak unitu systemd: $src"
        return 1
    fi
    run mkdir -p "$HOME/.config/systemd/user"
    run cp -f "$src" "$dst"
    ok "Systemd unit: $dst"
}

reload_systemd_user() {
    if [ "$DRY_RUN" = "true" ]; then
        printf '[DRY-RUN] systemctl --user daemon-reload\n'
        return 0
    fi
    if command -v systemctl >/dev/null 2>&1 && systemctl --user status >/dev/null 2>&1; then
        systemctl --user daemon-reload
    else
        warn "Pomijam systemctl --user daemon-reload (brak aktywnej sesji użytkownika)."
    fi
}
