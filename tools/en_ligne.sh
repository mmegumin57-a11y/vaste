#!/bin/bash
# bash tools/en_ligne.sh : met « Vaste - iPhone » (fait par exporter.sh iphone) à l'adresse publique https://mmegumin57-a11y.github.io/vaste-iphone/
# Un seul envoi est gardé dans l'historique de ce dépôt, sinon il grossirait de 200 Mo à chaque fois.
set -e; cd "$(dirname "$0")/.."; R=https://github.com/mmegumin57-a11y/vaste-iphone.git; S=build/pages; N="$(git config user.name)"; M="$(git config user.email)"
[ -f "Vaste - iPhone/index.html" ] || { echo "Lance d'abord : bash tools/exporter.sh iphone"; exit 1; }
[ -d $S/.git ] || git clone -q $R $S
cd $S; [ "$(git config remote.origin.url)" = "$R" ]; git rm -rq --cached d; for f in d/*.bin; do [ -f "../../Vaste - iPhone/$f" ] || rm "$f"; done
cp -r "../../Vaste - iPhone/." .; git config user.name "$N"; git config user.email "$M"; git config http.postBuffer 300000000
git add -A; git commit -q --amend -m "Vaste, version iPhone du $(date +%d/%m/%Y)"; git push -q --force origin main; echo "Envoyé. L'adresse se met à jour en une à deux minutes."
