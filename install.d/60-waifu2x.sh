#!/usr/bin/env bash
# Moduł: waifu2x (wrapper NixOS poprawiający ścieżkę modeli -m dla Ryoshot)
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

log "[waifu2x] Instalacja wrappera waifu2x-ncnn-vulkan..."
link_bin "waifu2x-ncnn-vulkan"
ok "[waifu2x] Gotowe."
