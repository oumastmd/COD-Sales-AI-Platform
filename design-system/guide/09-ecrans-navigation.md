# Écrans et navigation

## Navigation
- **Mobile** : barre du bas à 5 entrées — Accueil · Conversations (badge escalades) · Commandes (badge à valider) · Catalogue · Plus (Villes, Réglages de l’agent, Qualité et règles, Ce que l’IA a appris, Bac à sable, Coûts, Statistiques, Livreurs et export).
- **Bureau** : barre latérale, mêmes entrées dans le même ordre, « Escalades » visible au premier niveau, sections de « Plus » dépliées sous « Boutique » ; en pied, l’interrupteur de l’IA et l’état de connexion.
- L’interrupteur « Pause de l’IA » est accessible depuis toutes les barres d’application.

## Écrans dessinés (cartes « Écrans »)
| Carte | Écran | Points clés |
| --- | --- | --- |
| ScreenDashboard | E02 Tableau de bord | « À traiter maintenant » d’abord, KPI, coût |
| ScreenConversations | E03 Conversations | filtres, pastilles de mode ; bureau en deux volets |
| ScreenConversation | E04 Conversation | pub d’origine épinglée, vocal transcrit, commande + validation ; bureau en trois volets |
| ScreenEscalations | E05 Escalades (+ E06 À traiter) | carte d’escalade, réponse rapide, retenir / particulier |
| ScreenKanban | E07 Commandes | Kanban bureau, onglets de statut mobile, « Valider une par une » |
| ScreenQuickValidation | E09 Validation rapide | une commande à la fois, gros bouton, annulation 5 s |
| ScreenProduct | E11 Fiche produit | variantes, photo obligatoire, noms alternatifs |
| ScreenCities | E13 Villes | tableau, Agadir 19 DH, ajout depuis une ville inconnue |
| ScreenAgentSettings | E14 Réglages de l’agent | pause, ton, horaires calmes, mentions |
| ScreenSandbox | E17 Bac à sable | conversation de test + journal de l’IA |
| ScreenCosts | E18 Coûts | jauge, coût par commande, part gratuite |
| ScreenRTL | Arabe RTL | conversations + conversation en arabe, à côté du français |

Les états vide, chargement et erreur de chaque liste suivent la carte States (même illustration, même structure).

## Scénario de démo (3 minutes)
1. Push « Question de Salma B. » → **Escalades** → « Oui, 35 DH · 72 h » → Retenir pour tous → Envoyer.
2. **Conversation** : l’IA reprend, la cliente confirme → statut « À valider ».
3. Push « Nouvelle commande à valider · 148 DH » → **Validation rapide** → Valider (coche, annulation 5 s).
4. **Commandes** : la carte apparaît dans « Confirmée » → glisser vers « En préparation ».
