# Défauts de la carte

Liste écrite par `python tools/world/bilan.py` après `bash tools/tout_verifier.sh`. Ne pas la remplir à la main : relancer les deux commandes.

**2 graves, 2 gênants, 4 légers.** Pour voir un endroit : `python tools/vues.py nom x,y,z,25`.

## Graves : à réparer avant tout

| Défaut | Route ou objet | Lieu (x, y, z) | Détail |
| --- | --- | --- | --- |
| choc au passage | Piste Rousse (`p_rousse`) | 494, 410, -1211 | force 7 |
| une voiture y reste bloquée | Route de l'Observatoire (`observatoire`) | -752, 598, -1992 |  |

## Gênants

| Défaut | Route ou objet | Lieu (x, y, z) | Détail |
| --- | --- | --- | --- |
| marche dans la chaussée | Route des Moulins (`moulins`) | 1002, 81, 49 | 24 cm |
| secousse au passage | Route des Moulins (`moulins`) | 1017, 80, 58 | force 4.7 |

## Légers

| Défaut | Route ou objet | Lieu (x, y, z) | Détail |
| --- | --- | --- | --- |
| marche dans la chaussée | Crête de Sélène (`p_selene`) | -1184, 176, -766 | 65 cm |
| objet sur la chaussée | Chemin des Bergers (`p_bergers`) | -2699, 431, -1802 | stone, 0.3 m de haut, à 1.7 m du milieu |
| objet sur la chaussée | Crête de Sélène (`p_selene`) | -1184, 176, -768 | stone, 0.5 m de haut, à 0.0 m du milieu |
| secousse au passage | Route de l'Observatoire (`observatoire`) | -753, 596, -1993 | force 2.8 |
