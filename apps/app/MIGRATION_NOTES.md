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

## À décider plus tard

| Étape | Sujet | Proposition |
|---|---|---|
| 2 (formats) | Les sous-ensembles de polices couvrent les 61 caractères non ASCII du prototype **sauf U+202F** (espace fine insécable, séparateur de milliers « 1 024 DH ») | Sans glyphe, Flutter web irait chercher une police de secours sur Internet. Options : espace insécable U+00A0 à la place, ou polices complètes de google/fonts |
| 3 (navigation) | Seuil unique mobile / bureau (brief : « par exemple 900 px ») | **1024 px**, la largeur où le design system passe à la barre latérale |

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

1. Barre latérale : 268 px (prototype) ou 248 px (design system) ?
2. Bac à sable : une demande d'échange doit-elle vraiment ajouter une entrée dans « À traiter par un humain » (le prototype l'annonce sans le faire) ?
3. Priorité : la plateforme web (bureau) d'abord, puis le mobile ? Le code reste unique et adaptatif dans les deux cas.
