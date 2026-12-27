# Journal de la zone Jeu

Le plus récent en haut. Pour chaque tâche finie : la date, ce qui change pour le joueur, ce qui a été vérifié (PC, téléphone, images par seconde), et ce qu'il faut savoir pour la suite. Les tâches sont dans [EQUIPE.md](EQUIPE.md).

## 27/12/2026 : réunion des branches de Livio

- **Pour le joueur** : page Statistiques (garage et pause), copie de secours de la partie, performances des fiches avec les améliorations, bilan des dix invocations avec les doublons, km/h ou mph dans les fiches. Les adversaires choisissent un couloir pour doubler. À pied, un saut demandé un peu trop tôt ou trop tard compte. La caméra ignore les poteaux qui passent vite. La pluie prend la lumière des phares et des lampadaires la nuit.
- **Fait** : `livio-stats-sauvegarde`, les étapes de qualité 0 à 8 et `main` réunis ; les véhicules prêtés par le mode admin ne comptent pas comme possédés. Huit des douze correctifs de `vaste-correctifs.patch` ajoutés ; le n° 10 y était déjà ; les n° 3 et 4 (conduite) attendent l'essai de l'étape 3, le n° 8 (contrôle automatique sur GitHub) attend l'accord de l'équipe.
- **Vérifié, sans carte graphique** : `verif.sh`, contrôles de sauvegarde, conduite identique avec et sans améliorations, choix des adversaires inchangé, les 17 courses finissent. Images par seconde, pluie de nuit sur PC et iPhone : pas vérifiés.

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
