# Grille, espacement, rayons, ombres

## Espacement — échelle de 4 px
`space-1` 4 · `space-2` 8 · `space-3` 12 · `space-4` 16 · `space-5` 20 · `space-6` 24 · `space-8` 32 · `space-10` 40 · `space-12` 48 · `space-16` 64. Aucune autre valeur dans les composants.

## Grille
| Format | Largeur | Colonnes | Marge | Gouttière | Navigation |
| --- | --- | --- | --- | --- | --- |
| Mobile | < 600 px | 4 | 16 | 12 | barre du bas 64 px |
| Tablette | 600–1023 px | 8 | 24 | 16 | barre du bas |
| Bureau | ≥ 1024 px | 12 | 32 | 24 | barre latérale 248 px |
| Large | ≥ 1440 px | 12 | 32 | 24 | + 3 volets (liste, conversation, commande) |

Contenu bureau limité à `content-max` 1440 px. Barre d’application mobile `appbar-h` 56 px.

## Rayons
`radius-sm` 6 (chips, statuts, cases) · `radius-md` 10 (boutons, champs, miniatures) · `radius-lg` 16 (cartes, colonnes, feuilles, modales) · `radius-full` (avatars, interrupteurs, pastilles).

## Élévations
| Niveau | Token | Usage |
| --- | --- | --- |
| 0 | aucune, contour `border` | cartes statiques, listes |
| 1 | `shadow-1` | cartes cliquables, carte Kanban |
| 2 | `shadow-2` | menus, toasts, carte en glisser-déposer |
| 3 | `shadow-3` | feuille du bas, modale, tiroir |

En sombre, les ombres sont plus denses et l’élévation se lit surtout par `surface-raised`. Ordre d’empilement : `z-sticky` 10, `z-nav` 20, `z-overlay` 40, `z-toast` 60.

## Cibles tactiles
Tout élément interactif ≥ `touch-target` 44 × 44 px (les chips de 32 px ont une zone étendue invisible). Sur bureau avec pointeur, boutons denses de 36 px (`cod-dense`).
