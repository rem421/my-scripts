#!/usr/bin/env bash
# Moduł: pseye (programowy reset USB + PipeWire dla mikrofonu Sony PlayStation Eye)
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

log "[pseye] Instalacja pseye-reset i launchera .desktop..."
link_bin "pseye-reset"
install_desktop "pseye-reset.desktop"
ok "[pseye] Gotowe."
