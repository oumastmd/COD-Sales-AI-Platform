# BottomSheet

Feuille du bas sur mobile, modale centrée ou tiroir latéral sur bureau ; toujours sur un voile `scrim`, fond `surface-raised`, ombre `shadow-3`.

- Feuille du bas : poignée, titre `heading`, contenu, bouton principal en bas. Glisser vers le bas pour fermer. Animation `cod-sheet-up` (`duration-slow`, `ease-enter`).
- Modale : confirmations à risque (pause de l'IA, suppression). Deux boutons : neutre à gauche, action à droite.
- Tiroir : détail d'une commande depuis le Kanban sur bureau, sans quitter le tableau.
- Le focus est piégé dans la superposition et revient à l'élément d'origine à la fermeture ; Échap ferme.
