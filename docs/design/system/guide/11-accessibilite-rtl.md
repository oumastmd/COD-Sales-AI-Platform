# Accessibilité et internationalisation

## Accessibilité
- Contraste : texte courant ≥ 7:1, autres textes ≥ 4,5:1, contours de contrôles, icônes porteuses de sens et focus ≥ 3:1 — vérifié dans les deux thèmes (section Couleurs).
- Jamais la couleur seule : statuts = icône + mot, modes = point + mot, tendances = flèche + mot, métaux = pastille + mot, connexion = point + mot.
- Cibles tactiles ≥ 44 × 44 px ; espacement ≥ 8 px entre deux cibles.
- Focus visible partout (`focus-ring`), ordre de tabulation = ordre visuel ; Échap ferme les superpositions ; raccourcis de validation rapide (V, M, →).
- Lecteurs d’écran : `aria-label` sur les icônes-boutons et badges (« Notifications, 3 nouvelles »), rôle `img` + libellé sur les graphiques et la barre gratuit/payant, annonce `aria-live="polite"` pour les toasts et l’arrivée des messages.
- Texte agrandi jusqu’à 200 % sans perte : pas de hauteurs fixes sur les composants de texte ; les lignes de liste grandissent.
- Mouvement réduit respecté (section Mouvement).

## Arabe et RTL
- Racine : `dir="rtl" lang="ar"`. `bundle.css` n’utilise que des propriétés logiques (`inset-inline-*`, `padding-inline`, `border-inline-*`, `text-align: start`) : la mise en page se retourne seule. Flutter : `Directionality` + `EdgeInsetsDirectional`, `AlignmentDirectional`.
- Retournées : chevrons, flèches, « envoyer », retour, barre d’annulation, queue des bulles, ordre des onglets et de la barre du bas.
- Non retournés : numéros de téléphone (`dir="ltr"`), prix, heures, logos, icônes non directionnelles (cloche, recherche, coche).
- Chiffres latins 0–9 dans les deux langues. « DH » devient « درهم » en arabe.
- Bulles : chaque message suit la direction de sa langue (`cod-msg--rtl`), quelle que soit la langue de l’interface.

## Textes longs et courts
Noms et aperçus tronqués à une ligne, produits à deux lignes, boutons de 3 mots max sur mobile (le libellé passe sous l’icône plutôt que de casser). Tester chaque composant avec « Nadia El Idrissi Benkirane » et « Bracelet Chaîne Fine Double Rang · Or rose · 18 cm » et avec la traduction arabe (≈ 20 % plus courte) et anglaise.
