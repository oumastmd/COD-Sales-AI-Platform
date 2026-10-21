# States

Chaque liste et chaque écran a quatre états dessinés : chargement, vide, erreur, contenu.

- Chargement : squelettes (`cod-skel`) à la forme du contenu final, pas de roue en plein écran. Animation désactivée avec « réduire les animations ».
- Vide : illustration (groupe Illustrations), titre en `title-sm` Newsreader, une phrase qui rassure ou dit quoi faire, au plus un bouton.
- Erreur : ce qui s'est passé + ce qui est préservé + « Réessayer ».
- Connexion temps réel : Connecté (`success`), Reconnexion (`warning`, clignote), Hors ligne (`danger`) — toujours avec le mot.
