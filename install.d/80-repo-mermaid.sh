#!/usr/bin/env bash
# Moduł: repo-mermaid (generator diagramów struktury Mermaid do README.md)
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

log "[repo-mermaid] Instalacja update-repo-mermaid..."
link_bin "update-repo-mermaid"
ok "[repo-mermaid] Gotowe."
