# Donner envie d'explorer (branche `exploration`, 29/12/2026)

Demande de Megumin : remplir les vides de façon cohérente, rendre chaque grand lieu vivant et utile, récompenser l'exploration, ne plus avoir de défaut.

## Mesure de départ

`python tools/world/vides_carte.py` : 68 % des terres étaient à plus de 100 m de toute construction, 53 % à plus de 150 m, 23 % à plus de 300 m. Les plus grands trous : les îles du large, les montagnes autour du Val, les Landes, la côte de la Sylve.

## Ce que dit la recherche

| Idée | Source | Règle retenue |
| --- | --- | --- |
| Dans une vraie station, logements, commerces, pistes et remontées se rejoignent au « front de neige » ; le cœur est piéton, les voitures restent au bord | [Avoriaz](https://www.avoriaz.com/en/discover/the-resort/pedestrian-resort/), [Alti-mag](https://www.alti-mag.com/alti-guide/comprendre-les-stations-de-ski-integrees) | Cimeblanche : grande place piétonne entre la patinoire et la télécabine, parking dehors |
| Un village de bains tient en une rue d'eau : auberges de bois hautes des deux côtés, passerelles, lampes allumées au couchant | [Ginzan Onsen](https://www.tokyoweekender.com/location/ginzan-onsen/) | Val des Pétales : un bourg le long d'un canal, pas des maisons éparpillées |
| Une cité se visite en couches : ville basse des métiers, remparts, château | [Carcassonne](https://www.audetourisme.com/en/see-and-do/not-to-be-missed/the-cite-of-carcassonne/) | Arbre-Soleil et Citadelle : une chose à faire par niveau |
| La curiosité mène mieux qu'une liste d'icônes | [Inverse](https://www.inverse.com/gaming/elden-ring-killed-the-map-game-good-riddance) | Un lieu n'apparaît sur la carte qu'une fois trouvé, ou vu depuis une longue-vue |
| Plusieurs sortes de curiosité, plusieurs sortes de récompense | [Runevision](https://blog.runevision.com/2021/02/designing-for-sense-of-mystery-and.html) | Coffres, longues-vues, balades, collections par grand lieu |
| Chaque route nouvelle, chaque point de vue fait progresser l'explorateur | [Forza Horizon 4](https://www.trueachievements.com/game/Forza-Horizon-4/walkthrough/3) | Rang d'explorateur et pourcentage par région |

## Règle de Megumin (29/12) : une vraie belle structure plutôt que plein de petites

Au premier essai, 183 petits décors remplissaient les vides : refusé. Il en reste 22, tous différents, à plus de 1 100 m les uns des autres. Les grands vides ont reçu douze monuments à la place.

| Ce que font les bons mondes ouverts | Source | Ici |
| --- | --- | --- |
| Peu de lieux, mais chacun unique et utile ; le vide entre eux est voulu | [PCGamesN](https://www.pcgamesn.com/elden-ring/open-world-lessons), [PC Gamer](https://www.pcgamer.com/size-isnt-everything-in-open-world-games) | Douze monuments, douze silhouettes |
| De grands repères visibles de loin attirent, le relief cache puis dévoile | [Kotaku](https://kotaku.com/breath-of-the-wilds-biggest-design-secret-lots-of-tria-1819113140), [GMTK](https://gmtk.substack.com/p/how-nintendo-solved-zeldas-open-world) | Butte, cratère, clairière, allée dans l'axe |
| On ne répète pas le même genre de lieu | [Règle de diversité](https://medium.com/my-games-company/how-to-make-an-exciting-open-world-the-pois-diversity-rule-90de6d748eac), [Game Developer](https://www.gamedeveloper.com/blogs/how-elden-ring-succeeds-by-ignoring-20-years-of-open-world-design) | Un phare, un mont, un port d'épaves, un château, des arènes, une bibliothèque, des jardins, une citadelle, un temple, un anneau, un monastère, un palais |

### Un monument n'est jamais « posé »

1. **Le terrain d'abord** : `tools/world/v3/grands.json` donne le centre, la hauteur, l'axe, l'allée, les douves. `socles.py` modèle le sol (étape `socles` de `tout.sh`), sans toucher aux routes ni aux lieux voisins. Il repart toujours du relief d'origine : on peut le relancer.
2. **L'arrivée** (`abords.mjs`) : une porte, une allée bordée, un hameau, un port, des jardins ou un lac selon le lieu. Les arbres sont ôtés dans l'axe.
3. **Le monument** (`grands.mjs`) : on y entre, on y monte, il y a une longue-vue, deux coffres au moins.
4. **Les détails** (`orner.mjs`) : corniches, fenêtres encadrées, pilastres, balustrades, lucarnes, statues. La pierre y est taillée (graine 247), jamais en tas de cailloux.

## Règle de pose

Un lieu répond à : qui l'a construit, pourquoi ici, qu'y fait-on. Il utilise les matières de sa région. Deux lieux du même genre ne sont jamais voisins.
