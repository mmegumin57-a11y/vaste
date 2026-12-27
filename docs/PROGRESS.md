# Journal de bord

Historique de la première version, du plus ancien au plus récent. Depuis le 27/12/2026, la suite s'écrit dans [journal_monde.md](journal_monde.md) et [journal_jeu.md](journal_jeu.md). Le guide à jour est [CLAUDE.md](../CLAUDE.md) : en cas de contradiction, c'est lui qui a raison. Les listes « à faire » et les règles des anciennes entrées sont dépassées.

## Chaîne de génération du monde (`tools/world`, sorties dans `build/world`)
1. `node terrain.mjs` (8 s) : relief 2048², 9 biomes, érosion
2. `node roads.mjs` (9 s) : relief 4096², rivière, 71 km de routes (A* + pente), creusement
2b. `infra.mjs` (ouvrages) → `city.mjs` → `monuments.mjs` (m1 garage/citadelle/académie/observatoire/volcan, m2 désert/plage/port/aéroport, m3 villages/jungle/campagne/fonds ; boîte à outils `m_lib.mjs`) → `veg.mjs` + `lampmap.mjs` → `export.mjs`. **Raccourci : `bash tools/build_world.sh vme`** (v ville, m monuments, e semis+export ; ~10 s)
2c. Textes des panneaux : `tools/textures/signs.py` ; statues : `tools/blender/sculpt.py` ; Arbre-Soleil : `tools/blender/soleil.py`.
3. `node preview.mjs h4096.f32 4096 [x0 z0 taille] [sortie.png]` : aperçu
- Repère : x est, z sud, monde [-4096, 4096]. Mer y=0, lac y=26, ville y=6, garage (100, 112, 380), plateau ~400 m, volcan (2980,-2800).
- `roads.json` : [{id,name,t,w,p:[[x,y,z,ouvrage]]}] ; ouvrages : bridge, tunnel, causeway, suspension, ramp, arch, great, slot.

## État
- [x] Design, map (relief, routes, rivière)
- [x] Textures de sol, terrain, ciel, eau, végétation, routes/ouvrages, ville, monuments, villages, pièces animées (27/12)
- [ ] Véhicules, Rato, conduite, trafic, courses, météo, UI, gacha, sauvegarde, sons, tactile, livraison

## Moteur Godot (état au 26/12/2026, nuit)
- `game/scripts/` : `world.gd` (autoload, altitude/lac), `terrain.gd` (CDLOD), `atmos.gd` (ciel, soleil, brouillard, météo), `water.gd` (mer, lac, rivière, miroir), `veg.gd` (arbres LOD0 < 46 m, LOD1 < 134 m, imposteurs au-delà ; couvert GPU : herbe, fleurs, buissons, fougères, cailloux), `vmsh.gd` (lecteur .vmsh), `bake.gd` (imposteurs), `shots.gd` (captures), `main.gd`.
- Chaîne végétation : `tools/blender/foliage.py` (atlas) → `tools/blender/trees.py` (maillages .vmsh) → `tools/bake.sh` (imposteurs) ; semis : `node tools/world/veg.mjs` puis `node tools/world/export.mjs` (canopée → occlusion du sol, `cover.bin` = présence des plantes par cellule de 16 m).
- Captures : `WIN=1920x1080 bash tools/shots/run.sh tools/shots/a.json` ; options par vue : `aa` (fsr0.67, taa, msaa), `off` (veg, shadow, ssao_enabled…).
- Performances mesurées (RTX 4070, 1080p, FSR2 0,67, ombres 4096) : 4 à 12 ms. Ombres en 8192 = +8 ms dans la jungle : à réserver à un mode Ultra.
- `bati.gd` (paquets .vpak, `Bati.part(nom)` pour une pièce isolée), `lampes.gd` (0-7 types), `vivant.gd` (tout ce qui bouge dans le décor : éoliennes, manège, ballons, avions, téléphérique, phare, volcan, oiseaux, poissons), `monuments.json` = positions utiles au jeu (garage, grille, héliports, etc.).
- Captures : `WIN=1920x1080 bash tools/shots/run.sh liste.json` (2 instances en parallèle ; `SOLO=1` pour mesurer) ; `node tools/shots/road.mjs sortie.json route:s:sens:hauteur:heure:nom "x,y,z>x,y,z:heure:nom"` fabrique une liste.
- Lumières de nuit : fonction `dusk()` dans `world.gdshaderinc`.


