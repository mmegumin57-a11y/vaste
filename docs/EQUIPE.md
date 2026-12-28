# Travailler à deux sur Vaste

Le principe : **chacun sa moitié du jeu**. Vous avancez en même temps, sur deux PC, sans jamais modifier les mêmes fichiers. GitHub réunit ensuite les deux moitiés tout seul.

## Les deux zones

| | Zone Monde | Zone Jeu |
| --- | --- | --- |
| Ce qu'on améliore | paysages, ville, mer, végétation, ciel, météo, lumière, vie dans les rues, version iPhone | conduite, véhicules, courses, adversaires, sons, menus, garage, invocations, progression |
| Scripts (`game/scripts`) | `terrain` `water` `veg` `bati` `fond` `vivant` `lampes` `atmos` `voute` `meteo` `cinema` `occlusion` `qualite` `vue` `trafic` `foule` `public` | `vehicule` `modele` `habitacle` `effets` `sol` `catalogue` `pilote` `courses` `course_hud` `decor` `balises` `menu` `garage` `gacha` `sauve` `ui` `hud` `carte_vue` `cmd` `tactile` `camjeu` `joueur` `perso` `pose` `sons` |
| Outils | `tools/world` `tools/textures` `tools/blender` `game/web` | `tools/vehicles` `tools/persos` `tools/son` |
| Journal | `docs/journal_monde.md` | `docs/journal_jeu.md` |

La zone Monde va à la personne qui a l'iPhone sous la main, car presque tout s'y vérifie aussi sur téléphone.

**Fichiers communs** : `main.gd`, `jeu.gd`, `world.gd`, `reseau.gd`, `lieux.gd`, `donnees.gd`, `vmsh.gd`, `project.godot`, les outils d'essai, `couleur.gdshaderinc`, `lumiere.gdshaderinc`, `CLAUDE.md`. Chacun peut y toucher, mais par petites modifications envoyées le jour même, en prévenant l'autre.

## Tâches prêtes à prendre

La liste complète et son ordre sont dans [FEUILLE_DE_ROUTE.md](FEUILLE_DE_ROUTE.md). Livio : véhicules, garage, Rato. Megumin : carte, habitants, circulation.

Une tâche, une personne, une branche, une conversation Claude. Les premières de chaque liste sont les plus utiles.

| | Zone Monde | C'est fini quand |
| --- | --- | --- |
| M1 | Essayer la version iPhone sur un vrai iPhone, puis corriger ce qui rame | dix minutes de jeu notées : modèle, images par seconde (Réglages, Image, « Compteur d'images »), chaleur, son |
| M2 | Rendre la pluie bien visible la nuit (`meteo.gd`, `precip.gdshader`) | on la voit devant les phares et les lampadaires, sur PC et sur téléphone |
| M3 | Adoucir les feuillages du téléphone, un peu pointillés (`veg.gd`, `tree.gdshader`) | l'image est plus propre sans perdre d'images par seconde |
| M4 | Donner sa vraie taille à Fort Cendre vu de loin, éclaircir les miroirs de la centrale solaire (`tools/world/m1.mjs` et `m2.mjs`, `bati.gdshader`) | captures avant et après depuis trois régions ; prévenir l'autre, car le monde est régénéré |
| M5 | Un moment vivant par région : marché, concert sur la plage, décollages, feu d'artifice (`vivant.gd`, `public.gd`) | chaque région a quelque chose à regarder sans rien faire |

| | Zone Jeu | C'est fini quand |
| --- | --- | --- |
| J1 | Adversaires plus propres dans les virages serrés (`pilote.gd`) | `courses_essai.sh` : les 21 courses se terminent, avec moins de contacts et de remises en piste |
| J2 | Championnat : quatre courses à la suite, un classement, une récompense (`courses.gd`, `menu.gd`) | on peut le commencer, le quitter et le reprendre |
| J3 | Trois petits défis par jour, payés en monnaie du jeu (`sauve.gd`, `menu.gd`, `hud.gd`) | ils changent chaque jour et restent après une fermeture du jeu |
| J4 | Des moteurs plus reconnaissables, surtout pour les cinq étoiles (`tools/son`, `sons.gd`) | on devine le véhicule les yeux fermés |
| J5 | Un nouveau véhicule cinq étoiles à la fois, nom et forme inventés (`tools/vehicles`, `catalogue.gd`) | il se conduit, se gagne et se voit bien au garage et en vue intérieure |

**Plus tard, ensemble** : jouer en ligne à plusieurs. Cela touche toutes les zones et demande un serveur, donc à décider à deux quand le reste est stable.

## Le rythme d'une tâche

1. **Commencer.** Ouvrir une nouvelle conversation Claude dans le dossier du jeu et coller :
   > Mets-toi à jour depuis GitHub, lis docs/EQUIPE.md et regarde les demandes de fusion ouvertes. Je suis dans la zone Jeu et je prends la tâche J1. Crée une branche, fais-la, teste sur PC et en version téléphone, puis montre-moi les images avant et après.
2. **Regarder et jouer** deux minutes soi-même. Dire ce qui plaît et ce qui ne va pas, avec une capture si possible.
3. **Envoyer.**
   > C'est bon. Vérifie que rien de personnel ne part, note le travail dans le journal de la zone, envoie la branche et ouvre une demande de fusion.
4. **L'autre relit** et accepte le jour même :
   > Regarde la demande de fusion de mon collègue, lance le jeu avec, montre-moi ce qui change et dis-moi si je peux l'accepter.
5. **Se remettre à jour** avant la tâche suivante. Si GitHub annonce un conflit :
   > Récupère main dans ma branche et règle les conflits sans perdre le travail de l'autre.

## Les règles qui évitent les ennuis

- **Petites tâches.** Une demi-journée au plus. Une branche qui dure une semaine se fusionne mal.
- **Une seule personne à la fois** régénère le monde, un véhicule, un personnage ou les sons : ces gros fichiers ne se mélangent pas. On le dit à l'autre avant de lancer.
- **Une seule conversation à la fois modifie le jeu sur un même PC.**
- **Une conversation par tâche.** Les longues conversations usent plus vite la limite de Claude. Tout ce qui compte est dans les fichiers du projet, donc on ne perd rien.
- **Deux comptes Claude, deux limites** : chacun avance avec la sienne, sans user celle de l'autre.
- **Tout est public** sur GitHub : jamais de mot de passe, d'adresse ni de photo personnelle.

## Ce qu'il faut sur chaque PC

- Windows, car les outils du projet sont faits pour lui, et environ 5 Go libres.
- [Git](https://git-scm.com), [Godot 4.8](https://godotengine.org) (version standard), Python 3.12 avec `numpy` et `pillow`, Node 22. Blender seulement pour les feuillages, les textures de sol et les voitures vues de loin.
- L'invitation GitHub acceptée, pour pouvoir envoyer ses branches.
- Le projet, récupéré une fois : `git clone https://github.com/mmegumin57-a11y/vaste`. Le premier `Jouer.bat` prépare le jeu pendant quelques minutes, une seule fois.
