# ValidateButton

Le geste principal de l’application : valider une commande « À valider » en un toucher, 56 px de haut, pleine largeur, en bas de l’écran.

1. Toucher → la coche apparaît (`cod-pop`, `ease-spring`, 320 ms), le fond passe en `success`, libellé « Commande validée ».
2. Une barre se vide en 5 s : « Annuler » reste possible pendant ce temps, le message au client part à la fin.
3. Écran de validation rapide : passage automatique à la commande suivante.

Le montant figure dans le libellé pour éviter une validation à l’aveugle. Avec « réduire les animations » : pas de rebond, la barre reste (elle informe).
