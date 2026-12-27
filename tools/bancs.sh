#!/bin/bash
# bash tools/bancs.sh conduite derapage caisse camera saut chargement : mesures chiffrées, sans fenêtre. Sans argument : tout. IDS=mistral,aurion choisit les voitures.
cd "$(dirname "$0")/.."; . tools/godot.sh; W() { if command -v cygpath > /dev/null; then cygpath -m "$1"; else echo "$1"; fi; }; P="$(W "$PWD/game")"; T0=$SECONDS
[ $# = 0 ] && set -- conduite derapage caisse camera saut chargement; command -v cygpath > /dev/null && importe
mkdir -p build/bancs; echo '{"out":"build/bancs","s":[{"w":9999}]}' > build/bancs/attente.json; export IDS="${IDS:-mistral,brutus,aurion}"
for b in "$@"; do S="--jeu=$(W "$PWD/build/bancs/attente.json")"
	F=; case $b in camera|saut) F="--fixed-fps 60";; esac
	echo "== $b"; timeout ${T:-240} "$G" --headless $F --path "$P" --script "$(W "$PWD/tools/bancs/$b.gd")" -- --neuf $S > build/bancs/$b.log 2>&1
	grep -vE "^Godot|^$|ObjectDB|resources still|   at: |^  (prête|t |remises)|WARNING|BUG|leaked|étape" build/bancs/$b.log | cut -c1-240 | head -${N:-14}; done; echo "total $((SECONDS-T0)) s"
