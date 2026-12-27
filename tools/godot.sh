# À inclure dans les scripts : place dans $G le chemin de Godot 4.8 (version « console »).
# Ordre : variable GODOT, sinon tools/local.sh (propre à chaque ordinateur, jamais partagé), sinon les endroits habituels.
_r="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; [ -z "$GODOT" ] && [ -f "$_r/tools/local.sh" ] && . "$_r/tools/local.sh"
if [ -z "$GODOT" ]; then for g in "$_r"/outils/Godot_v4.8*console.exe "$_r"/outils/*/Godot_v4.8*console.exe "$HOME"/Downloads/Godot_v4.8*console.exe "$HOME"/Downloads/*/Godot_v4.8*console.exe "$HOME"/Downloads/*/*/Godot_v4.8*console.exe "$HOME"/Desktop/Godot_v4.8*console.exe "$HOME"/Desktop/*/Godot_v4.8*console.exe /c/Godot*/Godot_v4.8*console.exe "/c/Program Files"/Godot*/Godot_v4.8*console.exe "$(command -v godot 2>/dev/null)"; do [ -f "$g" ] && { GODOT="$g"; break; }; done; fi
if [ -z "$GODOT" ]; then echo "Godot 4.8 introuvable. Télécharge-le sur godotengine.org, puis écris dans tools/local.sh : GODOT=\"/c/chemin/vers/Godot_v4.8-stable_win64_console.exe\"" >&2; exit 1; fi
G="$GODOT"; export GODOT
