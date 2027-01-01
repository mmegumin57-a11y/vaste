# Vaste — guide pour Claude

Jeu de conduite en monde ouvert (12 km × 12 km, 9 régions et 6 terres nouvelles, 49 véhicules, 21 courses), fait avec Godot 4.8 en GDScript. Tout est généré par du code : monde, véhicules, personnages, textures, sons. Il tourne sur PC et dans Safari sur iPhone.

Réponds en français, avec des mots simples : la plupart des personnes de l'équipe ne sont pas développeuses.

## Où on en est (01/01/2027)

- **Version PC** : complète et jouable. Les 21 courses se terminent et la physique est contrôlée.
- **Version iPhone** : page web complète, jouée au doigt dans un navigateur réglé comme un iPhone. **Jamais essayée sur un vrai iPhone** : c'est la première chose à faire.
- **Règles pour rendre le monde vivant** (reproches des joueurs, idées à suivre) : `docs/INSPIRATIONS.md`, à lire avant d'ajouter un lieu.
- **Rendre les structures plus belles** (références, ce qui est fait, la suite) : `docs/RENDU.md`.
- **Monde de 12 km** (réuni avec le travail de Livio le 30/12/2026) : Val des Pétales, Champs de Cendre, Désert de Sel, Rizières de Céladon, Delta de la Sylve, Landes d'Argent ; casino, stade, musée, opéra, saisons. Refait sur le PC de Jules seulement (`build/v4`). Version jouable : V3.9 (vrais villages, cité du volcan, huit salles de jeu, et le travail de Livio).
- **Carte V3** : autoroute en boucle, pistes, domaine skiable, circuit de Nacre, désert agrandi, océan profond, structures dans tous les biomes. Tout est dans `docs/V3.md`.
- **Adresse publique** : https://mmegumin57-a11y.github.io/vaste-iphone/ (dépôt `vaste-iphone`). `bash tools/en_ligne.sh` la met à jour, avec l'accord de la personne.
- **La suite** : les tâches prêtes, partagées en deux zones, sont dans `docs/EQUIPE.md`. Si la personne ne sait pas par quoi commencer, propose-lui la première tâche libre de sa zone.

## Direction du jeu, à respecter

- **Rendu réaliste et propre, jamais cartoon.** La beauté de la carte passe avant tout le reste : grandeur, lumière basse, brume, un repère colossal à chaque horizon. Détails dans `docs/DESIGN.md`.
- **Des gestes humains, jamais robotiques.** Tout personnage bouge comme une vraie personne : poids, élan, buste vivant, rythme irrégulier. Ses membres ne partent pas dans tous les sens, ses articulations restent dans des angles possibles, et rien (mains, pieds, genoux, tête, queue) ne traverse les murs, le sol ou les véhicules. À contrôler image par image avant de proposer.
- **Fluide partout** : 60 images par seconde ou plus. Toute nouveauté se mesure avant d'être gardée.
- **Le monde ne doit jamais paraître vide.** Du mouvement et de la vie dans chaque région.
- **Interface « Grand prix »** (choix de Livio, 30/12/2026) : plaques penchées blanches, noires et rouges, grosses lettres italiques, peu de texte (`ui.gd`). Pas de musique dans le jeu.
- **Aucune vraie marque.** Noms, logos et formes de véhicules sont inventés.
- **Aucun argent réel.** Les invocations utilisent seulement la monnaie gagnée en jouant.
- Rato, le rat qui conduit, est le pilote. Le jeu ne tourne pas autour de lui.

## Démarrer