## Reprise (27/12, 2h30)
**Consignes de l'utilisateur, par priorité** : (1h47) améliorer encore la carte, les routes, et la 1re personne avec un vrai habitacle ; 5 étoiles d'abord (supercars, F1, motos volantes, esprit GTA Online, noms originaux) ; brume façon Liurnia ; circuits réalistes ; ultra fluide ; tout tester avant de rendre ; rien télécharger sans oui explicite.
**Fait cette nuit** : physique (`tools/essai.sh`), personnages (`tools/persos/perso.py`), asphalte (`tools/textures/route.py`), brume/météo (`meteo.gd`, `brume.gdshader`, `precip.gdshader`, `rayon.gdshader`, `tools/world/brume.py` → brume.bin + bio.bin), horizon exact (`atmos.gd` `horizon()`), neige/sable/feuilles sur les routes (`w_bio`), habitacles (`tools/vehicles/cockpit.py` → k_/kv_/u_*.vmsh, `habitacle.gd`, `verre_int.gdshader`, `tools/persos/gants.py`).
**Ordre de génération véhicules** : `cd tools/vehicles && python garage_cars.py && python cockpit.py` (cockpit complète vehicules.json, à relancer après garage_cars).
**Bancs** : `bash tools/verif.sh`, `bash tools/essai.sh route route2 …`, `bash tools/film.sh tools/shots/i1.json` (vues intérieures), `bash tools/shots/run.sh tools/shots/g1.json` (paysages, clé `meteo`).
**Reste** : joueur à pied + entrer/sortir, HUD, trafic/piétons (foule), courses, garage + invocation + boutique + sauvegarde, sons, tactile, `Jouer.bat`, essais Compatibility, tests, LISEZMOI. Export web/exe : demander l'autorisation pour les modèles d'export (1288,5 Mo).

