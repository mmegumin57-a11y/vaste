# Plan qualité : Vaste plus fluide, plus beau, plus vivant

Commencé le 27/12/2026 par Livio (avec Claude). Ce fichier sert à reprendre le travail si la session s'arrête. **Pas de nouveau contenu** (ni véhicule, ni course, ni région) : on améliore ce qui existe.

## Où on en est

| Étape | Sujet | Branche | État |
| --- | --- | --- | --- |
| 0 | État des lieux | `qualite-0-etat-des-lieux` | fait |
| 1 | Bugs | `qualite-1-bugs` | fait |
| 2 | Optimisation | `qualite-2-fluidite` | fait |
| 3 | Conduite (Livio la teste ensuite) | `qualite-3-conduite` | fait, à tester par Livio |
| 4 | Interface et mini-carte | `qualite-4-interface` | fait |
| 5a | Bâtiments de Port-Solane | `qualite-5-batiments` | fait |
| 5b | Décors de la campagne et des endroits vides | `qualite-5b-decors` | fait |
| 6 | Biomes | `qualite-6-biomes` | fait |
| 7 | Vie | `qualite-7-vie` | fait |
| 8 | Contrôle final | `qualite-8-controle` | fait |

## Consignes de Livio à garder

- Une branche par étape, à partir de `main` à jour, ou de la branche précédente si elle n'est pas fusionnée (le dire dans la pull request). Petits commits en français, `verif.sh` après chaque changement. Ne jamais travailler sur `main`, forcer un envoi ou fusionner une pull request.
- Les deux zones sont permises. Toujours vérifier PC **et** téléphone, avec `--neuf`. Les anciennes sauvegardes doivent marcher.
- Jamais plus de 5 % d'images par seconde perdues par rapport à l'étape 0. Moins beau ou plus lent : corriger ou annuler. Après trois essais ratés, noter le défaut ici et passer à la suite.
- Ne changer ni le choix ni le niveau des adversaires ; les 17 courses doivent se terminer.
- Aucun téléchargement (image, modèle, police, son), même par Blender MCP. Tout est inventé. Ne jamais écraser un `.blend` existant ni fermer un programme qu'on n'a pas ouvert.
- Ne régénérer que les fichiers de `game/assets` utiles, et vérifier avant que personne n'a une branche en cours sur le monde.
- Après l'étape 3, dire à Livio comment lancer cette version dans un dossier séparé (`git worktree`), puis continuer. Ses remarques se corrigent sur la branche de l'étape 3, puis se reportent sur la branche en cours.
- **Suivi à distance** : Livio suit depuis son téléphone. Lui envoyer les images avec SendUserFile (un chemin ne suffit pas) au début et à la fin de chaque étape, et à chaque changement qui se voit. Une seule image JPEG légère, avant à gauche et après à droite, au même endroit, avec une ou deux phrases : le lieu, ce qui change, les images par seconde. Montrer aussi ce qui est raté. Seulement des images du jeu ou de Blender. Si l'envoi ne marche pas : une page privée, toujours la même. Ne pas attendre sa réponse.
- Après chaque étape : cinq lignes au plus (ce qui change, images par seconde avant et après, ce qui reste).

## Refaire la visite

- `python tools/visite.py` fabrique les parties d'essai. Les 18 points (2 par région) sont dans `tools/jeux/visite_points.json` et ne bougent plus.
- Captures : `WIN=1600x900 COLS=3 T=200 bash tools/jeu.sh tools/jeux/visite_{jour,nuit,pluie}.json` ; téléphone : ajouter `GL=1 PLUS=--tel WIN=1280x591`.
- Mesures, **sans rien d'autre qui tourne** : `WIN=1920x1080 T=200 N=80 bash tools/jeu.sh tools/jeux/visite_perf.json > build/apres.txt`, puis `python tools/visite_bilan.py pc build/apres.txt` (ou `tel`).
- Avant et après sur une image : `python tools/visite_bilan.py --image avant.png apres.png sortie.jpg`.
- **Marge d'erreur** : sans rien changer, deux passages diffèrent d'environ ±10 % en images par seconde. Pour savoir si un changement coûte quelque chose, alterner trois fois l'ancienne et la nouvelle version avec `tools/jeux/visite_court.json` : la différence se lit alors à 1 % près. Sinon, comparer la médiane de plusieurs passages et regarder surtout le temps de carte graphique, les dessins et les triangles.

