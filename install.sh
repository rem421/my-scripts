#!/usr/bin/env bash
# Master installer for ~/my-scripts — automatically discovers and runs
# per-program modules in ./install.d/*.sh in sorted order.
#
# Usage:
#   ./install.sh                         Install/update all program modules
#   ./install.sh --dry-run               Preview actions without making changes
#   ./install.sh --list                  List available modules
#   ./install.sh --only pseye,seanime    Run only selected module(s)
#   ./install.sh --skip mpv              Run all modules except selected one(s)
set -euo pipefail

MY_SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export MY_SCRIPTS_DIR
export DRY_RUN=false
export MASTER_INSTALL=true

ONLY_LIST=""
SKIP_LIST=""
LIST_ONLY=false

usage() {
    sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --list)
            LIST_ONLY=true
            shift
            ;;
        --only)
            ONLY_LIST="${2:?--only wymaga nazwy modułu (np. --only pseye)}"
            shift 2
            ;;
        --only=*)
            ONLY_LIST="${1#*=}"
            shift
            ;;
        --skip)
            SKIP_LIST="${2:?--skip wymaga nazwy modułu (np. --skip mpv)}"
            shift 2
            ;;
        --skip=*)
            SKIP_LIST="${1#*=}"
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "[ERROR] Nieznana opcja: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

source "$MY_SCRIPTS_DIR/lib/common.sh"

normalize_name() {
    local base
    base="$(basename "$1" .sh)"
    printf '%s\n' "${base#[0-9][0-9]-}"
}

in_csv() {
    local needle="$1" csv="$2" item
    IFS=',' read -r -a _items <<< "$csv"
    for item in "${_items[@]}"; do
        item="${item#[0-9][0-9]-}"
        item="${item%.sh}"
        if [ "$item" = "$needle" ]; then
            return 0
        fi
    done
    return 1
}

mapfile -t MODULES < <(find "$MY_SCRIPTS_DIR/install.d" -maxdepth 1 -type f -name '*.sh' | sort)

if $LIST_ONLY; then
    echo "Dostępne moduły w $MY_SCRIPTS_DIR/install.d/:"
    for mod in "${MODULES[@]}"; do
        printf '  - %-16s (%s)\n' "$(normalize_name "$mod")" "$(basename "$mod")"
    done
    exit 0
fi

log "Uruchamiam instalator modułowy my-scripts ($MY_SCRIPTS_DIR)..."
RAN=0
for mod in "${MODULES[@]}"; do
    name="$(normalize_name "$mod")"
    if [ -n "$ONLY_LIST" ] && ! in_csv "$name" "$ONLY_LIST"; then
        continue
    fi
    if [ -n "$SKIP_LIST" ] && in_csv "$name" "$SKIP_LIST"; then
        log "Pomijam moduł: $name"
        continue
    fi
    bash "$mod"
    RAN=$((RAN + 1))
done

if [ "$RAN" -eq 0 ]; then
    warn "Nie uruchomiono żadnego modułu (sprawdź --list)."
    exit 1
fi

reload_systemd_user
ok "Zakończono instalację my-scripts (modułów: $RAN)."