## Reprise (27/12, 2h40)
- FAIT et teste : coeur jouable (`jeu.gd`, `sons.gd` vide pour l'instant, `scenario.gd`, `tools/jeu.sh tools/jeux/*.json`), monter/descendre, moto, moto volante, bateau, avion, vue interieure en jeu, HUD.
- FAIT et teste en ville : `trafic.gd` (52 voitures, feux, voitures garees, physique juste avant un choc ; `jeu.trafic.banc(60)` : 0 bloquee, 8 superpositions sur 5975 releves) et `foule.gd` (pietons).
- A VERIFIER : choc reel avec une voiture de la rue, prendre une voiture de la rue (E), pietons qui sautent de cote, voitures sur autoroute, zones de pietons hors ville.
- A FAIRE EN PREMIER : alleger les voitures lointaines (`tools/vehicles/lointain.py` sort ~7 000 triangles au lieu de 2 600 : fusionner a 2-3 cm, retirer les petites pieces, 2e niveau ~900) ; trottoirs trop vides et gris au quartier d'affaires ; carte ronde illisible en ville (rues non dessinees).
- ENSUITE : courses, garage/menus/invocation/boutique, sons, commandes tactiles, rendu telephone (jamais teste), habitacles F1/buggy/kart, finitions visuelles.
- `Jouer.bat` a la racine lance le jeu sur PC avec le Godot installe.

## Inspiration des reels (27/12, 4h) - a appliquer
- Beaute : soleil bas et dore au bout de l'avenue + brume qui accroche la lumiere ; etalonnage cinema (ombres froides, hautes lumieres chaudes, contraste) ; reflets plans sur route mouillee ; flou de vitesse radial ; neige translucide avec traces de pneus ; ecume/projections derriere les roues ; lanternes et neons avec halo ; feuillage translucide ; cascades animees ; decalques (fissures, taches, feuilles).
- Legerete : elimination hors champ, regroupement des dessins, imposteurs, lumiere precalculee, occlusion, recyclage d'objets, maillages compresses, planches de textures partagees, suppression du code mort, sons synthetises, generation procedurale. Objectif : 60/120 images/s, version web la plus petite possible.

## Reprise (27/12, 6h15)
**FAIT ET VU A L'IMAGE** : monde, vehicules, conduite, trafic, foule, 17 courses (`courses.gd`, toutes finies en pilote automatique), garage + tous les menus (`menu.gd`), invocation (`gacha.gd`), boutique, personnalisation, sauvegarde (`sauve.gd`), balises de depart (`balises.gd`), photos des courses, vignettes, plaques, SONS (`sons.gd`).
**Sons** : tout est synthetise. `cd tools/son && python moteurs.py && python effets.py && python musique.py` (5 s + 3 s + 46 s) -> `game/assets/audio` (144 boucles moteur : `mot_<type>_c0..3` en charge, `_l1..3` en retenue ; 81 bruitages ; 6 musiques). Mixeur : bus Musique, Monde (Moteurs, Ambiance, Effets), Interface. Controle : `python tools/son/spectre.py sortie.png noms...` et, en jeu, etapes `{"rec":""}` puis `{"rec":"nom"}` -> wav, analyse par `python tools/son/ecoute.py sortie.png a.wav ...`. **Les essais tournent avec `--audio-driver Dummy` : rien ne sort des haut-parleurs.**
**Essais de jeu** : `[WIN=1280x720] [GL=1] [PLUS="--titre|--tel"] bash tools/jeu.sh tools/jeux/<x>.json` -> `build/jeu/<x>/_planche.jpg`. Scenarios : m1 m2 m3 m4 (menus), b1 (balises), s1 s2 s3 (sons), r1-r4 (courses), p1-p3 (images/s), v1-v3, t1, g1 g2, j1 j2.
**RESTE, dans l'ordre** : 1) version telephone (`tactile.gd`, rendu Compatibility jamais teste, `GL=1 PLUS=--tel`, paliers de qualite, textures allegees) ; 2) habitacles F1, buggy, kart ; 3) essais complets par vrais clics + images/s (cible 60/120) + defauts connus ci-dessous ; 4) `Jouer.bat`, LISEZMOI, demander l'autorisation des modeles d'export Godot (1,29 Go) pour la version web iPhone et le .exe.
**Defauts connus** : tete de Rato plein ecran si la camera est collee a un mur ; vehicule volant remplace par une voiture en l'air ; avion livre en mer apres un bateau ; spectateurs des gradins trop simples ; ciel trop clair juste apres un saut d'heure la nuit ; trajectoire/qualite/sensibilite/secousses/compteur d'images : reglages affiches mais pas encore branches ; points de choc du pilote auto : royale idx 612-636, couronne 204, dunes 636-690, selene 60-96, brumes 588/660/816.

## Reprise (27/12, 7h)
**FAIT cette partie** : version telephone (couleurs, nuit, ciel, eau, ombres, phares) equivalente au PC ; commandes tactiles `tactile.gd` ; affichage telephone ; dome de nuages `voute.gd` sur les deux rendus ; ombres de contact maison `occlusion.gd` (remplace SSAO/SSIL du moteur) ; `qualite.gd` (Fluide / Equilibre / Beaute / Auto, resolution automatique sur telephone, compteur `ips`, tremblements `cam.k_sec`).
**Vitesse mesuree (RTX 4070 portable, 2560x1440, Equilibre)** : ville 119, ville a 150 km/h 117, ville mouillee 113, circuit 114, garage 131 images/s (avant : 77-96). Rendu telephone sur ce PC : 180-270 images/s, 1,6 ms de carte graphique, ~700 dessins.
**Regles de couleur (rendu telephone)** : dans tout nouveau shader 3D, `#include couleur.gdshaderinc` (ou world) ; `clin()/clin4()` sur chaque lecture d'une texture/uniform `source_color` et de l'ecran ; `cecr()` sur chaque ALBEDO / EMISSION / COLOR de ciel ; `cadd()` pour la lumiere additive ; `calp()` pour les voiles. Ne jamais nommer une fonction ou variable clin, clin4, cecr, cadd, calp. MultiMesh avec custom data : mettre aussi `use_colors = true` (sinon COLOR vaut 0 sur telephone).
**Verifier sur les deux rendus** : `bash tools/tel_pc.sh tools/jeux/w1.json` -> `build/jeu/cmp.jpg` (gauche telephone, droite PC). `verif.sh` ne voit pas les erreurs de shader : regarder `SHADER ERROR` dans la sortie de jeu.sh.
**RESTE, dans l'ordre** : habitacles F1/buggy/kart ; essais complets par vrais clics (menus, E au depart d'une course, achats, voyage rapide, choc avec une voiture, prendre une voiture de la rue) ; defauts connus ; donnees allegees (paquets compresses par cellule, textures reduites de moitie, sons compresses) ; livraison (`Jouer.bat`, LISEZMOI, export web/exe -> demander l'autorisation pour `Godot_v4.8-stable_export_templates.tpz`, 1288,5 Mo).
**Suite (27/12, 7h40)** : habitacles F1 / buggy / kart FAITS (`tools/vehicles/cockpit.py`, dico FP ; `garage_cars.fiche` garde desormais les donnees d'habitacle) ; vrais clics et vraies touches dans les essais (`vclic`, `touche`, `vpt`, `boutons` dans `scenario.gd`) : scenarios f1-f5 (menus), c1-c9 (rue, courses, reperage) TOUS BONS ; bogues corriges : Echap rouvrait la pause, bouton Passer de l'invocation, dialogues, vehicule remplace en vol (`jeu.endroit`), Rato masque si camera collee, feuillage collé a la camera ; `tools/world/degager.py` (terrain jamais au-dessus de la chaussee, lance par build_world), arbres interdits sur les ponts/corniches (`DK` dans veg.mjs), gares du telepherique deplacees hors des routes (m3.mjs).
**Suite (27/12, 8h)** : cascade refaite (`fall.gdshader`, `embruns.gdshader`), telephone : essais au doigt tt5/tt6 BONS (nouveau pas `vdoigt`), pedales visibles au feu rouge, toucher memorise pendant l'ouverture du titre, reflets de lampes sur route mouillee (`lampe_reflet.gdshader` + lueur dans `bati.gdshader`, branche non HQ), fumee sans coupure au sol, lumiere du portique ; boutiques refaites (`magasin()` dans `bati.gdshader` : 6 types, clients) et grain supprime (repere exact du mur) ; comparaison telephone/PC : vi2, n1, n3. EN COURS : phares plus visibles (`effets.gd phares`), rues moins noires la nuit (`lamp_light`).

## Suite 10h (27/12)
- **Lumière** : lumière renvoyée par le sol et les façades (`atmos.gd`, `reb`), lueur du crépuscule (le sol ne tombe plus au noir à 18h30). Anneau planétaire fin et argenté la nuit (`sky.gdshader`).
- **Affiches** : style 28 = affiches de voyage dessinées (`affiche()` dans `bati.gdshader`), écrans géants à diodes fines ; taille du panneau transmise par `geo.mjs` (p1, p2 en quarts de mètre).
- **Voitures de circulation** : `tools/vehicles/lointain.py` + `peaux.py` (peaux cuites) → `trafic.gdshader`. À relancer si un modèle change.
- **Rivaux** : `Modele.alleger()` = modèle fin sous 30 m, modèle léger au-delà et pour les ombres. Herbe lointaine à 1 segment (−30 % de triangles).
- **Personnages** (`tools/persos/perso.py`) : bras séparés du buste, hauts qui recouvrent le pantalon, manteau avec jupe propre, t-shirts bras nus (homme2, femme), queue de Rato lissée. Pose « applaudit » corrigée.
- **Public** : `tools/jeux/gens.json` (cuisson) puis `tools/persos/gens_atlas.py` → `gens_p.png`, `gens_n.png` ; `gens.gdshader`, `public.gd` (classe `Cartes`). Tribune du circuit (~1 650 personnes) et 460 spectateurs (210 sur téléphone) derrière les barrières de chaque course. Refaire la cuisson si un passant change.
- **Rochers** : ils étaient à l'envers (faces retournées) et peints en herbe ; corrigé (`rock.gdshader` cull_front, couche de sol transmise dans `veg.gd`).
- 17 courses en pilote automatique : toutes finies (niveau 1).

## Suite 11h40 (27/12)
- **Routes** : tunnel du lac refait (trottoirs, éclairage permanent, galerie), carrefours raccordés au centimètre (la route secondaire suit la principale, parapets et bordures ouverts), tracés `canyon`/`cratere`/`balcon` corrigés, arbres et rochers interdits sur chaussée et à l'extérieur des virages, **toutes les courbes affinées** (5° au plus par segment, `infra.mjs`), accotements enneigés ou ensablés selon le biome.
- **Monde sous-marin** (`fond.gd`, `fond.gdshader`, `sousleau.gdshader`) : voile d'eau, faisceaux, caustiques (`sous_lum`), herbiers, laminaires, six formes de corail, raies, méduses, poissons, plancton ; épave de cargo brisée en deux et cité engloutie agrandie (`m3.mjs`) ; surface vue de dessous en réflexion totale.
- **Nautile** refait (bulle de verre, poste de pilotage, sonar, projecteurs, bras). **Cabines** d'avions et d'hélicoptères (`cockpit.py`, `fp_aero`, clé `k`). Police des écrans donnée à tous les véhicules.
- **Vérifié** : les 17 courses finissent, niveaux Normal et Expert.
- Plus tôt : l'œil s'habitue à la pénombre (`atmos._adapte`), enrobé refait (`enrobe.py`, `route.py`), essuie-glaces, écrans de bord en surimpression (`ecran.gdshader`), avion qui se remet à plat, foule sans fin corrigée.

## Livraison (27/12, 13h)
- **Dalle de station-service au-dessus de la route « balcon »** : les stations cherchent maintenant un tronçon droit et plat (`m3.mjs`). Colonnes du désert écartées de la piste. `tools/world/verif_obst.py` contrôle toutes les chaussées (objets qui dépassent).
- **Pilotes** (`pilote.gd`) : visée raccourcie dans les épingles, marge à la corde pour motos et véhicules larges, correction intégrale de l'écart des motos. Selene : 2:27 → 1:57 en solo, sans remise en piste. Panneaux de course jamais sur une chaussée (`courses.py`, `libre`). Essai détaillé : `DIAG=k0,k1 SEUL=seul VEH=lumen bash tools/courses_essai.sh selene`.
- **Cabines** des hélicoptères, avions, bateaux et aéroglisseur ; rétroviseurs de moto (matériau 28, reflet calculé dans le shader).
- **Données légères** : `tools/alleger.py` (géométrie arrondie + zstd, 394 → 87 Mo ; `assets/m` : textures réduites du téléphone), `donnees.gd` (chargement), `tools/exporter.sh pc|iphone|web`. Mémoire en mode téléphone : 370 → 228 Mo, textures 368 → 176 Mo, image identique.
- **Dossier `Vaste - PC`** : moteur + `Vaste.pck` (296 Mo), testé (titre, garage, ville, course). iPhone : données 160 Mo et page `game/web/page.html` prêtes ; il manque les modèles d'export de Godot (1,29 Go, autorisation à demander). La version web n'a donc **jamais tourné dans Safari**.

## Version iPhone (27/12, 13h-17h30)
- **Elle tourne dans un vrai navigateur** : `Vaste - iPhone` (136 Mo, 9 morceaux) jouée telle quelle, avec ses textures ASTC, sur la puce Intel du PC (`DOSSIER="Vaste - iPhone" SANS=1 GPU=intel bash tools/essai_web.sh tools/jeux/nav_iphone.json --tel`). Prête en 10 s, 71 images/s en ville, 65 à 78 en course. **Jamais essayée sur un vrai iPhone.** Au doigt : titre, garage, atelier, invocation, conduite, sauvegarde après rechargement, tout répond.
- **Blocage à chaque image** : le moteur demandait à la puce si la découpe était active (`getParameter(SCISSOR_TEST)`) ; la page s'en souvient à sa place (`page.html`). Course : 37 → 71 images/s.
- **Couleurs identiques au PC** (à 6 niveaux près sur 255, mesuré sur des cartes grises) :
  - Le soleil est dessiné dans une seconde passe, *ajoutée* à une image déjà encodée. `soleil_tel()` et `ECLAIRE()` (`couleur.gdshaderinc`) corrigent la somme. Une matière sans fonction `light()` doit inclure `lumiere.gdshaderinc` à la fin. `ao_l` transmet l'ombre douce à `light()`.
  - La courbe AgX et l'étalonnage sont dans une table 24³ (`cinema.gd`). L'image intermédiaire est 2,5 fois plus sombre (`Atmos.PLAGE`), car elle est coupée à 1 : les blancs ne brûlent plus.
  - `cscr()` décode l'image relue par l'eau et le pare-brise. Les tableaux de couleurs (`teintes[16]`) ne se décodent pas avec `clin()`.
- **Détails de route absents du téléphone** (vibreurs, glissières, pointillés) : une ligne `if … ; suite` de `bati.gd` n'enregistrait qu'une cellule par case. Corrigé.
- **Sol** : à moins de 96 m, tuiles de 32 m (un point tous les 2 m, comme sur PC).
- **Brume dorée** du matin et du soir : voile du côté du soleil (`cinema_tel.gdshader`, `voile`), à la place du brouillard en volume. Halo des lumières remis (seuil divisé par `PLAGE`).
- **Outils** : `tools/nav.mjs` sait mesurer où passe le temps (`cpu`, `trace`) ; `{"ab":…}` dans un scénario mesure le coût d'un réglage ; `tools/jeux/amb.json` + `tools/lumiere_mesure.py`, `courbe.json` + `courbe_mesure.py`, `carte_gl.json` / `carte_pc.json` + `cartes_cmp.py` comparent les couleurs des deux rendus.
- **Programme PC** refait avec le modèle d'export officiel (sans l'éditeur dedans, 104 Mo au lieu de 160).
- **Page web sur ordinateur** : les navigateurs de PC ne lisent pas les textures ASTC et les convertissaient une par une en images brutes, très lentement. `tools/exporter.sh iphone` fait maintenant deux exports et `paquet_web.py` range les deux jeux de données (69 Mo de plus sur le serveur, rien de plus à télécharger) ; `page.html` choisit. Sous Windows, le compilateur Direct3D prépare environ 220 effets à la première visite, soit quatre à huit minutes : la page prévient avant de commencer (pendant ce temps, une capture d'écran de l'onglet sort grise, mais la page n'est pas plantée). Deuxième visite : 22 s dans le navigateur d'essai, mais encore plusieurs minutes dans un Chrome ordinaire, qui ne garde pas tous les effets.
- **Copie neuve du dépôt** : `verif.sh`, `jeu.sh`, `essai.sh` et `Jouer.bat` ne préparaient rien si le projet n'avait jamais été ouvert. Corrigé et essayé sur un clone : 3 minutes d'import, puis le jeu se lance.
- **Serveur Wi-Fi** : essayé sans adresse sécurisée (`WIFI=1` dans `nav.mjs`), le jeu démarre et se conduit normalement.
- **Garage préparé d'avance** (`main.gd`, `_chauffe_garage`) : ses 60 effets se préparaient au premier passage et figeaient l'image 2,3 s sur la puce Intel, écran noir, juste après l'écran-titre. Ils passent maintenant derrière la barre de chargement. Pauses restantes au premier passage : garage 0,17 s, invocation 0,2 s, départ d'une course 0,1 s, rien en roulant. Se mesure avec `GLS=1`, un `PROFIL` neuf et `tools/jeux/nav_entree.json`.
