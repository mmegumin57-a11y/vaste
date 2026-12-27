# À inclure dans les scripts : place dans $G le chemin de Godot 4.8 (version « console »).
# Ordre : variable GODOT, sinon tools/local.sh (propre à chaque ordinateur, jamais partagé), sinon les endroits habituels.
_r="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; [ -z "$GODOT" ] && [ -f "$_r/tools/local.sh" ] && . "$_r/tools/local.sh"
if [ -z "$GODOT" ]; then for g in "$_r"/outils/Godot_v4.8*console.exe "$_r"/outils/*/Godot_v4.8*console.exe "$HOME"/Downloads/Godot_v4.8*console.exe "$HOME"/Downloads/*/Godot_v4.8*console.exe "$HOME"/Downloads/*/*/Godot_v4.8*console.exe "$HOME"/Desktop/Godot_v4.8*console.exe "$HOME"/Desktop/*/Godot_v4.8*console.exe /c/Godot*/Godot_v4.8*console.exe "/c/Program Files"/Godot*/Godot_v4.8*console.exe "$(command -v godot 2>/dev/null)"; do [ -f "$g" ] && { GODOT="$g"; break; }; done; fi
if [ -z "$GODOT" ]; then echo "Godot 4.8 introuvable. Télécharge-le sur godotengine.org, puis écris dans tools/local.sh : GODOT=\"/c/chemin/vers/Godot_v4.8-stable_win64_console.exe\"" >&2; exit 1; fi
G="$GODOT"; export GODOT
# importe : prépare le projet si un fichier a changé. Réussit s'il a fallu importer. La première fois (après un clonage), compter plusieurs minutes.
importe() {
	local C=game/.godot/global_script_class_cache.cfg n=1 T0=$SECONDS
	if [ -f $C ]; then [ -n "$(find game/scripts game/assets game/shaders game/scenes -newer $C -type f 2>/dev/null | head -1)" ] || return 1
	else echo "Premier import du projet : plusieurs minutes, une seule fois."; n=2; fi
	while [ $n -gt 0 ]; do timeout 1800 "$G" --headless --path "$(cygpath -w "$PWD/game")" --import > /tmp/imp.log 2>&1; n=$((n-1)); done
	[ -f $C ] || { echo "IMPORT RATÉ"; tail -5 /tmp/imp.log; exit 1; }; touch $C; [ $((SECONDS-T0)) -lt 60 ] || echo "import : $((SECONDS-T0)) s"
}
