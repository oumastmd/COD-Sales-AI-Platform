# Journal des résultats de la validation

> Une ligne par vérification du [plan](production-validation-plan.md). Statut : **OK**, **KO** (dire ce qui s'est passé) ou **N/A**.
> Un KO corrigé garde sa trace : on écrit la date, la cause et le commit du correctif dans « Notes », puis on passe à OK.

| Séance | Date | Jeton Meta régénéré | Adresse du tunnel déclarée | Remarques |
|---|---|---|---|---|
| 1 | | | | |

## 6.1 Premier lancement et écrans vides (phase A)

| ID | Statut | Date | Notes |
|---|---|---|---|
| A1 | OK | 24/10/2026 | Premier lancement : #/bienvenue, 3 écrans (Continuer, Commencer) puis connexion ; le deuxième lancement va droit à la connexion. KO corrigé : le mode réel sautait l’introduction (défaut 4). |
| A2 | OK | 24/10/2026 | Mauvais mot de passe : « Adresse e-mail ou mot de passe incorrect. », on reste sur la connexion. |
| A3 | OK | 24/10/2026 | Compte de la vendeuse : l’accueil s’ouvre, boutique « ToyFlow », « Bonjour Salma » (KO corrigé : salutation figée « Bonsoir Salma », défaut 5). |
| A4 | OK | 24/10/2026 | Rechargement de la page : session conservée, l’accueil revient. |
| A5 | OK | 24/10/2026 | 13 écrans de liste parcourus à vide (bureau). Trois KO corrigés : Notifications, Coûts et Statistiques plantaient sans donnée (défaut 1) ; « 1 parure · 1 offre active » à zéro (défaut 2) ; erreur 400 sur /conversations/c1/read (défaut 3). Notifications sans état vide ajouté (défaut 9). |
| A6 | OK | 24/10/2026 | Accueil à zéro : « Rien en attente », 0 commande, 0 DH, rien dans l’activité. Il restait vide (écran blanc) avant le défaut 1. |
| A7 | OK | 24/10/2026 | Largeur 375 px : les 13 entrées du menu Plus ouvrent leur écran ; pas de défilement horizontal. Démo guidée et « Simuler la nuit » masqués en mode réel (défaut 6). |

## 6.2 Configuration depuis zéro (phase B)

| ID | Statut | Date | Notes |
|---|---|---|---|
| B1 | | | |
| B2 | | | |
| B3 | | | |
| B4 | | | |
| B5 | | | |
| B6 | | | |
| B7 | | | |
| B8 | | | |
| B9 | | | |
| B10 | | | |
| B11 | | | |
| B12 | | | |
| B13 | | | |
| B14 | | | |
| B15 | | | |
| B16 | | | |

## 6.3 Le bac à sable (phase C)

| ID | Statut | Date | Notes |
|---|---|---|---|
| C1 | | | |
| C2 | | | |
| C3 | | | |
| C4 | | | |
| C5 | | | |
| C6 | | | |

## 6.4 Les vraies conversations (phase D)

| ID | Statut | Date | Notes |
|---|---|---|---|
| D1 | | | |
| D2 | | | |
| D3 | | | |
| D4 | | | |
| D5 | | | |
| D6 | | | |
| D7 | | | |
| D8 | | | |
| D9 | | | |
| D10 | | | |
| D11 | | | |
| D12 | | | |
| D13 | | | |
| D14 | | | |

## 6.5 Les commandes (phase E)

| ID | Statut | Date | Notes |
|---|---|---|---|
| E1 | | | |
| E2 | | | |
| E3 | | | |
| E4 | | | |
| E5 | | | |
| E6 | | | |
| E7 | | | |
| E8 | | | |
| E9 | | | |
| E10 | | | |
| E11 | | | |
| E12 | | | |
| E13 | | | |

## 6.6 Questions, apprentissage, demandes humaines (phase F)

| ID | Statut | Date | Notes |
|---|---|---|---|
| F1 | | | |
| F2 | | | |
| F3 | | | |
| F4 | | | |
| F5 | | | |
| F6 | | | |
| F7 | | | |
| F8 | | | |
| F9 | | | |

## 6.7 Notifications, pause, horaires calmes (phase G)

| ID | Statut | Date | Notes |
|---|---|---|---|
| G1 | | | |
| G2 | | | |
| G3 | | | |
| G4 | | | |
| G5 | | | |
| G6 | | | |
| G7 | | | |

## 6.8 Coûts, statistiques, accueil (phase H)

| ID | Statut | Date | Notes |
|---|---|---|---|
| H1 | | | |
| H2 | | | |
| H3 | | | |
| H4 | | | |
| H5 | | | |

## 6.9 Transversal (phase I)

| ID | Statut | Date | Notes |
|---|---|---|---|
| I1 | | | |
| I2 | | | |
| I3 | | | |
| I4 | | | |
| I5 | | | |
| I6 | | | |
| I7 | | | |
| I8 | | | |
| I9 | | | |
| I10 | | | |

## Défauts trouvés

| # | ID | Défaut | Cause | Correctif (commit) | Retesté |
|---|---|---|---|---|---|
| 2 | A5 | Notifications, Coûts, Statistiques et Accueil vides ou plantés sur une boutique neuve (« Bad state: No element ») | CostLedger.today lisait le dernier jour d’une liste vide ; divisions par zéro (budget, commandes) ; colonnes null de daily_stats lues comme int | Le dépôt complète les 30 jours à zéro ; CostsSummary et HomeState protégés ; colonnes null tolérées. Test empty_shop_test | OK |
| 3 | A5 | « 1 parure · 1 offre active » affiché avec 0 parure et 0 offre | En français le pluriel de 0 est « un » : la forme =1 était choisie pour 0 (11 messages) | Branche =0 ajoutée à 11 messages de app_fr.arb ; test empty_shop_test | OK |
| 4 | A5 | POST /conversations/c1/read en 400 à l’ouverture de Conversations (bureau) | La conversation sélectionnée par défaut était « c1 » (celle de la démo) | Sans conversation connue : la première de la liste, ou rien | OK |
| 5 | A1 | Le mode réel saute l’introduction | Le garde de routes envoyait tout visiteur vers la connexion | Écran d’introduction au premier lancement (indicateur gardé sur l’appareil, shared_preferences) | OK |
| 6 | A3 | Salutation figée « Bonsoir Salma » | Texte écrit en dur dans les traductions | « Bonjour/Bonsoir » selon l’heure, avec le nom du profil (display_name) | OK |
| 7 | A7 | « Démo guidée » et « Simuler la nuit » visibles dans l’application réelle | Boutons de la démo jamais masqués en mode réel | Masqués quand DATA_SOURCE=live (barre latérale, Plus, Accueil) | OK |
| 8 | E8 | Commande à la main : ville « Agadir » et bijou « p1 » en dur dans le formulaire | Valeurs de la démo (trouvé à la lecture, à rejouer en E8) | Première ville desservie / premier bijou du catalogue | À rejouer en E8 |
| 9 | A5 | Écran Qualité et règles : « dont 0 pour «  » » sans phrase bloquée | Phrase de statistique écrite pour un cas non vide | Message « Aucune réponse bloquée cette semaine. » | OK |
| 10 | A5 | Écran Notifications vide sans état vide | Liste sans message | « Aucune notification. » avec une phrase | OK |
