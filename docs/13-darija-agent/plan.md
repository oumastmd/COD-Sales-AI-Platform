# Plan : l'agent parle seulement la darija en lettres arabes

> Objectif et décisions : [README.md](README.md). Branche : `feat/darija-only-agent`. **Étapes R0 à R8 faites le 27/10/2026** : résultats dans le [README](README.md#résultat-27102026).
> Chaque étape se termine par tous les tests au vert (chaque suite sur une base fraîche) et un commit poussé. L'ordre compte : d'abord ce que le serveur garantit, ensuite le prompt, puis le reste.

## Vue d'ensemble

| Étape | Contenu | Côté |
|---|---|---|
| R0 | Confirmer les décisions R-01 à R-09 avec le propriétaire | — |
| R1 | Module de langue et contrôle avant envoi : lettres arabes obligatoires, forme d'adresse | API |
| R2 | Messages fixes et avis de commande : darija seulement, pluriel poli ; modèles Meta en arabe | API |
| R3 | Prompt v2.1 : section « Langue » et « Forme d'adresse » réécrites | API (agent) |
| R4 | Réponse de la vendeuse toujours reformulée en darija | API |
| R5 | Plus de traduction en français des messages des clientes ; recherche des réponses apprises sans traduction | API |
| R6 | Application : plus de traduction affichée ; démo et bac à sable en darija | App |
| R7 | Données de démo, scénarios téléphone, tests du vrai modèle | Données, docs |
| R8 | Validation complète, documentation | Tout |

---

## R0. Confirmer les décisions

Montrer au propriétaire le tableau du [README](README.md) et écrire ses réponses dans « Décisions confirmées » (en bas de ce fichier). À trancher en priorité :

- **R-02** : déjà tranchée par le propriétaire (27/10/2026) : pluriel poli au début, ni « سيدي » ni « لالة », singulier dès que le prénom donne le genre. L'écrire dans « Décisions confirmées ».
- **R-01** : une cliente qui écrit en **arabe standard (fos7a)** reçoit aussi une réponse en darija (proposé) ?
- **R-08** : consignes internes du modèle gardées en français (proposé) ?

---

## R1. Module de langue et contrôle avant envoi

### Fichiers

| Fichier (`apps/api/src`) | Changement |
|---|---|
| `text/language.ts` | `replyLanguageFor()` renvoie **toujours** « en darija marocaine écrite en lettres arabes ». `sameLanguage()` devient `isDarijaArabic(reply)` : la réponse est refusée si elle est majoritairement en lettres latines (règle `script`) ; les noms de produits, de villes, les montants et « DH » en lettres latines sont tolérés tant que l'arabe domine (comme aujourd'hui avec `scriptOf`). `conversationLanguageOf()` reste (langue détectée, R-09) |
| `text/address.ts` (nouveau) | `forbiddenAddress(text)` : trouve « نتا، نتي، انتا، انتي، إنتا، إنتي، نتايا، نتيا » et les titres « سيدي، لالة، لالا » comme **mots entiers** (pas dans « نتيجة », « انتظار »…) ; renvoie le mot trouvé |
| `modules/sales-agent/checks/pre-send-check.ts` | Nouvelle règle `address` (« forme d'adresse : pas de نتا/نتي ni de سيدي/لالة ; pluriel poli tant que le prénom ne donne pas le genre, puis singulier ») ; la règle `language` disparaît (il n'y a plus qu'une langue) ; `script` reste. Une réponse refusée est refaite une fois, puis message d'attente (même mécanisme qu'aujourd'hui) |
| `modules/sales-agent/sales-agent.service.ts` | Le motif de refus `address` est expliqué au modèle pour la 2e tentative (« n'utilise ni نتا/نتي ni سيدي/لالة : parle au pluriel poli, ou au singulier si son prénom donne son genre ») |

### Tests

- `src/text/language.test.ts`, `src/modules/sales-agent/checks/pre-send-check.test.ts` : une réponse en français, en anglais ou en darija latine à n'importe quelle cliente → `script` ; une réponse en lettres arabes avec « Bague Soleil », « 129 DH », « Agadir » → acceptée ; « نتي بغيتي؟ » → `address` ; « مرحبا لالة » et « مرحبا سيدي » → `address` ; « نتيجة », « انتظار » → acceptés.
- Les tests qui s'attendaient à une réponse française (cliente qui écrit en français) attendent maintenant une réponse en darija : `test/agent-turn.test.ts`, `test/sandbox.test.ts`, `test/agent-merchant.test.ts`, `test/agent-conversation.test.ts`, `test/transcription.test.ts`, `test/knowledge.test.ts`.

**Terminé quand :** `npm test` au vert ; `grep -rn "'french'\|'english'" apps/api/src/text` ne sert plus qu'à la détection.

---

## R2. Messages fixes et avis de commande

| Fichier | Changement |
|---|---|
| `modules/sales-agent/checks/waiting-message.ts` | Une seule version de chaque phrase, en darija en lettres arabes, **au pluriel poli** (pas de « شوفي ») : attente « لحظة من فضلكم، غادي نتأكد ونرجع ليكم فأقرب وقت. », récapitulatif « هاك الملخص ديال الطلب، شوفو من فضلكم. », remerciement, « واش نأكدو الطلب؟ ». `fixedPhraseLanguage()` disparaît |
| `modules/orders/order-notices.ts` | `noticeText()` : seulement la darija (« الطلب ديالكم #… تأكد… ») ; `NOTICE_TEMPLATES` en **`ar`** avec de nouveaux noms (`order_confirmation_ar`, `order_shipped_ar`) |
| `modules/orders/order-actions.service.ts` | Plus de `'french'` par défaut (ligne `noticeText(kind, open ? conversation.language : 'french', …)`) |
| `modules/sales-agent/tools/*.ts` | Les phrases données au modèle « telles quelles » (récapitulatif, remerciement) viennent de `waiting-message.ts` : vérifier qu'aucune n'a de version française |

**Côté Meta (propriétaire)** : créer dans WhatsApp Manager les modèles `order_confirmation_ar` et `order_shipped_ar`, catégorie « Utility », langue **Arabic**, mêmes variables que les modèles français (`{{1}}` numéro, `{{2}}` total ou livreur). Texte proposé :
- confirmation : « الطلب ديالكم رقم {{1}} تأكد. المجموع: {{2}} درهم. الموزع غادي يتصل بيكم قبل ما يدوز. شكرا ! »
- expédition : « الطلب ديالكم رقم {{1}} تصيفط مع {{2}}. الموزع غادي يتصل بيكم قبل ما يدوز. »

**Tests :** `src/modules/orders/order-notices.test.ts` et `test/app-actions.test.ts` : l'avis est en darija pour toutes les langues détectées ; le modèle Meta envoyé est `…_ar` en `ar`.

---

## R3. Prompt v2.1

`modules/sales-agent/prompt/v2.ts`, `PROMPT_VERSION = 'v2.1'` :

- Section **« Langue »** remplacée par :
  - « Tu comprends toutes les langues (darija en lettres arabes ou latines, arabe standard, français, anglais), mais tu réponds **TOUJOURS en darija marocaine, en lettres arabes**. Jamais en français, jamais en anglais, jamais en lettres latines. Les noms de produits et de villes restent écrits comme dans le catalogue. »
  - Exemples : cliente « Bonjour, c'est combien la bague ? » → « مرحبا بيكم، البيگ سوليل ب 129 درهم. » ; cliente « salam, bghit parfum » → « سلام، مرحبا بيكم… ».
- Nouvelle section **« Forme d'adresse »** :
  - « Commence TOUJOURS au pluriel poli : « مرحبا بيكم »، « شنو بغيتو؟ »، « عندكم ». Ne dis jamais « سيدي » ni « لالة », et jamais les pronoms « نتا » ou « نتي » (ni « انتا، انتي، نتايا، نتيا »). Quand son PRÉNOM te donne son genre (« smiti Khadija », « ana Karim », la signature d'un message), parle-lui au singulier de ce genre (« مرحبا بيك »، « بغيتي » au féminin, « بغيتي » / « بغيت » selon l'accord au masculin). Sans prénom clair, reste au pluriel. »
  - La règle actuelle « Ne devine pas son genre » est gardée : c'est le prénom (ou ce qu'elle dit d'elle-même) qui décide, jamais une supposition.
- Supprimer les phrases qui parlent de répondre en français (« français → français ; anglais → anglais », « si elle passe du français à la darija… »).
- `context/variable-part.ts` : la ligne « Écris ta réponse … » dit toujours la darija en lettres arabes ; elle ajoute le genre s'il est connu (voir ci-dessous).
- (Optionnel, si simple) `customers.gender` (`'female' | 'male' | null`) rempli quand son **prénom** le dit clairement (outil `upsert_order_draft` ou nom du profil WhatsApp), et donné au contexte (« Genre d'après le prénom : féminin → parle-lui au singulier féminin ») ; sinon le modèle décide seul à chaque tour.

**Tests :**
- `test/sales-context.test.ts` : la nouvelle section est dans le prompt, `v2.1` dans `ai_runs.prompt_version`.
- `test/live/` (vrai modèle) : nouveau `darija.live.ts` : cliente en **français** → réponse en darija en lettres arabes ; cliente en **anglais** → darija ; cliente en **darija latine** → darija en lettres arabes ; premier message de toute cliente → pluriel poli (« مرحبا بيكم ») ; après « smiti Khadija » → singulier féminin, sans « لالة » ni « نتي » ; après « ana Karim » → singulier masculin, sans « سيدي » ni « نتا » ; sans prénom → toujours le pluriel. Adapter `sandbox.live.ts`, `merchant.live.ts`, `generic.live.ts`, `knowledge.live.ts`, `voice.live.ts` (les attentes en français deviennent darija).

**Terminé quand :** `npm test` au vert, `npm run test:live` au vert (résultat dans le commit).

---

## R4. Réponse de la vendeuse

| Fichier | Changement |
|---|---|
| `modules/escalations/answer-adapter.service.ts` | Toujours reformuler **en darija en lettres arabes** (supprimer `if (language === 'french') return answerFr;` et la table `LANGUAGE_NAME`) ; la vérification d'écriture garde une 2e tentative, puis vérifie aussi `forbiddenAddress` |
| `modules/escalations/relay-answer.handler.ts` | Inchangé (il appelle l'adaptateur) ; vérifier le texte de journal |

**Tests :** `test/app-actions.test.ts` : la vendeuse répond « Oui, nous livrons le dimanche » à une cliente qui écrivait en français → la cliente reçoit la darija en lettres arabes.

---

## R5. Plus de traduction en français des messages des clientes

| Fichier | Changement |
|---|---|
| `modules/transcription/transcribe.handler.ts` | Vocal : garder la transcription, **ne plus calculer** `translation_fr`. Supprimer le gestionnaire de `TRANSLATE_MESSAGE_QUEUE` et l'abonnement qui l'alimente (message texte reçu). **Garder** `TRANSLATE_QUESTION_QUEUE` et `TRANSLATE_HUMAN_QUEUE` (textes d'interface pour la vendeuse, R-05) |
| `modules/transcription/translation.service.ts` | `toFrench()` et `needsFrenchTranslation()` supprimés s'ils ne servent plus ; `toArabic()` reste |
| `modules/transcription/queues.ts` | `TRANSLATE_MESSAGE_QUEUE` supprimé (les tâches déjà en file ne doivent pas planter : vérifier que pg-boss ignore une file sans gestionnaire, sinon garder un gestionnaire vide le temps d'une version) |
| `modules/sales-agent/tools/escalate.ts` | Paramètre `translation_fr` supprimé ; `question_fr` reste (texte d'interface) |
| `modules/escalations/escalations.service.ts` | `questionTranslationFr` supprimé (colonne gardée, laissée vide) |
| `modules/sales-agent/context/history.ts`, `sales-context.service.ts` | `translationFr` supprimé de l'historique |
| `modules/knowledge/knowledge.service.ts` | La recherche des réponses apprises se faisait aussi sur la traduction française. **Fait (mesuré avant / après avec le vrai modèle)** : 2 vecteurs par réponse (la question telle quelle ; la question avec ses versions en darija, lettres arabes et latines) et, pour une darija en lettres latines, comparaison aussi de ses mots réécrits en lettres arabes. Migration `20261027100000_knowledge_forms` |

**Base :** aucune colonne supprimée (`messages.translation_fr`, `escalations.question_translation_fr` restent, vides pour les nouveaux messages). Si une colonne `knowledge_entries.question_ar` est ajoutée : nouvelle migration + test pgTAP.

**Tests :**
- `test/transcription.test.ts` : un message texte ne crée plus de tâche de traduction ; un vocal a sa transcription sans `translation_fr`.
- `test/knowledge.test.ts` et `test/live/knowledge.live.ts` : une réponse apprise (question écrite en français par la vendeuse) est retrouvée pour la même question posée **en darija en lettres arabes et en lettres latines**. C'est le point le plus risqué : ne pas passer à R6 sans ce test au vert.
- Les coûts : plus de lignes `translation` dans `ai_runs` pour les messages des clientes.

---

## R6. Application

| Fichier (`apps/app/lib`) | Changement |
|---|---|
| `features/conversations/conversation_thread.dart` | `_TextBody` et le lecteur de vocal n'affichent plus de traduction (seulement le texte ou la transcription) |
| `ui/components/cod_voice_player.dart` | Paramètre `translation` retiré |
| `data/models/message.dart` | `translation` retiré de `TextMessage` et `VoiceMessage` |
| `data/supabase/supabase_conversation_repository.dart` | Ne lit plus `translation_fr` |
| `features/questions/question_card.dart` | « Ce qu'elle veut dire » : `question_ar` (arabe) ou `question_fr` (français) selon la langue de l'application ; plus de `question.translation` |
| `data/models/escalation.dart`, `data/supabase/supabase_escalation_repository.dart` | `translation` retiré |
| `features/sandbox/` | Le bac à sable affiche les réponses en darija ; les messages d'exemple proposés à la vendeuse sont en darija |
| `data/mock/` (démo), `features/demo/demo_runner.dart` | Plus de `translation:` ; les réponses de l'IA de la démo en darija en lettres arabes, au pluriel poli ou avec « لالة » |
| `l10n/app_fr.arb`, `l10n/app_ar.arb` | Retirer les textes qui ne servent plus (libellés de traduction) dans **les deux** fichiers (le test de couverture l'exige) |

**Tests :** widget tests de la conversation (pas de traduction affichée), de la carte question (sens en arabe ou en français selon la langue), démo ; `flutter analyze`, `flutter test`, e2e.

---

## R7. Données de démo, scénarios et documentation de validation

| Fichier | Changement |
|---|---|
| `supabase/seed-data/demo-data.json`, `supabase/seed.sql` (via `tools/db/build-seed.mjs`) | Réponses de l'IA en darija en lettres arabes, sans « نتا/نتي » ; plus de traductions |
| `docs/10-validation/phone-scenario.md`, `phone-scenario-generic.md` | Toutes les réponses attendues : darija en lettres arabes ; ajouter 3 lignes : cliente en français → darija ; premier message → pluriel poli « مرحبا بيكم » ; après « smiti Salima » → singulier féminin (ni « لالة » ni « نتي ») |
| `tools/validation/catalog-test*.sql` | Inchangés (le catalogue ne dépend pas de la langue) |

---

## R8. Validation complète

1. Base fraîche à chaque suite : `npx supabase test db`, `npm test`, `npm run test:live`, `flutter analyze`, `flutter test`, e2e.
2. Vrais téléphones (numéro de test Meta) : une cliente écrit en français, une autre en darija latine, une en darija arabe, une envoie un vocal : toutes reçoivent la darija en lettres arabes, au pluriel poli puis au singulier après le prénom, sans « نتا/نتي » ni « سيدي/لالة » ; la conversation dans l'application ne montre aucune traduction.
3. `grep` de contrôle : aucune réponse française écrite d'avance dans `apps/api/src` côté cliente (`waiting-message.ts`, `order-notices.ts`).
4. Documentation : [tasks.md](../00-project/tasks.md), [CHANGELOG.md](../../CHANGELOG.md), ce dossier (décisions confirmées, résultat), [docs/README.md](../README.md).
5. **Pas de fusion** : le propriétaire la demandera.

---

## Risques

| Risque | Parade |
|---|---|
| Les réponses apprises ne sont plus retrouvées sans la traduction française | R5 : recherche sur la question en arabe + test dédié avant de continuer |
| Le modèle glisse vers le français quand la cliente écrit en français | Contrôle avant envoi (`script`) : refait la réponse, puis message d'attente en darija ; scénarios `darija.live.ts` |
| Le contrôle « نتا/نتي » ou « سيدي/لالة » bloque des mots normaux | Mots entiers seulement + liste de mots permis testée (« نتيجة »، « انتظار »، « منتوج »…) ; « لالة » dans un nom de produit ou de ville du catalogue n'est pas refusé |
| Le modèle passe au singulier sans prénom, ou reste au pluriel après | Scénarios `darija.live.ts` dédiés ; le contexte peut donner le genre d'après le prénom (R3, optionnel) |
| Une cliente qui ne lit pas l'arabe (rare) | Accepté par le propriétaire : la plateforme sert des clientes marocaines |
| Les modèles Meta en arabe ne sont pas encore approuvés | Dans la fenêtre de 24 h, le texte libre en darija part déjà ; hors fenêtre, garder les modèles français tant que les arabes ne sont pas approuvés (bascule par `NOTICE_TEMPLATES`) |

## Décisions confirmées

| # | Réponse |
|---|---|
| R-02 | Confirmée par le propriétaire le 27/10/2026 : toujours commencer au pluriel poli (« مرحبا بيكم ») ; ni « سيدي » ni « لالة » ; singulier dès que le prénom donne le genre ; jamais « نتا / نتي » |

| R-02 (genre inconnu) | Confirmée le 27/10/2026 : version du README. Sans prénom clair, l'agent reste au **pluriel poli** ; « سيدي » et « لالة » sont refusés par le contrôle avant envoi (le message de lancement de R0 les citait, le propriétaire a retenu le README) |
| R-01 | Confirmée le 27/10/2026 : une cliente qui écrit en arabe standard reçoit aussi la darija en lettres arabes |
| R-08 | Confirmée le 27/10/2026 : consignes internes du modèle (prompt, champs `next`) gardées en français |
| R-03, R-04, R-05, R-06, R-07, R-09 | Retenues telles que proposées dans le README (aucune objection) |
