# Journal de la zone Jeu

Le plus récent en haut. Pour chaque tâche finie : la date, ce qui change pour le joueur, ce qui a été vérifié (PC, téléphone, images par seconde), et ce qu'il faut savoir pour la suite. Les tâches sont dans [EQUIPE.md](EQUIPE.md).

## 02/01/2027 : affichage (Livio, lot D)

- **Cadeau du jour** : un vrai écran de sept jours, ouvert depuis l'accueil du garage ou la boutique. Jours reçus cochés, jour en cours en jaune, montants lisibles, bouton « Recevoir ». Même cadeau qu'avant (3 000 crédits, 160 éclats) ; **nouveau : le septième jour compte triple**. Sauter un jour ne fait rien perdre. Après coup, le bouton devient « Cadeau reçu ». Sauvegarde : une clé de plus, `serie`, à 0 pour les anciennes parties.
- **Course** : plaques sombres derrière la place, le tour et les grandes annonces (« Dernier tour », « Raccourci », « Porte manquée ») ; tableau des places et résultats plus contrastés.
- **Téléphone** : Réglages et résultats de course ne débordent plus ; les annonces ne couvrent plus le nom du lieu ; la barre de course ne mord plus sur la place ; fiche de course sans étiquette coupée.
- **Cohérence** : crédits verts et éclats bleus partout (`UI.TEINTE`) ; un lieu n'est plus écrit deux fois.
- **Vérifié** : `affichage.json` et `affiche_jeu.json`, sur PC et en rendu téléphone.

## 02/01/2027 : courses plus justes et moins dures (Livio, lot C)

- **Remise en piste** (touche R ou bouton flèche) : immédiate, toujours sur la piste, là où l'on en est sorti, réparé, lancé à 30 km/h. Plus de seconde de pénalité sur route. Elle se fait seule si le véhicule est sur le toit, coincé contre un mur ou tombé sous la piste. Pendant 1,6 s, on ne heurte pas les adversaires.
- **Raccourcis** : dans les 18 courses au sol, la progression attend dès que l'on quitte la piste (plus de 4 m du bord). Si l'on revient plus loin en ayant gagné du chemin (16 m) et du temps (une demi-seconde par rapport à un bon pilote), on est remis au point de sortie. Une sortie ratée n'est pas punie. Mer et air : les portes manquées coûtent toujours 2 s. Les plus gros raccourcis possibles étaient sur le Cratère (1 200 m), la Couronne, les Brumes, Séléné et Nacre.
- **Piquets, jalons, balises** : ils se couchent au passage puis se redressent, sans ralentir ni abîmer, en course comme en balade (`piquets.gd`, fonction `plie` de `bati.gdshader`). Les lampadaires et les pieds des portiques restent durs en balade, mais ne bloquent plus le joueur en course. À pied, Rato bute toujours contre eux.
- **Passants et skieurs** : en course, on les traverse sans choc. Les skieurs n'avaient déjà aucun choc.
- **Zone Monde, deux petites touches dans `foule.gd`** : en course, les passants ne s'écartent plus du joueur ; ils évitent aussi les piquets, qui ont changé de couche.
- **Vérifié** : les 21 courses se terminent, Nacre, Brumes et Cratère rejouées trois fois, `chocs`, `route`, `moto`, captures PC et rendu téléphone. Essais : `course_piquet.json`, `course_remise.json`.

## 02/01/2027 : nouvelles commandes de vol au clavier (Livio, lot B)

- **Pour le joueur, en vol** : S monte, Z descend, Q et D tournent comme avant. Maj met plus de gaz, Ctrl en enlève. Espace : nitro, si l'appareil en a une.
- **Avion** : les gaz restent où on les a mis ; une barre « GAZ » sous la vitesse les montre. Flèches gauche et droite : palonnier.
- **Hélicoptère, moto volante, sac à dos, soucoupe, voiture en vol** : Maj avance, Ctrl recule.
- **Inchangé** : voitures, motos, bateaux, sous-marin, marcheur, manette, commandes au doigt.
- **Aide des touches** mise à jour dans Réglages. « Inverser l'axe vertical » agit sur les flèches, la manette et le doigt, pas sur S et Z.
- **Technique** : actions `vol_monte`, `vol_baisse`, `vol_plus`, `vol_moins`, `vol_nitro` dans `cmd.gd`, séparées des actions de conduite. Un scénario d'essai en vol doit utiliser ces noms.
- **Vérifié** : vraies touches et boutons de manette simulés (`vol_touches.json`), tactile (`vol_doigt.json`), affichage sur PC et en rendu téléphone (`vol_affichage.json`), `air`, `avaries:helico`, `avaries:avion`, les deux courses aériennes.
- **À savoir** : sous Windows, cinq appuis rapides sur Maj ouvrent la question des « touches rémanentes » ; elle se coupe dans les réglages de Windows. Dans un navigateur sur ordinateur, Ctrl + Z ou Ctrl + S peut déclencher un raccourci du navigateur.

## 02/01/2027 : pluie, motos et essence (Livio, lot A)

- **Pour le joueur** : la pluie enlève deux fois moins d'adhérence sur la route, les motos tournent nettement plus court, et un plein dure environ 200 km.
- **Pluie** (`PLUIE_ROUTE` dans `sols.gd`, 0,24 → 0,12), Mistral : freinage de 100 à 0 en 35 m au lieu de 42 (29 m au sec), virage 1,00 g au lieu de 0,88 (1,21 au sec). Les adversaires lisent le même réglage. La neige n'a pas changé.
- **Motos** (`MOTO_VIRE` dans `conduite.gd`) : rayon de virage réduit d'environ un quart à toutes les allures, sans les coucher davantage, et mise sur l'angle plus vive. Faucon : 23,7 → 17,5 m à 70 km/h, 58,8 → 43,6 m à 110, 124,6 → 93,1 m à 160. Seulement pour la moto du joueur ; les voitures ne changent pas.
- **Essence** (`AUTONOMIE` dans `entretien.gd`) : 197 à 200 km entre 50 et 130 km/h, 160 km à fond à 200 km/h. L'ancien réglage donnait environ 35 à 45 km.
- **Vérifié** : 21 courses finies ; conduite simple, normale et réaliste sous la pluie ; `route`, `route2`, `route3`, `air`, `eau`, `bosse`, `chocs`, `moto` ; plein, lavage et panne ; virage à moto en photo sur PC et en rendu téléphone.
- **Nouvel essai** : `bash tools/essai.sh virage:faucon,mistral` mesure le rayon de virage à cinq allures. `tools/jeux/moto_virage.json` le montre.

## 31/12/2026 : garde-robe de Rato (Livio, D6 première partie)

- **Pour le joueur** : 29 nouveaux vêtements, dans quatre styles (pilote, rue, froid, motard et mécano). Hauts, bas, chaussures et gants se choisissent à l'armoire du garage ou dans la boutique « Vêtements » en ville : on essaie, on achète avec les crédits du jeu, on change les couleurs. Sept looks complets. La combinaison, les bottines et les gants de pilote se gagnent sur les podiums, la combinaison de champion avec 10 victoires.
- **Ajouter un vêtement** : une ligne dans `garderobe.gd` suffit pour une nouvelle matière, couleur ou bande. Une nouvelle forme demande un patron dans `tools/persos/robe.py`, puis `bash tools/persos/robe.sh` et `python tools/alleger.py geo`.
- **Technique** : matières 16 à 31 dans `perso.gdshaderinc` (couleur et tissu envoyés par `Garderobe.habiller`). Sous un pantalon long, le haut des chaussures n'est pas dessiné ; dans les bottes de neige, c'est le bas du pantalon qui ne l'est pas : rien ne se traverse.
- **Vérifié** : debout, course, assis, moto, voiture, vue conducteur, sur PC et en rendu téléphone (six à sept tenues, pas les cent au hasard demandées par la fiche). Achat et essai par de vrais appuis (`tenues.json`, `tenues_boutique.json`, `tenues_ville.json`). Coût de la tenue la plus lourde (bras et jambes nus) : 0,9 ms sur 18,7 ms sur PC, rien de mesurable en rendu téléphone. Les couches de poil ont ensuite été réduites de 9 à 6.
- **Couleurs** : les couleurs choisies correspondent maintenant aux pastilles ; avant, le sweat et le pelage sortaient plus clairs.
- **Reste pour D6** : motifs de pelage, coiffures, cicatrices, démarches et gestes, plus de casques et de lunettes, tenues par région et par métier, essai de cent tenues au hasard.

## 31/12/2026 : adversaires qui freinent à temps, trois gestes contrôlés

- **Pour le joueur** : les adversaires freinent avant le virage au lieu d'arriver trop vite, les gros 4×4 zigzaguent moins, et celui de derrière lève le pied quand deux voitures vont se croiser. Ils sont plus propres, pas plus faibles.
- **Légende, 21 courses, moyenne de deux lots avant et deux lots après** : contacts 53 → 26, murs 41 → 27. Temps des adversaires : 0,8 % plus rapides (un lot, PC sur secteur).
- **Normal, 21 courses, deux lots avant et un après** : contacts 54 → 25, temps +0,2 %. Les murs ne s'améliorent pas (19 → 22) et le hors-piste non plus (268 → 313 s).
- **Séries en Légende** : Nacre (jour et nuit, 10 courses de chaque côté, effet du dernier réglage seul), contacts 7,2 → 4,4 par course ; Couronne (5 de chaque côté), murs 9,0 → 1,8, contacts 4,0 → 2,4.
- **Fait** : `pilote.gd` (`retard` et `soin` pour les lourds, freinage anticipé, croisement de deux routes dans `_voie`, `vif` : en dessous de Légende, un peu plus d'allure en virage compense le freinage anticipé).
- **Mains au volant** : après un virage à fond, elles reviennent au centre en 0,8 s, des deux côtés (Mistral). L'ancien code ne les ramenait jamais.
- **Accroche en plein saut** : Rato attrape un rebord à 3 m et à 3,20 m et se hisse dessus ; à 3,40 m, c'est trop haut. L'ancien code n'accrochait jamais.
- **Témoins d'un accident** : sur 19 témoins de deux vrais chocs en ville, 13 s'approchent et 17 regardent plus de 3 s (avant : 2 et 13). Troisième lieu : 4 sur 7 et 6 sur 7.
- **Vérifié** : ces trois gestes en photo sur PC et en rendu téléphone ; `route`, `air`, `eau`, `bosse`, `chocs`.
- **Reste** : à Nacre, encore 4 à 6 contacts par course, au premier gros freinage et dans l'épingle (points 620 à 640) ; en Normal, les murs. Un témoin sur 19 marchait encore au bout de 23 s sans arriver.
- **À savoir** : le nombre de contacts varie du simple au triple d'un essai à l'autre ; comparer des séries, jamais deux courses. Sur batterie, les temps de course s'allongent (jusqu'à 13 % à `canyon`), même sans changer le jeu. Avec 5 courses à la fois et le logiciel GiMATE ouvert, la mémoire de ce PC sature : 3 ou 4 à la fois (`J=3`).
- **Nouveaux essais** : `tools/jeux/mains_volant.json`, `accroche_saut.json`, `accroche_saut_vue.json`, `temoins1.json` à `temoins3.json`, `temoins_vue.json`.

## 30/12/2026 : adversaires plus propres, chacun son caractère (E7)

- **Pour le joueur** : à deux de front, un adversaire garde sa file et laisse la place d'une voiture, au joueur aussi. Il freine à temps derrière quelqu'un, n'insiste pas s'il n'a que le nez à côté, lève le pied quand il part trop large, et devient plus prudent après une sortie.
- **Cinq caractères** : Régulier, Fonceur, Prudent, Malin, Coriace. Ils changent le freinage, la distance, l'envie de doubler, l'aspiration, la défense, la pluie et les petites fautes sous pression. Chaque pilote garde le sien (`QUI` dans `pilote.gd`). On les lit sur la grille de départ et dans les résultats.
- **Mesuré sur les 21 courses, un tour, niveau Normal** : touchettes entre voitures 126 → 48, fortes 48 → 23, murs 34 → 19, hors piste 274 → 253 s. Adversaires 1,3 % plus lents en moyenne. Ces nombres bougent d'un essai à l'autre (48 à 57 touchettes sur les quatre dernières versions).
- **Vérifié** : 21 courses finies, six aussi en Détente et en Légende ; `route`, `air`, `eau`, `bosse`, `chocs` ; grille en photo sur PC et en rendu téléphone, résultats sur PC.
- **Fluidité en course (Nacre, 8 voitures)** : 80 images/s sur PC, 91 en rendu téléphone sur ce PC.
- **Reste** : la Couronne (neige, gros 4×4) et Nacre gardent le plus de contacts ; en Légende, encore 9 murs au karting et 9 à la Couronne. Le Malin et le Fonceur finissent plus souvent devant.
- **Outils** : `courses_essai.sh` écrit une ligne `MESURE` par course ; `tools/jeux/course_grille.json`. Virages traîtres : `PIEGES` dans `courses.gd`, à revoir si le tracé change (zone Monde).

## 30/12/2026 : sons, compte-tours, image (demande de Livio)

- **Moteurs** : V6, monoplace, moto, turbo, jet-ski, kart et bateaux reprennent la matière de vrais enregistrements. Ralenti qui respire, sifflement du turbo, boîte de vitesses, suspension, gravillons, freins, écho entre les immeubles.
- **Autres sons** : portière, foule, bruits de menus. Jamais deux fois la même prise de suite. Trois curseurs en plus dans les réglages : Moteurs, Monde, Menus.
- **Défauts réparés** : le klaxon ordinaire était muet ; Rato ne s'accrochait pas à un rebord en plein saut ; ses mains ne revenaient pas au centre du volant ; des animaux apparaissaient dans les maisons ; les témoins d'un accident ne s'approchaient pas. Cause commune : un `else` accroché au mauvais `if`.
- **Interface** : compte-tours à crans, rouge avant de changer de rapport, et rapport sur plaque ; petits textes plus grands et plus clairs ; nom du lieu décollé du titre dans la page Courses du téléphone ; par la porte du garage, on voit la baie de Port-Solane.
- **Qualité automatique (PC)** : elle ne remontait jamais, car elle comptait l'attente de l'écran comme du travail. Elle remonte maintenant jusqu'à Beauté s'il y a de la marge.
- **Vérifié** : 21 courses finies ; `route`, `air`, `eau`, `bosse`, `chocs`, chutes de Rato ; menus et compteur en photo sur PC et en rendu téléphone.
- **Fluidité en ville** : 97 images/s sur PC en Équilibre, 71 en Beauté, 141 en rendu téléphone sur ce PC.
- **Pas vérifié** : les sons sont jugés par la mesure (niveau, saturation, spectre), pas à l'oreille. L'accroche en plein saut, les mains au volant et les animaux n'ont pas eu d'essai à eux ; l'approche des témoins n'est pas nette sur les images.
- **À savoir** : `foule.gd` change d'une ligne, sans changer le comportement.
- **Refaire** : ligne « Sons » de `CLAUDE.md` ; vues du garage : `tools/shots/pan3.json`.

## 30/12/2026 : rue vivante, hitbox, ombres, style « Grand prix » (demande de Livio)

