#!/usr/bin/env bash
# Moduł: seanime (on-demand launcher + systemd unit, 0 MB RAM w spoczynku)
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

log "[seanime] Instalacja seanime-launch, launcherów .desktop i seanime.service (on-demand)..."
link_bin "seanime-launch"
install_desktop "seanime.desktop"
install_desktop "seanime-stop.desktop"
install_systemd_user "seanime.service"

# seanime.service celowo pozostaje disabled (uruchamiany na żądanie przez seanime-launch)
if [ "$MASTER_INSTALL" != "true" ]; then
    reload_systemd_user
fi
ok "[seanime] Gotowe."
