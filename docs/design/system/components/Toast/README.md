# Toast

Toast (`cod-toast`) : retour bref sur une action, 4 s, avec une action (« Annuler », « Réessayer ») ; bandeau (`cod-banner`) : état durable de l'écran.

- Toast : fond inversé `surface-inverse`, pastille d'état colorée + icône, en bas au-dessus de la barre de navigation. Un seul à la fois.
- Bandeaux : `--quiet` horaires calmes, `--paused` IA en pause (contour `warning`, toujours en haut des écrans tant que la pause dure), `--danger` ville inconnue, `--success`, info par défaut.
- Chaque bandeau a une icône ET un texte : jamais la couleur seule.