## Défauts relevés le 27/12/2026

Gravité : 3 = gêne le jeu, 2 = se voit tout de suite, 1 = détail.

| N° | Lieu | Défaut | Rendu | Gravité | Étape | État |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Académie des Étoiles, haut de la rampe (-2676, 103, -252) | la place de pierre flotte jusqu'à 0,9 m au-dessus de la route | les deux | 3 | 1 | corrigé |
| 2 | Citadelle, carrefour (758, 464, -1703) | un lampadaire planté sur la chaussée ; raccord en dents de scie | les deux | 3 | 1 | lampadaire corrigé ; raccord restant (détail) |
| 3 | Canyon (2460, 118, 38) | marche de 0,8 m entre deux routes, languette de sable au milieu | les deux | 3 | 1 | fausse alerte : les deux routes sont raccordées en dévers |
| 4 | Observatoire (-1001, 637, -2034) | raccord en dents de scie, marche de 0,4 m | les deux | 2 | 1 | reste : détail, à reprendre si le monde est régénéré |
| 5 | Toutes les pentes raides (neige surtout, visible à neige1) | environ 8 500 rochers posés à plat : ils flottent du côté de la pente | les deux | 2 | 1 | corrigé |
| 6 | Jungle (jungle1) | le bas des parois rocheuses est découpé en dents de scie | les deux | 2 | 1 | corrigé |
| 7 | Pentes (jungle1) | une voiture arrêtée recule toute seule à 4 ou 5 km/h | les deux | 2 | 3 | corrigé : la voiture se retient en côte, 0 à 2 cm en 3 s au lieu de 4,50 m |
| 8 | Partout, la nuit | phares PC : tache courte et basse, le reste de la route est noir | PC | 2 | 1 | corrigé |
| 9 | Après un déplacement rapide (jungle2, desert1) | une voiture de la circulation apparaît collée à celle du joueur | les deux | 2 | 1 | corrigé : rien n’apparaît à moins de 60 m |
| 10 | Départ d'une course | saccades : 1 % des images à plus de 34 ms sur PC | les deux | 2 | 2 | corrigé : 12 à 15 ms au pire au lieu de 35 |
| 11 | Hautes-Dorées, jungle, plaines boisées | lieux les plus lourds : 10 à 12 ms de carte graphique, 9 à 11 M de triangles | PC | 2 | 2 | amélioré : 9 à 10 ms, 86 à 94 images/s |
| 12 | Partout | le compteur de vitesse recouvre la voiture | téléphone | 2 | 4 | corrigé, étape 4 : le compteur est sous la voiture |
| 13 | Partout | mini-carte très sombre hors de la ville, sans zoom, objectif peu visible | les deux | 2 | 4 | corrigé, étape 4 |
| 14 | Neige (neige1) | toits blancs et lisses, sans matière | les deux | 1 | 5 | corrigé, étape 8 : relief, coulées et bardeaux à nu |
| 15 | Vieux-Port, quartier d'affaires | longues façades répétées, toutes à la même hauteur | les deux | 1 | 5 | corrigé, étape 5a |
| 16 | Côte Céladon (plage1, plage2) | ressemble aux plaines : ni sable ni mer depuis la route | les deux | 2 | 6 | corrigé, étape 6 : sable et oyats ; la mer reste cachée depuis certaines routes |
| 17 | Désert et lac sous la pluie | les montagnes lointaines deviennent une forme plate d'une seule couleur | les deux | 1 | 6 | corrigé, étape 6 : le relief reste lisible, sauf tout au fond du lac |
| 18 | Hors de la ville | aucun passant ni animal visible depuis la route sur les 18 points | les deux | 2 | 7 | corrigé : animaux dans chaque région, passants près de 261 décors |

