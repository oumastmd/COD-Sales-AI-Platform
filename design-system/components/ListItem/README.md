# ListItem

Ligne de liste (`cod-row`) : avatar, titre + pastille, sous-titre sur une ligne, méta (heure, compteur) à droite, action glissée.

- Hauteur min. 64 px ; titre `subheading` tronqué, sous-titre `body-sm` tronqué.
- Non lu : `is-unread` (sous-titre en `text`, poids 500) + badge.
- Sélectionnée (bureau, volet de détail ouvert) : `is-selected` + filet `brand-secondary` côté début.
- Glisser vers la gauche : « Prendre la main » et « Marquer comme lu » (`cod-row__swipe`) ; toujours doublé d'un menu pour le clavier et le bureau.