- **Passants** : ils contournent murs, meubles et gens au lieu de marcher droit dessus. Ils s'assoient sur les bancs (1 375 repérés), regardent les vitrines, s'adossent pour téléphoner, se saluent et discutent, se prennent en photo, font un jogging. Un jongleur fait son numéro sur certaines places, avec un public ; des passants s'arrêtent pour regarder.
- **Hitbox** : bancs, tables, poteaux, jardinières… sont solides (115 000 boîtes). La coque des voitures suit le capot, le toit et le coffre. À pied, Rato ne traverse plus les gens : ils se retournent et s'effacent.
- **Ombres** : les passants ont une ombre sur téléphone, et au loin sur PC.
- **Interface** : style « Grand prix » partout, écran de chargement animé, écran-titre où la voiture roule. Plus aucune musique ni radio.
- **Fait** : `rue.gd`, `chargement.gd`, `ombre_gens.gdshader`, `foule.gd`, `humains.gd`, `sol.gd`, `vehicule.gd`, `ui.gd`, `menu.gd`, `hud.gd`, `tools/world/mobilier.py` et `bancs.py`.
- **Mesuré** : en centre-ville, personne dans un obstacle ni à travers un mur sur 144 passants (avant, sur trois lieux : 27 et 12 sur 541). Des passants se frôlent encore de trop près : 28 sur 144, contre 169 sur 541.
- **Vérifié** : 21 courses finies ; `route`, `air`, `eau`, `bosse`, `chocs` ; menus, course et résultats en photo sur PC et en rendu téléphone ; ombres à quatre heures du jour.
- **Fluidité en ville** : 66 images/s sur PC, 125 en rendu téléphone sur ce PC, avec toujours des arrêts d'une demi-seconde qui viennent du PC. Les passants coûtent 1,1 ms par image au lieu de 0,9.
- **Reste** : une falaise du domaine skiable (760, −2012) se traverse à sa base ; au loin, les voitures de circulation n'ont pas de collision ; sur téléphone, le nom du lieu touche le titre dans la page Courses.
- **Zone Monde** : relancer `mobilier.py` après chaque nouvelle carte. `foule.gd` change aussi dans `agrandir-regions` : à réunir à la main.
- **Nouveaux essais** : `tools/jeux/rue_{vie,banc,jongleur,murs}.json`, `course_clics.json`, `profils.json`.

## 30/12/2026 : passants réalistes (demande de Livio)

