# Notes de migration — prototype → Flutter (M5)

> Tenu à jour à chaque étape du [brief](../../docs/prototype-to-flutter-migration.md) (§9). Écarts, choix techniques non triviaux, erreurs trouvées dans les sources, questions pour le vendeur.

## Choix techniques

| Sujet | Choix | Raison |
|---|---|---|
| Polices | Fichiers de `design-system/fonts/` (`.woff2`) convertis en `.ttf` avec fonttools, rangés dans `assets/fonts/` sous les noms de famille de `CodText` | Embarqués, hors ligne, identiques au design system |
| Polices variables | Instrument Sans, Newsreader et Noto Naskh Arabic instanciées en graisses **statiques** (400, 500, 600, 700 ; Newsreader 400 à 600) | Flutter n'applique pas `fontWeight` à l'axe `wght` d'une police variable : sans instances statiques, les titres et libellés en 600 s'afficheraient en 400 |
| IBM Plex | Sans Arabic et Mono seulement décompressées (`.woff2` → `.ttf`), données inchangées | Licence OFL avec nom réservé « Plex » : pas de version modifiée |
| Licences | `assets/fonts/licenses/*-OFL.txt`, copiées du dépôt officiel google/fonts, embarquées comme assets | Exigence de la licence SIL OFL 1.1 |
| Thème | `lib/theme/cod_theme.dart` copié tel quel depuis `design-system/assets/Export/`, exclu de `flutter analyze` | Fichier généré, jamais édité à la main (voir « Sources » ci-dessous) |
| Thème au démarrage | Clair (`ThemeMode.light`) | Le prototype s'ouvre en clair ; la bascule viendra avec les états transverses (étape 7) |
| Traduction | ARB `lib/l10n/app_fr.arb` (modèle) et `app_ar.arb` (partiel) ; fichiers générés dans `lib/l10n/` et commités | Français d'abord, structure prête pour l'arabe |
| Web | Toujours construire avec `flutter build web --no-web-resources-cdn` | Sans cette option, CanvasKit est chargé depuis le CDN de Google : contraire à « aucun appel réseau ». Vérifié : 0 requête hors de l'application |

| Tokens manquants | `lib/theme/cod_tokens.dart` : ombres, anneau de focus, tailles, mise en page, points de rupture et opacités transcrits de `tokens.json` (absents de `cod_theme.dart`), plus `CodProto` pour les dimensions du prototype hors échelle | Aucune valeur en dur dans les écrans |
| Seuil mobile / bureau | **1024 px** (`CodBreakpoint.desktop`) | Largeur où le design system passe à la barre latérale (validé le 21/10) |
| Focus | Anneau or pour le focus clavier seulement (`:focus-visible`) ; les champs le montrent à chaque focus, comme `.inp:focus` du prototype | Fidèle au prototype |
| Chargement | `CodSpinner` (anneau 18 px, un quart ouvert, 700 ms, fixe si « réduire les animations ») plutôt que l'indicateur Material | Rendu du design system |
| Illustrations | Recolorées en sombre à l'affichage (`ColorMapper` de flutter_svg : chaque couleur du fichier → son token) | Les fichiers n'existent qu'en couleurs claires |
| Toasts | `codToastProvider` (Riverpod) : un seul à la fois, 3,8 s, 5 s avec la barre d'annulation ; `CodToastHost` au-dessus de l'application | Comme `toast()` du prototype |
| Galerie | Page interne `/galerie` : chaque composant dans tous ses états, clair et sombre côte à côte sur bureau | Contrôle de l'étape 1 ; à masquer avant la production (M8) |

## Composants : le prototype gagne sur le design system

