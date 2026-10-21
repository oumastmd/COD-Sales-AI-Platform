# StatusPill

Pastille de statut de commande : icône + libellé sur fond `status-<id>-soft`, texte et icône en `status-<id>` (≥ 4.8:1 en clair, ≥ 7:1 en sombre).

| Statut | Token | Icône |
| --- | --- | --- |
| Nouvelle | `status-new` | boîte de réception |
| À valider | `status-to-validate` | sablier |
| Confirmée | `status-confirmed` | coche cerclée |
| En préparation | `status-preparing` | colis ouvert |
| Expédiée | `status-shipped` | camion |
| Livrée | `status-delivered` | colis coché |
| Payée | `status-paid` | billet |
| Injoignable | `status-unreachable` | téléphone barré |
| Reportée | `status-postponed` | calendrier + horloge |
| Annulée | `status-cancelled` | croix cerclée |
| Refusée / Retournée | `status-returned` | flèche de retour |
| Doublon suspect | `status-duplicate` | copie |

Tailles : 24 px (listes, cartes) et `cod-status--lg` 30 px (en-tête de commande). Ne jamais abréger les libellés.