Contrôlé et normal : les faisceaux rouges à l'horizon (départs de course), le muret des stands du circuit, la rampe de l'Arbre-Soleil.

**Référence du 27/12/2026** : les 17 courses se terminent en pilote automatique. Les essais de physique (route, air, eau, relief) passent.

## Mesures de départ

PC portable : GeForce RTX 5060 Laptop, Core i7-13620H, 16 Go. Qualité « Équilibre », sans synchronisation verticale. Médiane de deux passages, aussi dans `mesures_etape0.json`.

### PC, 1920 × 1080

| Lieu | images/s | 1 % pires (ms) | carte graphique (ms) | dessins | triangles (M) |
| --- | --- | --- | --- | --- | --- |
| plaines1 | 85 | 12.9 | 9.7 | 979 | 7.4 |
| plaines2 | 102 | 11.6 | 8.1 | 816 | 8.5 |
| ville1 | 89 | 13.2 | 8.7 | 727 | 5.8 |
| ville2 | 116 | 10.2 | 7.6 | 553 | 4.1 |
| desert1 | 128 | 9.8 | 5.5 | 955 | 3.9 |
| desert2 | 153 | 7.8 | 4.9 | 467 | 2.9 |
| neige1 | 155 | 8.3 | 4.6 | 597 | 2.5 |
| neige2 | 129 | 9.1 | 6.3 | 497 | 5.1 |
| lac1 | 126 | 9.7 | 6.3 | 626 | 5.2 |
| lac2 | 114 | 10.8 | 6.6 | 990 | 7.9 |
| plateau1 | 78 | 14.6 | 11.1 | 973 | 10.6 |
| plateau2 | 102 | 11.0 | 8.0 | 1146 | 7.8 |
| plage1 | 107 | 11.0 | 7.3 | 1111 | 6.8 |
| plage2 | 118 | 10.6 | 6.8 | 747 | 7.1 |
| jungle1 | 86 | 15.6 | 9.9 | 691 | 9.3 |
| jungle2 | 84 | 13.3 | 10.1 | 841 | 9.3 |
| volcan1 | 154 | 10.2 | 4.2 | 651 | 3.0 |
| volcan2 | 160 | 10.7 | 4.5 | 510 | 3.4 |
| ville1_nuit | 89 | 16.8 | 8.3 | 796 | 6.3 |
| plateau1_nuit | 83 | 13.4 | 10.4 | 841 | 8.5 |
| jungle1_nuit | 78 | 15.8 | 11.2 | 822 | 11.0 |
| ville1_pluie | 95 | 15.8 | 7.7 | 761 | 6.3 |
| plateau1_pluie | 78 | 14.7 | 10.4 | 1053 | 11.4 |
| jungle1_pluie | 77 | 15.4 | 10.7 | 889 | 11.4 |
| course | 66 | 35.0 | 8.4 | 1294 | 9.2 |

moyenne : 100 images/s

### Rendu téléphone, 1280 × 591, sur ce même PC

Un vrai iPhone est bien plus lent : ces chiffres servent à comparer, pas à prédire.

