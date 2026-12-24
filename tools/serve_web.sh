#!/usr/bin/env bash
# Serve build/web na rede local. Uso: tools/serve_web.sh [porta]
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT="${1:-8060}"
if [ ! -f "$ROOT/build/web/index.html" ]; then
	echo "Versão web ausente. Rode antes: tools/export_web.sh" >&2
	exit 1
fi
echo "Neste computador e no simulador de iOS: http://localhost:$PORT"
echo "No emulador de Android:                 http://10.0.2.2:$PORT"
echo "Em outro aparelho da mesma rede:        http://IP-DO-COMPUTADOR:$PORT"
exec python3 -m http.server "$PORT" --directory "$ROOT/build/web"
