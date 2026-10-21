# TextField

Champ de saisie : libellé au-dessus, aide ou erreur en dessous, jamais de libellé seulement dans le placeholder.

## Structure
`.cod-field` > `.cod-field__label` + `.cod-input` (ou `.cod-input-group` avec `.cod-input-group__addon--start|end` pour « +212 » et « DH ») + `.cod-field__help`. Zone de texte : `.cod-textarea` avec `.cod-counter`. Sélecteur : `.cod-select-wrap` > `select.cod-select` + chevron.

## États
Normal, survol (contour `text-muted`), focus (contour 2 px `brand-secondary`), erreur (`.is-error` sur `.cod-field` : contour `danger` + message qui dit comment corriger), désactivé (`.is-disabled` : fond `surface-sunken`).

## Règles
- Hauteur `control-h` (44 px) sur mobile, texte 15 px (16 px sur iOS pour éviter le zoom : régler `font-size:16px` sur iOS).
- Téléphone : préfixe +212 fixe, chiffres en `cod-num` (tabulaires), saisie par groupes « 6 61 24 87 03 ».
- Prix : suffixe « DH », clavier numérique (`inputmode="numeric"`).
- Le message d'erreur dit quoi faire, pas seulement ce qui ne va pas.
