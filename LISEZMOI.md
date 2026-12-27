# Vaste

Jeu de conduite en monde ouvert : 8 km × 8 km, neuf régions, 43 véhicules, 17 courses.

## Jouer sur PC

Ouvre le dossier `Vaste - PC` et double-clique sur `Vaste.exe`. Rien à installer.
Le tout premier lancement est plus long, car la carte graphique prépare le jeu.

Windows peut afficher un avertissement, car le programme n’est pas signé : « Informations complémentaires », puis « Exécuter quand même ».

`Jouer.bat` lance la version de travail (dossier `game`), utile après une modification.

## Commandes

| Action | Clavier | Manette |
| --- | --- | --- |
| Accélérer, freiner, tourner | Z S Q D | gâchettes, stick gauche |
| Frein à main, sauter | Espace | A |
| Monter, descendre, parler, entrer | E | Y |
| Vue (extérieure, proche, première personne) | V | clic du stick droit |
| Regarder derrière | B | |
| Téléportation au garage | G | croix haut |
| Remettre sur la route | R | croix bas |
| Carte | M | Select |
| Phares, klaxon, radio | L, H, N | croix gauche, clic du stick gauche, croix droite |
| Voler ou se poser (moto volante) | F | RB |
| Photo | P | LB |
| Courir | Maj | X |
| Descendre (hélicoptère, sous-marin) | Ctrl | B |
| Menu | Échap | Start |

Sur téléphone, les boutons s’affichent à l’écran et changent selon le véhicule.

## Images par seconde

Réglages, Image : « Automatique » choisit la qualité pour rester fluide. « Fluide » vise la vitesse maximale, « Beauté » l’image la plus riche.

## iPhone

Pour jouer, sans compte : https://mmegumin57-a11y.github.io/vaste-iphone/

La version iPhone est un jeu web qui s’ouvre dans Safari, téléphone à l’horizontale. Le premier lancement télécharge 136 Mo, de préférence en Wi-Fi. Les suivants repartent de la copie gardée par le téléphone.

La même page s’ouvre aussi dans un navigateur d’ordinateur, avec ses propres données. Sous Windows, la préparation peut durer dix minutes : mieux vaut lancer `Vaste.exe`.

- Le dossier `Vaste - iPhone` contient le jeu prêt à héberger. `bash tools/exporter.sh iphone` le refait après une modification.
- `Serveur iPhone.bat` le rend accessible sur le Wi-Fi de la maison et affiche l’adresse à taper dans Safari. Le PC doit rester allumé.
- Dans Safari, Partager puis « Sur l’écran d’accueil » l’affiche en plein écran, comme une application.

Réglages, Image, permet d’afficher le compteur d’images par seconde et de choisir la qualité. En « Auto », le jeu baisse la finesse de l’image dès qu’il ralentit.

## Travailler à plusieurs

`docs/EQUIPE.md` explique comment améliorer le jeu à deux en même temps, chacun avec son Claude : qui touche à quoi, les tâches prêtes à prendre et les phrases à copier.

## Ce qui est dans les dossiers

- `Vaste - PC` : le jeu prêt à jouer sur PC.
- `Vaste - iPhone` : le jeu prêt à héberger pour iPhone.
- `game` : le projet Godot 4.8.
- `tools` : les scripts qui fabriquent le monde, les véhicules, les sons, et ceux qui testent.
- `docs` : la conception (`DESIGN.md`), le guide d’équipe (`EQUIPE.md`) et les journaux.
- `build` : fichiers intermédiaires, inutiles pour jouer.

Tout est fabriqué par le code : terrain, ville, véhicules, personnages, textures, sons, musiques. Rien n’a été téléchargé. Les marques et les modèles de véhicules sont inventés.
