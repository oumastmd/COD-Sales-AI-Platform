# Composants

65 cartes dans l’onglet Composants : fondations, composants de base, composants métier, écrans. Chaque carte a un aperçu vivant (thèmes clair et sombre) et un guide.

## États à couvrir (tous les composants)
| État | Rendu | Classe de doc |
| --- | --- | --- |
| Normal | — | — |
| Survol | voile `surface-hover` | `.is-hover` |
| Focus | `focus-ring` (or) | `.is-focus` |
| Actif / appuyé | `surface-pressed` + échelle 0,98 | `.is-active` |
| Désactivé | `opacity-disabled`, pas de survol | `.is-disabled` |
| Chargement | roue dans le composant, ou squelette | `.is-loading`, `cod-skel` |
| Erreur | contour `danger` + message qui dit quoi faire | `.is-error` |
| Vide | illustration + titre + phrase + ≤ 1 bouton | `cod-empty` |

## Base
Button, TextField (champ, zone de texte, sélecteur, préfixe +212, suffixe DH), Choices (case, radio, interrupteur, heure), SearchField, Chip (et étiquettes), Badge, Card, ListItem, Avatar, Tabs (et contrôle segmenté), Navigation (barre du bas, barre latérale, barre d’application), BottomSheet (et modale, tiroir), Toast (et bandeaux), States (squelette, vide, erreur, connexion), DataTable, TooltipMenu, PhotoPicker, Pagination.

## Métier
MessageBubble, VoicePlayer, ModePill, AdCard, TypingIndicator, EscalationCard, OrderCard, KanbanColumn, StatusPill, OrderSummary, HistoryTimeline, ValidateButton, ProductCard, MetalPicker, VariantEditor, OfferCard, CityRow, BannedPhrases, QualityEditor, KnowledgeCard, AiPauseSwitch, AiActionLog, QuietHoursBanner, CostGauge, FreePaidBar, KpiTile, Charts, PushNotification.

## Relations clés
- Push « Répondre » → EscalationCard → « Retenir pour tous » → KnowledgeCard.
- MessageBubble (client confirme) → statut « À valider » (StatusPill) → ValidateButton → OrderCard dans « Confirmée ».
- CityRow ↔ escalade « Ville inconnue » (bandeau « Ajouter Tiznit »).
- BannedPhrases → AiActionLog « Réponse bloquée » → escalade « Réponse bloquée par le contrôle ».

## Implémentation
Web : classes `cod-*` de `bundle.css` sur du HTML sémantique (`button`, `label`, `details`…). Flutter : mêmes noms en widgets (`CodButton`, `CodStatusPill`…) construits sur `CodTheme` (Material 3 personnalisé) — les tokens sont les mêmes.
