# Vaste

Jeu de conduite en monde ouvert : 12 km × 12 km, neuf régions et six terres nouvelles, 48 véhicules, 21 courses. Sur PC, et dans Safari sur iPhone.

![Aperçu du jeu : écran titre, circuit, capitale dorée, fonds marins, ville et fête foraine de nuit](docs/img/apercu.jpg)

## Installer le projet

1. Accepte l'invitation reçue de GitHub par mail.
2. Installe [Git](https://git-scm.com), [Python 3.12](https://www.python.org) et [Godot 4.8](https://godotengine.org) (version standard).
3. Récupère le projet : `git clone https://github.com/mmegumin57-a11y/vaste.git`
4. Mets Godot dans un dossier `outils` à la racine du projet, puis double-clique sur `Jouer.bat`. Le premier lancement prend plusieurs minutes : Godot prépare les images et les sons.

## Améliorer le jeu avec Claude

Ouvre le dossier `vaste` dans Claude Code et décris ce que tu veux, avec tes mots. Claude lit tout seul le fichier [CLAUDE.md](CLAUDE.md), qui lui explique le projet, les règles visuelles et les tests à faire.

Pour ne pas se marcher dessus :

- **Avant de commencer**, demande à Claude de récupérer la dernière version.
- **Un sujet par branche** : une route, un véhicule, un menu.
- **Quand c'est prêt**, demande à Claude de proposer une « pull request ». Les autres l'essaient, puis on la fusionne.

## Pour en savoir plus

- [LISEZMOI.md](LISEZMOI.md) : jouer, commandes, réglages
- [docs/DESIGN.md](docs/DESIGN.md) : vision et direction artistique
- [docs/PROGRESS.md](docs/PROGRESS.md) : historique du développement