| Lieu | images/s | 1 % pires (ms) | carte graphique (ms) | dessins | triangles (M) |
| --- | --- | --- | --- | --- | --- |
| plaines1 | 220 | 5.9 | 2.5 | 314 | 1.8 |
| plaines2 | 227 | 5.9 | 1.9 | 299 | 1.3 |
| ville1 | 206 | 7.2 | 1.9 | 258 | 1.5 |
| ville2 | 217 | 6.3 | 1.8 | 229 | 1.3 |
| desert1 | 196 | 7.9 | 1.9 | 397 | 1.1 |
| desert2 | 222 | 7.3 | 1.6 | 191 | 0.6 |
| neige1 | 220 | 6.9 | 1.6 | 227 | 0.7 |
| neige2 | 227 | 7.2 | 1.8 | 193 | 0.8 |
| lac1 | 235 | 6.0 | 1.8 | 206 | 0.7 |
| lac2 | 196 | 8.2 | 2.0 | 399 | 1.2 |
| plateau1 | 213 | 7.0 | 2.4 | 241 | 2.1 |
| plateau2 | 206 | 7.0 | 2.2 | 354 | 1.7 |
| plage1 | 215 | 6.8 | 2.1 | 378 | 1.3 |
| plage2 | 230 | 6.0 | 1.9 | 248 | 1.1 |
| jungle1 | 250 | 6.0 | 2.5 | 182 | 1.7 |
| jungle2 | 230 | 6.7 | 2.8 | 240 | 2.1 |
| volcan1 | 215 | 7.0 | 1.7 | 292 | 0.9 |
| volcan2 | 225 | 6.6 | 1.6 | 219 | 0.8 |
| ville1_nuit | 198 | 6.7 | 1.9 | 269 | 1.5 |
| plateau1_nuit | 198 | 8.8 | 2.5 | 250 | 2.1 |
| jungle1_nuit | 250 | 5.7 | 2.8 | 185 | 1.7 |
| ville1_pluie | 227 | 5.6 | 1.9 | 263 | 1.5 |
| plateau1_pluie | 204 | 8.8 | 2.5 | 239 | 2.2 |
| jungle1_pluie | 164 | 11.4 | 2.7 | 186 | 1.8 |
| course | 145 | 12.2 | 2.4 | 545 | 2.3 |

moyenne : 211 images/s

## À savoir pour la suite

- **Régler la conduite : tout est dans `game/scripts/conduite.gd`**, avec une note de 0 à 10 par véhicule (souple, penche, vif, glisse) et les forces générales (caméra, dérapage, vibrations). Ces réglages ne s'appliquent qu'au joueur : les adversaires gardent la conduite neutre. Pour voir l'effet en chiffres : `bash tools/essai.sh carac:mistral,brutus`.
- **Version d'essai de Livio** : dossier `vaste-essai-etape3`, à côté du projet, sur la branche `qualite-3-conduite`. Ses remarques se corrigent là, puis se reportent sur la branche en cours. Avant une mesure d'images par seconde, vérifier qu'il n'est pas en train de jouer.

- **Un seul `discard` dans un matériau coûte très cher** : Godot recalcule alors toute la matière dans les ombres. `bati.gdshader` n'en a plus, il ne faut pas en remettre. Les arbres proches ont un matériau d'ombre à part (`OMBRE` dans `tree.gdshader`).
- Ce qui reste le plus lourd sur PC : ombres du soleil (1,2 à 2,8 ms), sol et décor (1,7 à 2,7 ms), herbe (1,5 ms). La finesse des ombres, leur filtre et la brume ne coûtent presque rien.

- **Ne pas régénérer les routes sur un autre PC** : avec Node 26, `roads.mjs` donne d'autres tracés que ceux du dépôt (la route du col passe de 2 949 à 2 587 points). Les courses et les monuments ne tomberaient plus au bon endroit. Le relief seul est presque identique.
- **Refaire la ville sans toucher aux routes** : `python tools/world/poser_ville.py`. Il régénère les immeubles et remet leurs arbres, leurs lampes et leur lumière. Les styles d'immeubles sont dans `tools/world/batir.mjs`. Chaque îlot a sa graine : en changer un ne change pas les autres.
- **Couleurs des régions** : la table en haut de `tools/world/regions.py` (sol et plantes, roche, sable, mousse), puis `python tools/world/regions.py` (une seconde). Ces couleurs se lisent dans `vertex()` seulement : un téléphone accepte 16 textures par pixel, et le terrain en utilise déjà beaucoup. La couleur de l'air est dans `AIR`, dans `meteo.gd`.
- **Mesure du téléphone** : le PC ralentit en chauffant. Si un écart surprend, refaire la série et comparer le temps de carte graphique.
- **Refaire les décors de campagne** : `python tools/world/poser_decors.py`. Les scènes (ferme, verger, ruine, bivouac…) sont dans `tools/world/decors.mjs`, chacune avec sa place, sa pente et ses régions. Relancer la commande retire l'ancienne pose avant de faire la nouvelle. Le volcan n'a aucun décor : pas de terrain assez plat près de la route.
- Pour corriger un endroit sans tout refaire : `tools/world/retouches.py`. Il relève une route avec son sol et ses plantes, ou déplace un petit objet. Les retouches faites sont notées dans `game/assets/world/retouches.json`.
- Dans Godot, `spot_angle_attenuation` plus grand donne un bord de phare plus doux.

