# KanbanColumn

Colonne Kanban : filet de couleur du statut en haut (3 px), icône + nom du statut, compteur, total en DH, liste défilante, zone de dépôt.

- Couleur de colonne = `status-<id>` ; le fond reste `surface-sunken` (la couleur ne remplit jamais la colonne).
- Pendant un glisser : la colonne survolée affiche `cod-kcol__drop` « Déposer ici ».
- Colonne vide : une phrase utile. Colonnes repliables sur bureau (Annulée, Refusée/Retournée repliées par défaut).
- Mobile : une colonne à la fois, onglets de statut défilants avec compteurs.