- **Pour le joueur** : 20 personnes différentes (10 en rendu téléphone), avec de vrais visages, cheveux et vêtements, remplacent les 5 anciennes silhouettes. On les voit sur les trottoirs, au volant et au bord des courses. Beaucoup changent de couleur de haut, pour éviter les sosies.
- **Source** : Microsoft Rocketbox, licence MIT, rangée dans `game/assets/gens/LICENCE.txt`. Les petits logos des vêtements ont été effacés.
- **Public des courses** : les spectateurs des premiers rangs risquaient d'être figés depuis la fusion précédente (« plus humains ») ; ils bougent. Au paddock de Cala, leurs pieds s'enfonçaient de 18 cm dans le sol ; ils sont posés dessus.
- **Fait** : `tools/persos/gens_reels.py` (corps, dans Blender) et `gens_images.py` (images), `gens_reels.gdshaderinc`, `gens_assis.gdshader` (conducteurs), `foule.gdshader`, `gens.gdshader` (public lointain, 10 personnes), `perso.gd`, `foule.gd`, `courses.gd` (`_reposer`), `public.gd`.
- **Refaire** : voir la ligne « Passants » de `CLAUDE.md`. Les modèles d'origine (1,25 Go) ne sont pas dans git.
- **Vérifié** : photos sur PC et en rendu téléphone (groupe, rue, accident, conducteurs, public), 21 courses finies, `route`, `air`, `eau`, `bosse`, `chocs`, scènes `pnj_*`.
- **Fluidité en ville** : comme avant (62 à 78 images/s sur PC, 70 et 71 avec l'ancienne version), 145 en rendu téléphone sur ce PC. Pendant ces mesures le PC se figeait une demi-seconde toutes les 1 à 2 s, même avec un projet Godot vide, donc à remesurer au calme.
- **Zone Monde** : `foule.gd` est à Megumin et sa branche `agrandir-regions` le change aussi (`MOD`, `_cuire`) : à réunir à la main. Les anciens modèles `p_homme*` et `p_femme*` ne servent plus ici, mais restent en place tant que sa branche les utilise.
- **Nouveaux essais** : `tools/jeux/gens_{reels,rue,public,conducteurs}.json`.

## 30/12/2026 : passants et conducteurs plus humains (demande de Livio)

- **Une voiture frôle le trottoir** : les gens reculent d'un pas ou s'écartent en trottinant, s'arrêtent, se retournent, râlent ou soufflent, puis repartent. Ils ne se jettent de côté que s'il est trop tard pour marcher. Avant, tout le monde sautait puis courait.
- **Un accident** : les passants proches le suivent des yeux, s'approchent en restant sur leur trottoir, téléphonent, filment, croisent les bras, montrent du doigt. Le conducteur percuté descend, regarde les dégâts, s'explique, téléphone si le choc est fort, puis remonte et repart. Si la voiture brûle, il s'éloigne et appelle.
- **Les voitures derrière** : elles s'arrêtent à distance, attendent 2 à 4 s, regardent en face et contournent lentement, en reculant un peu si elles sont trop près. Deux coups de klaxon au plus.
- **Tous les jours** : des gens marchent à deux, se croisent sans se rentrer dedans, pressent le pas sous la pluie, traversent les avenues en marchant (avant : en courant), et font parfois un signe de la main à qui s'arrête devant eux. Un geste se fond dans le suivant.
- **Fait** : `humains.gd` (nouveau : réactions et 12 gestes), crochets dans `foule.gd`, `trafic.gd` (`_contourne`, `_reste`), `foule.gdshader` (fondu entre deux gestes), `jeu.gd`.
- **Zone Monde** : `foule.gd` et `trafic.gd` sont à Megumin, et sa branche `agrandir-regions` change aussi `foule.gd`. Il faudra réunir les deux à la main. Presque tout est dans `humains.gd` pour que ce soit court.
- **Mesuré** (mêmes essais avant et après) : 6 rues longées à 50 km/h, 22 sauts avant, 0 ou 1 après. Derrière un accident, attente la plus longue de 30 s avant, 4 s après.
- **Coût** : environ 0,2 ms de calcul de plus par image pour 300 passants. En ville, 73 images/s sur PC, 144 en rendu téléphone sur ce même PC.
- **Nouveaux essais** : `tools/jeux/pnj_*.json` (`rue`, `choc1` à `choc3`, `trottoir`, `feu`, `salut`, et les vues `gestes`, `pres`, `frole`).
- **Pas vérifié** : le ressenti en jouant, la pluie, et le contournement sur autoroute.
- **Déjà là avant** : sur un tronçon de montagne vers (162, −2012), des voitures de circulation se superposent. Non corrigé.
- **Routes** : la demande de Livio sur les routes reste à faire, de préférence sur la carte agrandie de Megumin.

## 30/12/2026 : retours de Livio après essai

- **Moteurs** : chacune des 20 voitures a le sien, du modèle d'origine au niveau 3. Caches, admission, turbos et couleurs changent d'une voiture à l'autre. Avant, 20 voitures se partageaient 6 moteurs et les trois mêmes couleurs.
- **Pneus** : plus de bande de couleur selon le niveau. Il reste la gomme, de plus en plus lisse. Le liseré blanc d'origine de Brutus est gardé.
- **Blizzard** (trois skis) : il glisse au lieu de s'envoler. Sur 12 trajets de 14 s dans la neige, il passe de 29 % à 4 % du temps en l'air, et de 108 à 24 m au plus haut (au bord d'une falaise).
- **Roues** : il faut un très gros choc, sur une roue déjà abîmée, pour en arracher une. Sinon elle se tord. Aucune roue perdue sur 10 chocs avec Mistral, Nomade et Brutus ; avant, Mistral en perdait une au coin à 120 km/h et une à l'arrière à 70 km/h.
- **Caméra** : elle penche environ 2,5 fois moins en virage, 2° au plus.
- **Fait** : `tools/vehicles/moteurs.py` (nouveau : table `STYLE`, une ligne par voiture), `moteurs.json` (couleurs), `traineau.gd`, `conduite.gd` (`CHOC_ROUE…`, `CAM_PENCHE`), `camjeu.gd`, `vehicule.gd`.
- **Pour changer un moteur** : sa ligne dans `STYLE`, puis `python atelier.py moteurs [voitures]` (25 s pour les 20), puis `python tools/alleger.py geo`.
- **Nouvel essai** : `bash tools/essai.sh skis:0 skis:1 skis:2` ; `skis:0:quadrige` pour un autre engin sur la terre.
- **Vérifié** : 80 moteurs en photo sur PC, 20 en rendu téléphone ; 21 courses finies ; `route`, `air`, `eau`, `bosse`, `chocs`. Salamandre, Quadrige, Aéro 6, Échassier et Criquet essayés sur terrain naturel : aucun ne s'envole comme le Blizzard. Quadrige se couche parfois en travers d'une pente.
- **Pas vérifié** : le ressenti de la caméra et du Blizzard en jouant.
- **Poids** : 20 Mo de moteurs dans le dépôt, 2,7 Mo dans le jeu livré.

## 30/12/2026 : peinture et stickers libres (Livio, C4)

- **Stickers** : atelier, Peinture, « Stickers ». 22 formes et du texte, sur cinq faces : gauche, droite, dessus, avant, arrière. On glisse le sticker sur la voiture, on règle taille, largeur et rotation, on choisit la couleur, on passe dessus ou dessous. 60 au plus par voiture. Gratuit, sur les 20 voitures de l'atelier.
- **Créations** : garder jusqu'à 20 décorations, les remettre sur une autre voiture (les stickers suivent ses proportions), revenir à celle d'avant. « Copier le code » donne une ligne de texte à envoyer ; « Coller un code » pose la décoration d'un ami.
- **Onglet Extras** (ancien Néon) : néon, couleur des phares (la route change de couleur aussi), klaxon au choix (7 sons, dont 3 nouveaux : ancien, fanfare, jouet), plaque au texte choisi, 9 signes.
- **Finition « Usé »** : peinture ternie, petits éclats et rouille en bas de caisse.
- **Fait** : `deco.gd` (nouveau : dessin, plaque, codes), pages `_pg_…` de `menu.gd`, `stickers()` dans `vehicule.gdshader`, vues `face0` à `face4` de `garage.gd`, `tools/son/klaxons.py`.
- **Comment ça marche** : tous les stickers d'une voiture sont peints sur une seule image. En ajouter ne coûte donc rien de plus en roulant.
- **Vérifié** : PC et rendu téléphone, en photo ; sauvegarde relue ; codes coupés, abîmés ou inventés, tous refusés sans bloquer le jeu ; frappe au clavier sans déclencher de raccourci ; 21 courses finies ; `route`, `air`, `eau`, `bosse`.
- **Mesuré** (carte graphique, à l'arrêt, avec puis sans stickers) : 6,25 et 6,23 ms sur PC, 1,95 et 1,95 ms en rendu téléphone sur ce même PC.
- **À savoir** : motos, bateaux et avions n'ont pas de stickers ; motos et quads ont les phares et le klaxon. Le logo Rato attend G2. Les stickers ne se collent ni sur les vitres ni sur les roues. Dans le navigateur, écrire et coller un code n'ont pas été essayés.
- **Trouvé en passant** : l'épaisseur des lettres demandée par `UI.police()` est ignorée par Godot (il faut le numéro de l'axe, voir `Deco.gras`). Tous les titres du jeu sont donc plus fins que prévu. Non corrigé : cela change tous les menus.
- **Pas vérifié** : les nouveaux klaxons à l'oreille, un vrai téléphone, le ressenti en jouant.

## 30/12/2026 : essayer une pièce avant de l'acheter (Livio, C3)

- **Avant, Après** : deux boutons en bas de l'atelier montrent la voiture sans, puis avec la pièce choisie. La fiche donne les deux chiffres : « 188 → 192 km/h ». Marche aussi pour les niveaux de moteur, pneus, freins et nitro.
- **Essayer sur piste** : la voiture part au Circuit de la Cala avec la pièce, sans la payer. Temps sec, 11 h, pas de circulation.
- **Sur la piste** : T (ou toucher le panneau) enlève et remet la pièce en roulant. Un tableau garde le meilleur 0 à 100 km/h et le meilleur arrêt depuis 100, avant et après.
- **Retour** : E ramène au garage, sur la même page, la pièce prête à acheter. R remet au départ, voiture réparée.
- **Annuler l'achat** : rend la pièce et les crédits du dernier achat, une seule fois, tant qu'on n'est pas sorti du garage. Un essai sur piste ne l'efface pas.
- **Rien ne reste de l'essai** : ni pièce, ni usure, ni dégâts, ni kilomètres, ni crédits de dérapage. L'heure, la météo et l'itinéraire reviennent.
- **La carte n'est pas modifiée** : le circuit existait. Bateaux et avions s'essaient à leur départ habituel, sans chronos.
- **Fait** : `piste_essai.gd` (nouveau), `Menu._actions`, `Menu._annuler`, `Menu.essayer_piste`, `Sauve.habiller(…, avec)`.
- **Vérifié** : quitter pendant l'essai puis relire la partie ; annuler deux fois ; annuler après avoir remis une autre pièce, avec crédits illimités, après un essai ; ancienne sauvegarde ; effacer la partie en plein essai ; chute de moto, bateau, avion ; toucher simulé en rendu téléphone ; 21 courses finies ; `route`, `air`, `eau`, `bosse`.
- **Mesuré au volant**, Mistral, moteur niveau 2 puis 3 : 6,3 puis 5,9 s, comme au banc d'essai.
- **À savoir** : l'arrêt mesuré sur la piste peut être plus long que celui de la fiche (33 m contre 29) : la ligne droite est courte et mon pilote d'essai frôlait le muret. Les parties d'essai `essai_*.json` écrivent dans leurs propres fichiers `user://essai_….json`, jamais dans la vraie partie.
- **Pas vérifié** : un vrai téléphone, le ressenti en jouant.

## 30/12/2026 : réglages fins des voitures (Livio, C2)

- **Où** : atelier, onglet Moteur, « Réglages fins ». Gratuit, sur les 20 voitures.
- **Quatre réglages tout prêts** : Route (d'origine), Drift, Piste, Terre.
- **Six curseurs** : suspension, hauteur, pression des pneus, répartition des freins, boîte, différentiel. Une phrase courte dit ce qu'on gagne et ce qu'on perd. La hauteur se voit tout de suite sur la voiture.
- **Trois réglages gardés par voiture**, enregistrés tout seuls. Au départ : Route, Drift, Terre.
- **Mesuré au premier virage** (freiner en tournant, puis plein gaz), de Route à Drift : Mistral 8° puis 38° de glisse, Sélène 4° puis 35°. Tempest, très collée, ne glisse en Drift qu'avec un freinage plus long (32°). Brutus glisse déjà d'origine : 41° puis 43°.
- **Corrigé** : dans l'onglet Moteur, Retour ne faisait plus sortir de l'atelier.
- **Fait** : `reglages.gd`, `Vehicule.regler`, `Conduite.pour`, `Menu._fins`, essais `fins:` et `fins4:`, partie `at_fins.json`.
- **Vérifié** : les quatre réglages mesurés sur les 20 voitures, chaque curseur à fond sur trois ; voitures au plus bas et au plus haut en photo, sur PC ; clics joués sur PC et en rendu téléphone ; `route`, `bosse`, `chocs`, `glisse`.
- **À savoir** : les adversaires et la circulation ne sont pas concernés. L'indice de la voiture ne change pas avec ces réglages.

## 30/12/2026 : chaque niveau d'amélioration se voit et se sent (Livio, C1, suite)

- **Moteur, freins, pneus, nitro** : trois niveaux vraiment différents à l'œil. Moteur : caches rouges, puis bleus avec turbo, puis carbone et or. Freins : disque rainuré et étrier rouge, disque percé et étrier bleu, carbone-céramique et étrier jaune. Pneus : liseré blanc, jaune, rouge. Nitro : petite bouteille, grande, deux grandes. Dans l'atelier, la roue est démontée pour montrer les freins.
- **Les freins freinent vraiment mieux** : le menu annonçait +21 % au niveau 3, la voiture ne gagnait que 6 % (l'adhérence bloquait tout). Mistral, arrêt depuis 100 km/h : 29 m d'origine, 23 m au niveau 3.
- **Gain mesuré dans l'atelier** : « 0 à 100 km/h : 7,4 → 6,8 s », « Arrêt depuis 100 km/h : 29 → 27 m ». Les chiffres viennent du banc d'essai (`mesures.py`).
- **Bouton d'achat toujours là** : après un achat, il propose tout de suite le niveau suivant.
- **Pièces d'origine remplacées** : un gros pare-chocs ou un aileron prend la place de celui d'origine au lieu de s'y ajouter. Nouvelles pièces pour les 4x4 (acier avec treuil, marchepieds, galerie) et ailerons pour Aurion, Selene, Vulcan, Tempest, Neon 86 et Kairos. Les bandes passent sur le capot carbone (Ambre 61, Brutus).
- **Les voitures ne flottent plus** : ombre sous la caisse et au pied des pneus. Un bloc sombre, le bas de la cabine détaillée, dépassait sous toutes les voitures : retiré. Les chromes des phares ne tirent plus vers le cuivre.
- **Fait** : `freins.py`, `mesures.py`, `contact.gdshader`, `Modele._freins`, `Modele._ombre`, `EssaiSols` (`niveaux:mistral`).
- **À savoir** : `atelier.py` écrit aussi des repères dans `v_<voiture>.vmsh`. Le relancer après un changement de carrosserie, puis `freins.py`.
- **Vérifié** : moteur, freins et nitro photographiés sur les 20 voitures, voitures tout équipées dehors (20 sur PC, 6 en rendu téléphone), achats joués sur PC et en rendu téléphone, 21 courses finies, `route`, `air`, `eau`, `bosse`, chocs (Mistral, Titan, Kryos) et tonneaux (Nomade).
- **Corrigé pendant la revue** : bouteilles de nitro qui traversaient la carrosserie du Livreur, barre de moteur en zigzag (Selene, Tempest), bouteilles invisibles (Brutus, Céleste).
- **Fluidité**, Mistral d'origine puis tout équipée : PC 90 et 94 images/s dehors, 91 et 104 dedans ; rendu téléphone sur ce PC 247 et 258, 254 et 261.

## 29/12/2026 : beaucoup plus de pièces, dehors et dedans (Livio, C1, voitures seulement)

- **Carrosserie refaite** : chaque pièce est dessinée sur la vraie forme de chaque voiture. Jusqu'à 5 lames avant, 5 ailerons, 5 capots, 4 échappements, 3 bas de caisse, 3 diffuseurs, 2 élargisseurs d'ailes, et selon la voiture un toit carbone, une prise d'air, un coffre ou une rampe. Une pièce qui allait mal sur un modèle n'y est pas proposée.
- **Onglet « Intérieur »** : 4 sièges, 5 volants, 4 compteurs, 3 arceaux et la couleur du cuir. La vue passe dans l'habitacle, et les pièces se voient aussi en conduisant.
- **L'arceau sert** : dans le même tonneau, le toit s'enfonce de 10 cm sans arceau, 4 avec le demi-arceau, 2 avec la cage.
- **En chiffres** : 171 pièces avant, 523 maintenant sur 20 voitures, sans compter les volants et les compteurs.
- **Moteur central** : l'atelier montre maintenant leur capot arrière.
- **Fait** : `kits.py`, `interieur.py`, `cockpit.py` (`volant_tulipe`, `compteurs`), `Modele.volant`, `Modele.habillage`, `Modele.cabine`. `bash tools/pieces.sh` photographie tout.
- **Vérifié** : photos des pièces de carrosserie et des sièges sur les 20 voitures ; cabine avec Rato au volant sur les 20, un équipement par voiture ; sortie par la portière (Mistral, Vesta) ; achat, refus sans crédits et relecture ; 21 courses finies ; `route`, `air`, `eau`, `bosse`, chocs, tonneaux ; rendu téléphone sur Mistral, Aurion et Ambre 61.
- **Fluidité**, Mistral d'origine puis tout équipée : PC 97 et 97 images/s dehors, 92 et 106 dedans ; rendu téléphone sur ce PC 246 et 252, 249 et 255.
- **Limites** : pas d'arceau sur le Livreur, seulement le demi-arceau sur Tempest, trop étroite. Les aiguilles des trois manomètres ne bougent pas (celles des autres compteurs, si). Le siège rétro n'a pas d'appui-tête. Motos, camions et engins étranges : pas traités, au choix de Livio.
- **Piège** : lancer deux fois `tools/essai.sh` avec le même essai mélange les résultats, ils s'écrivent dans le même fichier.

## 29/12/2026 : la Salamandre, un engin à vis (Livio, B8)

- **Pour le joueur** : un 49e véhicule, onglet « Insolites », à gagner dans l'invocation « Horizon sans limite ». Deux grandes vis à la place des roues : elle avance sur la lave (57 km/h), dans la neige (80), la boue (72) et l'eau (30), mais se traîne sur la route (28).
- **Conduite** : chaque vis a sa vitesse. Elle pivote sur place, et frein à main + direction la fait partir de côté, en crabe.
- **Effets** : les vis rougissent dans la lave, puis fument dans l'eau et la neige. Elles laissent deux sillons.
- **Dégâts** : un gros choc fausse la vis touchée et l'engin tire de ce côté, jusqu'à la réparation.
- **Rato** : une main sur chaque levier, qui suit sa vis. Il monte par une échelle, la verrière s'ouvre en arrière. Il refuse de descendre sur la lave.
- **Change aussi les autres véhicules** : la lave n'était qu'un décor, on roulait dessous. Maintenant une voiture, une moto ou un quad s'y enfonce, chauffe et s'abîme. Au bout de quelques secondes, le véhicule est remis sur la route.
- **Fait** : `vis.gd`, `lave.gd`, `tools/vehicles/salamandre.py`, `tools/lave/lave.py` (lit la lave dans les monuments, sans toucher à la carte). `vignettes.sh` sait ajouter un véhicule nouveau.
- **Vérifié** : sols, lac de lave, coulée, eau, chocs, retournement, montée et descente, cabine, garage, sur PC et en rendu téléphone ; 21 courses finies ; `route`, `air`, `eau`, `bosse`.
- **Fluidité** au même endroit : PC 84 à 91 images/s, Mistral 81 à 90 ; rendu téléphone sur ce PC 209 à 218, Mistral 206 à 220.
- **Pas vérifié** : les sons à l'oreille, le ressenti en jouant.
- **Limites** : les aiguilles de ses cadrans ne bougent pas. À pied, Rato ne craint pas encore la lave.
- **À voir avec la zone Monde** : en rendu téléphone, un trou dans la paroi du cratère laisse voir le ciel, depuis le lac de lave.

## 29/12/2026 : des bateaux, avions et hélicoptères plus vrais (Livio, B6)

- **Instruments** : les avions et les hélicoptères ont un horizon artificiel, un altimètre, un variomètre, un compas et un écran de vol qui disent vrai. En panne, l'écran s'entoure de rouge. Avant, c'était un écran de voiture, avec un rapport de boîte.
- **Cadrans ronds** : ils étaient tous écrasés en une fine bande, voitures comprises. Corrigé.
- **Vent** : il pousse les avions, les hélicoptères et les bateaux, avec des rafales, plus fort dans l'orage.
- **Pannes** : à partir de 40 % de dégâts, le moteur d'un avion ou d'un hélicoptère a des ratés ; à 72 %, il s'arrête. L'avion plane. L'hélicoptère descend en gardant l'élan du rotor : monter juste avant le sol amortit une seule fois.
- **Dégâts par famille** : bout d'aile touché, l'avion tire d'un côté ; rotor de queue touché, l'hélicoptère tourne tout seul ; coque percée, le bateau s'alourdit, s'enfonce et ralentit (82 → 30 km/h), sans couler.
- **Accostage** : arrêté le long d'un ponton, le bateau s'amarre et Rato descend sur le quai. Accélérer le libère.
- **Toits** : l'hélicoptère ralentit aussi au-dessus d'un immeuble (avant, il ne voyait que le terrain) et son souffle y soulève la poussière.
- **En course** : ni vent ni panne.
- **Déjà là** : vagues, sillage, inertie, décollage, décrochage, souffle au ras du sol.
- **Fait** : `avaries.gd` (nouveau), réglages « pannes » dans `conduite.gd`, `cadran.gdshaderinc`, cabines refaites par `cockpit.py` (six appareils), essais `avaries:helico`, `avaries:avion`, `avaries:bateau`.
- **Vérifié** : ces essais, `air`, `eau`, `route`, `bosse`, 21 courses, photos sur les deux rendus, au moins 100 images/s sur PC et 250 en rendu téléphone sur le PC.
- **Pas vérifié** : le ressenti en jouant, le bruit du moteur qui s'arrête, l'atterrissage complet d'un avion en panne.
- **À voir avec la zone Monde** : le toit-héliport du Vieux-Port est couvert de panneaux solaires qu'on traverse ; l'hélicoptère s'y pose dedans.
- **À savoir** : après un `git pull` qui change la carte, refaire `python tools/alleger.py`, sinon le rendu téléphone montre l'ancienne carte (les pontons manquaient).

## 29/12/2026 : des motos avec du risque et des figures (Livio, B5)

- **Roue arrière** : gaz + flèche du bas (ou joystick vers soi). Elle se dose avec les gaz, l'espace la repose. Trop longtemps à fond, la moto se retourne.
- **Roue avant** : frein + flèche du haut.
- **Chute** : frein à fond en plein virage, les pneus crient puis lâchent. La moto se couche et glisse avec des étincelles, Rato roule à côté.
- **Repartir** : Rato se relève, E relève la moto et il remonte.
- **En l'air** : salto (flèches), moto couchée (gauche, droite), plané (espace). Mal reçu, il tombe.
- **À l'arrêt** : le pied gauche se pose par terre.
- **Déjà là** : frein arrière seul sur la barre d'espace, l'arrière glisse un peu (dérive de 5 à 8° à l'essai).
- **Conduite simple et courses** : ces chutes sont coupées. Rato ne tombe que sur un gros choc, et jamais en course.
- **Fait** : `deuxroues.gd` (nouveau), réglages « motos » dans `conduite.gd`, essai `bash tools/essai.sh moto:faucon`.
- **Vérifié** : les six motos à l'essai, trois en photo sur PC et une en rendu téléphone, 21 courses, plus de 110 images/s sur les deux rendus.
- **Pas vérifié** : les gestes au doigt sur l'écran (glisser le pouce vers le bas ou le haut), la difficulté ressentie en jouant.

## 29/12/2026 : une caméra qui donne la vitesse (Livio)

Idées prises dans trois vidéos choisies par Livio (liste et liens dans l'artefact « La route de Vaste », partie « Solutions à retenir »).

- **Turbo** : la vue s'ouvre d'un coup et la voiture prend de l'avance sur la caméra, puis tout revient en deux secondes.
- **Vitesse** : la caméra descend un peu vers la route.
- **Virages** : l'horizon penche, deux fois plus à moto.
- **Réglage** : « tremblements » à zéro coupe le coup de champ et l'horizon penché.
- **Fait** : `CAM_COUP`, `CAM_ECHAPPE`, `CAM_PENCHE`, `CAM_BASSE` (`conduite.gd`), `camjeu.gd`.
- **Vérifié** : images avant et après sur PC, virage et vitesse en rendu téléphone, 21 courses.
- **Pas vérifié** : turbo en image sur le rendu téléphone, horizon penché à moto, confort sur une longue partie.
- **À essayer** (zone Monde) : ne pas dessiner ce qui est caché derrière les immeubles de Port-Solane.

## 29/12/2026 : des moteurs qu'on reconnaît (Livio, B2)

- **Vrais moteurs** : neuf familles viennent d'enregistrements CC0 (BigSoundBank) : V8 d'AC Cobra, Aston Martin pour le V12, Ducati, quad, 75 cm3, camion Iveco, voiture au pot percé, pelleteuse pour l'Échassier, avion à hélice. Les montées de régime servent à l'accélération, les descentes au lâcher de gaz. Quand l'enregistrement ne monte pas assez haut, le moteur calculé prend le relais avec le timbre du vrai : V8 (moitié-moitié dès 2 400 tr/min, presque tout calculé à 4 600), quatre cylindres (à 4 500), V12 (à 8 400), quad (à 9 200).
- **Une voix par véhicule** : hauteur, graves et aigus propres à 36 véhicules (`TIMBRE` dans `sons.gd`). La Néon 86 passe en quatre cylindres turbo. Le téléphone n'a que la hauteur, pas les graves ni les aigus.
- **Démarreurs** enregistrés : voiture, V8, diesel, moto.
- **Chocs** à trois forces : heurt, choc, grave (`fort1`, `fort2`). Crissement de pneus et pluie sur le toit enregistrés.
- **Déjà là, gardé** : passages de vitesse, retours d'échappement, pneus selon le sol, son étouffé à l'intérieur et écho dans les tunnels (PC).
- **Fait** : `tools/son/reels.py` (suit le régime, découpe des cycles, les recolle en boucles), `tools/son/libres.py`. Après `moteurs.py`, relancer `reels.py`, sinon les moteurs calculés reviennent.
- **Vérifié** : 18 véhicules enregistrés dans le jeu et regardés en spectre, pas de saturation dans la vidéo, 21 courses, `chocs:mistral`, `accident:mistral`, `route bosse`, rendu PC et téléphone sans erreur ; les sons coûtent 0,4 ms par image, comme avant.
- **Pas vérifié** : l'écoute. Personne n'a encore jugé ces sons à l'oreille. Un à-coup d'environ 250 ms existe au premier départ sur le rendu téléphone, avec ou sans ce changement.

## 29/12/2026 : passe sur les détails du feu et de l'huile (Livio, fin de B4)

- **Feu** : vraies volutes de flammes (planche de Unity, licence CC0) au lieu du rideau blanc. Elles sortent de six endroits, joints du capot, passages de roues et calandre, chacun à son rythme et de plus en plus nombreux. La fumée est éclairée en orange par en dessous. La nuit, elles ne sont plus brûlées de blanc.
- **Huile** : film noir au bord net qui renvoie le ciel, les nuages et le soleil. Un pneu qui passe dedans laisse deux traces grasses sur une quinzaine de mètres. Sur une pente, la flaque s'allonge vers le bas.
- **Téléphone** : quand la voiture est abîmée, un bouton ↻ apparaît pour réparer, et les messages le disent.
- **Passants** : près des phares la nuit, ils ne deviennent plus des silhouettes blanches.
- **Fait** : type 8 (flammes) et type 9 (fumée éclairée) de `bouffee.gdshader`, `BOUCHES` (`feu.gd`), `huile.gdshader`, `gras` (`vehicule.gd`), bouton `repare` (`tactile.gd`), `ph_*` (`foule.gdshader`), `flammes.png` et sa licence.
- **Vérifié** : images PC et rendu téléphone, de jour et de nuit ; bouton touché au doigt ; dix chocs, feu, tonneaux, `accident:mistral`, `route route2 bosse`, les 21 courses.
- **Fluidité** : en feu 102 images/s sur PC contre 116 réparée, comme avec l'ancien feu ; rendu téléphone sur PC, 222 contre 234.
- **Pas vérifié** : flaque sur une pente en image, passants de nuit sur le rendu téléphone, volumes des sons à l'oreille, vrai iPhone.

## 29/12/2026 : tonneaux, éclats au sol et ralenti (Livio, B4 partie 3)

- **Pour le joueur, tonneaux** : une voiture qui part de côté et bute sur une bordure, une glissière ou un talus passe par-dessus et roule sur elle-même. Pareil avec deux roues sur un tremplin, ou en travers dans la terre à grande vitesse. Avant, aucune voiture ne se retournait. Les lourds, comme le Titan, restent debout.
- **Pour le joueur, toit** : il s'enfonce à chaque appui, jusqu'à 24 cm, avec le plafond et les montants de l'habitacle. Les vitres se fendent. Ensuite la voiture se remet sur ses roues en roulant, sans saut d'image.
- **Pour le joueur, éclats** : verre, plastique et peinture de la bonne couleur restent plus d'une minute sur la route. La tôle qui racle fait des étincelles.
- **Pour le joueur, ralenti** : une demi-seconde, seulement sur les plus gros chocs, 12 s au moins entre deux. Il se coupe dans Réglages, Conduite.
- **En course** : ni tonneau, ni ralenti, pour pouvoir toujours finir.
- **Fait** : section « tonneaux » de `vehicule.gd`, seuils `TONNEAU`, `TOIT_MAX`, `RALENTI` (`conduite.gd`), `ralentir` (`jeu.gd`), `eclats` (`effets.gd`), `eclat.gdshader`, `Habitacle.toit` (aussi utilisé par `auvolant.gd`).
- **Vérifié** : bordure prise à 125 km/h, quatre passages sur Mistral, Sélène, Nomade et Vesta, 0,8 à 4,1 tours, toutes debout à la fin ; à 80 km/h, cela dépend de la voiture ; petite bosse, jamais de tonneau (`essai.sh chocston:mistral`). Dix chocs, feu, `accident:mistral`, `route route2 bosse`, les 21 courses. Images PC et rendu téléphone (`tonneau`). Réglage du ralenti cliqué.
- **Fluidité** : sur PC, 100 images/s pendant le tonneau contre 104 et 114 juste avant ; rendu téléphone sur PC, 138 contre 144. Mesures prises pendant qu'un autre jeu tournait, donc variables : à reprendre au calme.
- **Pas vérifié** : sons à l'oreille ; tonneau en pleine circulation ; motos (elles gardent leur propre chute) ; vrai iPhone et manette (mis de côté).
- **Suite** : passe sur les détails (feu, huile, message « Roue arrachée » du téléphone, passants trop clairs près des phares la nuit).

## 29/12/2026 : feu, huile et fumée, vrais sons de casse (Livio, B4 partie 2)

- **Pour le joueur, huile** : un gros choc à l'avant perce le moteur. Il goutte, laisse une traînée, puis une flaque qui s'étale à l'arrêt. Une flaque fait vraiment glisser. Les voitures électriques n'ont pas de fuite (Kryos).
- **Pour le joueur, feu** : au-delà de 72 % de dégâts, le moteur chauffe : vapeur, fumée grise, fumée noire, puis flammes. Comptez 8 s à fond, 22 s au ralenti. Un message dit de descendre ou de réparer. Le feu éclaire autour de lui, noircit la tôle, coupe le moteur et s'éteint seul en 50 s environ. L'eau et la forte pluie l'éteignent ou l'empêchent. Rato ne se blesse pas.
- **En course** : jamais de feu, pour pouvoir toujours finir.
- **Sons** : feu, verre et tôle viennent de vrais enregistrements libres de droits (CC0), choisis par Livio. Les pièces arrachées s'entendent quand elles tombent.
- **Fait** : `feu.gd`, `huile.gdshader`, langues de feu (type 8 de `bouffee.gdshader`), `foyer` dans `vehicule.gdshader`, `_suites` (`vehicule.gd`), `Sols.huile`, seuils `FUITE`, `FEU_DEGATS`, `HUILE` (`conduite.gd`), `tools/son/libres.py` et `game/assets/audio/LICENSE_CC0.txt`. `verre.wav` est remplacé par trois prises.
- **Vérifié** : délais du feu, pluie, course et réparation (`essai.sh chocsfeu:mistral`, aussi Titan) ; dix chocs sur Mistral et Nomade ; les 21 courses ; physique `route route2 bosse`, `accident:mistral`, `accident:titan` ; images PC de jour et de nuit, rendu téléphone de jour (`choc_feu`).
- **Huile, virage à 72 km/h** : la Mistral s'écarte de 7,2 m au lieu de 11,8 m au sec, le Titan de 5,5 m au lieu de 10,2 m.
- **Fluidité** : voiture en feu 102 images/s sur PC contre 116 réparée ; rendu téléphone sur PC, 217 en feu.
- **Pas vérifié** : aucun son à l'oreille ; feu de nuit sur le rendu téléphone ; vrai iPhone et manette (mis de côté).
- **Reste de B4** : tonneaux et débris ; ralenti, à décider.

## 29/12/2026 : roues et portières abîmées, crédits illimités (Livio, B4 partie 1)

- **Pour le joueur, roues** : un choc près d'une roue la tord : elle penche, tourne en huit, freine un peu et la voiture tire de ce côté. Un très gros choc l'arrache : elle part en roulant, le moyeu racle la route avec des étincelles, la voiture avance encore, mais lentement et de travers. Touche R pour réparer.
- **Pour le joueur, portières** : après un choc de côté, la portière ne ferme plus. Elle s'ouvre au freinage et dans les virages, puis s'arrache au choc suivant et reste au sol. Rato peut monter et descendre avec une portière cassée ou partie.
- **En course** : les roues se tordent à moitié au plus et ne partent jamais, pour pouvoir toujours finir.
- **Crédits et éclats illimités** : interrupteur dans Réglages, Partie, sous le mode admin. Rien n'est retiré à l'achat, et le vrai solde revient quand on le coupe.
- **Fait** : `_heurte_roue`, `perdre_roue`, `_roues_abimees` (`vehicule.gd`), `_flanc`, `_battant` (`modele.gd`), `Debris.rouler` (`debris.gd`), seuils `CHOC_ROUE`, `CHOC_ROUE_PART`, `CHOC_PORTE` (`conduite.gd`), `infini` (`sauve.gd`). Essais : `essai.sh chocs:mistral`, parties `choc_roue` et `choc_porte`.
- **Vérifié** : dix chocs différents sur Mistral, Nomade, Sélène et Titan, les 21 courses, physique `route route2 bosse accident`, choc en ville, images PC et rendu téléphone, interrupteur cliqué.
- **Fluidité** : voiture cassée 112 images/s sur PC contre 120 réparée ; rendu téléphone sur PC, environ 255 dans les deux cas.
- **Pas vérifié** : son du moyeu qui racle à l'oreille, vrai iPhone et manette (mis de côté).
- **À savoir** : portes coulissantes et verrières ne s'abîment pas. Sur téléphone, le message « Roue arrachée » ne dit pas encore comment réparer.
- **Reste de B4** : feu, huile et fumée ; tonneaux et débris ; ralenti, à décider.

## 29/12/2026 : la conduite change avec le sol et la météo (Livio, B3)

- **Pour le joueur** : chaque sol se conduit différemment : route sèche ou mouillée, flaques, pavés, piste, boue, herbe, sable, neige, verglas. Les pistes de terre et les routes enneigées avaient jusqu'ici l'adhérence du goudron. La caisse penche et plonge un peu plus, les réceptions de saut écrasent la suspension. Boue, gravier et eau giclent sous les roues, avec un son pour la neige tassée et les flaques.
- **Nouveau réglage** « Conduite » : Simple, Normale, Réaliste. En Réaliste, un freinage à fond bloque les roues et l'aide au contre-braquage est faible.
- **Repères, Mistral, freinage depuis 100 km/h** : sec 29 m, mouillé 42, piste 35, boue 49, herbe 40, sable 47, neige 55. Le Nomade et le Criquet perdent beaucoup moins.
- **Adversaires** : ils ralentissent sous la pluie, sur la neige et sur les sols mous.
- **Fait** : `sols.gd` (nature du sol, adhérence, bosses) sert aux voitures, à l'attelage, au traîneau, aux effets et aux sons. Essais : `essai_sols.gd` (`sols:`, `pente:`, `saut:`, `modes:`, `nature`) et `tools/jeux/sol_*.json`.
- **Vérifié** : les 21 courses se terminent. Physique `route route2 route3 air eau bosse glisse`. Images PC sur piste, boue, pluie, neige et sable ; rendu téléphone sur piste, boue, pluie et neige. Réglage cliqué sur les deux rendus.
- **Fluidité** : pas de baisse mesurée sous la pluie et dans la boue. PC : 74 à 77 images/s. Rendu téléphone sur PC : 107 à 112. Au premier passage, des gels d'une demi-seconde apparaissent, avec ou sans ce changement.
- **Nomade à 32°** : ce n'était pas un défaut. Il monte 38° sur un plan et 43° sur la vraie colline ; l'ancien essai l'envoyait contre une paroi de 55°.
- **Pas fait** : remorques et charges lourdes, car aucun véhicule ne tracte de remorque aujourd'hui.
- **Pas vérifié** : sons à l'oreille, vrai iPhone et manette (mis de côté).
- **À savoir** : la Descente de la Couronne est plus difficile : environ 12 s de plus pour les premiers, et une voiture s'y accroche encore dans un virage. Le verglas vient de `World.verglas` (zone Monde) : le déplacer change la conduite.

## 29/12/2026 : revue des 48 véhicules, et des mains qui tiennent vraiment (Livio, B1)

- **Pour le joueur** : Rato serre le volant, le guidon, le manche ou les rênes. Ses doigts se ferment jusqu'au contact, volant tourné compris. Il prend vraiment le levier de vitesses et le frein à main. Sa tête ne traverse plus le toit de la Lame 40, de la Tempest ni de l'Aéro 6. Feux de recul et clignotants marchent. Le train de la Foudre se replie. La nuit, les cadrans se lisent et les boutons n'éblouissent plus.
- **Les fiches** : [VEHICULES.md](VEHICULES.md), une ligne par véhicule.
- **Fait** : `prises.py` relève la commande tenue par chaque main (`prises.json`), `perso.gd` aligne la main (`_tenue`), `os_rato.gd` ferme les doigts (`_contact`), `auvolant.gd` suit la forme de la jante (`bord`). `feux.py` relève la place des feux (`feux.json`).
- **Vérifié** : 48 véhicules mesurés, sur PC et en rendu téléphone : la main est à moins de 1 cm de sa commande. Tête mesurée droite, à gauche et à droite. Volant tourné en images sur 8 véhicules, vitesses et frein à main sur 4 voitures. Montée et descente sur 2 véhicules. Physique `route route2 route3 air eau bosse`.
- **Fluidité** : pareille sur PC (environ 125 images/s dehors, 110 au volant). En rendu téléphone sur PC, environ 181 images/s contre 187 avant, soit 0,2 ms de plus par image.
- **Pas vérifié** : vrai iPhone et manette, mis de côté pour l'instant.
- **À savoir** : à relancer après un changement de volant, de guidon ou de manche : `prises.py`. La nuit, les passants tout près des phares paraissent trop clairs : vu, pas traité.

## 28/12/2026 : Rato vit au volant (D4)

- **Pour le joueur** : Rato regarde dans le virage, vers ses voisins et ses rétroviseurs, et par-dessus l'épaule en marche arrière. Ses mains suivent le volant et le reprennent, sa main droite passe les vitesses au levier, ses pieds sont sur les pédales. Son corps encaisse freinages, virages et bosses. Il se crispe environ une demi-seconde avant un choc, puis il est sonné. Il réagit au froid, à la pluie, à la musique, à la victoire, à la défaite et à un accrochage. À l'arrêt, il s'occupe. À moto, il pose un pied.
- **Vu de dehors** : les vitres d'origine sont plus claires, la voiture conduite reçoit la vraie planche de bord et un volant qui tourne. Rato y est en version détaillée sur PC.
- **Fait** : `auvolant.gd` (nouveau). `Perso.plus`, `lache` et `vif` ajoutent ses mouvements à la pose. `planche` (`vehicule.gdshader`) cache la planche de bord simple, `cabine` (`perso.gdshader`) éclaire Rato dans un habitacle.
- **Vérifié** : images de 13 véhicules, dont 2 aussi en vue intérieure, choc contre un mur, montée et descente, rendu téléphone de 2 véhicules, physique `route`, `bosse` et `accident`, course `cala`. Coût : 0,1 ms par image pour la planche de bord, 0,04 ms de calcul.
- **Pas vérifié** : vrai iPhone, manette, fluidité du rendu téléphone, réactions de victoire et de défaite à la fin d'une vraie course (seulement déclenchées à la main).
- **À savoir** : avions, hélicoptères et sous-marin : la tête et le corps vivent, mais les mains restent aux commandes. Les vitres de l'Alizé et du Colibri restent opaques vues de dehors. Les engins spéciaux n'ont pas les gestes des mains.

## 28/12/2026 : Rato moins robotique, et glissade sur la neige (retour de Livio)

- **Pour le joueur** : au départ, la tête et le buste partent en avant avant les jambes. En course, les épaules tournent à l'opposé du bassin, le buste se penche et se tasse à chaque foulée. En descente, les bras s'écartent pour l'équilibre. S'il court dans une pente enneigée, il glisse : genoux pliés, bras qui cherchent l'équilibre, queue en balancier, traces et poudre. On dirige à gauche et à droite, on freine en tirant vers l'arrière. S'il percute un arbre, il tombe.
- **Fait** : état `glisse` dans `allure.gd` (`_glisse`, `_torse`, `elan`, `equi`) et `_glisse` dans `joueur.gd`. Partie d'essai : `tools/jeux/rato_glisse.json`.
- **Vérifié** : glissade, virages, freinage, choc contre un sapin, sauts, roulade, demi-tour, 4 chutes en forte pente ; images PC et rendu téléphone.
- **Pas vérifié** : fluidité remesurée, vrai iPhone, manette, son de la glissade à l'oreille.
- **Après réunion avec la carte V3** : marche, glissade, chutes, moto et choc rejoués, les 21 courses se terminent. La caméra à pied garde la règle des tunnels.
- **À savoir** : en rendu téléphone, les traces dans la neige sont plus foncées que sur PC.

## 28/12/2026 : Rato marche, court, tombe et se relève (Livio, D1 et D2)

- **Pour le joueur, à pied** : Rato a du poids. Il marche, trotte puis court, freine avant de repartir dans l'autre sens, ralentit en montée et dans la neige. Ses pieds se posent vraiment sur les pentes et les trottoirs. Il saute avec son élan, plie les genoux en retombant et fait une roulade si c'est haut. La queue, les oreilles et la tête suivent. À l'arrêt, il renifle, se gratte, s'étire, regarde autour de lui.
- **Pour le joueur, les chutes** : une voiture le renverse, un choc à moto ou en quad l'éjecte (pas pendant une course), une grande chute le met au sol. Il se protège la tête, glisse selon le sol, puis se relève à sa façon selon qu'il est sur le dos ou sur le ventre. Jamais de sang.
- **Pour le joueur, caméra à pied** : plus douce, elle évite les murs et recule un peu au sprint.
- **Fait** : `allure.gd` (pas, sauts, roulade, relevé, queue, oreilles), `culbute.gd` (corps souple en 13 points avec limites aux articulations), `joueur.gd` réécrit, caméra `_pied` dans `camjeu.gd`, `ejecte` dans `jeu.gd`, bruit de pas lancé par le pied qui se pose (`sons.gd`), oreilles mobiles dans les shaders du personnage.
- **Vérifié** : `verif.sh`. Pied posé : 0 cm de glissement en marche, trot et course établis, jusqu'à 2,6 cm par image au freinage, au demi-tour et sur un escarpement. Plus de 20 chutes au hasard sur six lieux : il se relève toujours, aucun genou à l'envers de plus de 5 cm. Sur les 12 chutes contrôlées avec le vrai sol, aucun membre dessous. Monter en voiture, descendre, nager, vue à la première personne. Essais de physique des véhicules, 17 courses terminées (avant le dernier réglage du bassin, qui ne touche que Rato à pied). Images regardées sur PC et en rendu téléphone.
- **Fluidité** en ville : 56 à 73 images/s après, 58 à 68 avant, avec un autre jeu ouvert sur le PC. Les scripts de Rato prennent environ 0,1 ms de plus par image. À remesurer au calme.
- **Pas vérifié** : un vrai iPhone, la manette, les sons à l'oreille, une traversée complète de la ville et d'une montagne sans coupure.
- **À savoir** : sur une paroi très raide il glisse longtemps, et met jusqu'à 8 secondes à se relever. `World.height` s'écarte du vrai sol de collision jusqu'à 38 cm en pente raide : pour poser quelque chose précisément, utiliser un rayon.

## 28/12/2026 : retours de Livio sur les vidéos (dérapage, moto, avion, engins)

- **Pour le joueur** : en dérapage, la voiture tourne vraiment du côté où on braque au lieu de filer tout droit. Rato se déhanche sur la moto, regarde la sortie du virage, se couche à grande vitesse et se lève sur les bosses. L'avion a de l'inertie, serre ses virages quand on tire, y perd de la vitesse et peut décrocher. Le Réacteur se penche à fond dans tous les sens et ses flammes évitent les pieds. Les pattes de l'Échassier ne se croisent plus et l'eau réagit à chacune. La neige du Blizzard ne bouche plus la vue. La caméra de l'Orbe recule quand elle porte une voiture.
- **Fait** : `DERAPE_VIRE`, `DERAPE_MORD` et `CAM_VIRAGE` dans `conduite.gd` ; `_avion` refait dans `vehicule.gd` ; `_vivre` dans `jeu.gd` et pose « moto » dans `pose.gd` ; anneaux dans l'eau avec `water.onde(point, force)`, réutilisables par d'autres engins.
- **Vérifié** : Brutus à 90 km/h, frein à main : 74° de virage en 1,5 s contre 36° avant. Pieds de l'Échassier : jamais à moins de 2 m l'un de l'autre pendant les essais. Flammes : à 28 cm au moins des pieds. Les 17 courses finissent. Fluidité comparée avant et après, à la suite : pas d'écart visible, mais un autre jeu tournait sur le PC, à remesurer au calme. Rendu téléphone regardé sur PC.
- **Pas vérifié** : un vrai iPhone, la manette, les sensations au volant.

## 28/12/2026 : cinq engins insolites (Livio)

- **Pour le joueur** : cinq véhicules qui ne se conduisent pas comme une voiture, dans l'onglet « Insolites ».
  - **L'Échassier** marche sur quatre pattes. Chaque pied se pose vraiment, reste planté, puis repart. Il enjambe les voitures, traverse le lac à pied et s'accroupit pour laisser descendre Rato.
  - **Le Réacteur** se porte sur le dos : Rato court, décolle, se couche en vol rapide, se cabre pour freiner et se pose debout.
  - **Blizzard** glisse sur trois skis, poussé par son hélice. Presque pas de frein : il faut anticiper.
  - **Quadrige** : deux motos tirent un char. Les motos tournent d'abord, le char suit et chasse vers l'extérieur.
  - **Orbe** va dans tous les sens sans tourner, monte tout droit, et son rayon (touche F) soulève une voiture. Sans commande, près du sol, elle se pose.
- **Fait** : modèles dans `tools/vehicles/rato5.py` et `tolerie.py` ; sons `marche` et `ovni` (`moteurs.py`), `engins` (`effets.py`) ; un script par engin (`marcheur.gd`, `jetpack.gd`, `traineau.gd`, `attelage.gd`, `soucoupe.gd`) sur une base commune, `engin.gd`. Bouton nitro du téléphone déplacé en vol : il touchait la flèche « monter ». Pas de pneus ni de freins à l'atelier pour les engins qui n'en ont pas.
- **Vérifié** : `verif.sh`, parties d'essai `en_*` sur PC et en rendu téléphone, vue conducteur, garage et menus, essais `route route2 route3 bosse` identiques à `main`, `air` et `eau` sans anomalie, les 17 courses se terminent.
- **Fluidité** au même endroit : PC 102 à 112 images/s avec les nouveaux engins, 115 avec la Mistral ; rendu téléphone (sur ce PC) 208 à 262, Mistral 225 à 281 selon l'ordre de mesure.
- **Pas vérifié** : un vrai iPhone, la version web exportée, une manette, les sons à l'oreille.
- **Piège** : dans `if a: if b: x` suivi de `else:` à la ligne, le `else` va au second `if`. Et une instruction écrite après `break;` sur la même ligne ne s'exécute jamais.

## 28/12/2026 : vrai garage, nouvel atelier et caméra par pièce (Livio)

- **Pour le joueur, garage** : une vraie pièce remplace le hall vide : rideau métallique peint au nom du garage, porte ouverte sur le paysage selon l'heure, pont élévateur avec une autre voiture du joueur, établi, outils, pneus, moteur en réparation, éclairage en hexagones qui se reflète sur la carrosserie, logo du garage au sol. Les très longs véhicules (avions, bus, Condor) font retirer le pont et les objets autour.
- **Pour le joueur, atelier** : menu fin à gauche (cinq onglets, une liste courte, une famille de pièces à la fois, prix, « Acquis », coche sur la pièce posée), couleurs et styles en bas, petite fiche avec ce que la pièce essayée change, en vert ou en rouge. Les améliorations du moteur s'essaient aussi avant l'achat. Échap ou la flèche revient à la liste, puis à l'accueil.
- **Pour le joueur, caméra** : elle va voir la pièce choisie (aileron, roue au ras du sol, échappement, capot ouvert…) et reste dessus quand on tourne la voiture. Onglet Néon : la lumière baisse.
- **Corrigé** : la bannière d'annonce passait derrière le compteur de crédits sur petit écran.
- **Fait** : `tools/blender/atelier_images.py` (logo, affiches, écrans) puis `atelier_decor.py -- cuire` (Blender, environ 4 minutes : pièce, lumière et reflets précalculés dans `game/assets/decor`). `-- vue` donne un aperçu. Matière dans `atelier.gdshader`, reflets dans `atelier_ciel.gdshader`, cadrages dans `_vue_piece` (`garage.gd`), interface dans `_p_atelier` (`menu.gd`).
- **Vérifié** : `verif.sh`, achats, refus et relecture de la sauvegarde par vrais clics (`at_achat`), chaque famille de pièces, dix véhicules de toutes tailles, toutes les pages du garage, invocation, jour, soir et nuit, PC et rendu téléphone, essais de physique `route bosse glisse` (bosses : résultats identiques à `main`), les 17 courses se terminent.
- **Fluidité du garage**, mesurée contre `main` : temps de la carte graphique égal ou plus bas (PC 2,9 ms contre 3,1 à 3,2 à l'accueil, 1,8 contre 2,0 à 2,1 à l'atelier ; rendu téléphone égal).
- **Déjà là avant** : dans l'essai `bosse`, le Nomade reste bloqué après 6 m sur une pente de 32°.
- **Pas vérifié** : un vrai iPhone, une manette, la version web exportée, la fluidité en conduite (dessin du monde non modifié).

## 28/12/2026 : dérapages, tôle froissée et atelier (Livio)

- **Pour le joueur, dérapages** : on peut partir en glisse au frein à main, en freinant dans le virage, en levant le pied ou en balançant la voiture d'un côté puis de l'autre. Contre-braquer à fond sur les gaz fait basculer la voiture dans l'autre sens. Un score s'affiche, multiplié à chaque changement de côté, perdu en cas de choc, et rapporte quelques crédits. Une petite traction comme la Mistral ne glisse qu'au frein à main.
- **Pour le joueur, accidents** : la tôle se plie dans le sens du choc, le capot s'ouvre, les pare-chocs pendent puis s'arrachent et restent sur la route, avec la poutre métallique visible derrière. Phares cassés éteints, vitres fissurées ou brisées. Réparer remet tout.
- **Pour le joueur, atelier** : 20 voitures à équiper : moteur visible capot ouvert et différent à chaque niveau, ailerons, lames, bas de caisse, ailes élargies, diffuseurs, échappements, prises d'air, barres de phares, hauteur, 7 jantes, étriers, bandes, vitres teintées. On essaie la pièce sur la voiture avant de l'acheter ; une pièce achetée se remet gratuitement.
- **Fait** : `tools/vehicles/atelier.py` et `jantes_atelier.py` (Blender) produisent `a_*.vmsh`, `moteur_*.vmsh`, `j_*.vmsh` et `atelier.json` ; déformation dans `tole.gdshaderinc` ; pièces arrachées dans `debris.gd` ; glisse dans `_transfert` et `_derape` (`vehicule.gd`) ; score dans `hud.gd`. Réglages dans `conduite.gd`.
- **Vérifié** : les 17 courses finissent, essais de physique, achats faits par de vrais clics puis relus depuis la sauvegarde, les 20 voitures équipées regardées des deux côtés, accidents de jour, de nuit et en ville, PC et rendu téléphone.
- **Fluidité** : inchangée. Trois passages alternés avant et après : PC 128 images par seconde en ville et 94 à 102 en course, rendu téléphone environ 265 et 184. Le premier passage PC, bridé car l'ordinateur était sur batterie, est écarté. Environ 9 Mo de plus à télécharger pour le jeu.
- **Pas vérifié** : un vrai iPhone, une manette. La sensation de glisse reste à juger par Livio.

## 28/12/2026 : conduite plus réaliste (dérapages, accidents, vitesses, nitro), demandé par Livio

- **Dérapage** : avec Espace en virage, la voiture tourne vraiment au lieu de filer tout droit. À 90 km/h, en 1,5 s, la trajectoire tourne de 34° avec la Mistral (17° avant), 39° avec la Vesta (11° avant), 36° avec le Brutus (12° avant). L'angle se tient tout seul entre 32 et 43° selon la voiture (il montait jusqu'à 70°).
- **Accidents** : après un gros choc, le moteur coupe jusqu'à 1,9 s, les pneus glissent et la voiture peut partir en toupie. Tôle enfoncée jusqu'à 52 cm (26 avant), en plis ; un petit choc n'efface plus une grosse bosse. Morceaux et verre projetés, vapeur du radiateur, puis fumée noire. Très abîmée, la voiture perd de la puissance et peut tirer d'un côté. **R répare**, sortir du garage aussi.
- **Vitesses** : toutes les voitures, motos et quads accélèrent moins fort, surtout les simples. 0 à 100 : Mistral 7,3 s (5,5 avant), Solane 6,6 (4,6), Vesta 5,0 (3,6), Livreur 15,4 (10,3), Sélène 2,7 (2,2). Vitesse maximale baissée pour dix véhicules trois étoiles (Mistral 188 km/h au lieu de 212).
- **Nitro** : plus fournie d'office. Elle s'achète à l'atelier (Performances), seulement pour les sportives (liste `NITRO` de `catalogue.gd`). Comète, Zéphyr et Foudre l'ont d'origine. Poussée proportionnelle au moteur, recharge plus lente. Une amélioration « Nitro » déjà achetée reste valable, même sur une voiture hors liste.
- **Réglages** : tout est en haut de `conduite.gd` (`DERAPE_VIRE`, `WATT`, `DEPART`, `NITRO_…`, `CHOC_…`).
- **Essais ajoutés** : `essai.sh frein_main:mistral,vesta` et `essai.sh accident:mistral,selene` ; parties `choc1`, `choc2`, `choc_ville`, `nitro`.
- **Vérifié** : `verif.sh`, les 17 courses finissent, `route2 bosse air eau`, choc avec une voiture de la circulation, images PC et rendu téléphone.
- **Pas vérifié** : sensation au volant (à juger par Livio), vrai iPhone, comparaison d'images par seconde avant et après, difficulté des courses pour un joueur sans nitro. Hors course sur téléphone, il n'y a pas de bouton de réparation : il faut passer par le garage.

## 28/12/2026 : véhicules V3, reprise des voitures avec le dernier atelier

- **Défauts relevés à la relecture, corrigés** : Y du phare de la Vulcan (une seule pièce, bouts droits) et nervures derrière ses feux ; lames de la grille arrière de la Tempest qui entraient dans le feu ; marche de la bande avant de la Kryos ; pointes de la calandre de l'Atlas (même écart partout) ; coin de poupe et liston de la Riviera ; semelle de l'aile avant de la Monoplace.
- **Trouvé en plus, et corrigé** : les prises d'air de capot du Kairos et du Nomade se dessinaient sur le pare-brise, celles du Bûcheron et du Titan touchaient son joint ; ailette tordue de la Comète ; angle de l'échappement de l'Ambre.
- **Joint noir au pied des vitres** : il suit maintenant le bord exact du pavillon sur toutes les voitures de l'atelier, coins compris. Avant, il coupait les angles ou disparaissait dans la caisse. Le pavillon est aussi plus lisse dans ses courbes.
- **Contrôles automatiques ajoutés** : prise d'air sous une vitre, creux sans fond (`forge.py`), lame qui entre dans un feu (`controle.py`, qui compare déjà la gauche et la droite).
- **Refait** : les 21 voitures de `voitures3.py`, l'Aurion, la Riviera et la Monoplace ; vues de loin et vignettes. Poids de près : +20 % au plus ; versions légères : de -36 à -54 %.
- **Vérifié** : 12 vues en blanc mat pour douze voitures, gros plan du pare-brise pour toutes ; en jeu, PC et rendu téléphone, Kairos, Nomade, Bûcheron et Mistral. `verif.sh` bon.

### Contrôle final V3

- 17 courses sur 17 finies. Essais `route route2 route3 air eau bosse` lancés sans erreur. Fiches des véhicules : seuls les noms des jantes et la place des flammes de la Comète changent.
- Images par seconde, mesurées avec Sélène, Tempest, Nomade et Kairos : 0,1 ms d'écart au plus, PC et rendu téléphone.
- **Imparfait** : vitres opaques du bus et du camion ; légères facettes en haut du bus ; rampe de la patrouille fixe ; taxi et patrouille gardent la caisse de la Solane ; jamais essayé sur un vrai iPhone ; version web pas reconstruite.
- **À reprendre** : attendre l'accord de Livio avant de fusionner la pull request 14.

## 28/12/2026 : véhicules V3, groupe 10 (taxi, patrouille, bus, camion)

- **Pour le joueur** : Taxi : la nouvelle Solane avec un lumineux « TAXI » lisible des deux côtés, damier le long des portes, protections noires, enjoliveurs. Patrouille : rampe bleue, pare-buffle, portes claires marquées PATROUILLE, numéro 47 sur le toit, jantes noires, deux antennes. Bus : face vitrée arrondie, girouette lumineuse, portes doubles à droite, bandeau de vitres, livrée en vague qui contourne les roues, moteur à persiennes, vraies jantes. Camion : cabine à grande calandre et visière, déflecteur galbé, caisse nervurée à bandes inclinées, rideau et hayon, réservoir, coffre, échappement vertical.
- **Vue conducteur du bus et du camion** : avant, une vitre noire bouchait la route. Elle est dégagée, avec une planche de bord et un volant simples.
- **Rampe bleue** : une ligne dans `modele.gd` (couleur du néon pour la patrouille seulement). Elle reste fixe, elle ne clignote pas : le réglage `gyro` du shader existe, mais rien ne l'allume dans le jeu.
- **Inchangé** : roues, collisions, caractéristiques, place du conducteur. Dans `vehicules.json`, seuls les noms des jantes changent. Recettes : `voitures3.py` (taxi, patrouille) et `trafic3.py` (bus, camion).
- **Vues de loin** (`t_`, `u2_`, couleurs) refaites, même poids. `lointain.py` retire maintenant les nervures et les baguettes des longs véhicules : elles déformaient la cabine du camion.
- **Vérifié sur PC et en rendu téléphone** : jour, nuit, autre couleur, abîmé, vue conducteur, 12 vues en blanc mat. `verif.sh` bon ; course `cala` finie avec la patrouille et `nuit` avec le camion ; `essai.sh carac` normal pour les quatre. Pas essayé sur un vrai iPhone.
- **Images par seconde**, anciens et nouveaux modèles alternés, quatre à l'écran : aucune différence mesurable (8,0 et 7,6 ms par image sur PC, 3,0 ms en rendu téléphone, à 0,1 ms près).
- **Poids, roues comprises** : de près, -5 % (Taxi), -1 % (Patrouille), +20 % (Bus et Camion, la limite : ils partaient de simples boîtes) ; version légère, -49 à -68 %.
- **Encore imparfait** : pas d'intérieur visible derrière les vitres teintées du bus et du camion ; petites facettes sur l'arrondi avant du toit du bus.

## 28/12/2026 : véhicules V3, groupe 9 (les six appareils volants)

- **Pour le joueur** : Foudre F-9 : chasseur à double aile en triangle, entrées d'air en biseau, tuyères en dents de scie, F-9 sur le nez et 9 sur les dérives. Condor : nez vitré presque droit, caisse haute, deux turbines ouvertes avec leurs aubes, treuil, porte sur rails, flotteurs latéraux qui portent les roues. Martinet 300 : gros capot rond ouvert sur sept cylindres, rayons de soleil sur l'aile, dérive haubanée. Colibri : bulle en goutte, poutre très fine, patins galbés, arceau de queue. Alizé : petit nez rond, cabine vitrée jusqu'à l'arrière, aile effilée. Cormoran : hydravion de brousse, moteur en étoile, cabine carrée, double hauban, flotteurs à marche, échelle.
- **Pièces tournantes neuves** : hélices à pales vrillées, rotors avec plateau et biellettes. Mêmes rayons et mêmes nombres de pales.
- **Inchangé** : collisions, caractéristiques, roues, place du pilote, vues pilote. `vehicules.json` n'est pas modifié. Tout est dans `tools/vehicles/avions3.py`.
- **Vérifié en vol, sur PC et en rendu téléphone** : jour, nuit, autre couleur, abîmé, vue pilote, 12 vues en blanc mat. `verif.sh` bon ; courses `ciel` finie avec le Martinet et `canyon` avec la Foudre ; `essai.sh air` : les six décollent, tournent et se posent. Pas essayé sur un vrai iPhone.
- **Images par seconde**, anciens et nouveaux modèles alternés, six appareils à l'écran : aucune différence mesurable (5,4 et 5,2 ms par image sur PC, 2,1 ms en rendu téléphone, à 0,1 ms près).
- **Poids** : de près, de -20 % (Colibri) à +17 % (Cormoran) ; version légère, de -18 % (Foudre) à égal (Colibri).
- **Trouvé à la relecture, et corrigé** : filets déchirés ou enfoncés dans la coque, échappements ouverts sur le vide, pneus qui perçaient leur carénage, turbines du Condor noyées dans le capot et phares avant cachés sous sa peau, feux et taquets qui flottaient.
- **Encore imparfait** : le nez vitré du Condor garde de légères facettes ; à travers les vitres du Condor, du Colibri, de l'Alizé et du Cormoran, on ne voit pas d'intérieur (vitres teintées, comme avant).
- **Ensuite** : groupe 10 (véhicules de la circulation), puis refaire les voitures des groupes 1 à 3 avec les dernières corrections de l'atelier et les défauts relevés à la relecture (Y du phare de la Vulcan, feux arrière droits de la Tempest, bande avant de la Kryos, calandre de l'Atlas, poupe de la Riviera, aile avant de la Monoplace), puis contrôle général et les 17 courses.

## 28/12/2026 : véhicules V3, groupe 8 (les six bateaux)

- **Pour le joueur** : Lame 40 : deux coques en lame de couteau à redans, deux verrières d'avion de chasse, grandes dérives numérotées, quatre gros moteurs. Nautile : goutte d'eau cerclée, collerette rivetée, ballasts jumeaux, propulseurs carénés à cinq pales, croix de queue, bras articulé. Riviera : pont en lattes, deux cockpits, pare-brise en V, coque vernie couleur acajou, chromes, pavillon. Aéro 6 : jupe à plis, grande bulle, soufflante à redresseurs, deux gouvernails arrondis. Écume : gros boudins à cônes, filière, console galbée, selle double, arceau avec radar. Raie : deux ailes de raie, selle à deux étages, cale-pieds striés, petite bulle, plage arrière.
- **Riviera** : la coque prend maintenant la couleur choisie dans le garage (acajou d'origine). Avant, elle restait en bois quelle que soit la couleur. Le pont reste en bois.
- **Inchangé** : flottaison, collisions, caractéristiques, place du pilote, vues conducteur. `vehicules.json` n'est pas modifié. L'hélice de l'Aéro 6 est celle d'avant.
- **Vérifié sur l'eau, sur PC et en rendu téléphone** : jour, nuit, autre couleur, abîmé, vue conducteur, 12 vues en blanc mat. `verif.sh` bon ; course `regate` finie avec la Riviera et la Lame ; `essai.sh eau` : les six flottent droit, le Nautile plonge et remonte. Pas essayé sur un vrai iPhone.
- **Images par seconde**, anciens et nouveaux modèles alternés, six engins à l'écran : 9,0 ms par image contre 10,1 et 6,2 contre 9,3 sur PC ; 3,7 contre 3,8 et 5,1 contre 6,1 en rendu téléphone.
- **Poids** : de près, de +4 % (Lame) à +20 % (Raie, la limite) ; version légère, de -1 % (Aéro) à -60 % (Écume).
- **Trouvé à la relecture, et corrigé** : poupe de la Riviera ondulée, filet de la Lame qui disparaissait dans la coque, numéro de la Raie coupé, main courante et taquets de l'Aéro qui flottaient de 3 cm, étrave de l'Écume ouverte au milieu, sangles ondulées.
- **Encore imparfait** : phares et soufflante de l'Aéro un peu anguleux (son budget est très petit) ; chiffres de la Lame taillés gros ; en vue conducteur de la Riviera, on voit le pont mais pas le tableau de bord, comme avant.

## 28/12/2026 : véhicules V3, groupe 7 (les sept motos)

- **Pour le joueur** : Zéphyr : aiguille volante, quatre réacteurs avec vraies hélices, deux dérives à bout lumineux. Lumen : un seul arc d'une roue à l'autre, roues sans moyeu, ruban de lumière continu. Faucon : flancs en lame ouverts sur le moteur, bec à deux fentes de lumière, ailerons. Spectre : électrique, batterie à ailettes apparente, moteur cerclé de lumière. Criquet : cross haute sur pattes, protège-mains, pneus à crampons. Vagabonde : rétro, deux cylindres, selle surpiquée, soufflets, rayons chromés. Libellule : scooter à tablier galbé, joues rondes, porte-bagages.
- **La fourche tourne** avec tout ce qu'elle porte (garde-boue, phare, compteurs), sur les cinq motos qui en ont une.
- **Inchangé** : roues, collisions, caractéristiques, place du pilote. Dans `vehicules.json`, seuls les noms des jantes changent.
- **Vérifié sur PC et en rendu téléphone** : jour, nuit, autre couleur, abîmée, vue conducteur, 12 vues en blanc mat. `verif.sh` bon ; courses `cala` et `nuit` finies avec la Faucon, `lianes` avec le Criquet, `canyon` avec le Zéphyr ; physique de route et de vol bonne. Pas essayé sur un vrai iPhone.
- **Images par seconde**, anciens et nouveaux modèles alternés, cinq motos à l'écran : 7,1 ms par image contre 7,2 et 6,7 contre 6,6 sur PC ; 3,1 contre 3,1 et 3,0 contre 3,0 en rendu téléphone.
- **Poids, roues comprises** : de près, de +3 % (Spectre) à +20 % (Criquet, Vagabonde, la limite) ; version légère, de 0 (Zéphyr) à -57 % (Lumen).
- **Trouvé à la relecture, et corrigé** : flanc de la Faucon retourné par une découpe ratée, réacteurs du Zéphyr à l'envers, pointes de la Lumen traversées par les pneus, compteurs de la Spectre et de la Lumen cachés par la coque, bord déchiré du garde-boue de la Libellule, pot du Criquet dans la plaque.
- **Atelier** : l'orientation des faces et les découpes sont maintenant contrôlées par le volume (`orienter` et `coupe`, dans `aurion.py`).
- **Encore imparfait** : ressorts anguleux de très près ; feux arrière de la Faucon très fins ; tableau de bord de la Spectre collé à la bulle.

## 28/12/2026 : véhicules V3, groupe 6 (Scarabée, Mule, Puce)

- **Pour le joueur** : Scarabée : vrai buggy de sable, cage en tubes, capot court, phares grillagés, rampe de quatre feux, longues suspensions à ressorts rouges, moteur à plat apparent, fanion. Mule : quad de ferme, deux grandes coques qui couvrent les roues, pare-buffle, treuil, porte-bagages avec corde et caisse, repose-pieds crantés. Puce : kart de course, châssis rouge apparent, baquet, numéro 7, radiateur, pot de détente, pontons.
- **Inchangé** : roues, collisions, caractéristiques, habitacles. Dans `vehicules.json`, seuls les noms des jantes changent.
- **Vérifié sur PC et en rendu téléphone** : jour, nuit, autre couleur, abîmé, vue conducteur, 12 vues en blanc mat. `verif.sh` bon, courses `cala` et `nuit` finies avec le Scarabée. Pas essayé sur un vrai iPhone.
- **Images par seconde**, anciens et nouveaux modèles alternés : 7,2 ms par image contre 7,2 et 6,7 contre 6,6 sur PC ; 2,9 contre 2,9 et 2,9 contre 2,9 en rendu téléphone.
- **Poids, roues comprises** : de près, Scarabée et Mule +20 % (la limite), Puce +9 % ; version légère, 47 à 62 % de moins.
- **Trouvé à la relecture, et corrigé** : trou au fond des phares et des feux de la Mule, coins du siège de la Puce, sangles enfoncées dans le coussin, barre de direction du Scarabée sans attache, caisse, crochet et siège qui flottaient de quelques millimètres.
- **Atelier** : nouveau contrôle automatique `trous` (forge.py) : il signale tout creux par lequel on voit le jour.
- **Encore imparfait** : ressorts anguleux de très près ; la Puce n'a pas de feux, comme avant.

## 28/12/2026 : véhicules V3, groupe 5 (Nomade, Bûcheron, Atlas, Livreur)

- **Pour le joueur** : Nomade : 4x4 à l'ancienne, panneaux plats, phares ronds, toit blanc, galerie chargée, prise d'air haute, roue de secours, jantes en tôle percée. Bûcheron : nez haut, calandre énorme, phares empilés, benne pleine de rondins, coffre à outils, arceau, cinq feux ambre sur le toit. Atlas : grand SUV chic, calandre à pointes de diamant, traits de lumière verticaux, montants arrière noirs, bandeau de feux. Livreur : fourgon à nez court et pare-brise géant, protections noires, deux portes arrière, dessin de colis sur le flanc.
- **Inchangé** : roues, collisions, caractéristiques, habitacles. Dans `vehicules.json`, seuls les noms des jantes changent.
- **Vérifié sur PC et en rendu téléphone** : jour, nuit, autre couleur, abîmé, vue conducteur, 12 vues en blanc mat. `verif.sh` bon, courses `cala` et `nuit` finies avec le Bûcheron. Pas essayé sur un vrai iPhone.
- **Images par seconde**, anciens et nouveaux modèles alternés : 7,5 ms par image contre 7,5 et 6,9 contre 6,9 sur PC ; 2,9 contre 2,8 et 3,0 contre 3,0 en rendu téléphone. Mesure faite avant les dernières retouches, qui ajoutent environ 1 000 triangles par voiture.
- **Poids, roues comprises** : de près, de -1 % (Bûcheron) à +15 % (Nomade) ; version légère, 41 à 50 % de moins.
- **Trouvé à la relecture en blanc mat, et corrigé** : filet clair coupé autour des lunettes arrière et coins de joints anguleux (le joint suit maintenant exactement la découpe de la vitre, dans `forge.py`), pied de la prise d'air du Nomade déchiré, charnières du Livreur à moitié enfoncées, baguettes sur le joint de porte. Kairos et Titan refaits avec ces corrections.
- **Encore imparfait** : petite pointe noire de 2 cm au pied du montant de pare-brise du Livreur ; joint de capot du Bûcheron un peu ondulé ; pare-chocs du Nomade très simples.

## 28/12/2026 : véhicules V3, groupe 4 (Brutus, Ambre 61, Kairos, Titan)

- **Pour le joueur** : Brutus 427 : nez en surplomb, calandre chromée à quatre phares, prise d'air qui sort du capot, échappements sous les portes, pneus à liseré blanc. Ambre 61 : ailes longues et rondes, bouche ovale, phares au fond de deux ovales, demi pare-chocs, jantes à rayons. Kairos RS4 : hayon droit, quatre longue-portée, double aileron, bavettes, pneus à crampons, numéro 8. Titan 6x6 : calandre à barreaux, une seule aile au-dessus des quatre roues arrière, benne avec roue de secours et bidons, cheminées.
- **Inchangé** : roues, collisions, caractéristiques, habitacles. Dans `vehicules.json`, seuls les noms des jantes changent.
- **Vérifié sur PC et en rendu téléphone** : jour, nuit, blanc, bleu, abîmée, vue conducteur, 12 vues en blanc mat. `verif.sh` bon, courses `cala` et `nuit` finies avec la Kairos. Pas essayé sur un vrai iPhone.
- **Images par seconde**, anciens et nouveaux modèles alternés : 7,2 ms par image contre 7,4 et 6,8 contre 6,8 sur PC ; 3,0 contre 2,9 et 3,0 contre 3,0 en rendu téléphone.
- **Poids, roues comprises** : de près, Brutus +4 %, Ambre +1 %, Kairos -5 %, Titan +10 % ; version légère, 42 à 54 % de moins.
- **Trouvé à la relecture en blanc mat, et corrigé** : toit de la Kairos qui débordait sur ses feux, plancher noir de l'Ambre visible derrière les roues, arceau avant du Titan qui finissait dans le vide ; dans le groupe 3, lame de flanc trop courte sur la Tempest.
- **À faire** : le même plancher noir dépasse un peu dans les passages de roues des voitures des groupes 1 à 3. La correction est dans `forge.py` ; elles seront refaites à la fin.
- **Encore imparfait** : manilles du Titan trop simples de près ; léger plissé dans l'angle arrière du toit de la Kairos et du Titan ; lentilles des longue-portée extérieures de la Kairos posées sans fixation visible.
- **À savoir** : `garage_cars.py` et `engins.py` sautent maintenant tous les véhicules refaits.

## 28/12/2026 : véhicules V3, groupe 3 (Tempest, F-01, Néon 86, Comète)

- **Pour le joueur** : Tempest LMP : ailes en pontons séparées de la cabine, phares à trois étages, dérive de requin, aile portée par le dessus. Monoplace F-01 : museau en aiguille, pontons creusés dessous, ailes à étages, suspensions visibles, arceau, jantes sombres et pneus à bande de couleur. Néon 86 : carrure carrée, ailes en caisson, phares rectangulaires, damier de feux, persiennes, aile géante. Comète Rocket : museau rond à cône d'entrée d'air, phares ronds, dérives à feu rouge, vrai moteur-fusée avec réservoir, tuyaux et tuyère nervurée ; la flamme sort maintenant de la tuyère.
- **Atelier** : `forge2.py` et `engins3.py` fabriquent les engins sans cabine de voiture (plusieurs coques, vraies ailes, panneaux). Ils serviront aux motos, bateaux et avions.
- **Inchangé** : roues, collisions, caractéristiques, habitacles. Dans `vehicules.json` : noms des jantes, et place de la flamme de la Comète.
- **Vérifié sur PC et en rendu téléphone** : jour, nuit, blanc, bleu, abîmée, vue conducteur, 12 vues en blanc mat. Contrôle automatique sans défaut sur trois voitures ; sur la Tempest, il reste un petit écart entre les deux sièges, invisible de dehors. `verif.sh` bon, courses `cala` et `nuit` finies avec la Comète. Pas essayé sur un vrai iPhone.
- **Images par seconde**, anciens et nouveaux modèles alternés : 7,3 ms par image contre 7,4 et 6,8 contre 6,8 sur PC ; 3,0 contre 3,0 et 3,1 contre 3,0 en rendu téléphone.
- **Poids, roues comprises** : de près, Tempest +6 %, F-01 +20 %, Néon 86 -28 %, Comète +10 % ; version légère, 42 à 52 % de moins.
- **Encore imparfait** : en vue conducteur de la Tempest, le montant gauche cache une bonne partie de la vue. C'était déjà le cas avant ; l'habitacle n'a pas été touché.

## 28/12/2026 : véhicules V3, groupe 2 (Vesta, Mistral, Solane, Chronos) et reprise du groupe 1

- **Pour le joueur** : quatre voitures refaites. Vesta R : coupé musclé à toit fuyant, trois griffes de lumière devant et derrière. Mistral : petite familiale ronde, gros yeux, becquet de toit, feux en C. Solane S : berline à trois volumes, calandre à lames horizontales, filets chromés, jantes à quinze rayons. Chronos 88 : coin rétro, deux nacelles de vol, ceinture lumineuse, enjoliveurs pleins ; elle replie toujours ses roues et s'envole.
- **Groupe 1 et Aurion repris** : phares de la Sélène en croissant étroit (l'ancien contour faisait des zigzags et le filet sortait), feu arrière de la Sélène d'un seul trait, Y de la Vulcan droit et entier dans son logement, vrai arrondi à l'arrière de la Kryos, lames de l'Aurion et sortie d'air de la Céleste rentrées dans leur logement, tableau de bord qui traversait le pare-brise abaissé, filets rouges des feux sans petits carrés.
- **Contrôle automatique** : chaque fabrication cherche les pièces qui dépassent de leur creux, les creux mal ouverts, les restes de peau et l'habitacle qui perce la vitre. `blender -b --python tools/vehicles/controle.py -- sortie id...` ajoute la symétrie, les pièces détachées et des gros plans sans reflets. Il retrouve bien l'ancien défaut de la Sélène.
- **Inchangé** : dans `vehicules.json`, seuls les noms des jantes changent. Aucun modèle hors de ces neuf voitures n'a changé.
- **Vérifié sur PC et en rendu téléphone** : jour, nuit, blanc, bleu, voiture abîmée, vue conducteur ; vol de la Chronos sur PC. `verif.sh` bon, courses `cala` et `nuit` finies avec la Vesta. Pas essayé sur un vrai iPhone, version web non refaite.
- **Images par seconde**, anciens et nouveaux modèles alternés, tout le groupe à l'écran : groupe 2, 7,6 ms par image contre 7,7 (de loin) et 7,4 contre 7,3 (de près) sur PC, 5,7 contre 5,6 et 6,8 contre 6,7 en rendu téléphone. Groupe 1 repris : égal ou plus rapide. Mesure faite avant les toutes dernières retouches, qui n'ajoutent presque rien.
- **Poids, roues comprises** : de près, de -21 % (Chronos) à +18 % (Aurion) ; version légère, 32 à 54 % de moins ; versions de circulation identiques.
- **À savoir** : `vehicule.gdshader` a une variante lisse des feux rouges, réservée aux voitures refaites (largeur du point = 1). Les autres véhicules gardent leur dessin.
- **Encore imparfait** : facettes visibles sur les ronds du modèle léger, vu de très près ; intérieurs simples derrière les vitres ; fines bandes d'ombre sur les carrosseries claires en rendu téléphone.

## 28/12/2026 : véhicules V3, groupe 1 (Sélène, Vulcan, Kryos, Céleste)

- **Pour le joueur** : quatre voitures refaites, chacune avec sa silhouette, ses phares et ses jantes. Sélène GTX : longue queue tombante, aile haute sur deux cols de cygne, phares et feux en croissant. Vulcan SV : coin à facettes, passages de roues à pans coupés, feux en Y, capot moteur à écailles. Kryos E : un seul arc du nez à la poupe, nez fermé, trait de lumière devant et anneau derrière. Céleste GT : long capot, cabine reculée, calandre à lames verticales, doubles phares ronds.
- **Finitions** : vrais joints creusés, vitrage d'un seul tenant avec joints réguliers, pneus à flanc bombé, jantes creusées avec disque et étrier visibles, bords arrondis, essuie-glaces posés sur la vitre. L'Aurion V12 reçoit les mêmes : jantes mieux finies, joints creusés, dérives de diffuseur logées dans leur creux, montant de pare-brise propre.
- **Inchangé** : empattement, roues, collisions, caractéristiques et habitacle. Dans `vehicules.json`, seuls les noms des jantes changent. À l'œil, la longueur bouge de 4 cm au plus, l'aile de la Sélène monte 10 cm plus haut, et le point le plus bas de la carrosserie remonte de 11 à 19 cm selon la voiture (cela ne change pas la conduite, qui n'utilise que la fiche). Aucun fichier de modèle hors de ces cinq voitures n'a changé.
- **Vérifié sur PC et en rendu téléphone** : jour, nuit, blanc, bleu, voiture abîmée, vue conducteur, gros plans. `verif.sh` bon, courses `cala` et `nuit` finies avec la Vulcan. Pas essayé sur un vrai iPhone, et la version web n'a pas été refaite.
- **Images par seconde**, anciens et nouveaux modèles alternés, cinq voitures à l'écran : 7,4 ms par image contre 7,5 sur PC, 3,1 contre 3,1 en rendu téléphone (sur ce PC). Pas de perte mesurable.
- **Poids** : 50 900 à 59 400 triangles de près (57 300 à 61 500 avant), 14 500 à 17 100 pour le modèle léger (20 700 à 21 700 avant). Les jantes ont maintenant une version légère.
- **À savoir** : `forge.py` est l'atelier commun, `voitures3.py` décrit chaque voiture. Refaire une voiture : `blender -b --python tools/vehicles/voitures3.py -- selene`, puis `lointain.py` et `peaux.py` si elle roule dans la circulation, et `vignettes.sh selene`.
- **Encore imparfait** : de légères stries dans les reflets de l'aile arrière de la Kryos et de la Sélène, vues de très près ; en rendu téléphone, de fines bandes d'ombre sur les carrosseries claires en lumière rasante.

## 27/12/2026 : nouvelle Aurion V12

- **Pour le joueur** : l'Aurion V12 a une nouvelle carrosserie et ses propres jantes. Flancs creusés avec une arête, vraies prises d'air, phares en fente, capot moteur à lames entre deux arcs-boutants, feux dans un bandeau sombre, bas de l'arrière en carbone. C'est l'essai de style : aucune autre voiture ne change.
- **Inchangé** : longueur, largeur et hauteur de collision, empattement, position et taille des roues, caractéristiques, habitacle. Dans `vehicules.json`, seul le nom du modèle de jante change (`r_super` devient `r_aurion`). Depuis le siège, on voit un peu plus les ailes et le haut de la portière ; la vue sur la route est la même.
- **Vérifié sur PC et en rendu téléphone** : route de jour et de nuit, garage, bleu, blanc, voiture abîmée, vue conducteur. Sur PC seulement : les quatre niveaux de détail. `verif.sh` bon, courses `cala` et `nuit` finies avec l'Aurion. Pas essayé sur un vrai iPhone, et la version web n'a pas été refaite.
- **Images par seconde**, ancien et nouveau modèle alternés dans la même partie, trois vues : sur PC, le nouveau est de 0,1 à 0,3 ms plus rapide par image ; en rendu téléphone (sur ce PC), 0,1 à 0,2 ms plus lent, soit 4 % au pire. Une première mesure, juste avant la retouche de l'arrière, donnait 0,1 ms d'écart au plus.
- **Poids** : autant de triangles ou moins à chaque niveau (56 408 contre 59 768 de près). Les fichiers pèsent 1 à 12 % de plus, car les arêtes franches demandent plus de points.
- **À savoir** : la voiture se refait avec `blender -b --python tools/vehicles/aurion.py`, puis `lointain.py -- aurion`, `peaux.py aurion` et `vignettes.sh aurion`. Ces deux derniers acceptent maintenant des noms et laissent les autres cases intactes. `garage_cars.py` saute l'Aurion pour ne pas remettre l'ancienne, mais garde ses réglages, dont la Vulcan se sert.
- **Encore imparfait** : ailerons du diffuseur un peu épais, joints de capot un peu pointillés en rendu téléphone, intérieur simple derrière les vitres.
- **Idées, non faites** : une peinture avec un vernis plus net et des reflets plus contrastés, des vitres un peu plus sombres. Elles sont communes à toutes les voitures.

## 27/12/2026 : réunion des branches de Livio

- **Pour le joueur** : page Statistiques (garage et pause), copie de secours de la partie, performances des fiches avec les améliorations, bilan des dix invocations avec les doublons, km/h ou mph dans les fiches. Les adversaires choisissent un couloir pour doubler. À pied, un saut demandé un peu trop tôt ou trop tard compte. La caméra ignore les poteaux qui passent vite. La pluie prend la lumière des phares et des lampadaires la nuit.
- **Fait** : `livio-stats-sauvegarde`, les étapes de qualité 0 à 8 et `main` réunis ; les véhicules prêtés par le mode admin ne comptent pas comme possédés. Huit des douze correctifs de `vaste-correctifs.patch` ajoutés ; le n° 10 y était déjà ; les n° 3 et 4 (conduite) attendent l'essai de l'étape 3, le n° 8 (contrôle automatique sur GitHub) attend l'accord de l'équipe.
- **Vérifié, sans carte graphique** : `verif.sh`, contrôles de sauvegarde, conduite identique avec et sans améliorations, choix des adversaires inchangé, les 17 courses finissent. Images par seconde et pluie de nuit : voir plus bas.
- **Ajouté sur le PC de Livio** : à grande vitesse sous la pluie, les gouttes proches de la caméra s'effacent ; elles barraient l'écran (`precip.gdshader`).
- **Vérifié sur le PC de Livio, avec carte graphique** : captures sur PC et en rendu téléphone des statistiques (garage et pause), du bilan des dix invocations, des fiches en mph, de la pluie de nuit et d'un dépassement. Partie d'une ancienne version relue en entier ; partie abîmée récupérée depuis la copie de secours, fichier abîmé gardé à côté. Physique identique à l'étape 8. Bancs du saut et de la caméra bons.
- **Courses**, trois passages des 17 avant et après : 51 arrivées sur 51 dans les deux cas, remises en piste de 41 à 15. Le choix et les réglages des adversaires n'ont pas changé, mais ils se gênent moins : leur temps médian à Sélène passe de 146 à 130 s, au Cratère de 205 à 197 s. Ailleurs, écart faible.
- **Images par seconde**, passages alternés avec l'étape 8 : écart médian de +1,5 % sur PC et +5 % en rendu téléphone ; course seule, -2,6 % sur PC et 0 % en rendu téléphone. Rien de visible au-delà du bruit de mesure (environ 10 %).
- **Pas vérifié** : vrai iPhone, correction de mémoire de la version web (`fuites_web.py`, demande les modèles d'export de Godot), remontée automatique de la qualité sur PC (elle demande la fenêtre au premier plan).

## 27/12/2026 : étape 8 du plan qualité, contrôle final (Livio)

- **Pour le joueur** : sur téléphone, le jeu est aussi fluide qu'au départ malgré les ajouts.
- **Fait** : textes ombrés, mini-carte, circulation lointaine et animaux hors champ allégés sur téléphone. Bilan et liste de ce qui reste dans [plan_qualite.md](plan_qualite.md).
- **Vérifié** : trois passages alternés avec l'étape 0. PC : 90 puis 99 images par seconde. Rendu téléphone, avec les données de la version livrée : 182 puis 187. Les 17 courses finissent, physique inchangée, `sauve.gd` non modifié. Pas essayé sur un vrai iPhone.

## 27/12/2026 : étape 7 du plan qualité, passants et circulation (Livio)

- **Pour le joueur** : des gens près des fermes, haltes, kiosques et villas. Moins de monde dehors la nuit et sous la pluie. Circulation plus dense le matin et le soir, calme la nuit.
- **Fait** : lieux des passants dans `game/assets/world/gens.json`, écrit par `tools/world/poser_decors.py` ; horaires dans `trafic.gd` (`HEURES`).
- **Vérifié** : passants vus sur quatre lieux (ferme, halte, kiosque, temple). Les 17 courses finissent, essais de physique presque identiques à l'étape 3. La circulation selon l'heure n'a pas été comparée image par image.

## 27/12/2026 : étape 4 du plan qualité, interface (Livio)

- **Pour le joueur** : la mini-carte se lit d'un coup d'œil, et un petit panneau annonce le prochain virage et la distance restante.
- **Fait** : carte plus grande, relief discret, routes plus nettes, nord indiqué, voiture placée plus bas pour voir ce qui arrive, zoom qui s'ouvre avec la vitesse ; objectif plus gros et seul au bord de la carte ; flèche de cap direct en vol et sur l'eau ; compte-tours fin qui rougit avant le changement de rapport ; ombre douce derrière le nom du lieu et la vitesse, illisibles sur la neige ; altitude qui sortait de l'écran en vol ; en course sur téléphone, la carte ne touche pas le classement.
- **Vérifié** : captures sur PC et en rendu téléphone, en ville, sur route, neige, désert, de nuit, à pied, en vol, en course, grande carte et menu pause. Trois passages alternés avec l'étape 3 : voir le tableau de la pull request. Pas essayé sur un vrai iPhone.

## 27/12/2026 : étape 3 du plan qualité, conduite (Livio)

- **Pour le joueur** : chaque véhicule a son caractère. Le Brutus part en dérapage et y reste, la Tempest colle à la route, le Nomade penche, le fourgon est lent à tourner. Les chocs secouent l'image et la manette vibre. Une voiture arrêtée ne recule plus en côte.
- **Fait** : tous les réglages réunis dans `conduite.gd` ; dérapage tenu à l'accélérateur et réglé au volant ; roulis, plongée au freinage et réponse du volant propres à chaque véhicule ; vue plus large avec la vitesse ; réglage « Vibrations » ; le dérapage recharge la nitro, ce qui était prévu mais ne marchait pas ; fumée et poussière réparées sur PC (elles étaient coupées en triangles).
- **Vérifié** : les 17 courses finissent ; mesures de 30 véhicules avant et après ; accélérations et adhérence maximale presque inchangées. Images par seconde : 114 en moyenne sur PC, contre 113 à l'étape 2. Captures regardées sur PC et en rendu téléphone.
- **Pas vérifié** : les vibrations avec une vraie manette ou un vrai téléphone. Sur iPhone, Safari ne permet pas de faire vibrer l'appareil. La sensation de conduite reste à juger par Livio.

## 27/12/2026 : étape 1 du plan qualité, bugs du jeu (Livio)

- **Pour le joueur** : la nuit, les phares éclairent la route plus loin et plus large, avec un bord doux sur téléphone. Les voitures de la rue n'apparaissent plus à moins de 60 m.
- **Vérifié** : cinq lieux de nuit sur PC et en rendu téléphone, 17 courses finies, essais de physique sans changement notable. PC : 105 images par seconde en moyenne (100 avant, écart dans la marge d'erreur).

## 27/12/2026 : état des lieux avant le plan qualité (Livio)

- **Pour le joueur** : rien ne change.
- **Fait** : visite des neuf régions, 18 points fixes, de jour, de nuit et sous la pluie, sur PC et en rendu téléphone. Les 18 défauts trouvés et les mesures sont dans [plan_qualite.md](plan_qualite.md).
- **Vérifié** : les 17 courses se terminent, essais de physique passés. PC : 100 images par seconde en moyenne sur les points de mesure, 64 à 68 pendant une course. Rendu téléphone (sur ce PC) : environ 210. Pas essayé sur un vrai iPhone.
- **À savoir** : les parties rejouées par `jeu.sh` ne prennent plus le clavier, la souris ni la manette. Avant, une touche pouvait ouvrir un menu et fausser toute la suite.

## 27/12/2026 : mode admin

Réglages, Partie, « Mode admin » : prête les 43 véhicules. Le couper ne retire que les véhicules prêtés (liste `admin` de la sauvegarde) ; un véhicule gagné entre-temps reste acquis. Vérifié sur PC avec `tools/jeux/admin.json`.

## 28/12/2026 : nouveau Rato (Livio)

- **Pour le joueur** : Rato est refait entièrement. Vraie tête de rat (museau, oreilles fines, paupières, mâchoire, incisives), mains roses à cinq doigts, sweat à capuche, jean et baskets aux plis simulés. Il cligne des yeux, regarde autour de lui, renifle, bouge les oreilles et ouvre la gueule quand il est essoufflé. Ses doigts s'écartent en tombant et se ferment sur les commandes.
- **Dans les véhicules** : la queue ne traverse plus rien. Elle est enroulée sur les genoux dans les cabines, relevée derrière sur les motos, quads et jet-skis, pendante sous le réacteur dorsal. Le dos se penche si les commandes sont loin.
- **Vêtements** : séparés du corps (`p_hab_*.vprs`), accrochés par `Perso.habits({haut, bas, pieds})`. Pour en ajouter un, il faut un patron dans `rato.py` et une simulation dans `rato_blender.py`. Le corps nu (`p_rato_nu`) existe mais le jeu ne l'affiche pas encore : enlever une pièce laisse un vide.
- **Technique** : les 23 os d'avant n'ont pas bougé, donc toutes les poses marchent. 52 os d'appoint sont calculés par `os_rato.gd`. `Perso.J` ne contient que les 23 premiers. Casquette, bonnet, casque, lunettes et audio sont retaillés sur la nouvelle tête.
- **À faire après une mise à jour** : `python tools/alleger.py`, sinon le rendu téléphone lit les anciens modèles (sous Windows, mettre `PYTHONUTF8=1` devant si la commande s'arrête sur une flèche).
- **Vérifié** : marche, course, saut, chutes, glissade, choc à moto, tous les accessoires, une vingtaine de véhicules, rendus PC et téléphone. Coût en ville : 0,1 ms au plus sur 9,4 ms par image.
- **Reste** : en vue conducteur, les mains sont encore les anciens gants de cuir. Pas essayé sur un vrai iPhone. Une perte de la carte graphique au démarrage d'un essai, avec trois parties lancées ensemble ; elle n'est pas revenue sur les essais suivants.

## 28/12/2026 : monter et descendre des véhicules (Livio)

- **Pour le joueur** : Rato marche jusqu'à la porte, l'ouvre, s'installe et la referme. Chaque famille a son geste : portes battantes, en ciseaux ou en papillon, portes coulissantes des avions et du bus, verrières qui se lèvent, trappe du sous-marin, échelle dépliable du jet et de l'échassier, dôme de la soucoupe, jambe par-dessus la selle, sangles du réacteur dorsal. Porte bloquée par un mur : il passe par l'autre côté.
- **Sauter en marche** : au-dessus de 18 km/h, appuyer deux fois. Il roule sur lui-même s'il va lentement, s'étale sinon.
- **Jamais bloquant** : un nouvel appui saute l'animation, et on peut accélérer ou marcher avant la fin. Repartir pendant l'approche annule.
- **Vue conducteur** : les gants sont remplacés par les vraies mains, manches et jambes de Rato. Sur les deux-roues, la vue part de ses yeux.
- **Technique** : `embarque.gd` (gestes), `portes.py` (formes, `p_*.vmsh` et `portes.json`), `tole.gdshaderinc` (découpe). La carrosserie n'est pas modifiée. `jeu.monter(v)` et `mettre_au_volant()` restent instantanés pour les courses, le garage et les essais.
- **Vérifié** : les 23 véhicules à portières ouverts un par un, une vingtaine de montées, sept descentes, sauts, deux côtés bloqués, geste interrompu, course lancée en plein geste, mer, pente, rendus PC et téléphone, essais de physique. Coût : dans la marge d'erreur des mesures (environ 9,7 ms par image en vue conducteur, avec ou sans le corps).
- **Reste** : changer de place une fois assis n'existe pas. Le rendu téléphone a été vu sur ce PC, pas sur un vrai iPhone.

## 28/12/2026 : grimper, ramper, nager (Livio)

- **Pour le joueur** : Rato enjambe les murets (Saut, ou tout seul en sprint), se hisse jusqu'à 2,70 m, monte les marches, s'accroupit (Ctrl), rampe (Ctrl maintenu), monte et descend aux échelles (E), nage la brasse et le crawl, plonge et sort de l'eau sur un quai. Sur une pente trop raide, il dévale assis au lieu de rester debout. Au téléphone, le bouton « plonger » sert aussi à s'accroupir et à ramper.
- **Dans la ville** : 35 échelles mènent aux toits de Port-Solane, et le muret qui entoure ces toits est devenu solide. **Megumin** : tout est dans `echelles.json`, à part des données du monde, qui n'ont pas changé. Si des immeubles bougent, refaire `tools/echelles.py`.
- **Corrigé au passage** : l'écume ne blanchit plus le corps du nageur ; depuis l'eau, on monte dans un bateau même avec de la houle ; sur certaines falaises, Rato n'est plus remonté sans fin par le filet de sécurité (le vrai sol y est plus bas que l'altitude théorique).
- **Technique** : `escalade.gd` cherche le rebord avec des rayons et pose les mains et les pieds dessus. Les véhicules ne s'escaladent pas ainsi (leur forme solide est plus basse que la carrosserie) ; on peut toujours sauter dessus.
- **Vérifié** : parcours d'obstacles de 0,7 à 2,5 m, passage de 72 cm, montée et descente d'une échelle, vue conducteur, sortie de l'eau, six pentes, anciens essais de marche, chutes et neige, rendus PC et téléphone. Coût des échelles en ville sur PC : dans la marge d'erreur, qui est d'environ 1 ms sur 14 ms.
- **Reste** : une partie des échelles seulement a été montée. Bouton tactile et manette pas essayés, vrai iPhone non plus.

## 29/12/2026 : des gestes humains (Livio)

- **Pour le joueur** : tous les mouvements de Rato à pied sont refaits à partir de vraies personnes : marche, course, sprint, saut, roulade, accroupi, quatre pattes, brasse, crawl, plongée, murs, murets, échelles, se relever sur le ventre ou sur le dos. En haut d'une échelle, il enjambe le muret du toit une jambe après l'autre.
- **Chutes** : les coudes et les genoux ne se plient plus à l'envers.
- **Technique** : tout est expliqué dans `docs/GESTES.md` (sources, licences, contrôle automatique). La glissade debout sur la neige reste calculée : aucun relevé libre ne la contient.
- **Vérifié** : contrôle image par image (articulations, membres dans le décor, à-coups) et à l'œil. Marche, nage et bateau : aucun défaut. Il reste quelques images limites en haut des murs, dans les sauts de muret, la roulade et au sol après une grosse chute. Anciens essais de marche, chutes et neige refaits. Rendu téléphone vu pour la marche, le sprint et l'échelle. Coût : 0,16 à 0,23 ms par image sur ce PC.
- **Reste** : bouton tactile, manette et vrai iPhone pas essayés.

## 29/12/2026 : usure et entretien (Livio)

- **Pour le joueur** : les voitures et les motos ont un réservoir (ou une batterie), se salissent, crèvent, et se soignent. Une seule touche, **T**, ou l'étiquette à toucher sur téléphone.
- **Essence** : environ 45 km avec un plein en conduite calme. Une petite jauge apparaît sous 25 %, une alerte à 15 %, avec l'itinéraire vers la station la plus proche. À vide, le moteur se coupe et la voiture finit sur son élan. La jauge du tableau de bord suit le vrai réservoir. Se coupe dans Réglages, « Essence et batterie ».
- **Saleté** : boue, poussière, sable, neige et sel ont chacun leur couleur et montent depuis le bas. La pluie et l'eau rincent, la neige fond hors de la montagne.
- **Stations Hélios** : les 9 stations de la carte servent enfin. Aux pompes : plein (tuyau branché) et réparation. À côté, un portique de lavage aux rouleaux ; les motos et les gros véhicules sont lavés au jet. Elles sont sur la carte.
- **Crevaison** : un gros choc près d'une roue crève le pneu. La voiture tire de ce côté et accroche moins. On met la roue de secours, une seule par voiture, rendue en station ou au garage.
- **Dépannage sur place** : 40 crédits, offert si on n'a plus rien. La touche R reste gratuite et redonne un fond de réservoir : on n'est jamais bloqué.
- **Garage** : on en ressort réparé, lavé, avec une roue de secours. L'essence se fait en station.
- **Jamais en course** : ni essence, ni crevaison.
- **Technique** : `entretien.gd` ; positions dans `assets/decor/stations.json`, relevées dans les lampes des pompes (`lamps.bin`). La carte n'est pas modifiée, le portique est dessiné par le jeu quand on approche et se pose seul sur le sol, même en pente. **Si une station bouge, refaire ce fichier.** L'état de chaque véhicule est dans la sauvegarde. Icône `pompe` ajoutée.
- **Vérifié** : partie complète (`tools/jeux/entretien.json`), 9 portiques vus en photo, sans argent, réglage coupé, sauvegarde, toucher du doigt simulé, chocs, motos, dérapage, 21 courses sur 21, rendus PC et téléphone. Fluidité identique avec ou sans portique : environ 107 images/s sur ce PC, 245 en rendu téléphone.
- **Reste** : bateaux, avions et hélicoptères n'ont pas d'essence. Les sons (lavage, tuyau, pneu à plat) réutilisent ceux du jeu et n'ont pas été écoutés. Changer la roue se fait en fondu, sans geste de Rato.
- **Vu pour la zone Monde** : en rendu téléphone, des herbes et des fougères poussent à travers le bitume de l'Aire des Érables.

## 30/12/2026 : tout réuni, la carte de 12 km et le jeu (Livio)

- **Pour le joueur** : une seule version contient tout. La carte de 12 km de Megumin (six nouvelles terres, casino, stade, musée, opéra, saisons, animaux, promeneurs) et le travail de Livio (passants réalistes, menus « Grand prix », adversaires, sons, lave, entretien).
- **Passants** : les personnes réalistes remplissent aussi les salles et la campagne, avec leurs tenues (croupiers, gardes, soirée). Les joueurs du stade gardent l'ancien modèle, le seul en short.
- **Corrigé au passage** : les promeneurs contournent les glissières au lieu de les traverser (9 sur 127 dedans avant, 0 après). La roue du casino était mélangée avec la grande roue sur téléphone et dans les versions exportées : deux fichiers portaient le même nom dans `alleger.py`.
- **Refait pour 12 km** : `mobilier.bin` et `bancs.json` (128 985 objets solides, 1 552 bancs), `lave.json`, données du téléphone. `mobilier.py`, `bancs.py` et `sol.gd` comptent maintenant 96 carrés de large.
- **Fichiers communs touchés** : `foule.gd`, `stade.gd`, `jeu.gd`, `sons.gd`, `foule.gdshader`, `gens.gdshader`. Pas de musique, choix de Livio. Le monde n'a pas été régénéré.
- **Vérifié** : 21 courses sur 21 ; route, air, eau, bosses, chocs ; contrôle de la carte, 486 km de routes sans défaut ; rue, casino, stade et campagne en photo sur PC et en rendu téléphone ; version PC exportée et lancée. PC : 70 à 138 images par seconde selon le lieu (jungle : 53 à 59 à l'arrivée, puis 70 quand la qualité s'ajuste).
- **Reste, pour la zone Monde** : 11 bannières de la citadelle semblent flotter (`docs/DEFAUTS_CARTE.md`). `vues.py` marche maintenant aussi quand Windows a son propre `bash`.

## 30/12/2026 : mini-carte en relief, jour et nuit (demande de Livio)

- **Pour le joueur** : la petite carte est en vraie 3D, inclinée, sans bord : immeubles en volume, mer, lac, routes, itinéraire violet avec des flèches qui avancent. Elle suit l'heure du jeu : la nuit, les rues sont dorées et les fenêtres allumées.
- **Zoom** : à la molette. En dézoomant assez, la carte grandit, puis s'ouvre en plein écran. Touche M : agrandie, plein écran, fermer. Sur téléphone, toucher la carte ouvre le plein écran. Zoom automatique : large en ligne droite, serré avant un virage du trajet.
- **Plein écran** : même carte ; vue de dessus de loin, immeubles en relief quand on s'approche. Noms des lieux, puis des rues.
- **En course** : plus près, sans les autres repères, adversaires en points rouges.
- **Corrigé au passage** : le lac des Brumes était dessiné en herbe sur l'ancienne carte.
- **Technique** : `carte_vue.gd` (petite scène 3D à part, `SubViewport`), `carte_*.gdshader`, `assets/world/plan.json` (3 635 volumes) fait par `tools/world/plan_ville.py` à partir de la carte livrée, sans la changer. **À relancer après chaque nouvelle carte.** Un dessin demandé une seule fois (`UPDATE_ONCE`) après une pause peut être sauté : le plein écran redessine en continu.
- **Mesuré** : 0 à 6 images par seconde de moins sur 86 en ville (dans la marge de mesure).
- **Vérifié** : 21 courses sur 21, conduite sur route, en l'air, sur l'eau, bosses et chocs, photos sur PC et en rendu téléphone (jamais sur un vrai téléphone).
