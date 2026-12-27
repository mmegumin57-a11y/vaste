#!/bin/bash
# bash tools/gpu.sh scenario.json : coût graphique par passe (scénario avec des sections print('## nom'))
cd "$(dirname "$0")/.."; T=${T:-150} WIN=${WIN:-2560x1440} MOTEUR="--gpu-profile $MOTEUR" N=200000 bash tools/jeu.sh "$1" > /tmp/gpu.txt 2>&1; python tools/gpu.py "$(cygpath -m /tmp/gpu.txt)"
