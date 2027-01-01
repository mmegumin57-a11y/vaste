#!/bin/bash
# bash tools/courses_essai.sh cala nuit … : courses complètes en pilotage automatique, sans fenêtre, 4 à la fois (NIV=1, VIT=6)
cd "$(dirname "$0")/.."; [ -n "$JEU" ] || bash tools/verif.sh || exit 1; . tools/godot.sh; P="$(cygpath -w "$PWD/${JEU:-game}")"; T0=$SECONDS
[ $# = 0 ] && set -- cala formule nuit kart royale corniche cratere couronne dunes erables lianes brumes selene regate ciel canyon duel nacre nacre_nuit pyramides schuss
un() { timeout ${T:-100} "$G" --headless --path "$P" -- --neuf --course=$1,${NIV:-1},${VIT:-6},${TOURS:-1},${SEUL:-non},$VEH > /tmp/course_$1$VEH.log 2>&1 || echo "$1 : arrêté ($?)" >> /tmp/course_$1$VEH.log; grep -E "COURSE|TOUCHE|MESURE|DETAIL|ERROR|arrêté|^  " /tmp/course_$1$VEH.log | grep -v "BUG: Unref\|leaked\|PagedAlloc\|RID\|resources still" | awk '!v[$0]++' | head -${L:-14} | cut -c1-6000; }
export -f un; export G P T NIV VIT TOURS L SEUL VEH; printf '%s\n' "$@" | xargs -P ${J:-5} -I{} bash -c 'un {}'; echo "total $((SECONDS-T0)) s"
