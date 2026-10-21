# TypeScale

Deux familles, un rôle chacune : Newsreader (titres de page, états vides, accueil) et Instrument Sans (tout le reste). En arabe : Noto Naskh Arabic pour les titres, IBM Plex Sans Arabic pour l’interface.

- Les styles `*-lg` sont pour le bureau, `*-sm` pour le mobile ; le texte courant ne change pas de taille.
- Prix et compteurs : toujours `cod-num` (`font-variant-numeric: tabular-nums`) pour que les colonnes s’alignent.
- Longueur de ligne : 45 à 75 caractères ; pas de césure dans l’interface, césure automatique (`hyphens:auto`, `lang="fr"`) dans les textes longs.
- Pas de capitales sauf `overline` ; pas d’italique pour l’emphase (utiliser 600).
