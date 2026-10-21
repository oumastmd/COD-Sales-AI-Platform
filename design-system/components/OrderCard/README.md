# OrderCard

Carte de commande du Kanban : client, âge, miniatures + produits (2 lignes max), ville, mention « pub », total.

- Le statut n’est pas répété dans le Kanban (la colonne le dit) ; il apparaît dans les listes hors Kanban.
- `is-urgent` : « À valider » depuis plus d’1 h → contour ambre `status-to-validate`.
- Glisser-déposer : `is-dragging` (rotation −2°, `shadow-2`), `is-ghost` à l’emplacement d’origine. Sur mobile, appui long puis glisser ; alternative accessible : menu « Changer le statut ».
- Toucher la carte ouvre le détail (tiroir sur bureau).
