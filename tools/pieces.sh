#!/bin/bash
# bash tools/pieces.sh [voitures…] [-- familles…] : photographie les pièces de l'atelier posées sur les voitures (planches dans build/pieces). GL=1 : rendu du téléphone
cd "$(dirname "$0")/.."; . tools/godot.sh; export G_PC="$(cygpath -m "$G")" PYTHONUTF8=1; python tools/vehicles/planches_pieces.py "$@"
