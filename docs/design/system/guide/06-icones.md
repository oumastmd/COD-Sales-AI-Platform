# Icônes

Jeu maison de 73 icônes (groupe d’assets **Icônes**, carte Icons) : grille 24, trait 1,75, extrémités et jonctions rondes, `fill="none"`, `stroke="currentColor"`.

| Besoin | Icône | Besoin | Icône |
| --- | --- | --- | --- |
| Conversation | `conversation` | Vocal | `voice` |
| Commande | `order` | Colis | `package` |
| Bijou | `jewel`, `ring`, `set` (parure) | Ville | `city` |
| Coût | `cost` | IA | `ai` (symbole bague-bulle) |
| Pause | `pause` | Alerte | `alert`, `alert-circle` |
| Notification | `bell` | Livraison | `truck` |
| Retour | `return` | Photo / vidéo | `photo`, `video`, `image-off` |
| Validation | `check`, `check-circle`, `check-double` | Prendre la main | `hand` |
| Pub d’origine | `megaphone` | Apprentissage | `book` |
| Bac à sable | `flask` | Réglages | `sliders` |

Statuts : new `inbox`, to-validate `hourglass`, confirmed `check-circle`, preparing `box-open`, shipped `truck`, delivered `package-check`, paid `banknote`, unreachable `phone-missed`, postponed `calendar-clock`, cancelled `x-circle`, returned `return`, duplicate `copy`.

## Règles
- Tailles 16 / 20 / 24 (`icon-sm`, `icon-md`, `icon-lg`) ; ne pas agrandir au-delà de 32 sauf illustration.
- Toujours avec un libellé, sauf icône-bouton connue (fermer, retour, rechercher, plus) qui porte un `aria-label`.
- Directionnelles (`chevron-left/right`, `arrow-left`, `send`, `return`, `undo`) : classe `cod-ic--dir`, miroir en RTL.
- Flutter : exporter les SVG avec `flutter_svg` en `colorFilter` sur la couleur du texte.
