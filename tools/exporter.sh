#!/bin/bash
# bash tools/exporter.sh pc : dossier « Vaste - PC » prêt à jouer ; iphone : dossier « Vaste - iPhone » (page web prête à héberger) ; donnees : refait seulement les données légères
cd "$(dirname "$0")/.."; . tools/godot.sh; J="$(cygpath -m "$PWD/game")"; [ $# = 0 ] && set -- pc; export PYTHONIOENCODING=utf8
# données légères (.z, .vpz, assets/m) : absentes après un clonage, ou plus vieilles que la géométrie
V=game/assets/world/infra.vpz; T=game/assets/m/tel.vpz
if [ ! -f $V ] || [ ! -d game/assets/m ]; then python tools/alleger.py || exit 1
else [ -n "$(find game/assets \( -name '*.vmsh' -o -name '*.vprs' -o -name '*.vpak' -o -name '*.bin' \) -newer $V | head -1)" ] && { python tools/alleger.py geo || exit 1; }; { [ ! -f $T ] || [ -n "$(find game/assets/world -name '*.vpak' -newer $T | head -1)" ]; } && { python tools/alleger.py tel || exit 1; }; fi
[ "$*" = donnees ] && exit 0
# modèles d'export de Godot : dossier outils/modeles, sinon ceux installés par Godot (Éditeur > Gérer les modèles d'export)
M="$(cygpath -u "$APPDATA")/Godot/export_templates/4.8.stable"; mkdir -p outils/modeles
for f in windows_release_x86_64.exe windows_debug_x86_64.exe web_nothreads_release.zip web_nothreads_debug.zip; do [ -f outils/modeles/$f ] || { [ -f "$M/$f" ] && cp "$M/$f" outils/modeles/; }; done
[ -f outils/modeles/windows_release_x86_64.exe ] && [ -f outils/modeles/web_nothreads_release.zip ] || { echo "Modèles d'export absents. Dans Godot : Éditeur > Gérer les modèles d'export > Télécharger et installer, puis relance cette commande."; exit 1; }
for c in "$@"; do
	if [ $c = pc ]; then O="Vaste - PC"; mkdir -p "$O" build/export/pc; timeout 580 "$G" --headless --path "$J" --export-release PC "$(cygpath -m "$PWD/build/export/pc/Vaste.exe")" > /tmp/exp_pc.log 2>&1 || { tail -5 /tmp/exp_pc.log; exit 1; }
		cp build/export/pc/Vaste.exe build/export/pc/Vaste.pck "$O/" && du -sh "$O"; fi
	if [ $c = iphone ]; then mkdir -p "Vaste - iPhone" # deux exports : textures de téléphone et textures d'ordinateur, pour que la même page marche partout
		for p in "iPhone (web)|web" "Web essai PC|web_ordi"; do O=build/export/${p#*|}; mkdir -p "$O"; timeout 580 "$G" --headless --path "$J" --export-release "${p%|*}" "$(cygpath -m "$PWD/$O/index.html")" > /tmp/exp_web.log 2>&1 || { tail -5 /tmp/exp_web.log; exit 1; }; done
		python tools/paquet_web.py build/export/web "Vaste - iPhone" build/export/web_ordi && du -sh "Vaste - iPhone"; fi
done; true
