#!/usr/bin/env bash
# Gera a versão web em build/web. Requer os templates de exportação da 4.8
# (no editor: Editor > Gerenciar modelos de exportação).
# Uso: tools/export_web.sh [--debug]   (--debug detalha erros, mas roda mais devagar)
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/_godot.sh"
MODE="--export-release"
if [ "${1:-}" = "--debug" ]; then
	MODE="--export-debug"
fi
mkdir -p "$ROOT/build/web"
"$GODOT" --headless --path "$ROOT" --import
"$GODOT" --headless --path "$ROOT" "$MODE" "Web" "$ROOT/build/web/index.html"
