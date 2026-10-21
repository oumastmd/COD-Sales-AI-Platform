# Couleurs

Deux thèmes : **Clair** (défaut) et **Sombre** (pour le soir). Les valeurs et usages exacts sont dans l’onglet Couleurs ; voici la logique.

## Structure
- **Primaire — bleu nuit** `brand-primary` (`nuit-800` #1a2f56 en clair, `nuit-300` en sombre avec texte foncé `on-brand-primary`) : bouton principal, navigation active, barre de validation.
- **Secondaire** `brand-secondary` (`nuit-600`) : sélection, liens, icônes actives, texte sur `brand-primary-soft`.
- **Accent — or chaud** `accent` (`or-500` #c6952c) : petites touches seulement ; `accent-ink` (`or-700`) pour un texte or (prix d’offre).
- **Neutres « sable »** `sable-50` → `sable-900` (10 niveaux, légèrement chauds) : `bg`, `surface-sunken`, `border`, `text`, `text-muted`.

## Fonctions
- **IA** `ai` / `ai-soft` / `on-ai` : bleu lagon, distinct du bleu de structure et des verts.
- **WhatsApp** `whatsapp` (#25d366, pastille de canal uniquement : 1,9:1 sur blanc, jamais du texte) ; `whatsapp-ink` / `whatsapp-soft` pour « Message gratuit ».
- **États** `success`, `warning`, `danger`, `info` + `-soft` ; `on-danger` pour le bouton destructif.
- **12 statuts de commande** `status-<id>` + `status-<id>-soft` : new, to-validate, confirmed, preparing, shipped, delivered, paid, unreachable, postponed, cancelled, returned, duplicate. Teintes espacées sur le cercle chromatique, chacune avec une icône (voir StatusPill).
- **Métaux** `metal-gold`, `metal-silver`, `metal-rose-gold` + `metal-outline` : pastilles de variantes, toujours avec le mot.
- **Graphiques** `chart-1` → `chart-6` : palette d’Okabe & Ito ajustée (orange et ardoise assombris pour tenir 3:1 sur blanc). Sûre pour les daltoniens ; toujours avec étiquette directe.

## Proportions
80 % neutres · 15 % bleu nuit · moins de 5 % pour or, IA, statuts. Un écran ne montre jamais plus de 3 couleurs de statut sans leurs libellés.

## Contrastes vérifiés
Texte courant ≥ 7:1 (AAA) dans les deux thèmes ; texte secondaire et libellés ≥ 4,5:1 (AA) ; contours de contrôle, focus et graphiques ≥ 3:1.

| Texte / marque | Fond | Clair | Sombre |
| --- | --- | --- | --- |
| `text` | `bg` | 15.9:1 | 16.3:1 |
| `text` | `surface` | 16.8:1 | 15.5:1 |
| `text` | `surface-sunken` | 14.8:1 | 16.7:1 |
| `text-muted` | `surface` | 6.5:1 | 9.0:1 |
| `text-muted` | `surface-sunken` | 5.8:1 | 9.7:1 |
| `link` | `surface` | 6.9:1 | 9.2:1 |
| `on-brand-primary` | `brand-primary` | 13.3:1 | 9.6:1 |
| `brand-secondary` | `brand-primary-soft` | 6.4:1 | 7.3:1 |
| `accent-ink` | `surface` | 6.0:1 | 10.5:1 |
| `accent-ink` | `accent-soft` | 5.6:1 | 8.9:1 |
| `on-accent` | `accent` | 6.1:1 | 7.9:1 |
| `focus` | `surface` | 4.0:1 | 10.5:1 |
| `border-strong` | `surface` | 3.6:1 | 3.2:1 |
| `ai` | `ai-soft` | 5.2:1 | 8.4:1 |
| `whatsapp-ink` | `whatsapp-soft` | 4.6:1 | 8.6:1 |
| `success` | `success-soft` | 5.0:1 | 7.8:1 |
| `warning` | `warning-soft` | 5.0:1 | 7.5:1 |
| `danger` | `danger-soft` | 5.0:1 | 7.4:1 |
| `info` | `info-soft` | 5.0:1 | 7.5:1 |
| `status-new` | `status-new-soft` | 4.8:1 | 7.8:1 |
| `status-to-validate` | `status-to-validate-soft` | 4.8:1 | 7.8:1 |
| `status-confirmed` | `status-confirmed-soft` | 4.8:1 | 7.9:1 |
| `status-preparing` | `status-preparing-soft` | 4.8:1 | 7.9:1 |
| `status-shipped` | `status-shipped-soft` | 4.9:1 | 7.8:1 |
| `status-delivered` | `status-delivered-soft` | 4.8:1 | 7.9:1 |
| `status-paid` | `status-paid-soft` | 4.8:1 | 7.9:1 |
| `status-unreachable` | `status-unreachable-soft` | 4.8:1 | 7.7:1 |
| `status-postponed` | `status-postponed-soft` | 4.8:1 | 7.9:1 |
| `status-cancelled` | `status-cancelled-soft` | 4.8:1 | 7.8:1 |
| `status-returned` | `status-returned-soft` | 4.8:1 | 7.7:1 |
| `status-duplicate` | `status-duplicate-soft` | 4.8:1 | 7.6:1 |
| `chart-1` | `surface` | 5.2:1 | 6.9:1 |
| `chart-2` | `surface` | 3.4:1 | 9.6:1 |
| `chart-3` | `surface` | 3.4:1 | 8.1:1 |
| `chart-4` | `surface` | 3.7:1 | 8.4:1 |
| `chart-5` | `surface` | 4.6:1 | 8.5:1 |
| `chart-6` | `surface` | 3.9:1 | 7.2:1 |

`text-disabled` est volontairement sous les seuils (texte désactivé, exempté). Les libellés de statut (12 px, gras) sont à 4,8:1 en clair : AA, pas AAA — ce ne sont pas des textes courants.
