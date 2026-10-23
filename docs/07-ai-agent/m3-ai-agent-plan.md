# M3 — Agent de vente IA : plan détaillé

> Version 1.0 — 23 octobre 2026
> Branche : `feat/m3-ai-agent` (créée depuis `develop`) · un commit par étape, poussé directement (pas de pull request)
> Statut : **terminé et vérifié le 23/10/2026** (étapes 0 à 9, plus 3 corrections après relecture et essais avec le vrai modèle) ; fusionné dans `develop` et `main`
> Documents liés : [platform-core.md](../02-architecture/platform-core.md) · [architecture.md](../02-architecture/architecture.md) §6 · [technical-study.md](../02-architecture/technical-study.md) §4 · [project-specification.md](../01-product/project-specification.md) (F-IA, F-ESC) · [m2-backend-plan.md](../06-backend/m2-backend-plan.md)

---

## 1. Objectif

**Un agent qui répond juste, ne ment jamais sur un prix et sait dire « je vérifie ».**

Il répond aux clientes sur WhatsApp dans leur langue et leur écriture (darija en lettres arabes ou latines, français, anglais), présente les bijoux, envoie la photo de la variante, calcule le total **par les outils du serveur**, prend la commande jusqu'à « À valider », et passe la main (escalade) dès qu'il ne sait pas.

**Terminé quand :**
- dans le **bac à sable**, les scénarios du prototype donnent les mêmes résultats que la démo : question de prix, ville connue et ville inconnue, vocal en darija, commande jusqu'à « À valider », réponse bloquée « or massif » ;
- le **contrôle avant envoi** bloque 100 % des montants inventés et des phrases interdites des tests ;
- chaque appel à l'IA est dans `ai_runs` (modèle, jetons, coût, outils, résultat du contrôle), et son coût s'ajoute au jour ;
- une conversation simulée de bout en bout (message entrant → réponse envoyée au faux Meta) passe sans intervention ;
- **un essai avec le vrai modèle** OpenAI confirme les scénarios (clé de test fournie et validée : `apps/api/.env.openai-test`, voir [pending-log.md](../00-project/pending-log.md) §2).

## 2. Ce qui n'est pas dans M3

| Sujet | Jalon |
|---|---|
| Choix du modèle par banc d'essai (60 à 80 scénarios, comparaison, seuils) | M4 (réutilise le bac à sable de M3) |
| Notification push de l'escalade, secours WhatsApp après 15 min, « Retenir pour toutes » depuis l'application | M6 |
| Brancher l'écran « Bac à sable » de l'application sur l'API | Avec le branchement de l'application (après M2/M3) |
| Autonomie du Patron (il agit seul) | M7 (étape C) ; en M3, il **observe et propose** seulement (étape 9) |
| Reconnaître un bijou sur une photo de la cliente (F-IA-06), localisation (F-IA-10) | P1, après le MVP |

---

## 3. À lire avant de commencer

| # | Fichier | Pourquoi |
|---|---|---|
| 1 | [platform-core.md](../02-architecture/platform-core.md) | Règle d'or (l'IA passe par les mêmes commandes que la vendeuse), événements, journal, Patron, décisions S-01 à S-05 |
| 2 | [architecture.md](../02-architecture/architecture.md) §4 et §6 | Flux message entrant, escalade, commande ; prompt en deux parties, outils, contrôle |
| 3 | [technical-study.md](../02-architecture/technical-study.md) §3.4 à §3.6 et §4 | Vercel AI SDK, cache du prompt, transcription, RAG, déroulement d'un tour |
| 4 | [project-specification.md](../01-product/project-specification.md) | Exigences F-IA-01 à F-IA-14, F-ESC-01 à F-ESC-08, tarifs OpenAI |
| 5 | [m2-backend-plan.md](../06-backend/m2-backend-plan.md) et `apps/api/` | Ce que M2 a livré : `conversation-turn` émet `ConversationReadyForAgent`, envoi (`outbound`), machine à états des commandes, outbox, journal des actions |
| 6 | `supabase/migrations/` | `ai_runs`, `escalations` (`from_sandbox`, `blocked_draft`), `human_requests`, `knowledge_entries` et `knowledge_embeddings` (1536 dimensions), `banned_phrases`, `shop_settings` (ton, pause, horaires calmes, budget, fiche qualité) |
| 7 | `prototype/canvas/Main.dc.html` (bac à sable `sbSend`, démo `demoSteps`) | Les réponses attendues dans les scénarios du prototype |

