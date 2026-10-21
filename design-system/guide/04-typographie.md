# Typographie

| Famille | Rôle | Fichiers |
| --- | --- | --- |
| **Instrument Sans** (variable 400–700) | Interface : textes, boutons, chiffres (chiffres tabulaires disponibles) | `fonts/InstrumentSans-Variable.woff2` |
| **Newsreader** (variable 200–800) | Titres de page, accueil, états vides — jamais pour une donnée | `fonts/Newsreader-Variable.woff2` |
| **IBM Plex Sans Arabic** 400–700 | Interface en arabe (et repli automatique des caractères arabes dans les piles latines) | `fonts/IBMPlexSansArabic-*.woff2` |
| **Noto Naskh Arabic** (variable) | Titres en arabe | `fonts/NotoNaskhArabic-Variable.woff2` |
| **IBM Plex Mono** 400–500 | Journal de l’IA (outils, paramètres) | `fonts/IBMPlexMono-*.woff2` |

Toutes sous licence SIL OFL 1.1. La pile `--font-sans` contient Instrument Sans puis IBM Plex Sans Arabic : un message mêlant darija latine et arabe s’affiche correctement sans changer de classe.

## Échelle
| Style | Mobile | Bureau | Usage |
| --- | --- | --- | --- |
| Accueil | `display-sm` 28/32 | `display-lg` 40/46 | « Bonsoir Lina » |
| Titre de page | `title-sm` 22/28 | `title-lg` 28/34 | Barre d’application, en-tête de page |
| Section | `heading` 18/24 | idem | Titres de cartes et de feuilles |
| Carte / nom | `subheading` 16/22 | idem | Nom du client, titre de carte |
| Bulles | `body-lg` 16/24 | idem | Messages |
| Courant | `body` 15/22 | idem | Par défaut |
| Méta | `body-sm` 13/18, `caption` 12/16 | idem | Heures, sous-titres |
| Contrôles | `label` 14/20, `label-sm` 12/16 | idem | Boutons, chips, statuts |
| Intitulé | `overline` 11/14 capitales | idem | Tuiles de KPI |
| Chiffres | `kpi` 28/32, `price-lg` 22/28, `price` 15/22 | idem | Toujours tabulaires |

## Règles
- **Prix en DH** : chiffres tabulaires (`cod-num`, ou `FontFeature.tabularFigures()` en Flutter), espace insécable avant « DH », séparateur de milliers = espace fine (« 1 024 DH »), décimales avec virgule (« 1,84 DH »).
- **Longueur de ligne** : 45–75 caractères (`max-width: 70ch` pour les textes longs).
- **Césure** : désactivée dans l’interface (libellés, boutons, noms) ; `hyphens: auto` + `lang="fr"` uniquement pour les textes longs (fiche qualité, politique d’échange).
- Troncature sur une ligne avec « … » pour les noms et aperçus de message ; 2 lignes max pour les produits d’une carte.
- Arabe : interligne +4 à +6 px à taille égale, pas de graisse en dessous de 400, pas d’espacement de lettres.
