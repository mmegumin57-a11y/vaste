# VASTE — design et direction artistique

> Titre de travail. Un monde ouvert à conduire, piloter et naviguer. Aucun argent réel dans le jeu.

## 1. Ce que le joueur doit ressentir

1. **Grandeur.** Où qu'on soit, une silhouette colossale coupe l'horizon. Des repères à taille humaine (lampadaires, glissières, voitures) restent au premier plan pour que l'œil mesure l'échelle.
2. **Révélation.** On n'entre jamais dans un biome « par hasard » : passage étroit (tunnel, canyon, sous-bois) → ouverture brutale sur le panorama → nom du lieu qui s'affiche. C'est l'effet Liurnia / Leyndell.
3. **Liberté.** Route, piste, mer, ciel, sous l'eau : tout ce qui se voit s'atteint.
4. **Plaisir de conduire.** Du poids, du transfert de masse, une dérive facile à lancer et gratifiante à tenir.

Anti-objectifs : une map vide, deux biomes qui se ressemblent, une interface chargée, un jeu « sur un rat ». Rato est le pilote, jamais le sujet.

## 2. Direction artistique : réalisme AAA

- **Règle de l'utilisateur (26/12/2026) : rendu propre et réaliste, façon jeu AAA, jamais cartoon.** Matériaux PBR crédibles, échelles réelles, lumière physique, usure et salissures, pas de couleurs criardes ni de formes naïves. Les palettes ci-dessous guident la lumière et les matières, elles ne sont pas des aplats.

- **Un biome = une couleur dominante**, une secondaire, un accent. Deux biomes voisins n'ont jamais la même dominante.
- **Lumière basse.** Le cycle jour/nuit passe plus de temps à l'aube et au crépuscule. Perspective aérienne forte : le lointain se fond dans la couleur du ciel.
- **L'Anneau.** Un anneau planétaire traverse le ciel, pâle le jour, éclatant la nuit. C'est la signature visuelle du jeu, visible de partout.
- **Grandes formes d'abord**, détail ensuite.

| Biome | Dominante / secondaire / accent | Géant visible de loin | Révélation |
|---|---|---|---|
| Plaines d'Émeline (centre) | vert tendre / blé / coquelicot | moulins, garage sur sa colline | point de départ : 360° sur tout le monde |
| Port-Solane, ville (sud) | verre bleuté / pierre chaude / néons rose-cyan | la Flèche, tour de 520 m | grand pont suspendu face au skyline |
| Mer d'Ambre, désert (est) | ambre / terre brûlée / turquoise | les Côtes du Léviathan, squelette de 120 m | canyon étroit qui débouche sur les dunes |
| Couronne Blanche, neige (nord-ouest) | blanc bleuté / violet / rose d'aurore | le pic et son observatoire | col en lacets, au-dessus des nuages |
| Lac Sélène, brume (ouest) | bleu argent / ardoise / or pâle | l'Académie sur son piton | tunnel qui s'ouvre au sommet de la falaise |
| Hautes-Dorées, plateau (nord) | or / rouille / marbre blanc | l'Arbre-Soleil, 450 m, et sa citadelle | rampe entre deux colosses, près de la grande cascade |
| Côte Céladon, plage (sud-est) | turquoise / sable clair / corail | pitons karstiques, phare, arche | corniche au-dessus du lagon |
| Sylve d'Émeraude, jungle (sud-ouest) | vert profond / mousse / orchidée | temple et cascade | tunnel d'arbres et de racines |
| Terres de Cendre, volcan (nord-est) | noir / gris fer / lave | le volcan et son panache | arche d'obsidienne |

## 3. Technique

- **Godot 4.8**, GDScript. PC : rendu Forward+. iPhone : export web, rendu Compatibility.
- **Monde de 8 192 m de côté**, île-continent entourée d'océan. Calculé hors ligne par `tools/world` (relief, érosion, biomes, routes, ville, végétation), stocké en binaire, dessiné par le GPU.
- Terrain en quadtree CDLOD, herbe et foules calculées dans les shaders, arbres lointains en imposteurs, bâtiments instanciés avec façades procédurales.
- Modèles créés par scripts Blender (`tools/blender`), textures et sons synthétisés (`tools/textures`, `tools/audio`). Aucun contenu tiers, sauf la police Inter (OFL) et des HDRI CC0 livrés avec Blender.

## 4. Jeu

- **À pied** : marche, course, saut, nage, plongée, planeur.
- **Véhicules** : voitures, motos, bateaux, avions, hélicoptères, et quelques engins spéciaux.
- **Garage** : hub, accessible en roulant dedans ou par bouton de téléportation. Il mène à : véhicules, personnalisation, invocation, boutique, courses, carte, réglages.
- **Invocation** : 3★ / 4★ / 5★. 10 tirages garantissent un 4★. 5★ : 1 % de base, hausse progressive dès 60, garanti à 80, 50/50 sur la vedette puis garantie. Les doublons font monter le véhicule en rang. Monnaie gagnée uniquement en jouant.
- **Courses** : par type de véhicule et par difficulté, avec adversaires, nitro, chronos et récompenses.
- **Monde vivant** : trafic et piétons avec accidents, animaux, météo par biome, cycle jour/nuit.
- **Ajouts de ma part** : balises de voyage rapide à découvrir, score de dérive et de figures, mode photo, défis quotidiens, GPS sur la route.

## 5. Interface

Esprit iOS : panneaux en verre dépoli, coins très arrondis, police Inter, une seule action principale par écran, animations courtes à ressort. Cibles tactiles d'au moins 44 pt, zones sûres respectées.