Les composants portent les noms et les variantes du design system, mais reprennent les dimensions du prototype quand elles diffèrent de `bundle.css` (la parité de l'étape 9 se mesure sur le prototype).

| Composant | Prototype (appliqué) | Design system |
|---|---|---|
| Champ | 48 px, marge 14, anneau or au focus, libellé 14/600 | 44 px, marge 12, contour `brand-secondary`, libellé 13/600 |
| Puce | 36 px, contour `border`, compteur en texte (opacité 0,75), pas de survol | 32 px, contour `border-strong`, compteur en pastille |
| Bouton `small` | 44 px (texte 13, marge 12) | 32 px |
| Bouton `large` | 56 px, rayon 14, pleine largeur | 52 px, rayon 10 |
| Bouton `outline` (`btn-s`) | Survol `surface-sunken` | Voile `surface-hover` |
| Feuille du bas | Rayon 20, marges 8 / 16 / 28 ; sur bureau, modale de 520 px | Rayon 16 |
| Toast | Rayon 14, ombre 3, icône coche, action blanche soulignée | Rayon 10, ombre 2, icône d'état colorée, action or |
| Contrôle segmenté | Rayon 12, marge 4, boutons de 40 px | Rayon 10, marge 3, 38 px |
| Badge | Graisse 600 | 700 |
| Avatar | Texte 14 ; 7 teintes (une par cliente, comme les données du prototype) | 15 ; 5 teintes |
| Bandeau « pause » | `danger-soft` / `danger` | `warning-soft` + contour `warning` |
| États vide et erreur | Icône de 24 px (atténuée, `danger` pour l'erreur) ; l'illustration reste possible | Illustration |
| Carte | Ombre 1 même statique | Sans ombre si statique |

Non implémentés, car aucun écran du prototype ne s'en sert : onglets soulignés (Tabs), indicateur de connexion (States), tiroir latéral.

## À décider plus tard

| Étape | Sujet | Proposition |
|---|---|---|
| 2 (formats) | Les sous-ensembles de polices couvrent les 61 caractères non ASCII du prototype **sauf U+202F** (espace fine insécable, séparateur de milliers « 1 024 DH ») | Sans glyphe, Flutter web irait chercher une police de secours sur Internet. Options : espace insécable U+00A0 à la place, ou polices complètes de google/fonts |

## Écarts relevés dans les sources

Relevés en faisant tourner le prototype dans la visionneuse locale ([`tools/prototype-viewer/`](../../tools/prototype-viewer/)) : les 17 écrans du bureau, les 11 parcours et la démo guidée passent en tests Playwright.

| # | Où | Écart | Ce que je fais |
|---|---|---|---|
| 1 | Barre latérale | 268 px dans le prototype (`.side`), 248 px dans le design system (`sidebar-w`) et sur la capture `bureau-accueil.png` (les autres captures sont à 268 px) | Le prototype gagne (règle du brief) : 268 px, sauf avis contraire |
| 2 | Fiche bijou, bureau | La variante sans photo est signalée par le bouton « Ajouter la photo » ; le message « Photo manquante pour cette variante. L'IA ne peut pas l'envoyer. » du composant VariantEditor n'y apparaît pas | Reproduire le prototype |
| 3 | Bac à sable | « Bghit nbeddel l'bague » affiche « Conversation placée dans « À traiter par un humain » », mais la file « À traiter par un humain » ne change pas (le compteur reste à 3) | Reproduire le prototype ; question ci-dessous |
| 4 | Kanban, bureau | 7 colonnes dans le prototype (« Livrée · Payée » regroupées, « Exceptions »), 11 dans la fiche ScreenKanban du design system | Le prototype gagne |
| 5 | Plan de développement / brief | Le plan prévoit `supabase_flutter`, l'authentification et le temps réel en M5 ; le brief les exclut (données simulées, aucun réseau) | Le brief s'applique sur cette branche |

## Sources (design system, prototype)

- `cod_theme.dart` : avec Flutter 3.47, `flutter analyze` signale `import 'dart:ui' show FontFeature;` comme inutile (`FontFeature` est déjà exporté par `material.dart`). À corriger dans le générateur des tokens, pas dans la copie.
- `flutter build web` avertit qu'une police `CupertinoIcons` est référencée par une dépendance ; sans effet (l'application n'utilise que les icônes SVG du design system).

## Questions pour le vendeur

1. Barre latérale : 268 px (prototype) retenu par défaut ; à confirmer.
2. Bac à sable : une demande d'échange doit-elle vraiment ajouter une entrée dans « À traiter par un humain » (le prototype l'annonce sans le faire) ?
3. ~~Priorité~~ : la plateforme web (bureau) d'abord, puis le mobile (validé le 21/10) ; le code reste unique et adaptatif.
