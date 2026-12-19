#!/usr/bin/env bash
# Moduł: niri (helpery dla kompozytora Niri)
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

log "[niri] Instalacja niri-resize-width..."
link_bin "niri-resize-width"
ok "[niri] Gotowe."
