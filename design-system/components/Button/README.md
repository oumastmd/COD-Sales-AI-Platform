# Button

Le bouton déclenche une action ; un seul bouton principal (`cod-btn--primary`) par écran ou par carte.

## Variantes
- `cod-btn--primary` — l'action attendue : « Valider la commande », « Envoyer ». Fond `brand-primary`, texte `on-brand-primary`.
- `cod-btn--secondary` — action utile mais non prioritaire : « Prendre la main », « Modifier ». Fond `brand-primary-soft`.
- sans modificateur — contour `border-strong` : actions neutres (« Exporter », « Annuler »).
- `cod-btn--ghost` — action textuelle dans une carte ou une barre.
- `cod-btn--danger` — action destructive confirmée (« Supprimer la ville »). Toujours précédée d'une confirmation.
- Tailles : `cod-btn--sm` (32 px, bureau dense), défaut 44 px, `cod-btn--lg` 52 px (validation). `cod-btn--block` pleine largeur, `cod-btn--icon` carré.

## États
Survol (voile `surface-hover`), focus clavier (`focus-ring` or), actif (échelle 0.98 en `duration-instant`), désactivé (`opacity-disabled`, pas de survol), chargement (`is-loading` : libellé masqué, roue à la place, largeur conservée).

## Ce que fournit l'intégrateur
Un `<button>` avec un libellé verbe + complément (« Valider la commande », jamais « OK »), une icône optionnelle avant le libellé (`.cod-ic`, 20 px).

## À faire / à ne pas faire
- Faire : placer le bouton principal en bas de l'écran sur mobile, à portée de pouce.
- Ne pas faire : deux boutons principaux côte à côte ; un bouton or ; un libellé de plus de 3 mots sur mobile.
