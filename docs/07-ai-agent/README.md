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

**Comment l'essayer :** `cd apps/api && npm test` (faux modèle, gratuit, 319 tests) ; `npm run test:live` (vrai modèle, quelques centimes, clé de `apps/api/.env.openai-test`, 14 tests).

**Relecture du 23/10 :** l'agent livré par la session précédente passait tous les tests au faux modèle, mais 3 problèmes ne sont apparus qu'avec le **vrai modèle** OpenAI :

| Problème trouvé en direct | Correction |
|---|---|
| Vocal quasi silencieux : le modèle de transcription invente une phrase plausible à partir de l'indice donné (« Message vocal WhatsApp en darija… ») | Deux passes : d'abord sans l'indice (seule source de vérité sur « rien n'a été dit »), puis avec l'indice pour les mots darija, gardée seulement si elle dit la même chose (`sameTranscript`) |
| Après le récapitulatif ou la confirmation, l'agent recopiait parfois une consigne écrite en français au lieu de répondre dans la langue de la cliente (darija) | Les phrases fixes (introduction du récapitulatif, remerciement) sont maintenant écrites à l'avance dans les 4 langues et choisies par le serveur, pas écrites par le modèle ; le contrôle nomme aussi la langue attendue (« en darija marocaine écrite en lettres latines ») au lieu de dire juste « dans sa langue » |
| Test de cache instable : le texte fixe du test ne changeait jamais, donc le cache d'OpenAI (qui survit plusieurs minutes) restait chaud d'un lancement à l'autre | Un identifiant unique à chaque exécution dans le texte du test |

Tous les tests en direct sont repassés plusieurs fois de suite après correction (8/8 sur le scénario de commande, 3/3 sur le cache) pour vérifier la stabilité, pas qu'un coup de chance.

**Attention :** les tests en direct écrivent de vrais coûts dans `daily_stats` (base locale) : faire `npx supabase db reset` après `npm run test:live`, avant de relancer `npx supabase test db`.

**À faire ensuite :** révoquer la clé OpenAI de test ; brancher l'application sur l'API (bac à sable, Patron) ; M4 (banc d'essai pour choisir le modèle).
