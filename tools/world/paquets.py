# Liste des paquets de bâtiments lus par le jeu (la même que dans bati.gd). NEUFS : ceux des terres nouvelles, pris seulement s'ils existent.
import os
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/assets/world/')
NEUFS = tuple(n for n in ('voies2', 'val', 'cendre', 'sel', 'celadon', 'delta', 'landes', 'cite', 'stade', 'haltes', 'neige', 'cimes', 'hanami', 'secrets', 'grands', 'attraits') if os.path.exists(A + n + '.vpak'))
