#!/usr/bin/env bash
# Importa o projeto e roda todos os testes. Falha também se algum script tiver
# erro: o GUT ignora arquivos que não compilam e ainda assim reporta sucesso.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/_godot.sh"
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT
"$GODOT" --headless --path "$ROOT" --import 2>&1 | tee "$LOG"
# --fixed-fps simula o mais rápido possível, sem esperar o tempo real.
"$GODOT" --headless --fixed-fps 60 --path "$ROOT" -s addons/gut/gut_cmdln.gd \
	-gdir=res://tests -ginclude_subdirs -gexit "$@" 2>&1 | tee -a "$LOG"
if grep -qE "SCRIPT ERROR|Parse Error|Ignoring script" "$LOG"; then
	echo "FALHA: há scripts com erro (veja acima)." >&2
	exit 1
fi
