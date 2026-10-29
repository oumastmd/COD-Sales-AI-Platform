# Documentation

Un dossier par étape du projet, dans l'ordre où elles ont été faites. Chaque dossier a son `README.md` : ce qu'il contient, ce qui a été fait, pourquoi. Les détails sont dans les fichiers du dossier.

| Dossier | Étape | En bref |
|---|---|---|
| [00-project](00-project/) | Pilotage | Plan de développement, suivi des tâches, bilans |
| [01-product](01-product/) | Cadrage du produit | Cahier des charges et analyse des concurrents |
| [02-architecture](02-architecture/) | Choix techniques | Étude technique, architecture, exigences, cœur de la plateforme (agent superviseur) |
| [03-design](03-design/) | Design | Ce qui a été demandé pour le design system et le prototype |
| [04-flutter-app](04-flutter-app/) | Application Flutter (M5) | Comment le prototype a été porté en Flutter |
| [05-database](05-database/) | Base de données (M1) | Schéma, sécurité, base locale, branchement de l'application |
| [06-backend](06-backend/) | Backend (M2) | WhatsApp et fondations du Patron : étapes 0 à 8 faites, étape 9 reportée |
| [07-ai-agent](07-ai-agent/) | Agent de vente IA (M3) | Outils, contrôle avant envoi, vocaux, bac à sable, le Patron observe : terminé et fusionné |
| [08-evals](08-evals/) | Banc d'essai (M4) | **Non retenu** : `gpt-4o-mini` gardé (validé en M3) ; plan gardé comme référence |
| [09-app-connect](09-app-connect/) | Brancher l'application (fin de M5) | Connexion, temps réel, actions par l'API : terminé et fusionné |
| [10-validation](10-validation/) | Validation en conditions réelles | Base vierge, vrai WhatsApp, deux téléphones : chaque écran et chaque bouton (à faire) |
| [11-generic-platform](11-generic-platform/) | Plateforme générale | Tous produits (catégories libres, écran Produits), configuration de l'IA par la boutique, arabe complet : terminé et fusionné |
| [12-production](12-production/) | Mise en production | Analyse : ce qui manque avant les vraies clientes (Meta, notifications, sécurité, hébergement) |
| [13-darija-agent](13-darija-agent/) | L'agent parle seulement la darija | Réponses toujours en darija en lettres arabes, pluriel poli puis singulier selon le prénom, jamais « نتا / نتي » ni « سيدي / لالة », plus de traduction en français dans les conversations : développé et validé par les tests (R0 à R8), reste la validation sur de vrais téléphones |
| [14-app-audit](14-app-audit/) | Audit fonctionnel de l'application | Chaque fonction essayée en vrai (écran, base, 2e écran) ; premier défaut : une suppression ne met pas l'écran à jour |
| [15-sales-agent-fusha](15-sales-agent-fusha/) | Agent de vente en arabe standard | Vendeur courtois, arabe standard simple, singulier, hors sujet ramené vers la vente : fait, à fusionner |
| [16-interactive-messages](16-interactive-messages/) | Menus cliquables WhatsApp | Offres, catégories, produits, confirmation de commande en boutons ; parcours sans appel à l'IA : fait, à fusionner |

Le résultat du design (design system et prototype) est hors de `docs/` : [`design-system/`](../design-system/) et [`prototype/`](../prototype/).

**Pour commencer :** [suivi des tâches](00-project/tasks.md) (où on en est), puis [cahier des charges](01-product/project-specification.md) (ce qu'on construit).
