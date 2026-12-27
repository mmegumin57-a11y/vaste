# Journal de la zone Monde

Le plus récent en haut. Pour chaque tâche finie : la date, ce qui change pour le joueur, ce qui a été vérifié (PC, téléphone, images par seconde), et ce qu'il faut savoir pour la suite. Les tâches sont dans [EQUIPE.md](EQUIPE.md).

## 27/12/2026 : étape 8 du plan qualité, contrôle final (Livio)

- **Pour le joueur** : les toits de neige ont du relief, des coulées et quelques bardeaux à nu.
- **Vérifié** : même visite qu'à l'étape 0, 18 points, de jour, de nuit et sous la pluie, sur les deux rendus : 108 captures comparées, pas de régression vue. `verif_obst.py` : aucun trou ; il signale encore le muret des stands du circuit, normal.
- **À savoir** : après la fusion, refaire les données du téléphone avec `python tools/alleger.py`.

## 27/12/2026 : étape 7 du plan qualité, la vie (Livio)

- **Pour le joueur** : des animaux dans chaque région (moutons, chevaux, cerfs, dromadaires, bouquetins, tapirs, cygnes, oiseaux). Ils broutent, marchent et s'enfuient devant les véhicules, sans jamais être touchés. Des dauphins sautent au large le jour. Feu d'artifice près de la grande roue et de Port-Solane vers 22 h.
- **Fait** : `tools/blender/faune.py` (formes), `faune.gd`, `faune.gdshader`, `evenements.gd`, `feu.gdshader`. Sons de la nature par `tools/son/nature.py` : cris, cigales, grenouilles, chouette, cloches de Val-Clair, de Haut-Blé, de l'Académie et de la citadelle.
- **Vérifié** : captures de jour sur les deux rendus, de nuit et sous la pluie sur PC ; fuite des moutons et envol des goélands devant une voiture. Trois passages alternés avec l'étape 6 : PC 98 et 98 images par seconde, rendu téléphone 196 puis 190.
- **À savoir** : personne n'a encore écouté les nouveaux sons. Feu d'artifice plus pâle sur téléphone. Pas essayé sur un vrai iPhone.

## 27/12/2026 : étape 6 du plan qualité, les régions (Livio)

- **Pour le joueur** : chaque région a sa couleur de sol, de roche, de feuillage et d'air. La Côte Céladon a du sable et des oyats au lieu d'une prairie, le lac a des roseaux et des parois moussues, la falaise des Hautes-Dorées est couleur miel, la jungle est plus verte. Les passages sont fondus sur une centaine de mètres. Sous la pluie, les montagnes gardent leur relief.
- **Vérifié** : passages alternés avec l'étape 5. PC : 101 et 100 images par seconde. Rendu téléphone : 202 et 189 à la première série, 185 et 188 à la seconde, avec le même temps de carte graphique. Les 17 courses finissent. Captures regardées de jour sur les deux rendus, sous la pluie et de nuit sur PC. Pas essayé sur un vrai iPhone.
- **Données** : nouveau `regions.bin` (2 Mo), et deux bits ajoutés dans `cover.bin` pour les oyats et les roseaux.
- **Reste** : la route du lac et celle du volcan sont très sombres la nuit.

## 27/12/2026 : étape 5b du plan qualité, décors de la campagne (Livio)

- **Pour le joueur** : 310 petits décors le long des routes qui étaient vides. Plaines : fermes, vergers, champs, pâturages, haltes. Désert : ruines, colonnes, bivouacs, maisons de terre. Côte : villas, cabanes de pêcheur. Plateau doré : kiosques, potagers. Jungle : huttes, stèles, campements. Neige : refuges.
- **Vérifié** : trois passages alternés avec l'étape 4, étape 5a comprise : PC 102 et 102 images par seconde, rendu téléphone 195 et 193 (jungle : 238 et 227). Les 17 courses finissent, aucun décor sur une route. Captures regardées sur les deux rendus. Pas essayé sur un vrai iPhone.
- **Données** : nouveau paquet `decors.vpak` (15 Mo) ; `trees.bin`, `veg_far.bin`, `canopee.bin`, `lamps.bin` et `lampmap.png` retouchés. Routes et relief inchangés.

## 27/12/2026 : étape 5a du plan qualité, bâtiments de Port-Solane (Livio)

- **Pour le joueur** : les rues ne sont plus de longs murs identiques. Enduits de couleur, volets, balcons, rez-de-chaussée habités, hauteurs et toits variés, tours rondes ou à toit en pente, hôtels en gradins, maisons avec haie, piscine ou clôture, hangars à toit en dents de scie. Les barres de néon vides sont devenues de vraies enseignes.
- **Vérifié** : trois passages alternés avec l'étape 4, PC 100 → 101 images par seconde, rendu téléphone 195 → 194. Les 17 courses finissent. Captures de jour sur PC et de nuit en rendu téléphone. Pas essayé sur un vrai iPhone.
- **Données refaites** : `ville.vpak` (46 → 74 Mo, environ 10 Mo une fois compressé par git), `ville.json`, `lamps.bin`, `lampmap.png`, `trees.bin`, `veg_far.bin`, `canopee.bin`, avec `python tools/world/poser_ville.py`. Les rues, les routes et le relief ne changent pas.

## 27/12/2026 : étape 2 du plan qualité, fluidité (Livio)

- **Pour le joueur** : le jeu est plus fluide sur PC, surtout en ville et en course, sans changement visible de l'image.
- **Fait** : ombres des bâtiments, rochers et arbres beaucoup plus légères ; ombres de l'herbe limitées aux 6 premiers mètres ; herbe et arbres préparés en plusieurs images au lieu d'un bloc.
- **Vérifié** : PC, 100 images par seconde en moyenne au départ, 113 maintenant. En course, 66 puis 93, et les pires images passent de 35 à 15 ms. Rendu téléphone : pas de différence mesurable sur ce PC (252 et 253 en alternant les deux versions). Pas essayé sur un vrai iPhone. Les 17 courses finissent. Captures avant et après regardées sur PC et en rendu téléphone.

## 27/12/2026 : étape 1 du plan qualité, bugs du monde (Livio)

- **Pour le joueur** : les rochers sont couchés sur les pentes et ne flottent plus. La route de l'Académie arrive au niveau de la place, sans marche. Les lampadaires de la citadelle ne sont plus sur la chaussée. Le pied des parois rocheuses n'est plus en dents de scie.
- **Vérifié** : captures avant et après sur PC ; en rendu téléphone, seulement la paroi de la jungle. Les 17 courses finissent, pas de perte d'images par seconde.
- **À savoir** : données retouchées par `tools/world/retouches.py`, sans régénérer le monde. `build_world.sh` donne d'autres routes sur ce PC, voir [plan_qualite.md](plan_qualite.md). Restent deux raccords de route en dents de scie (citadelle, observatoire).
