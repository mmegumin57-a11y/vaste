# Journal de la zone Jeu

Le plus récent en haut. Pour chaque tâche finie : la date, ce qui change pour le joueur, ce qui a été vérifié (PC, téléphone, images par seconde), et ce qu'il faut savoir pour la suite. Les tâches sont dans [EQUIPE.md](EQUIPE.md).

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
