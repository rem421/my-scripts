#!/usr/bin/env bash
# Moduł: rpi (narzędzia do Raspberry Pi 5 / TigerVNC + clipboard bridge)
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

log "[rpi] Instalacja rpivnc..."
link_bin "rpivnc"
ok "[rpi] Gotowe."