## Bilan final (étape 8, 27/12/2026)

Trois passages alternés entre la version de l'étape 0 et la version finale, aux mêmes endroits. Les colonnes du milieu décrivent la version de l'étape 0.

**PC**, 1920 × 1080 :

| Lieu | images/s | 1 % pires (ms) | carte graphique (ms) | dessins | triangles (M) | après | écart |
| --- | --- | --- | --- | --- | --- | --- | --- |
| plaines1 | 93 | 11.9 | 9.1 | 982 | 7.4 | 99 | +7 % |
| ville1 | 97 | 12.0 | 8.0 | 714 | 5.7 | 112 | +16 % |
| plateau1 | 84 | 13.5 | 10.4 | 983 | 10.9 | 93 | +11 % |
| plage1 | 106 | 10.9 | 7.5 | 1099 | 6.7 | 103 | -3 % |
| jungle1 | 85 | 13.3 | 10.1 | 708 | 9.4 | 93 | +9 % |
| course | 82 | 21.6 | 8.3 | 1186 | 10.0 | 96 | +17 % |

moyenne : 90 images/s -> 99, écart médian +10.3 %

**Rendu téléphone sur ce PC**, 1280 × 591, avec les données regroupées `assets/m/tel.vpz` comme dans la version livrée :

| Lieu | images/s | 1 % pires (ms) | carte graphique (ms) | dessins | triangles (M) | après | écart |
| --- | --- | --- | --- | --- | --- | --- | --- |
| plaines1 | 196 | 11.2 | 2.4 | 236 | 1.7 | 204 | +4 % |
| ville1 | 189 | 11.5 | 1.9 | 239 | 1.3 | 192 | +2 % |
| plateau1 | 204 | 10.7 | 2.4 | 196 | 2.1 | 204 | +0 % |
| plage1 | 196 | 11.3 | 2.1 | 260 | 1.2 | 204 | +4 % |
| jungle1 | 208 | 9.9 | 2.6 | 177 | 1.8 | 213 | +2 % |
| course | 130 | 15.4 | 2.2 | 346 | 1.8 | 133 | +3 % |

moyenne : 182 images/s -> 187, écart médian +2.4 %

- La mesure PC date d'avant le dernier allègement, qui ne change que le téléphone.
- Les mesures téléphone des étapes 0 à 7 se faisaient **sans** `tel.vpz` : elles servent à comparer deux étapes, pas à prévoir la version livrée. Pour mesurer comme la version livrée : `python tools/alleger.py tel` d'abord, puis supprimer `game/assets/m`.
- Avec ces données, la version de l'étape 7 perdait 6 % sur téléphone. Corrigé : un seul halo derrière les textes, circulation lointaine calculée une image sur trois, voitures et animaux hors champ non dessinés, mini-carte une image sur deux.
- `tel.vpz` passe de 24,8 à 30,3 Mo : la page iPhone sera un peu plus longue à charger.

**Reste à faire**

- Essayer sur un vrai iPhone : jamais fait.
- Écouter les nouveaux sons de la nature.
- Refaire la page iPhone après la fusion (modèles d'export de Godot nécessaires).
- Raccords de route en dents de scie à la citadelle et à l'observatoire : à reprendre si le monde est régénéré.
- Route du lac et volcan très sombres la nuit ; jungle sombre le jour ; mer cachée depuis certaines routes de la côte ; volcan sans décors ; feu d'artifice plus pâle sur téléphone.
