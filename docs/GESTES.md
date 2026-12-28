# Les gestes de Rato à pied

Depuis le 29/12/2026, Rato ne bouge plus avec des formules : ses gestes viennent de vraies personnes filmées avec des capteurs, ou d'une bibliothèque d'animation libre. Le jeu adapte ensuite les pieds au sol et les mains aux prises.

## D'où viennent les gestes

| Source | Licence | Ce qu'on y prend |
| --- | --- | --- |
| [CMU Graphics Lab Motion Capture Database](http://mocap.cs.cmu.edu) | Libre pour tout usage, commercial compris | marche (35_01), marche rapide (07_12), course (09_01), accroupi (136_09), à quatre pattes (133_02), brasse (125_01), crawl (126_12), haie (127_26), saut (16_03), se relever (140_02, 140_08), échelle (13_33), mur (16_03, 01_12, 01_02, 81_14, 140_02) |
| [Quaternius, Universal Animation Library 1 et 2](https://quaternius.com) | CC0 | attente, sprint, accroupi immobile, sous l'eau, sur place dans l'eau, vol, réception, roulade, glissade assise, bloc de 1 m |

Texte demandé par CMU : « The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217. »

Les fichiers d'origine ne sont pas dans le dépôt : à remettre dans `build/mocap/` pour refaire les gestes. Le jeu lit seulement `game/assets/models/gestes.json`.

## Refaire ou ajouter un geste

`python tools/persos/gestes.py build/mocap/g.png` refait tout et dessine une planche de contrôle. Ajouter des noms à la fin ne dessine que ceux-là. `bvh.py` lit les relevés CMU. Chaque geste est nettoyé : genoux et coudes en charnière, pieds à plat à l'appui, tête droite.

## Dans le jeu

- `gestes.gd` lit et mélange les gestes, et pose un pied ou une main à un endroit précis sans perdre l'allure du geste.
- `allure.gd` choisit le geste selon la vitesse et l'état. `escalade.gd` s'occupe des murs et des échelles, `culbute.gd` du corps qui tombe.
- À la fin de chaque image : aucun membre ne tourne plus vite que 23 rad/s, et un pied ou une main entré dans le décor en ressort (`_degage`).

## Contrôler

`controle.gd` surveille chaque image : articulation au-delà du possible, membre dans un mur ou dans le sol, à-coup. Dans une partie d'essai, ajouter `{"code": "Controle.actif = true"}` au début et `{"code": "Controle.bilan()"}` à la fin. Le bilan dit quoi, combien d'images et à quel moment. Il ne remplace pas l'œil : toujours regarder les images aussi.
