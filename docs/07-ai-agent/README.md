# 07 — Agent de vente IA (M3)

**Contenu**

| Fichier | Rôle |
|---|---|
| [m3-ai-agent-plan.md](m3-ai-agent-plan.md) | Le plan détaillé de M3 : objectif, choix techniques, organisation du code, tables à ajouter, étapes 0 à 9 avec leurs tâches et leurs critères de fin |

**Ce qui a été fait (23/10) :** M3 est **terminé** (étapes 0 à 9) sur la branche `feat/m3-ai-agent`.

| Étape | Livré |
|---|---|
| 0 | Couche IA (AI SDK), coût réel de chaque appel, journal `ai_runs`, budget mensuel et alerte, `npm run test:live` |
| 1 | Prompt en deux parties (fixe en cache, variable), résumé de conversation |
| 2 | Les 9 outils (stock, ville, total, photo, brouillon de commande, récapitulatif, confirmation, question à la vendeuse, passage à un humain) |
| 3 | Un tour de conversation : une seule réponse pour une rafale de messages, pas de double tour, arrêt si budget épuisé |
| 4 | Contrôle avant envoi : phrases interdites, montants, langue et écriture, forme ; une nouvelle tentative, puis blocage et question à la vendeuse |
| 5 | Envoi (photos, texte, récapitulatif), « Pourquoi cette réponse ? », lien avec le journal |
| 6 | Vocaux : transcription, traduction pour la vendeuse, transcription douteuse jamais devinée |
| 7 | Réponses apprises : vecteurs, recherche par proximité, compteur d'usage |
| 8 | Bac à sable (texte, vocal, remise à zéro) et scénarios du prototype, avec faux modèle puis avec le vrai |
| 9 | Le Patron observe : risque des commandes « À valider », propositions et alertes, taux d'accord |

**Comment l'essayer :** `cd apps/api && npm test` (faux modèle, gratuit) ; `npm run test:live` (vrai modèle, quelques centimes, clé de `apps/api/.env.openai-test`).

**À faire ensuite :** révoquer la clé OpenAI de test ; fusionner dans `develop` puis `main` ; brancher l'application sur l'API (bac à sable, Patron) ; M4 (banc d'essai pour choisir le modèle).
