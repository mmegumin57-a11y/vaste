#!/bin/bash
# bash tools/tour_routes.sh [route] : une voiture parcourt toutes les routes et pistes dans les deux sens, sans affichage ; signale chocs, secousses, chutes et blocages
cd "$(dirname "$0")/.."; . tools/godot.sh; P="$(cygpath -w "$PWD/game")"; N=${J:-8}; [ -n "$1" ] && N=1; T0=$SECONDS
for i in $(seq 0 $((N-1))); do timeout ${T:-280} "$G" --headless --fixed-fps 60 --path "$P" -- --neuf --essai=tour:$i/$N:$1 > /tmp/tour_$i.log 2>&1 & done; wait
for i in $(seq 0 $((N-1))); do grep -hE "DEFAUT|SCRIPT ERROR|Parse Error" /tmp/tour_$i.log; done | sort | head -${L:-60}
for i in $(seq 0 $((N-1))); do grep -h "^TOUR" /tmp/tour_$i.log || echo "TOUR $i arrêté avant la fin"; done; echo "$((SECONDS-T0)) s"
