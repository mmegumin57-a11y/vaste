# Journal de la zone Monde

Le plus récent en haut. Pour chaque tâche finie : la date, ce qui change pour le joueur, ce qui a été vérifié (PC, téléphone, images par seconde), et ce qu'il faut savoir pour la suite. Les tâches sont dans [EQUIPE.md](EQUIPE.md).

## 27/12/2026 : étape 2 du plan qualité, fluidité (Livio)

- **Pour le joueur** : le jeu est plus fluide sur PC, surtout en ville et en course, sans changement visible de l'image.
- **Fait** : ombres des bâtiments, rochers et arbres beaucoup plus légères ; ombres de l'herbe limitées aux 6 premiers mètres ; herbe et arbres préparés en plusieurs images au lieu d'un bloc.
- **Vérifié** : PC, 100 images par seconde en moyenne au départ, 113 maintenant. En course, 66 puis 93, et les pires images passent de 35 à 15 ms. Rendu téléphone : pas de différence mesurable sur ce PC (252 et 253 en alternant les deux versions). Pas essayé sur un vrai iPhone. Les 17 courses finissent. Captures avant et après regardées sur PC et en rendu téléphone.

## 27/12/2026 : étape 1 du plan qualité, bugs du monde (Livio)

- **Pour le joueur** : les rochers sont couchés sur les pentes et ne flottent plus. La route de l'Académie arrive au niveau de la place, sans marche. Les lampadaires de la citadelle ne sont plus sur la chaussée. Le pied des parois rocheuses n'est plus en dents de scie.
- **Vérifié** : captures avant et après sur PC ; en rendu téléphone, seulement la paroi de la jungle. Les 17 courses finissent, pas de perte d'images par seconde.
- **À savoir** : données retouchées par `tools/world/retouches.py`, sans régénérer le monde. `build_world.sh` donne d'autres routes sur ce PC, voir [plan_qualite.md](plan_qualite.md). Restent deux raccords de route en dents de scie (citadelle, observatoire).