---

## 4. Décisions techniques

| Sujet | Choix | Pourquoi |
|---|---|---|
| Couche IA | **Vercel AI SDK** (`ai` + `@ai-sdk/openai`, dernières versions stables) | T-12 : changer de modèle sans réécrire, outils en Zod, usage des jetons renvoyé |
| Modèles (configuration) | `AI_MODEL` = `gpt-4o-mini` jusqu'à M4 ; `AI_TRANSCRIBE_MODEL` = `gpt-4o-mini-transcribe` ; `AI_EMBEDDING_MODEL` = `text-embedding-3-small` (1536 dimensions, comme la base) | Le modèle est un paramètre (D-09) ; M4 choisira par mesure |
| Tarifs | Table de prix par modèle dans la configuration (USD par million de jetons : entrée, entrée en cache, sortie), taux `USD_TO_DH` de M2 | Coût réel de chaque appel dans `ai_runs.cost_dh` |
| Prompt | Fichiers versionnés dans le code (`prompt/`), avec un numéro de version enregistré dans chaque `ai_runs` | Savoir quelle version du prompt a produit quelle réponse |
| Cache | Partie fixe **identique octet pour octet** d'un appel à l'autre, ordre stable, placée en tête ; partie variable en fin | Le cache d'OpenAI est automatique au-delà d'une certaine longueur : la partie fixe coûte 2 à 10 fois moins cher |
| Outils | Un fichier par outil (Zod), chacun appelle **une commande d'un module** (catalogue, livraison, commandes, conversations) | Règle d'or : l'IA n'a aucun accès direct à la base |
| Montants | Le modèle **ne calcule jamais** ; `compute_total` calcule ; le contrôle vérifie chaque nombre cité | F-IA-03, F-IA-13 |
| Tests | Faux modèle du SDK (`MockLanguageModel` de `ai/test`) qui rejoue des appels d'outils écrits à l'avance ; tests « en direct » à part (`npm run test:live`), lancés à la main avec la vraie clé, jamais en intégration continue | Tests gratuits, rapides et reproductibles |
| Messages des clientes | Traités comme **non fiables** : jamais d'instruction suivie depuis un message, outils limités, contrôle avant envoi | Protection contre l'injection d'instructions |

---

## 5. Organisation du code

```
apps/api/src/modules/
├── ai/                         # fournisseur (AI SDK), configuration des modèles, calcul du coût, journal ai_runs
├── sales-agent/
│   ├── sales-agent.handler.ts  # écoute ConversationReadyForAgent → un tour de conversation
│   ├── context/                # partie fixe (en cache) et partie variable du prompt
│   ├── prompt/                 # instructions versionnées (v1…)
│   ├── tools/                  # check-stock, get-delivery-fee, compute-total, send-media, upsert-order-draft,
│   │                           # request-confirmation, confirm-order, escalate, handoff-to-human
│   ├── checks/                 # contrôle avant envoi : phrases interdites, montants, langue, longueur
│   └── sandbox/                # route du bac à sable (aucun envoi)
├── transcription/              # vocaux → texte (+ traduction française pour l'application)
├── knowledge/                  # embeddings des réponses apprises, recherche des plus proches
├── delivery/                   # tarif et délai d'une ville (reconnaissance du nom tapé par la cliente)
└── supervisor/                 # Le Patron, en observation (étape 9)
```

---

## 6. Base de données : ce qu'il faut ajouter

Nouvelles migrations, chacune avec `call app.secure_table(...)` et des tests pgTAP.

