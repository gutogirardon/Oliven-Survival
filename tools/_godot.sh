# Localiza o Godot. Para usar outro binário: GODOT=/caminho/do/godot tools/run_tests.sh
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
if [ ! -x "$GODOT" ]; then
	echo "Godot não encontrado em $GODOT. Defina a variável GODOT." >&2
	exit 1
fi
