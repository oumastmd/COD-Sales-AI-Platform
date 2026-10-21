# DataTable

Tableau pour le bureau : en-tête collant `surface-sunken`, lignes de 56 px, nombres alignés à droite en chiffres tabulaires.

- Tri : en-tête cliquable, colonne triée en `text` + chevron.
- Édition en ligne : la cellule devient un champ (`is-editing`), Entrée enregistre, Échap annule.
- Ligne désactivée (`is-off`) : ville non desservie, texte `text-muted`.
- Dernière ligne `cod-table__add` « Ajouter une ville ».
- Sur mobile, chaque ligne devient une carte (`cod-city-card`, voir CityRow).