| Changement | Contenu | Pourquoi |
|---|---|---|
| `ai_runs.prompt_version`, `ai_runs.sandbox` | Version du prompt ; appel fait dans le bac à sable | Traçabilité ; le bac à sable ne compte pas dans les coûts de la boutique |
| Conversation de bac à sable | Une cliente et une conversation marquées « bac à sable » par boutique (colonnes `is_sandbox`), exclues des listes, des chiffres et des coûts | Faire tourner l'agent sans jamais écrire à une vraie cliente |
| `agent_policies` | Niveau d'autonomie par type d'action et limites (S-01 : validation seule jusqu'à 150 DH ; S-02 : 5 relances par jour), **tout à « proposition »** au départ | Étape B du Patron (T-16) ; l'application lit et modifie ces réglages |
| `agent_findings` | Ce que le Patron remarque (risque d'une commande, conversation sans réponse) | Le Patron observe ; l'application affiche |

Le reste existe déjà depuis M1 et M2 (`ai_runs`, `escalations`, `human_requests`, `knowledge_*`, `banned_phrases`, `shop_settings`).

---

## 7. Les étapes

Chaque étape : un commit `M3 step N: …`, tous les contrôles du §9 au vert, `tasks.md` et `CHANGELOG.md` à jour dans le même commit.

### Étape 0 — Socle IA

| Tâches | Détail |
|---|---|
| Module `ai` | Fabrique du modèle depuis la configuration ; une seule porte pour tous les appels (chat, transcription, embedding) |
| Coût et journal | Chaque appel écrit une ligne `ai_runs` (but, modèle, jetons dont jetons en cache, coût en DH, durée) et ajoute son coût à `daily_stats.ai_cost_dh` (sauf bac à sable) |
| Budget | Avant chaque appel : budget du mois (`monthly_budget_dh`) ; au seuil d'alerte → événement `BudgetAlert` ; budget dépassé → l'agent ne répond plus et escalade (le Patron décidera plus tard du modèle de secours) |
| Tests | Faux modèle ; script `test:live` qui refuse de tourner sans `OPENAI_API_KEY` |
| Migration | `ai_runs.prompt_version`, `ai_runs.sandbox`, colonnes `is_sandbox` |

**Terminé quand :** un appel factice écrit sa ligne `ai_runs` avec le bon coût ; un budget dépassé empêche l'appel.

### Étape 1 — Contexte du prompt

| Tâches | Détail |
|---|---|
| Partie fixe (en cache) | Instructions (version 1), nom de la boutique, ton (`ai_tone`), fiche « Qualité et garantie », catalogue complet (bijoux, finitions, tailles, prix, en stock ou non), tableau des villes, offres de pack. Ordre stable, mêmes octets d'un appel à l'autre tant que rien ne change |
| Partie variable | Réponses apprises trouvées (étape 7), résumé de la conversation, 10 derniers messages, commande en cours, pub d'origine (bijou concerné, F-IA-07), heure locale et horaires calmes |
| Règles écrites dans les instructions | Même langue et même écriture que la cliente (F-IA-01) ; un seul message court et complet (F-IA-02) ; prix, stock et tarifs **seulement** par les outils (F-IA-03) ; hors sujet refusé poliment (F-IA-04) ; pas de négociation (F-IA-08) ; qualité **seulement** d'après la fiche (F-IA-14) ; échange, retour, réclamation, colère, ville inconnue → escalade sans promesse (F-ESC-07) ; « je vérifie et je reviens vers vous » plutôt qu'inventer (F-ESC-01) ; pendant les horaires calmes, la réponse arrivera le matin (F-ESC-08) |
| Résumé | Tâche qui met à jour `conversations.summary` (4 000 caractères au plus) quand la conversation s'allonge |
| Tests | Prompt construit sur les données de démo : partie fixe identique entre deux appels, partie variable correcte |

**Terminé quand :** le prompt de la conversation de Khadija (données de démo) contient exactement les bonnes données, et sa partie fixe ne change pas entre deux tours.

### Étape 2 — Les outils

| Outil | Ce qu'il fait (par une commande de module) | Tests |
|---|---|---|
| `check_stock(variant)` | Stock réel d'une variante | Rupture, stock faible |
| `get_delivery_fee(city_text)` | Reconnaît la ville tapée (« agadir », « اكادير », fautes courantes) dans le tableau des villes ; **inconnue → l'agent doit escalader** | Agadir 19 DH ; ville absente |
| `compute_total(items, city)` | Total : prix + offres (livraison offerte, 2ᵉ pièce à −50 %…) + livraison | Chaque offre de démo, plusieurs bijoux (F-IA-11) |
| `send_media(variant, kind)` | Photo de la variante (ou vidéo si la cliente hésite, F-IA-05) par le service d'envoi de M2 ; photo manquante → le dit, n'invente pas | Photo présente, absente |
| `upsert_order_draft(fields)` | Crée ou complète la commande en cours (statut « Nouvelle », liée à `conversations.active_order_id`) : bijoux, nom, téléphone, ville, adresse, validés par Zod | Téléphone marocain invalide refusé |
| `request_confirmation()` | Génère le **récapitulatif** à partir des données du serveur (message de type `recap`) | Montants identiques à `compute_total` |
| `confirm_order()` | Après le « oui » de la cliente : « Nouvelle » → « À valider » par la machine à états, auteur `sales_agent` | Passage refusé si le récapitulatif n'a pas été confirmé |
| `escalate(reason, question)` | Crée une question (`escalations`), événement `EscalationCreated` ; le message d'attente à la cliente part dans sa langue | Ville inconnue, question inconnue |
| `handoff_to_human(reason)` | Crée une demande « À traiter par un humain » (`human_requests`) : échange, retour, réclamation | La conversation passe à la vendeuse |

**Terminé quand :** chaque outil a ses tests, et aucun n'écrit en base autrement que par une commande d'un module.

### Étape 3 — Un tour de conversation

| Tâches | Détail |
|---|---|
| Déclenchement | Le module écoute `ConversationReadyForAgent` (émis par M2 environ 6 s après le dernier message) |
| Garde-fous d'entrée | Pas de réponse si l'IA est en pause (`ai_paused`), si la vendeuse a pris la main (mode `human`), si la conversation attend une réponse à une question, ou si le budget est dépassé |
| Appel | Modèle + outils (nombre d'étapes limité), un brouillon de réponse ; une seule réponse par tour même après trois messages de la cliente |
| Idempotence | Un même tour rejoué (redémarrage, nouvelle tentative) ne répond pas deux fois |
| Événements | `AgentReplyDrafted`, `AgentReplySent` ou `AgentReplyBlocked`, avec l'auteur `sales_agent` |

**Terminé quand :** trois messages rapprochés donnent une seule réponse ; rien ne part quand l'IA est en pause ou que la vendeuse a la main.

### Étape 4 — Contrôle avant envoi

| Contrôle | Règle |
|---|---|
| Phrases interdites | Texte normalisé (minuscules, accents et signes arabes retirés, variantes latines courantes) comparé à `banned_phrases` ; exemple de la démo : « or massif » |
| Montants | **Chaque nombre** suivi ou précédé d'une monnaie (DH, dh, درهم…) ou ressemblant à un prix doit appartenir aux valeurs calculées par le serveur pendant ce tour (résultats des outils, catalogue, tableau des villes, offres). Un nombre inconnu = échec |
| Langue et écriture | Même langue et même écriture que les derniers messages de la cliente |
| Forme | Un seul message, longueur maximale, pas de lien ni de numéro de téléphone inventé |
| En cas d'échec | **Une** nouvelle tentative avec la raison de l'échec ; si elle échoue aussi → escalade avec le brouillon bloqué (`blocked_draft`, `blocked_phrase`) et message d'attente à la cliente |
| Journal | `ai_runs.check_result` (`passed`, `retried`, `blocked`) et `check_detail` |

**Terminé quand :** un jeu de tests de réponses truquées (montant faux, « or massif », mauvaise langue) est bloqué à 100 %, et les réponses justes passent.

### Étape 5 — Envoi et « Pourquoi cette réponse ? »

| Tâches | Détail |
|---|---|
| Envoi | Le texte contrôlé (et le média s'il y en a un) part par le service d'envoi de M2 (fenêtre de 24 h, nouvelles tentatives, statuts et coût déjà gérés) |
| Explication | `messages.why` : les lignes « Pourquoi cette réponse ? » (outils utilisés, réponse apprise utilisée, pub d'origine), comme dans le prototype |
| Journal | `ai_runs` relié au message envoyé (`message_id`), avec la liste des outils appelés |
| Conversation | Langue détectée (`conversations.language`), résumé mis à jour |

**Terminé quand :** une conversation simulée complète (bonjour → prix → ville → commande « À valider ») part au faux Meta, avec ses explications et son coût.

### Étape 6 — Vocaux

| Tâches | Détail |
|---|---|
| Transcription | Après le téléchargement du vocal (M2), tâche `transcribe` : texte dans la langue de la cliente (`messages.transcript`) |
| Traduction | `messages.translation_fr` pour la vendeuse (vocaux et messages en darija ou en arabe) |
| Incertitude | Transcription vide, trop courte pour la durée ou incohérente → l'agent demande gentiment de répéter ou d'écrire, il ne devine pas |
| Ordre | Le tour de conversation attend la transcription des vocaux du groupe avant de répondre |
| Coût | Une ligne `ai_runs` (`purpose = transcription`) |

**Terminé quand :** le vocal en darija de la démo est transcrit, traduit et compris par l'agent ; un vocal inaudible donne une demande de répétition.

### Étape 7 — Réponses apprises (base de connaissances)

| Tâches | Détail |
|---|---|
| Embeddings | Tâche qui calcule le vecteur de chaque réponse apprise active, à sa création ou à sa modification (`knowledge_embeddings`) |
| Recherche | Les 3 à 5 réponses les plus proches de la question, au-dessus d'un seuil de similarité ; en dessous, rien |
| Utilisation | Ajoutées à la partie variable du prompt, citées dans « Pourquoi cette réponse ? » |
| Catalogue | Le catalogue n'utilise pas la recherche (il est entièrement dans la partie fixe) |

**Terminé quand :** une question posée autrement qu'une réponse apprise de démo la retrouve ; une question sans rapport n'en trouve aucune.

### Étape 8 — Bac à sable

| Tâches | Détail |
|---|---|
| Route | `POST /sandbox/messages` (authentifiée, propriétaire ou admin) : fait tourner **tout** l'agent sur la conversation de bac à sable, renvoie la réponse, les outils, le contrôle et le coût ; **rien n'est envoyé à WhatsApp** |
| Escalades | Les questions créées depuis le bac à sable sont marquées `from_sandbox` |
| Réinitialiser | `POST /sandbox/reset` efface la conversation de bac à sable |
| Scénarios du prototype | Tests automatiques (faux modèle) : prix d'un bijou, ville connue (Agadir 19 DH), ville inconnue (escalade), vocal en darija, commande jusqu'à « À valider », « or massif » bloqué, échange (« Bghit nbeddel l'bague » → À traiter par un humain) |
| Essai en direct | Les mêmes scénarios avec le vrai modèle (`npm run test:live`, clé de test de `apps/api/.env.openai-test`) ; résultats notés dans le commit |

**Terminé quand :** les scénarios du prototype passent avec le faux modèle, puis avec le vrai.

### Étape 9 — Le Patron observe (étape B, début)

| Tâches | Détail |
|---|---|
| Réglages | Table `agent_policies` avec les décisions S-01 à S-05, **tout au niveau « proposition »** |
| Risque d'une commande | Quand une commande passe « À valider » : score de risque par règles (téléphone, ville, cliente déjà livrée ou avec refus, doublon, montant inhabituel) ; « conversation tendue » jugée par l'IA seulement si besoin |
| Propositions | Le Patron écrit une **proposition** dans `agent_actions` (« valider : risque faible, 129 DH ») ou une alerte dans `agent_findings` ; il **n'agit jamais seul** |
| Mesure | Quand la vendeuse valide ou refuse, on note si elle était d'accord : c'est le taux d'accord qui décidera plus tard de l'autonomie (M7) |

**Terminé quand :** chaque commande « À valider » de démo reçoit une proposition avec ses raisons, et aucune action n'est faite sans la vendeuse.

---

## 8. Variables d'environnement à ajouter

| Variable | Rôle |
|---|---|
| `OPENAI_API_KEY` | Appels à OpenAI (seulement pour `test:live` et l'usage réel ; les tests normaux n'en ont pas besoin). **Clé de test fournie et validée** dans `apps/api/.env.openai-test` (commitée volontairement, limite 3 $, temporaire) : `test:live` la charge. Ne jamais y ajouter d'autre secret |
| `AI_MODEL`, `AI_TRANSCRIBE_MODEL`, `AI_EMBEDDING_MODEL` | Modèles utilisés |
| `AI_MAX_STEPS` | Nombre maximum d'étapes d'outils par tour |

Les autres valeurs réelles ne vont **jamais** dans git (seule exception : la clé OpenAI de test ci-dessus).

---

## 9. Contrôles à chaque étape

| Contrôle | Commande |
|---|---|
| Types, tests, build du backend | `npm run typecheck && npm test && npm run build` (dans `apps/api`, base locale démarrée) |
| Base | `npx supabase db reset && npx supabase test db` (si une migration change) |
| Application | `flutter analyze && flutter test` (si `apps/app` change) |
| Secrets | Recherche de clés dans ce qui va être commité |

---

## 10. Règles

- **Le modèle ne calcule jamais un prix, un tarif ou un total**, et n'écrit jamais en base : il passe par les outils, qui passent par les commandes des modules.
- **Rien n'est envoyé sans contrôle avant envoi.**
- Aucun appel au vrai OpenAI dans les tests normaux ; `test:live` seulement à la main.
- Aucun envoi vers une vraie cliente pendant M3 : le simulateur Meta de M2 suffit (le vrai numéro attend l'étape 9 de M2).
- Journaux : jamais de clé, jamais le contenu complet d'un message ni un numéro complet.
- Un commit par étape ; `tasks.md` et `CHANGELOG.md` mis à jour dans le même commit ; à la fin, fusion dans `develop` puis `main` (local, puis push), toutes les branches alignées.

---

## 11. Points à vérifier en route

| Point | Quand |
|---|---|
| Longueur minimale de la partie fixe pour le cache d'OpenAI, et jetons en cache bien remontés par le SDK | Étapes 0 et 1 |
| Reconnaissance des montants en chiffres arabes (١٢٩) : **faite** ; montants écrits en toutes lettres (« mya w tes3in ») : **non détectés**, limite connue | Étape 4 |
| Envoi des photos : **lien signé du stockage (10 min)**, choisi ; en local Meta ne peut pas le joindre, en hébergé oui | Étape 5 |
| Qualité de `gpt-4o-mini-transcribe` sur la darija : **essayée sur une voix de synthèse** (à refaire avec de vrais vocaux de clientes au test réel) ; détection d'une transcription incertaine : **faite** (règles + bruits connus) | Étape 6 |
| Seuil de similarité de la recherche : **mesuré avec le vrai modèle, 0,35** (voir le journal des changements) ; la darija en lettres latines seule est mal reconnue, sa traduction française corrige | Étape 7 |

---

## 12. Ce qu'il faut de la vendeuse

| Quoi | Pour |
|---|---|
| Feu vert pour commencer | Étape 0 |
| ~~Clé OpenAI~~ **fournie et validée** le 23/10 (`apps/api/.env.openai-test`, limite 3 $) ; à révoquer à la fin de M3 | Essai en direct (étape 8) |
| Relire les instructions de l'agent (ton, formules en darija) | Étape 1 (optionnel, je propose un texte) |
| Fiche « Qualité et garantie » et phrases interdites réelles | Étape 4 (les valeurs de démo suffisent pour avancer) |
