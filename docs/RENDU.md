# Rendu : rendre les structures plus belles, plus détaillées, plus immersives

Demande de Megumin (30/12/2026). Méthode : une couche à la fois, photo avant et après au même endroit, fluidité mesurée, et on garde seulement ce qui se voit.

## Ce que disent les références

- **Trois vidéos données par Megumin** ([course](https://www.instagram.com/reel/DhgcRoUSVi1/), [ville au bord de l'eau](https://www.instagram.com/reel/DhiyxnQRIVQ/), [cabane dans la jungle](https://www.instagram.com/reel/DhPKVtHNrFF/)) : même scène, même caméra, une couche ajoutée à chaque fois. Modèles détaillés, matières réalistes, relief de surface, ombres douces, coins assombris, eau qui reflète, particules, lumière dans la brume, lanternes qui brillent, étalonnage des couleurs. La course ajoute la piste mouillée et la vue du pilote.
- **Elden Ring** : une silhouette lisible de loin, trois plans (devant, milieu, repère au fond), de la brume entre les plans, des tons chauds contre des ruines froides, une échelle qui grandit, et le détail dosé plutôt que mis partout ([Polygon](https://polygon.com/elden-ring-video-game-architecture-book-chapter-5-excerpt), [Automaton](https://automaton-media.com/en/news/this-is-what-it-means-to-be-good-at-art-capcom-veteran-akiman-on-why-elden-rings-environments-stand-out-even-among-higher-fidelity-aaas)).
- **Grand prix d'Abu Dhabi** : départ de jour, arrivée de nuit sous les projecteurs ; toutes les tribunes couvertes de toiles ; un hôtel au-dessus de la piste, sous une coque de verre de 217 m dont chaque nœud s'allume ; port de plaisance ; sortie des stands en tunnel ; freins rouges et étincelles la nuit ([New York Times](https://nytimes.com/2012/11/03/sports/autoracing/03iht-srf1lighting03.html), [Asymptote](https://asymptote.net/projects/yas-marina-and-hotel), [RacingCircuits](https://racingcircuits.info/middle-east/united-arab-emirates/yas-marina.html)).
- **Télésièges** : pylône sur socle de béton, traverse, trains de galets sur balanciers, passerelle et échelle d'entretien, rattrape-câble, câble qui fait une flèche entre les pylônes, pince, suspente, garde-corps, grande poulie et gare couverte à chaque bout ([Wikipédia](https://en.wikipedia.org/wiki/Chairlift), [glossaire](https://daqin-machinery.com/resources/glossary-of-aerial-lift-terms-65702c7ad36e1.html)).
- **Bâtiments** : peu de matières partagées, des arêtes usées, des moulures, puis des salissures sous les appuis et au pied des murs pour casser la répétition ([DevLoot](https://thedevloot.com/blog/trim-sheets-explained-texture-game-environments), [mémoire Theseus](https://theseus.fi/server/api/core/bitstreams/b5d37257-199c-4947-8428-c2df092ba490/content)).
- **GTA 6** : la lumière rebondit (le mur rose teinte l'ombre d'à côté), brume humide qui épaissit au loin, matières mouillées à part ; la nuit, une hiérarchie : façades éclairées, puis fenêtres chaudes, puis rues, jamais tout à la même force ; trottoirs denses ([Leonida Interactive](https://leonidainteractive.com/wiki/guides/rendering-lighting), [Street Story Index](https://streetstoryindex.com/streetlight-studies/gta-vi-after-dark-lighting-and-color-in-official-footage), [designboom](https://designboom.com/technology/gta-vi-vice-city-florida-field-trips-design-streets-miami-architecture-grand-theft-auto)).
- **Courses en monde ouvert** : les joueurs de Forza Horizon regrettent les tribunes vides et les décors qui ne parlent pas de voitures. Ils demandent plus de public, des drones et hélicoptères qui suivent, des fumigènes, de belles voitures garées, des caméras ([discussion](https://reddit.com/r/ForzaHorizon/comments/ths3wp/does_someone_think_that_the_game_does_a_poor_job)).
- **Châteaux** : mur évasé au pied, corbeaux et mâchicoulis sous le chemin de ronde, meurtrières dans les merlons, bandeaux de pierre, traces de coulures ([Stonekeep Atlas](https://stonekeepatlas.com/articles/castle-walls-and-battlements), [défenses](https://stonekeepatlas.com/articles/how-castle-defenses-worked)).

Tout reste inventé : on reprend les principes, jamais un nom, un logo ou un bâtiment réel.

- **Hôtel de verre au-dessus du circuit** : environ 5 000 losanges de verre, chacun avec sa lampe, commandés comme les points d'un écran ; la coque entière devient une image qui bouge ([Arup](https://arup.com/projects/y/yas-hotel), [Architect Magazine](https://architectmagazine.com/awards/al-design-awards/2010-al-design-awards-yas-marina-hotel-abu-dhabi-united-arab-emirates_o)).
- **Façades de jeux** : modeler seulement ce qui accroche la lumière ou fait une ombre, laisser le reste à la matière ; trois tailles de détail : grandes masses, moulures et fenêtres, puis petits éléments vus de près ([Tripo](https://tripo3d.ai/blog/explore/how-to-make-a-building-facade-3d-model), [Level Design Book](https://book.leveldesignbook.com/process/env-art/texturing)).

- **Fenêtres et rez-de-chaussée réels** : l'appui de fenêtre dépasse du mur et jette une ombre ; le creux des fenêtres et les joints donnent l'échelle d'un grand mur ([Architectural Record](https://www.architecturalrecord.com/articles/18222-designing-cleaner-panel-facades-why-exterior-trim-details-matter)). Une boutique ancienne, c'est deux piliers, une corniche au-dessus et le plus de vitre possible entre les deux ([guide des façades de Pittsburgh](https://www.ura.org/media/W1siZiIsIjIwMjYvMDQvMTMvN2t3MjFodDd2cF9VUkFfRmFjYWRlX0Rlc2lnbl9HdWlkZWxpbmVzX0FwcmlsXzIwMjYucGRmIl1d/URA%20Facade%20Design%20Guidelines_April%202026.pdf)).

## Ce qui est fait (30/12/2026)

La matière des bâtiments (`bati.gdshader`) avait déjà salissures, mousse, coulures et neige. Ce qui manquait, c'était des **formes**. Tout passe par quelques fonctions communes : une amélioration profite à tous les châteaux d'un coup.

| Quoi | Où |
| --- | --- |
| Corbeaux, parapet en surplomb, merlons couronnés, meurtrières, pied de mur évasé | `machicoulis`, `merlon`, `profil`, `crenel` (`tools/world/m_lib.mjs`), `rempart` (`tools/world/v3/outils.mjs`) |
| Tours rondes : corbeaux, bandeaux, meurtrières encadrées. Tours gothiques : bandeaux d'étage, vitraux encadrés en relief près du sol | `tower`, `gtower`, `lancettes` (`tools/world/m_lib.mjs`) |
| Télésièges et télécabines : pylônes, galets, passerelles, gares à grande poulie ; les sièges tournent autour de la poulie | `tools/world/v3/remontees.mjs`, `vivant_v3.gd` |
| Grand prix : hélicoptère, drones, fumigènes, flashs, étincelles, lignes de lumière, coque de l'hôtel animée | `grandprix.gd`, `flash.gdshader`, `drones.gdshader`, `ile.mjs`, `bati.gdshader` |
| Nuages sombres la nuit | `ciel.gdshaderinc` |
| Toutes les fenêtres peintes (ville, villages, tours) : appui et linteau en relief, ombre du soleil dans le creux et sous les moulures, calculées par la matière, sans une forme de plus | `osol` et le bloc « relief » de `bati.gdshader` |
| Immeubles de Port-Solane : corniches moulurées, petits blocs sous le toit, pierres d'angle, piliers entre les boutiques, portes d'immeuble, consoles sous les balcons, lucarnes vitrées, cheminées coiffées | `profil`, `corniche`, `harpes`, `shopfront`, `pierre`, `moyen` (`tools/world/batir.mjs`) |

**Refaire Port-Solane** : `python -W ignore tools/world/v3/ville.py`, puis `python -W ignore tools/world/v3/portes.py` (il doit dire « 0 gêne » ; sinon relancer les deux), copier `build/v4/base/ville.vpak` dans `build/v4/origine/`, puis `bash tools/world/v3/tout.sh fin tel`. Le relief ajouté ne tire jamais au hasard : rues, arbres, lampes et enseignes restent au même endroit.

**Limite à surveiller** : `v3.vpak` pèse près de 100 Mo et `ville.vpak` 94 Mo, et GitHub refuse un fichier plus lourd. Ne plus ajouter de relief dans ce paquet sans en retirer ou le couper en deux.

## La suite

Les villages, région par région (portes, toits, cheminées), puis les hôtels du front de mer et les tours du centre, encore simples de près.

## Villages et cité du volcan (V3.9, 01/01/2027)

- **Station de ski** : immeubles et chalets serrés en arc autour du front de neige, comme à [Val d'Isère](https://www.valdisere.com/en/village-guide/heritage-gastronomy-and-architecture) et [Tignes](https://www.alps2alps.com/wiki/resorts/tignes/).
- **Bourg des Lanternes** : auberges de bains le long de l'eau, comme à [Kurokawa](https://www.japan-guide.com/e/e4575.html).
- **Roc-Ardent** : une ville qui vit de la lave, avec dômes, ponts et fonderie.
- **Salles** : un jeu court et différent par lieu, avec trois rangs, jamais deux fois le même.
- **Suite** : autres villages, hôtels du front de mer, tours du centre.
