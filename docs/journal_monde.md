# Journal de la zone Monde

Le plus récent en haut. Pour chaque tâche finie : la date, ce qui change pour le joueur, ce qui a été vérifié (PC, téléphone, images par seconde), et ce qu'il faut savoir pour la suite. Les tâches sont dans [EQUIPE.md](EQUIPE.md).

## 01/01/2027 : réunion de la V3.9 avec le travail de Livio (Megumin)

- **Réuni** : villages, salles et carte V3.9 avec les 66 changements de `main` (passants réalistes, adversaires, tenues de Rato, mini-carte, sons, menus « Grand prix », entretien, meubles solides).
- **Refait pour la nouvelle carte** : meubles solides et bancs (`mobilier.py`, 1 677 bancs), lave (`lave.py` connaît aussi les nouveaux lacs : une voiture s'y enfonce, comme dans le cratère).
- **Passants** : version de Livio gardée, plus `_pret_zone` (un groupe peut entourer une fontaine).
- **Réparé** : la route de l'Observatoire butait sur un mur de 3 m. Elle arrive maintenant sur l'esplanade par une chaussée de pierre. Contrôle ajouté : `verif_murs_bout.py` ; aucune autre route dans ce cas sur 248 bouts.
- **Touché dans la zone de Livio** : `lave.gd`, `foule.gd`, `mobilier.py` et `lave.py`, à relire.
- **Vérifié** : 0 défaut grave, 2 gênants, 3 légers ; 492 km en voiture ; 73 portes accessibles ; 21 courses sur 21 ; villages et huit salles regardés sur PC, villages aussi en rendu du téléphone ; version PC fabriquée et lancée.
- **Fluidité** : 124 à 209 images par seconde sur PC dans les nouveaux quartiers.

## 01/01/2027 : vrais villages, cité du volcan et huit salles où l'on joue, version V3.9 (Megumin)

- **Pour le joueur** :
  - **Beaucoup moins de fermes et de rizières** : 7 hameaux sur 14 ôtés, champs limités, 165 rizières au lieu de 1 210, seulement là où elles ont leur place.
  - **Val-Cimes** : vraie station de ski (Grande Rue en arc de cercle, front de neige, Grand Hôtel), inspirée de Tignes et de Val d'Isère.
  - **Bourg des Lanternes** : auberges de bains serrées le long du canal, quai des Saules, pièces trop basses relevées.
  - **Roc-Ardent** : cité de fondeurs en dômes de pierre et de cuivre, lacs de lave, Grande Forge.
  - **Huit grandes salles avec un jeu**, rangs bronze, argent, or : forge, curling, service du thé, énigmes, gobelets, étoiles, tir à l'arc, cloches. Écran de chargement avec le nom du lieu.
  - **Routes** : plus aucun bout de route sans but ; cinq pistes finissent sur un belvédère.
  - **Réparé** : escalier de l'opéra, tapis rouge et roue du casino.
- **Contrôles ajoutés** : `verif_portes.py`, `verif_bouts.py`, `verif_sinon.py`.
- **Vérifié** : 0 défaut grave, 2 gênants, 3 légers ; 492 km de routes en voiture, 1 secousse ; 73 portes sur 73 accessibles ; 21 courses sur 21 ; les huit jeux joués jusqu'au bout sur PC, et ouverts en rendu du téléphone.
- **Fluidité** : 116 à 217 images par seconde sur PC dans les nouveaux quartiers (`tools/jeux/perf_quartiers.json`).
- **Reste à faire** : raccord de la Route des Moulins en (1002, 81, 49), marche de 24 cm ; petit rebord en haut des belvédères de Sélène et des Bergers. Rien d'essayé sur un vrai iPhone, `Vaste - iPhone` n'est pas refait.

## 30/12/2026 : immeubles de Port-Solane en relief, version V3.8 (Megumin)

- **Pour le joueur** :
  - **Fenêtres** : appui et linteau en relief, ombre du soleil dans le creux, partout où il y a des façades (ville, tours, villages), sur PC et sur téléphone.
  - **Immeubles** : corniches moulurées, pierres d'angle aux coins de rue, consoles sous les longs balcons, lucarnes avec une vraie fenêtre, cheminées coiffées.
  - **Rez-de-chaussée** : piliers entre les boutiques, 138 portes d'immeuble (jambages, deux vantaux, imposte vitrée, une marche).
- Rues, arbres, lampes, enseignes et échelles : inchangés, vérifié à l'octet près. Aucune corniche ne dépasse plus que l'ancien bandeau.
- **Contrôle ajouté** : `tools/world/v3/portes.py` compare chaque porte et chaque pilier avec tous les objets de la carte. 12 portes et 198 piliers gênaient quelque chose : déplacés ou retirés, 0 gêne à la fin.
- **Vérifié** : contrôle complet, 0 défaut grave, gênant ou léger ; 486 km de routes en voiture sans défaut ; 21 courses sur 21 ; 19 vues de la ville de jour et de nuit, 6 vues de près sur PC et en rendu du téléphone.
- **Fluidité** : 0 à 0,5 ms de plus par image que la V3.7 dans quatre rues (`tools/jeux/perf_ville.json`). Mesuré pendant qu'une autre partie tournait sur le même PC : les chiffres bruts (50 à 75 images par seconde) sont à refaire au calme.
- **Reste à faire** : hôtels du front de mer, tours du centre et villages ont les fenêtres en relief, mais pas encore de nouvelles formes. `ville.vpak` pèse 94 Mo (GitHub refuse au-delà de 100). `Vaste - iPhone` n'est pas refait.

## 30/12/2026 : carte nettoyée, châteaux, télésièges et grand prix plus beaux, version V3.7 (Megumin)

- **Pour le joueur** :
  - **Carte nettoyée** : murs invisibles et restes d'anciens objets effacés, panneaux de virage retournés vers la route, plantes ôtées des murs et des dalles, épaves posées sur des plages, arbres de près revenus au sud et à l'est de la carte (ils n'y apparaissaient pas).
  - **Châteaux et remparts** : corbeaux, parapet en surplomb, meurtrières, pied de mur évasé, bandeaux, vitraux encadrés en relief.
  - **Télésièges et télécabines** refaits : pylônes à galets, passerelles, gares à grande poulie. Les sièges tournent autour de la poulie au lieu de sauter d'un côté à l'autre.
  - **Grand prix de Nacre** : hélicoptère de la télévision, ballet de drones, fumigènes et flashs dans les tribunes, étincelles, lignes de lumière, hôtel dont la coque s'anime.
  - **Nuit** : les nuages étaient presque blancs, ils sont sombres.
- Références et suite : [RENDU.md](RENDU.md).
- **Contrôles ajoutés** : `verif_detail.py`, `verif_invisible.py`. `nettoyer.py` passe à la fin de `tout.sh fin`, à partir des originaux de `build/v4/origine`.
- **Erreur corrigée en route** : le nettoyage avançait les surfaces confondues au lieu de les reculer, et recommençait à chaque passage sur les routes.
- **Vérifié** : contrôle complet, 0 défaut grave, gênant ou léger ; 21 courses sur 21 ; 32 lieux regardés à hauteur de joueur de jour et de nuit sur PC, 16 de jour et 16 de nuit en rendu du téléphone.
- **Ce que le contrôle ne garantit pas** : environ 2 000 petites surfaces encore confondues peuvent scintiller. Les autres nombres de `verif_detail.py` (arbres en l'air ou enterrés, passants) sont des listes à trier, pas des défauts confirmés.
- **Fluidité** : 100 images par seconde ou plus sur PC aux endroits les plus lourds (Delta, sud de la jungle), hors blocages. Des blocages d'une demi-seconde apparaissent pendant les mesures, écran éteint ; la V3.6 a les mêmes au même moment. À remesurer écran allumé. Rien d'essayé sur un vrai iPhone, et `Vaste - iPhone` n'est pas refait.
- **À savoir** : `v3.vpak` pèse près de 100 Mo, la limite de GitHub.

## 29/12/2026 : exploration et douze grands monuments, version V3.6 (Megumin)

- **Pour le joueur** :
  - **Exploration récompensée** : lieux à découvrir, coffres, longues-vues et balades à bord, enregistrés dans la partie. Tout est dans [EXPLORATION.md](EXPLORATION.md).
  - **Douze monuments**, un par grande zone vide, chacun avec son terrain modelé, son allée d'arrivée et ses abords : phare, mont, épaves, château, arènes, bibliothèque, jardins, citadelle d'obsidienne, temple, anneau, monastère, lotus.
  - **Cimeblanche** agrandi (grand-place, rue des Guides, hauts du village, sentier de glace) et **Bourg des Lanternes** au Val des Pétales, avec boutiques, passants et marché flottant.
  - **Peu de petits décors** : 22 petits lieux seulement, tous différents. Règle à garder : une belle structure plutôt que plein de petites.
- **Corrigé en testant** : tentes et coffres posés sous l'eau, tonneaux qui flottaient, cloche sans attache, sapins au milieu d'une rue, monastère bâti sur la piste bleue (la course Schuss ne finissait plus).
- **Contrôles ajoutés** à `tout_verifier.sh` : `verif_noye.py` (rien sous l'eau) et `verif_obst.py traces` (rien de bâti sur une piste de ski ou une course). `socles.py` refuse un monument posé sur une piste.
- **À savoir** : le phare, les épaves et le mont n'ont pas de route : on y va en bateau, par les airs ou à pied. `grands.vpak` pèse environ 55 Mo.
- **Touché dans la zone de Livio** : `hud.gd`. Sur téléphone, l'annonce d'un lieu passait sous les boutons et sur la mini-carte ; le texte passe maintenant à la ligne.
- **Vérifié** : contrôle complet de la carte à zéro (486 km de routes parcourus), 21 courses sur 21, balades, coffres et arrivées regardés en photo de jour et de nuit.
- **Fluidité** (quatorze lieux) : 126 images par seconde au moins sur PC, 177 au moins en rendu du téléphone sur ce PC. Jamais essayé sur un vrai iPhone.

## 29/12/2026 : réunion avec le travail de Livio (Megumin)

- **Réuni** : le monde de 12 km (V3.4) avec la conduite selon le sol, les accidents, le feu, les tonneaux, les sons enregistrés, la caméra et les motos de Livio, puis ses bateaux, avions et hélicoptères (vent, pannes, amarrage).
- **Six fichiers touchés des deux côtés** : `effets.gd`, `foule.gd`, `sons.gd`, `bouffee.gdshader`, `foule.gdshader`, `CLAUDE.md`. Les deux apports sont gardés.
- **Corrigé dans `sols.gd` (zone de Livio)** : l'adhérence était calculée pour la carte de 8 km. Elle suit maintenant celle de 12 km (`DEMI`, `COTE`, `NB`). Les Rizières de Céladon comptent comme de l'herbe, plus comme du sable.
- **À savoir** : si le contour des rizières change dans `terres.json`, changer aussi `RIZ` dans `sols.gd`. `tools/jeux/sols_carte.json` dit la nature du sol en dix endroits et sur toutes les routes.
- **À surveiller** : dans un lot de 21 courses lancées ensemble, `couronne` n'a pas donné de résultat une fois, cause non trouvée. Ensuite : terminée 3 fois sur 3 seule, puis 21 sur 21 dans un nouveau lot.
- **Fait avant l'ajout des bateaux et avions, pas refait après** : contrôle complet de la carte, mesure de fluidité et photos. Refaits après : scripts, essais d'air, d'eau et d'avaries, 21 courses.
- **Vérifié sur le jeu réuni** : 21 courses sur 21, contrôle de la carte à zéro, essais de route, d'avion, de bateau, de dérapage, de moto, de feu et de tonneaux. Feu et choc en ville regardés en photo sur PC, choc de nuit en rendu du téléphone.
- **Fluidité** : PC de 86 à 204 images par seconde en dix lieux ; rendu du téléphone sur PC de 180 à 261 en huit lieux. Version V3.5 lancée et regardée.

## 29/12/2026 : monde de 12 km et étape 3, version V3.4 (Megumin)

- **Pour le joueur** :
  - **Carte** : 12 km de côté au lieu de 8, avec six terres nouvelles (Val des Pétales, Champs de Cendre, Désert de Sel, Rizières de Céladon, Delta de la Sylve, Landes d'Argent).
  - **Port-Solane** : casino géant (monnaie du jeu seulement), musée, opéra, rues commerçantes, grand stade aux étoiles lumineuses.
  - **Intérieurs** : on entre dans une salle à part quand il y a quelque chose à y faire. Les cafés et les stations sont ouverts sur la rue. Les autres bâtiments ont une façade, sans porte.
  - **Routes** : arrivées de ville, stations-service et haltes, au style de chaque région.
  - **Montagne** : piste de bobsleigh, tremplin, village de glace et thermes.
  - **Saisons** : printemps, été, automne, hiver, réglables dans le menu Monde.
  - **Vie autour du joueur** (`alentours.gd`) : vols d'oiseaux, chauves-souris la nuit, papillons, buissons qui roulent dans le désert.
  - **Vie** : huit animaux refaits, 147 troupeaux, promeneurs et joggeurs sur les chemins, parfois avec un chien. Mesuré de jour en 44 endroits : quelque chose bouge partout.
  - **Ciel** : arc-en-ciel après la pluie, étoiles filantes, lanternes, tourbillons de sable, gerbes de lave.
  - **Boutiques** : 69 commerces sur 112 s'ouvrent dans le quartier test (61 %).
- **Défaut signalé par Megumin** : le parvis du stade recouvrait 15 des 18 mètres de la Corniche. Le contrôle ne connaissait pas les rues de la ville. Deux contrôles ajoutés : `verif_rues.py` et `verif_chevauche.py`.
- **Trouvé ensuite et corrigé** : portique du Val et piliers du casino sur la chaussée, poteau de 12 m au milieu d'un carrefour, deux maisons coupées par une tour, deux cubes de verre sur la place de l'Académie, sable en zigzag au bord des bretelles, rizières couleur sable, Val trop sombre à l'ombre en plein jour.
- **Vérifié** : contrôle complet à zéro ; 486 km de routes sans défaut ; 21 courses sur 21 terminées ; photos de toute la carte, routes de jour (PC) et de nuit (rendu du téléphone), 32 lieux à hauteur de joueur de jour et de nuit (PC). V3.4 lancée et regardée.
- **Fluidité, dix lieux** : PC de 82 (jungle) à 192 images par seconde. Rendu du téléphone sur PC, huit lieux mesurés : 179 à 262. Version web pas remesurée. Jamais essayé sur un vrai iPhone.
- **Reste** : feuillages du téléphone encore pointillés (A11) ; `Vaste - iPhone` pas refait.
- **Pour Livio** : fichiers de sa zone touchés : `hud.gd`, `pose.gd`, `sons.gd`, `menu.gd`, `garage.gd`, `effets.gd`, `courses.gd`, et le chef d'orchestre `jeu.gd`. À relire ensemble avant la fusion.

## 29/12/2026 : étape 2 « Un monde vivant » (Megumin)

- **Pour le joueur** :
  - **Neige** : la Couronne Blanche a sept sommets reconnaissables, un glacier avec sa Nef bleue, et la route du Grand Vent (1,6 km, de 622 à 725 m d'altitude, lacets, congères, verglas, balises). Un chasse-neige y passe. Dans la tempête, les barrières du col se ferment et les voitures font la queue.
  - **Citadelle** : ville basse avec quartiers et marchés, douves, pont-levis, salle du trône, bibliothèque, crypte, jardins, camp et tournoi.
  - **Désert** : Sérak, une cité creusée dans la falaise, avec ses rues abritées, ses toiles et ses puits.
  - **Circuit de Nacre** : drapeaux, postes de commissaires, tribunes pleines, survol des avions et feu d'artifice pendant le Grand Prix.
  - **Port-Solane** : marché de nuit, toits aménagés (jardins, terrasses, piscines), trottoirs meublés (étals, bistros, abribus, vélos).
  - **Cinq villages** refaits, chacun avec son plan et ses matériaux, et des hameaux qui ont chacun leur métier.
  - **Un lieu géant par région** : Ombreval (cité dans l'arbre), Forges Noires, Grand Aqueduc.
  - **Petites structures** : 26 variantes choisies selon la région, au lieu des mêmes copies.
  - **Forêts** : âges et espèces mélangés, arbres morts, troncs tombés, souches, champignons. Chaque espèce bouge à sa façon dans le vent.
  - **Son** : murmure de voix dans les marchés et les rues animées. Personne ne l'a encore écouté.
  - **Port** : les remorques à quai ont de vraies roues, des essieux, des béquilles et un groupe froid, au lieu d'un cube.
- **Pour Livio, dans sa zone** : `vehicule.gd` (une ligne : l'adhérence baisse sur le verglas), `courses.gd`, `main.gd`, `evenements.gd` (ambiance du Grand Prix, plus de spectateurs au bord de la piste de Nacre), `trafic.gd` (file d'attente au col), `sons.gd` (murmure).
- **Défauts trouvés et corrigés par le contrôle** : une maison dans la rivière, une tour d'église sur la route de la côte, un vieux panneau au milieu d'un carrefour, une centaine d'anciennes maisons coupées dont il restait des morceaux en l'air, des cordes à linge et des guirlandes qui ne tenaient à rien, des arches dont une pierre flottait.
- **Outils** : `debris.py` ôte les anciennes maisons en entier. `ancrer()` (`rues.mjs`) prolonge chaque corde jusqu'au mur ou lui plante un mât. `verif_pose.py` et `verif_riviere.py` connaissent la matière « tissu ». `terre_murs.py` regarde toutes les routes avant de relever la terre au bord d'un sentier : une bosse coupait la route du col.
- **Trouvé en regardant les photos, puis corrigé** : l'érosion vidait la montagne par le bord de sa fenêtre et laissait des crevasses droites, jusqu'à 380 m de profondeur, loin des routes ; des tables d'auberge flottaient à la hauteur du plancher ; des spectateurs se tenaient sur la piste du Grand Prix ; les cadrans des beffrois et les cinémas de toit étaient de simples ronds et rectangles blancs. `verif_droites.py` fait maintenant partie de `tout_verifier.sh`.
- **Vérifié** : contrôle complet à zéro (0 grave, 0 gênant, 0 léger), 367 km de routes parcourus sans défaut, 21 courses sur 21 terminées. Photos de toute la carte de jour, puis au volant de jour (PC) et de nuit (rendu du téléphone).
- **Fluidité**, en alternant avec l'étape 1 : PC 98 à 184 images par seconde, les 1 % d'images les plus lentes restent sous 12 ms. Le temps de carte graphique monte surtout dans trois lieux très remplis : place de Port-Solane +37 %, Grand Vent +48 %, Citadelle +32 % ; ailleurs, −7 à +15 %. Rendu du téléphone sur PC : 202 à 285. Version web avec la petite puce graphique : 66 images par seconde (68 à l'étape 1). Données de carte du téléphone : 91 Mo contre 61.
- **Reste à faire** : A9, les régions ont chacune un lieu géant mais leur taille n'a pas changé ; A11, les feuillages du téléphone sont encore pointillés.
- **À savoir** : pas essayé sur un vrai iPhone. Le murmure des marchés n'a été écouté par personne.

## 29/12/2026 : étape 1 « Les bases » (Megumin)

- **Pour le joueur** : le Grand Prix de Nacre se court en monoplace, sur un circuit nettoyé (murs, bordures, tribunes, stands, vibreurs). Une autoroute de 21 km fait le tour de la carte, avec échangeurs, tunnels, viaducs, péages et aires de repos, et on fait le grand tour sans la quitter, au milieu du trafic. Chaque village a au moins deux accès. Trois pistes ou plus par région : bosses, gués dans le lac, ponts et clôtures de bois. Le GPS connaît toutes les routes. La rivière coule enfin librement : quatre digues de terre, deux maisons, un camping et deux vaches étaient dedans.
- **Rendu** : ciel, mer, roche et bâtiments retravaillés ; sur téléphone, les montagnes font de l'ombre au-delà de la portée des ombres.
- **Vérifié** : trois contrôles complets de la carte livrée. Au départ : 5 défauts graves, 476 gênants, 511 légers. Un premier contrôle affichait zéro à tort : cinq vérifications s'étaient arrêtées faute de mémoire. `bilan.py` refuse maintenant un contrôle incomplet, et `tout_verifier.sh` relance ce qui s'est arrêté. Le suivant, complet, a trouvé une marche de 8 m au bout d'un pont de la piste des plaines : les ponts vont désormais jusqu'à la terre ferme. Un autre, avec `verif_droites.py`, a trouvé des murs de terre droits au bord de cinq petites routes : les talus rejoignent maintenant la pente. Le dernier contrôle est complet et à zéro ([DEFAUTS_CARTE.md](DEFAUTS_CARTE.md)). Sur cette carte finale : 364 km parcourus par la voiture d'essai, 21 courses terminées, circulation regardée en 12 endroits (aucune voiture bloquée), physique inchangée, guidage essayé.
- **Fluidité (G5)**, en alternant avec la V3.2 : PC +2,8 % de temps de carte graphique, 133 à 234 images par seconde. Rendu téléphone : environ +4 %, images par seconde inchangées. Mémoire des textures : 679 Mo contre 674 (PC), 392 contre 385 (téléphone). Données du téléphone : 61 Mo. Version iPhone jouée dans un navigateur, avec la petite puce graphique du PC : 68 images par seconde.
- **Pour Livio, dans sa zone** : quatre lignes dans `effets.gd`, pour les gerbes d'eau des roues dans un gué. D1 à D5 restent à faire de son côté.
- **Réuni avec `main`** (demandes 22 à 25 de Livio, le nouveau Rato) : un conflit, dans `perso.gdshader`, les deux ajouts sont gardés (ombre des montagnes et lumière de l'habitacle). Rejoué ensuite : `rato_marche`, `nav_depart`, PC et rendu du téléphone, et quatre courses.
- **À savoir** : pas essayé sur un vrai iPhone. Carte livrée produite sur le PC de Jules (`build/v3`).

## 28/12/2026 : travail de Livio réuni, voiture qui file droit (Jules)

- **Pour le joueur** : les cinq engins insolites de Livio et ses nouveaux dérapages sur la carte corrigée. En ligne droite, la voiture ne zigzague plus après un petit coup de volant. Après un gros choc, la direction tire un instant puis revient droite toute seule. Sur une route penchée, la voiture glisse moins vers le bas.
- **Fait** : `origin/main` (demandes 17 et 18) et la branche `feuille-de-route` réunis dans `carte-et-engins`. Cinq conflits (`CLAUDE.md`, `README.md`, `camjeu.gd`, `hud.gd`, `jeu.gd`) : les ajouts des deux côtés sont gardés.
- **Pour Livio, dans sa zone** : à la demande de Jules, trois lignes changées dans `_route` et `_m_physics_process` de `vehicule.gd`, et `CAP_DOUX` ajouté dans `conduite.gd`. L'aide au contre-braquage est plus douce sous 4° d'angle à grande vitesse, et inchangée au-dessus de 11°. `tire` (direction faussée) s'efface en 2 s au plus après un choc.
- **Vérifié** : nouvel essai `bash tools/essai.sh droit:mistral,brutus` (volant lâché, coup de volant, route penchée, choc). À 200 km/h, après un coup de volant : 1 ou 2 va-et-vient au lieu de 7 à 9 (Mistral, Brutus, Solane, Nomade ; l'Aurion et la Monoplace atteignent le bord de la piste d'essai, où l'herbe est plus basse). Quatre secondes après un gros choc : 0° d'écart, au lieu de 18 à 44° de déviation. Dérapages, freinage et accélérations comparés avant et après : presque identiques, 1 à 6 % d'adhérence en moins en virage pour la plupart des voitures. Les 21 courses se terminent.
- **À savoir** : pas essayé sur un vrai iPhone, ni à la manette.

## 28/12/2026 : contrôle complet de la carte V3 (Jules)

- **Pour le joueur** : des routes et des décors plus propres partout. Les accotements ne flottent plus, la terre ne recouvre plus les murs de soutènement, les plages et les pieds de falaise descendent dans la mer sans marches, la limite entre l'herbe et le sable n'est plus quadrillée. Les gros éclairages de nuit n'éblouissent plus et les éclairs blancs ont disparu. La fin de la route des Cimes ne se superpose plus à elle-même. Sur iPhone, on ne voit plus à travers la roche au loin.
- **Fait** : `relief.py` (rivages, embouchure du canyon, paroi sculptée, pieds de falaise), `terre_murs.py` (terre devant les murs, pointes, accotements appuyés), `infra.mjs` (jupes sous les accotements près des murs), `terrain.gd` et `terrain.gdshader` (jupes sous les tuiles, limites de sol irrégulières), `purge.gd` (pixels au calcul impossible), `sites.py` (tracé des Cimes), `ile.mjs` (toit des stands de Nacre).
- **Outils** : `tournee.py` photographie toute la carte ; `verif_droites.py`, `verif_murs.py` et `verif_lampes.py` cherchent les murs droits, les murs couverts par la terre et les lumières trop fortes.
- **Vérifié** : cinq tours de la carte, soit 856 photos par tour complet (jour, au volant, nuit, téléphone). Le 4e a été arrêté en route. `tout_verifier.sh` : 178 km de routes parcourus, 0 défaut, aucun trou dans la chaussée. PC : 159 à 203 images par seconde ; rendu du téléphone sur PC : 233 à 277.
- **À savoir** : les défauts trouvés au 5e tour sont corrigés et revus en photo un par un, mais il n'y a pas eu de 6e tour complet. Il reste six petits points où la terre dépasse d'une piste de jungle. Pas essayé sur un vrai iPhone.

## 28/12/2026 : carte V3 et V2.1 réunies (Jules)

- **Pour le joueur** : la nouvelle carte avec les véhicules refaits, les dérapages, les accidents et l'atelier de Livio.
- **Fait** : `origin/main` (étiquette `v2.1`) réuni à la V3 dans la branche `v3-livio`. Deux conflits, `hud.gd` et `menu.gd` : les ajouts des deux côtés sont gardés (profondeur du sous-marin et jauge de nitro, nouveaux lieux et texte de la nitro).
- **Ajouté ensuite, le même jour** : le garage modélisé et le nouvel atelier de Livio (demande de fusion 16). Un conflit, dans `export_presets.cfg` : les deux listes de fichiers exclus sont réunies. Courses, physique, tours de routes, pages du garage et achats refaits après cet ajout, sur les deux rendus.
- **Vérifié** : 21 courses terminées, `tout_verifier.sh` (178 km de routes, 0 défaut, avec les nouveaux réglages de la Mistral), essais `route route2 route3 air eau bosse glisse accident frein_main carac`, glisse sur la neige, choc en ville, atelier et achats, PC et rendu du téléphone. Fluidité identique à la V3 seule, deux passages alternés : 166 à 257 images par seconde sur PC. Rendu du téléphone sur PC : 253 à 292.
- **À savoir** : les temps de course sont un peu plus longs, car Livio a réduit les accélérations. Sur téléphone, il n'y a pas de bouton pour réparer hors course : il faut passer par le garage. Pas essayé sur un vrai iPhone.

## 28/12/2026 : V3, une carte pleine de vie (Jules)

- **Pour le joueur** : de quoi faire dans chaque région. En montagne, on monte par une route à épingles jusqu'à une vraie station à 720 m, avec village, télécabines, télésièges, pistes balisées et skieurs. Au large, l'océan descend à 300 m : cité engloutie, chutes sous-marines, grotte, épaves, fumeurs noirs, station sous-marine, baleine et serpent géant. Un circuit de 5,28 km à l'échelle 1 occupe une île de la baie sud. Le désert gagne trois pyramides, un sphinx, une citadelle, un ver des sables et un grand canyon. La capitale et le château du lac sont bien plus grands. Hameaux, moulins, ruines, abbayes et temples dans la campagne. Quatre courses de plus, quatre plongées dans le menu Carte.
- **Fait** : tout est décrit dans [V3.md](V3.md) : lieux, fichiers, commandes. Le sous-marin allume ses phares sous 16 m, le plongeur a une lampe, la profondeur s'affiche.
- **Corrigé pendant le contrôle** : un quad cassait la physique au départ de la descente, un rocher avait poussé sur la piste d'atterrissage, deux arbres au milieu d'une route, la rue du village passait trois mètres au-dessus des portes, la moissonneuse du désert flottait, un bout de rue du château aussi.
- **Vérifié** : `tout_verifier.sh` (aucun trou, 178 km de routes parcourus, 0 défaut), 21 courses terminées, physique identique à la V2. PC : 149 à 281 images par seconde à terre, 245 à 323 sous l'eau. Rendu du téléphone sur PC : 255 à 354. Photos de jour et de nuit sur les deux rendus.
- **À savoir** : les altitudes sont codées de −310 à 1290 m, et non plus −110. `build_world.sh` et `refaire_routes.sh` refusent de tourner sur la V3, car ils effaceraient les nouvelles zones. Rien n'a été essayé sur un vrai iPhone. La version iPhone en ligne n'a pas changé.

## 28/12/2026 : contrôle complet de la carte (Jules)

- **Pour le joueur** : la Route des Brumes n'est plus sous le lac. L'Avenue du Soleil rejoint la place de l'arbre sans marche. En montagne, les routes sont posées sur le sol : une centaine de faux petits ponts et leurs parapets ont disparu, les bords dans le vide ont un remblai ou un mur de pierre. Les fourches n'ont plus deux routes dessinées l'une sur l'autre. Statues, conteneurs, grues, manège et poteaux qui flottaient sont reposés. Le sol touche le bord des dalles et le pied des bâtiments. Dans le tunnel, les trois vues marchent, sans reflet de ciel ni pluie.
- **Cause principale** : dans les pentes, `infra.mjs` prenait l'altitude la plus basse alentour au lieu du point de route le plus proche. Le sol était creusé de plus d'un mètre.
- **Vérifié** : `verif_carte.py` (0 m de route sous l'eau, avant 122 m), `verif_obst.py` (aucun trou), 146 photos le long de toutes les routes, 17 courses terminées, physique, rendu PC et téléphone. PC : 143 à 175 images par seconde.
- **Deuxième passage, le même jour** : le viaduc de l'observatoire avait des lames de rocher de 50 m et une colonne de pierre au milieu de la route du col, remplacées par un vrai pont. Falaises entre les lacets adoucies, murs de soutènement en pente qui ne laissent plus passer la terre. Un panneau planté sur la voie devant le garage, un panneau et un lampadaire sur la piste des plaines sont remis au bord. La route de l'académie s'écarte de la tour qui bouchait une voie. Plus de plaques noires au début des pistes (masque du sol). Un pont porte la piste de la jungle au-dessus de la route. Clôture en bois retirée de la Route des Brumes, crâne du squelette écarté de la chaussée.
- **Contrôle en une commande** : `bash tools/tout_verifier.sh` (environ deux minutes). Il fait aussi rouler une voiture sur toutes les routes et pistes, dans les deux sens (148 km, 0 défaut). `tools/tour_routes.sh` lance seulement cette partie.
- **Outils** : `refaire_routes.sh` refait les routes et le relief à partir de la version `v2` ; `verif_carte.py`, `verif_pose.py`, `verif_surface.py`, `verif_terre.py`, `verif_trous.py`, `verif_marches.py`, `verif_gabarit.py` (objets sur une route), `verif_lames.py` et `verif_dents.py` (rochers) cherchent les défauts ; `tools/vues.py` photographie des endroits.
- **À savoir** : `refaire_routes.sh` repart des fichiers de `v2`. Si quelqu'un change ensuite les monuments ou le relief livré, donner la nouvelle base : `BASE=<commit> bash tools/world/refaire_routes.sh`, après avoir vérifié que ses routes ne sont pas déjà les nouvelles. Après la fusion, refaire les données du téléphone avec `python tools/alleger.py`. La version iPhone en ligne n'a pas changé.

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
