# Journal de la zone Monde

Le plus récent en haut. Pour chaque tâche finie : la date, ce qui change pour le joueur, ce qui a été vérifié (PC, téléphone, images par seconde), et ce qu'il faut savoir pour la suite. Les tâches sont dans [EQUIPE.md](EQUIPE.md).

## 27/12/2026 : étape 1 du plan qualité, bugs du monde (Livio)

- **Pour le joueur** : les rochers sont couchés sur les pentes et ne flottent plus. La route de l'Académie arrive au niveau de la place, sans marche. Les lampadaires de la citadelle ne sont plus sur la chaussée. Le pied des parois rocheuses n'est plus en dents de scie.
- **Vérifié** : captures avant et après sur PC ; en rendu téléphone, seulement la paroi de la jungle. Les 17 courses finissent, pas de perte d'images par seconde.
- **À savoir** : données retouchées par `tools/world/retouches.py`, sans régénérer le monde. `build_world.sh` donne d'autres routes sur ce PC, voir [plan_qualite.md](plan_qualite.md). Restent deux raccords de route en dents de scie (citadelle, observatoire).