1. Installer [Godot 4.8](https://godotengine.org) (version standard, sans .NET). Le plus simple est de le mettre dans un dossier `outils/` à la racine. Sinon, écrire son chemin dans `tools/local.sh` : `GODOT="/c/chemin/Godot_v4.8-stable_win64_console.exe"`.
2. Pour les outils : Python 3.12 avec `numpy` et `pillow`, Node 22 ou plus. Blender 5.x sert seulement à `tools/blender/foliage.py`, `tools/textures/ground.py` et `tools/vehicles/lointain.py`. Les scripts `.sh` se lancent avec Git Bash.
3. `bash tools/verif.sh` importe le projet (plusieurs minutes la première fois) et contrôle tous les scripts. Il doit répondre `scripts OK`.
4. `Jouer.bat` lance le jeu.

## Travailler à plusieurs

- Deux zones, Monde et Jeu, pour avancer en même temps sans toucher aux mêmes fichiers : `docs/EQUIPE.md`. Reste dans la zone de la personne. Si une tâche déborde sur l'autre zone, dis-le avant de commencer. Note le travail fini dans `docs/journal_monde.md` ou `docs/journal_jeu.md`, jamais dans le journal de l'autre.
- Une branche par sujet (`git switch -c brume-foret`), des commits courts en français, puis une pull request. Jamais de travail direct sur `main`.
- Avant de commencer : `git pull`, puis regarder les pull requests ouvertes pour ne pas refaire ou écraser le travail d'un autre.
- Les gros fichiers de `game/assets` ne se fusionnent pas. Une seule personne à la fois régénère le monde, un véhicule ou les sons. Dis-le dans la pull request.
- Ne pas envoyer de données refaites sans changement réel : les paquets du monde pèsent environ 150 Mo, et chaque nouvelle version s'ajoute à l'historique.
- Données exclues de git, car refaites par une commande : `*.z`, `*.vpz`, `game/assets/m/` (`python tools/alleger.py`), `build/`, `outils/`, les dossiers `Vaste - …`.
- Toute image, police ou son ajouté doit être libre de droits (CC0, OFL) et sa licence rangée à côté. Demande l'accord de la personne avant de télécharger quoi que ce soit.

## Où se trouve quoi

`game/scripts` (la première ligne `##` de chaque script dit à quoi il sert) :

| Sujet | Scripts |
| --- | --- |
| Point d'entrée, chef d'orchestre | `main.gd`, `chargement.gd` (écran de chargement animé, PC), `jeu.gd`, `world.gd` (altitude, routes, constantes) |
| Paysage | `terrain.gd`, `water.gd`, `veg.gd`, `bati.gd` (routes, ville, monuments), `fond.gd` (sous la mer), `vivant.gd` et `vivant_v3.gd` (tout ce qui bouge), `abysse.gd` (grand fond), `faune.gd` (animaux), `evenements.gd` (dauphins, feu d'artifice), `alentours.gd` (vols, papillons autour du joueur), `spectacles.gd` (arc-en-ciel, étoiles filantes, lanternes, tourbillons, lave), `lampes.gd` |
| Ciel, temps, image | `atmos.gd`, `voute.gd`, `meteo.gd`, `cinema.gd`, `occlusion.gd`, `purge.gd`, `qualite.gd` |
| Véhicules | `vehicule.gd` (physique), `deuxroues.gd` (motos : roues levées, chute, figures), `avaries.gd` (bateaux, avions, hélicoptères : vent, pannes, amarrage), `entretien.gd` (essence, saleté, lavage, crevaison, stations), `sols.gd` (adhérence, bosses et nature du sol), `conduite.gd` (réglages de conduite), `reglages.gd` (réglages fins de l'atelier : curseurs et tout prêts), `modele.gd` (apparence), `habitacle.gd` (vue conducteur), `effets.gd`, `feu.gd` (huile, fumée et feu du moteur), `debris.gd` (pièces arrachées), `vis.gd` (engin à vis), `lave.gd` (où est la lave, ce qu'elle fait aux véhicules), `catalogue.gd` (fiches) |
| Salles et jeux d'intérieur | `interieur.gd` (entrer, écran de chargement, vie de la salle), `services.gd` (casino, boutiques), `epreuves.gd` (huit épreuves, rangs bronze, argent, or) |
| Exploration | `exploration.gd` (lieux à découvrir, coffres, longues-vues, balades à bord ; partie enregistrée dans `Sauve.d.explo`), voir `docs/EXPLORATION.md` |
| Circulation, piétons, public | `trafic.gd`, `foule.gd` (ville, villages, promeneurs de campagne, salles), `humains.gd` (réactions des passants et des conducteurs), `rue.gd` (bancs, vitrines, rencontres, jongleur), `public.gd`, `pilote.gd` |
| Courses | `courses.gd`, `course_hud.gd`, `decor.gd`, `balises.gd` |
| Menus et progression | `menu.gd`, `garage.gd`, `gacha.gd`, `sauve.gd`, `ui.gd`, `hud.gd`, `carte_vue.gd` |
| Commandes, caméra, personnage | `cmd.gd`, `tactile.gd`, `camjeu.gd`, `joueur.gd`, `escalade.gd` (franchir, se hisser, échelles), `echelles.gd` (échelles des immeubles, murets des toits), `allure.gd` (marche, nage, reptation, glissade), `gestes.gd` (gestes relevés sur de vraies personnes, voir `docs/GESTES.md`), `culbute.gd` (corps qui tombe), `embarque.gd` (monter, descendre, sauter d'un véhicule), `auvolant.gd` (Rato aux commandes : regard, mains, corps, réactions), `perso.gd`, `os_rato.gd` (doigts, visage, épaules de Rato), `pose.gd` |
| Sons | `sons.gd` |
| Essais | `controle.gd` (articulations impossibles, membres dans les murs, à-coups), `scenario.gd`, `essai.gd`, `film.gd`, `shots.gd`, `studio.gd`, `mes.gd` |

`game/shaders` contient les matériaux. Les plus gros : `bati.gdshader` (un numéro de style par matière), `terrain.gdshader`, `water.gdshader`, `vehicule.gdshader`.

## Refaire les données

| Quoi | Commande |
| --- | --- |
| Monde : `r` routes, `v` ville, `m` monuments, `e` export, `c` courses | `bash tools/build_world.sh rvmec` (la première fois : `cd tools/world && node terrain.mjs && node roads.mjs`, puis tout) |
| Carte V3, sur le PC de Jules seulement | `bash tools/world/v3/tout.sh` (voir `docs/V3.md`) |
| Contrôler que chaque morceau de décor est rangé dans la bonne case (sinon : ni sol solide ni détails de près) | `python tools/world/verif_cellules.py` (déjà dans `tout_verifier.sh`) |
| Compter ce qui bouge en 44 endroits (passants, animaux, voitures, vols) | `bash tools/jeu.sh tools/jeux/vie_mesure0.json` et `vie_mesure1.json`, lignes `VIE` |
| Mesurer les zones vides, puis les remplir de lieux à découvrir | `PYTHONUTF8=1 python tools/world/vides_carte.py`, puis `MONDE=build/v4/w node tools/world/v3/terres_bat.mjs secrets` et `bash tools/world/v3/tout.sh fin tel` |
| Modeler le terrain autour des douze grands monuments (`grands.json`), puis les bâtir | `bash tools/world/v3/tout.sh socles`, `MONDE=build/v4/w node tools/world/v3/terres_bat.mjs grands`, puis `attraits`, `secrets` et `tout.sh fin tel` (voir `docs/EXPLORATION.md`) |
| Nettoyer la carte (surfaces qui clignotent, plantes mal posées, terre sur les dalles, goudron sous les ponts, restes d'objets) : déjà fait à la fin de `tout.sh fin` | `PYTHONUTF8=1 python -W ignore tools/world/nettoyer.py`, puis `python tools/alleger.py geo tel` |
| Contrôler les petits détails et les sols solides que l'on ne voit pas (déjà dans `tout_verifier.sh`) | `python -W ignore tools/world/verif_detail.py`, `python -W ignore tools/world/verif_invisible.py` |
| Refaire les immeubles de Port-Solane, puis contrôler que rien ne gêne les portes et les piliers des boutiques | `python -W ignore tools/world/v3/ville.py`, `python -W ignore tools/world/v3/portes.py` (suite dans `docs/RENDU.md`) |
| Contrôler que l'on peut marcher de la rue jusqu'à chaque porte, et qu'aucune route ne s'arrête nulle part (déjà dans `tout_verifier.sh`) | `python -W ignore tools/world/verif_portes.py`, `python tools/world/verif_bouts.py`, `python tools/world/verif_murs_bout.py` (route qui bute sur un mur) |
| Refaire Val-Cimes (la station), Roc-Ardent (la cité du volcan), les belvédères de bout de route | `MONDE=build/v4/w node tools/world/v3/terres_bat.mjs alpes` (ou `volcan`, `bouts`), puis `grands`, `bouts`, `attraits`, `secrets` et `tout.sh fin tel` |
| Refaire les huit grandes salles où l'on joue (forge, curling, thé, énigmes, gobelets, étoiles, tir à l'arc, cloches) | `MONDE=build/v4/w node tools/interieurs/epreuves.mjs`, puis `python tools/alleger.py geo` ; les jeux sont dans `epreuves.gd` |
| Contrôler les arbres et rochers sur les routes | `python tools/world/verif_arbres.py` |
| Contrôler que rien n'est posé sur une rue de Port-Solane, et que deux structures ne se rentrent pas dedans (déjà dans `tout_verifier.sh`) | `python tools/world/verif_rues.py`, `python tools/world/verif_chevauche.py` |
| Se promener à hauteur de joueur dans 32 lieux, quatre regards chacun | `bash tools/jeu.sh tools/jeux/visite_joueur_jour0.json` (puis `jour1`, `nuit0`, `nuit1`) |
| Contrôler que rien ne dépasse sur les routes | `python tools/world/verif_obst.py` |
| Contrôler toute la carte (eau, vide, routes superposées, objets qui flottent) | `python tools/world/verif_carte.py`, `verif_pose.py`, `verif_surface.py`, `verif_terre.py` (dans `tools/world`) |
| Refaire seulement les routes (`infra.mjs`) dans la carte livrée | `bash tools/world/refaire_routes.sh`, `python tools/world/courses.py`, puis `python tools/alleger.py`. Sur le PC de Jules seulement (il faut son `build/world`) |
| Contrôler la rivière, les parcours des courses, les accès des villages, les pistes par région | `python tools/world/verif_riviere.py`, `verif_courses.py`, `villages.py`, `pistes_regions.py` (dans `tools/world`) |
| Ajouter une route ou une piste | `tools/world/v3/liaisons.json`, puis `bash tools/world/v3/tout.sh` (voir `docs/V3.md`) |
| Chercher les murs de soutènement recouverts par la terre (`terre_murs.py` les dégage pendant l'assemblage) | `python -W ignore tools/world/verif_murs.py 6` (`lo` à la fin : relief du téléphone) |
| Chercher les murs droits du relief (déjà dans `tout_verifier.sh`) et les lumières éblouissantes | `python tools/world/verif_droites.py 84`, `python tools/world/verif_lampes.py 6 14` |
| Photographier toute la carte, carré par carré | `python tools/tournee.py jour` (`TOD=23` : nuit, `GL=1` : téléphone, `ROUTES=1` : au volant). Une ligne `PURGE` signale un pixel au calcul impossible |
| Photographier des endroits de la carte | `python tools/vues.py nom x,y,z,distance` (`GL=1` : rendu du téléphone) |
| Véhicules | `cd tools/vehicles && python garage_cars.py && python cockpit.py` |
| Pièces de l’atelier et moteurs (après un changement de voiture) | `cd tools/vehicles && PYTHONUTF8=1 python atelier.py [voitures]` (carrosserie : `kits.py`, sièges et arceaux : `interieur.py`), puis `python tools/alleger.py geo` ; jantes : `jantes_atelier.py` dans Blender |
| Un moteur visible (formes et couleurs de chaque voiture : table `STYLE` de `moteurs.py`) | `cd tools/vehicles && PYTHONUTF8=1 python atelier.py moteurs [voitures]`, puis `python tools/alleger.py geo` |
| Freins, étriers et liserés de pneus (après un changement de roue ou de carrosserie, et après `atelier.py`) | `cd tools/vehicles && PYTHONUTF8=1 python freins.py`, puis `python tools/alleger.py geo` |
| Gains affichés dans l’atelier (après un réglage de conduite) | `PYTHONUTF8=1 python tools/vehicles/mesures.py` (40 s) |
| Volants et compteurs à acheter | `cd tools/vehicles && python cockpit.py` (`kv_…` et `kc_<voiture>`), puis `PYTHONUTF8=1 python prises.py` si un volant change |
| Photographier les pièces posées sur les voitures | `bash tools/pieces.sh [voitures] [-- familles]` (`GL=1` : téléphone, `NUM=2,5` : seulement ces numéros). Une seule série à la fois |
| Portes, verrières et trappes qui s’ouvrent (après un changement de carrosserie) | `cd tools/vehicles && PYTHONUTF8=1 python portes.py`, puis `python tools/alleger.py geo` |
| Place des feux et commandes tenues par Rato (après un changement de carrosserie, de volant, de guidon ou de manche) | `cd tools/vehicles && PYTHONUTF8=1 python feux.py && PYTHONUTF8=1 python prises.py` |
| Salamandre (engin à vis) | `blender -b --python tools/vehicles/salamandre.py -- salamandre v 1`, puis `prises.py`, `portes.py salamandre` (dans `tools/vehicles`), `python tools/alleger.py geo` et `bash tools/ui/vignettes.sh salamandre` |
| Forme de la lave (après un changement des monuments) | `python tools/lave/lave.py` |
| Immeubles de la mini-carte en relief (après chaque nouvelle carte) | `PYTHONUTF8=1 python tools/world/plan_ville.py` (1 min) : écrit `game/assets/world/plan.json`, ne touche pas au monde |
| Hitbox du mobilier et bancs où s’asseoir (après chaque nouvelle carte) | `PYTHONUTF8=1 python tools/world/mobilier.py` (1 min), puis `python tools/alleger.py geo` |
| Coque des voitures (après un changement de carrosserie) | `MOTEUR=--headless bash tools/jeu.sh tools/jeux/profils.json` |
| Garage (pièce, lumière, logo) | `python tools/blender/atelier_images.py`, puis `atelier_decor.py -- cuire` dans Blender |
| Voitures de circulation | `tools/vehicles/peaux.py`, puis `lointain.py` |
| Passants (modèles Microsoft Rocketbox, MIT, à télécharger dans `build/rb/src` ; liste : `gens_reels.json`) | `blender -b --python tools/persos/gens_reels.py -- build/rb/src [noms]`, `PYTHONUTF8=1 python tools/persos/gens_images.py build/rb/src [noms]`, puis `PYTHONUTF8=1 python tools/alleger.py geo` |
| Public lointain des courses (après un changement des passants) | `bash tools/jeu.sh tools/jeux/gens.json`, `python tools/persos/gens_atlas.py`, puis `PYTHONUTF8=1 python tools/alleger.py tex` |
| Animaux | `blender -b --factory-startup -P tools/blender/faune.py -- vache chien …`, puis `python tools/alleger.py geo` ; réglages dans `faune.gd` |
| Salles « à part » (casino, boutiques, musée, opéra) | `tools/interieurs` (voir `docs/V3.md`). Seulement pour un lieu où il y a quelque chose à faire ; les autres bâtiments n'ont pas de porte |
| Rato, ses vêtements et ses accessoires | `bash tools/persos/rato.sh` (Blender 5.x, environ 1 min 20), puis `python tools/alleger.py geo` |
| Vêtements de Rato (formes : `robe.py`, fiches et prix : `garderobe.gd`) | `bash tools/persos/robe.sh` (Blender 5.x, environ 4 min), puis `python tools/alleger.py geo` |
| Gestes de Rato à pied (relevés dans `build/mocap/`) | `python tools/persos/gestes.py build/mocap/g.png` (voir `docs/GESTES.md`) |
| Échelles vers les toits (après un changement des immeubles) | `tools/echelles.py` (mode d’emploi en tête) |
| Sons | `cd tools/son && python moteurs.py && python effets.py` (pas de musique dans le jeu, choix de Livio : ne pas relancer `musique.py`), puis les sons enregistrés, toujours en dernier : `python reels.py && python libres.py && python matiere.py` (`pip install soundfile`). BigSoundBank, OpenGameArt, Kenney et Freesound interdisent le téléchargement par une IA : demander à la personne de prendre les nouveaux sons elle-même, dans `build/sons_libres` |
| Données légères et versions à distribuer | `bash tools/exporter.sh pc` ou `iphone` |

Repère du monde : x vers l'est, z vers le sud, de −6144 à 6144. Altitudes codées de −310 à 1290 m. Mer à y = 0, lac à 26, ville à 6, garage en (100, 112, 380).

## Tester avant de proposer un changement

- `bash tools/verif.sh` après chaque modification de script. Il ne voit pas les erreurs de shader : cherche `SHADER ERROR` dans la sortie de `jeu.sh`.
- `bash tools/tout_verifier.sh` après chaque changement du monde ou des routes : eau, rivière, trous, marches, objets sur la chaussée, et une voiture qui parcourt toutes les routes dans les deux sens. La liste des défauts s'écrit dans `docs/DEFAUTS_CARTE.md` : elle doit rester vide. Un objet surélevé normal, vérifié en photo, se note dans `tools/world/vus_en_photo.json`.
- `bash tools/jeu.sh tools/jeux/s1.json` rejoue une partie écrite étape par étape et range les captures dans `build/jeu/`. `GL=1 PLUS=--tel` la rejoue avec le rendu du téléphone. Les étapes possibles sont décrites en tête de `scenario.gd`. **Regarde toujours les images produites.**
- `bash tools/essai.sh route route2 route3 air eau bosse` contrôle la physique, sans affichage. `glisse:mistral,brutus` contrôle les façons de partir en dérapage, `accident:` les chocs. `sols:mistral`, `pente:`, `saut:`, `modes:` et `nature` contrôlent la conduite selon le sol (`essai_sols.gd`). `fins:mistral` mesure les réglages fins (`fins4:` : seulement Route, Drift, Piste, Terre). `niveaux:mistral` mesure ce que chaque niveau d’amélioration fait gagner. `moto:faucon` contrôle les roues levées, les chutes et les figures. `avaries:helico`, `avaries:avion` et `avaries:bateau` contrôlent le vent, les pannes, les toits et l'amarrage. `bash tools/jeu.sh tools/jeux/entretien.json` joue le plein, le lavage, la crevaison et la panne sèche. `chocs:mistral` fait dix chocs différents et dit ce qui casse, `chocsfeu:mistral` contrôle l'huile et le feu, `chocston:mistral` les tonneaux (`essai_chocs.gd`).
- `bash tools/courses_essai.sh cala nuit` fait courir des pilotes automatiques. Une course modifiée doit se terminer. La ligne `MESURE` compte les touchettes entre voitures, les murs, les secondes hors piste et les dépassements (`DETAIL=1 L=60` : où et pourquoi). Si un tracé change, revoir `PIEGES` dans `courses.gd`.
- `bash tools/essai_web.sh tools/jeux/nav_depart.json --tel` joue la version iPhone dans un navigateur sans fenêtre et mesure la fluidité. Avec `GPU=intel`, il utilise la petite puce graphique du processeur, plus proche d’un iPhone. Avec `DOSSIER="Vaste - iPhone" SANS=1` en plus, il joue la version livrée elle-même.
- `python tools/cartes_cmp.py`, après `carte_gl.json` (avec `GL=1 PLUS=--tel`) et `carte_pc.json`, compare les couleurs des deux rendus.
- Les parties d'essai utilisent `--neuf` : elles ne touchent jamais à la vraie sauvegarde. Garde cette option.

## Deux rendus, un seul jeu

`World.hq` vaut vrai sur PC (Forward+) et faux sur téléphone (Compatibility, WebGL 2). Dans les shaders, c'est `#ifdef HQ`. **Tout changement visuel se vérifie sur les deux** : `bash tools/tel_pc.sh scenario.json`.

- Le téléphone n'a ni calcul sur carte graphique, ni TAA, ni FSR, ni brouillard volumétrique, ni reflets d'écran, et 8 lumières au plus par objet. Une classe `RenderingDevice` ou `RD…` citée dans un script empêche tout le jeu web de démarrer.
- Couleurs du téléphone (`couleur.gdshaderinc`) : `clin()` ou `clin4()` à chaque lecture d'une texture `source_color`, `cecr()` sur chaque `ALBEDO`, `EMISSION` ou couleur de ciel.
- Éclairage du téléphone : toute matière éclairée finit par `ECLAIRE(diffus, reflet)` dans sa fonction `light()`, ou inclut `lumiere.gdshaderinc` à la fin si elle n’en a pas. Sans cela, le soleil la surexpose. La courbe d’image est dans la table de `cinema.gd`, pas dans l’environnement.
- Sur téléphone, les dessins sont regroupés (`vue.gd`). Ajouter un nœud par objet fait vite chuter la fluidité.
- Le téléphone lit `assets/m/tel.vpz`. Après un changement du monde : `python tools/alleger.py geo tel`.

## Pièges connus

- GDScript : dans `if a: x; y; z` sur une ligne, tout dépend du `if`. Et dans `if a: x; if b: y`, un `elif` ou `else` à la ligne suivante se rattache au **second** `if` : `python tools/verif_sinon.py` les trouve (`# voulu` en fin de ligne quand c'est exprès). Un `else` ou un `elif` écrit sous `if a: … if b: …` s'accroche au `if b`, pas au premier : passer à la ligne (ce piège avait rendu le klaxon muet). `:=` échoue sur une valeur sans type. Un nouveau `class_name` demande un import (`verif.sh` s'en charge).
- Shaders Godot : `E`, `PI` et `TAU` existent déjà. Un `//` au milieu d'une ligne coupe la suite. `PROJECTION_MATRIX[3][3] > 0.5` indique la passe d'ombre du soleil.
- Shaders : une valeur `out` ou une variable jamais remplie donne un pixel au hasard, que le halo change en éclair blanc. Attention aux paires `if (x < a)` / `if (x > a)` : le cas `x == a` est oublié.
- La rivière n'est ni dans le lac ni dans la mer pour les outils : `tools/world/v3/riviere.py` dit où elle est.
- Une surface de `bati.gdshader` ne se voit que d'un côté. Un sol tracé dans le mauvais sens est solide mais invisible : `verif_invisible.py` le trouve.
- La carte fait 96 cases de 128 m de côté, plus 64. Une ancienne limite à 64 laissait tout le sud et l'est sans arbres de près.
- Relief V3 : une altitude « plancher » doit descendre sous le sol naturel avant le bord de la fenêtre `fen(...)`, sinon elle laisse un mur droit.
- `build/v4/origine` garde les paquets que `tout.sh fin` ne refait pas (routes, ville, monuments, décors) tels qu'avant le nettoyage. Sans eux, chaque nettoyage s'ajoute au précédent. Les faces des paquets sont enregistrées à l'envers : leur normale calculée pointe vers l'intérieur.
- `monuments.vpak` et `decors.vpak` (ancienne carte) ne sont pas refaits par `tout.sh` : pour y ôter un objet, le faire dans `assembler.py` (étape `fin`).
- Terrain : `lodk` doit rester au-dessus de 2,83, sinon des fentes apparaissent entre les tuiles.
- Les modèles regardent vers −Z. Dans `tools/vehicles`, x va vers l'avant, y vers le haut, z vers la droite.
- Shaders : si `POSITION` est écrit dans une seule branche, l'objet disparaît dans les autres. L'écrire au début pour tous les cas.
- Une lumière ajoutée dans le ciel (`blend_add`, sans éclairage) doit valoir 1 à 20, pas 0,1 : la scène est très lumineuse.
- Un `MultiMesh` avec données personnalisées mais sans couleurs perd les couleurs de sommets sur téléphone.
- Un fichier Godot commençant par `res://` ne s'écrit pas dans un jeu exporté : utiliser `user://`.

L'historique détaillé de la première version est dans `docs/PROGRESS.md`. La suite s'écrit dans les deux journaux de zone.
