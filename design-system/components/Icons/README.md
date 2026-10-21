# Icons

Un seul jeu, dessiné pour ce système : grille 24 px, trait 1,75 px, extrémités et angles arrondis, `currentColor`. Jamais d’icône pleine (sauf les points de « plus » et de la poignée).

- Tailles : `icon-sm` 16 (chips, pastilles), `icon-md` 20 (boutons, listes), `icon-lg` 24 (barres) ; 32 seulement pour les états vides compacts.
- Couleur : celle du texte voisin ; une icône seule porteuse de sens a ≥ 3:1 et un `aria-label`.
- Directionnelles (`chevron-*`, `arrow-left`, `send`, `return`) : classe `cod-ic--dir`, retournées en RTL.
- Couverture : conversation, vocal, commande, colis, bijou, ville, coût, IA, pause, alerte, notification, livraison, retour, photo, vidéo, validation, + navigation et 12 icônes de statut.
- Fichiers SVG dans le groupe d’assets Icônes (encre `#1a2f56`) ; dans le code, insérer le SVG en ligne pour hériter de la couleur.
