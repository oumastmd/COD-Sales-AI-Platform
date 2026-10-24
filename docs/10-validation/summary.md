# Résumé de la validation en conditions réelles — étape 0 et phases A à G

> Date : 24/10/2026 · Branche : `feat/production-validation` (poussée, aucune pull request).
> Documents liés : [plan](production-validation-plan.md) · [journal des résultats](results.md) (une ligne par vérification, tableau des 31 défauts).
> Deux sessions de travail ont écrit sur la branche : celle qui a fait l'étape 0 et les phases A à G (ce résumé), et une seconde qui a fait le calcul des chiffres (`06a41d7`) et prend les phases H et I.

---

## 1. En bref

| | |
|---|---|
| Base utilisée | **Vierge** : une boutique « ToyFlow », sa vendeuse, le numéro de test Meta réel. Aucune donnée de démo |
| Application | Mode réel (`DATA_SOURCE=live`), testée dans Chrome (bureau 1280 px et mobile 375 px) |
| Clientes | **Simulées** (19 clientes, 129 messages échangés) : vrais messages signés envoyés au webhook, faux Meta pour les envois, **vrai modèle** `gpt-4o-mini` |
| Journal | 72 lignes remplies sur 87 : **70 OK**, **2 N/A** (D5 vocal, E12 écran du Patron). Restent H1–H5 et I1–I10 (seconde session) |
| Défauts | **31 trouvés et corrigés**, chacun avec sa cause et son commit dans `results.md` ; 2 corrections à confirmer en fin de campagne (voir §8) |
| Code | 12 commits depuis le plan (`8791803`, hors celui de ce résumé), 94 fichiers, +1 911 / −247 lignes ; 2 migrations ; 14 cas de test et 2 assertions ajoutés |
| Coût du modèle | 94 appels, **0,26 DH** au total |
| Pas fait | Le vrai WhatsApp (pas de tunnel : `cloudflared` n'est pas installé), les vocaux réels, la passe finale de tous les tests (elle remet la base à zéro) |

**Ce que la campagne a surtout montré :** l'application marchait sur les données de démo mais pas sur une boutique qui démarre de zéro. Trois familles de défauts : des écrans qui plantaient ou mentaient sur une base vide, des **écritures qui ne partaient jamais**, et des cas où **l'IA promettait sans agir** (« je vérifie », « une vendeuse va s'en occuper », « commande enregistrée » sans que rien ne soit créé).

---

## 2. Étape 0 — l'environnement (commit `5b8833c`)

| # | Livrable | Détail |
|---|---|---|
| 0.1 | `supabase/seed-blank.sql` | Le compte de la vendeuse, sa boutique, son profil, le membre `owner` et le canal WhatsApp **réel** (`1005362919333493`, `+15551440101`). Aucun mot de passe dans le fichier : e-mail, mot de passe, nom et boutique arrivent par des variables `psql`. `shop_settings` vient du déclencheur, avec ses valeurs par défaut |
| 0.2 | `tools/db/reset-blank.sh` | `supabase db reset --no-seed`, puis le seed vierge. **Refuse de tourner si la base n'est pas locale.** Lit `SELLER_EMAIL`, `SELLER_PASSWORD` (`SELLER_NAME`, `SHOP_NAME` en option) ; je les garde dans `apps/api/.env.seller`, fichier ignoré par git |
| 0.3 | `apps/api/scripts/real.sh` | Lance l'API en conditions réelles : `.env.openai-test` et `.env.whatsapp-test`, base et Supabase locaux, CORS pour l'application (port 8765). **`apps/api/.env` n'est jamais chargé** : impossible de toucher le projet hébergé par erreur. Refuse une base non locale. Option `FAKE_GRAPH=1` : faux Meta sur le port 4010 pour jouer des clientes simulées, le vrai modèle répond toujours |
| 0.4 | Envoi par le canal de la conversation | Migration `20261024100000_conversation_channel.sql` : `conversations.channel_id` (clé composite avec la boutique, `on delete set null (channel_id)`, rattrapage des conversations existantes). Le webhook renseigne le canal ; `send-message.handler.ts` envoie par ce canal (repli : le premier canal actif de la boutique pour une conversation sans canal). Un canal désactivé fait **échouer** le message, jamais partir d'un autre numéro. Tests : deux canaux actifs, canal désactivé, canal enregistré à la réception |
| 0.5 | Procédure du jour | Déjà dans le plan (§4) ; `real.sh` affiche l'adresse du webhook à déclarer |
| 0.6 | Mode démo intact | 303 tests Flutter qui n'ont pas besoin de la base passent. Les 320 du plan demandent la base de démo (voir §8) |

**Outils de pilotage ajoutés** (`tools/validation/`) : `lib.mjs` (pilote l'application Flutter web par son arbre d'accessibilité avec Playwright : se connecter, remplir un champ, appuyer sur un bouton, défiler, lire l'écran, interroger la base), `sim.sh` (une cliente simulée écrit au vrai numéro, secret lu dans `.env.whatsapp-test` sans l'afficher), `results.py` (remplit `results.md` ligne par ligne). Le simulateur accepte `SIM_NAME` (nom de profil de la cliente).

---

## 3. Phase par phase

### A — Premier lancement et écrans vides (7 lignes OK)

Parcours à vide des 13 écrans de liste (bureau) et des 13 entrées du menu « Plus » (mobile 375 px, sans défilement horizontal).
Défauts corrigés (`5ef13f6`) :
- **Coûts, Statistiques, Notifications et Accueil plantaient** (« Bad state: No element ») : le calcul prenait le dernier jour d'une liste vide, divisait par zéro (budget, commandes), et lisait comme entières des colonnes qui peuvent être vides. Le dépôt complète maintenant les 30 jours à zéro.
- « **1 parure · 1 offre active** » affiché avec zéro : en français, le pluriel de 0 est « un ». Branche `=0` ajoutée à 11 messages.
- Conversations (bureau) appelait `/conversations/c1/read` (la conversation de la démo) : erreur 400.
- Le mode réel **sautait l'introduction** : écran d'introduction au premier lancement, mémorisé sur l'appareil (`shared_preferences`).
- Salutation figée « Bonsoir Salma » : maintenant selon l'heure et le nom du profil.
- « Démo guidée » et « Simuler la nuit » étaient visibles dans l'application réelle : masqués.
- Formulaire « Nouvelle commande » : ville « Agadir » et bijou « p1 » écrits en dur.
- Écran Qualité et règles : « dont 0 pour «  » » ; Notifications sans état vide.

### B — Configuration depuis zéro (16 lignes OK)

Saisie par l'interface de : réglages (ton, émojis, colis, horaires calmes, délai de secours, interrupteurs), fiche qualité, politique de retour, phrases interdites, 3 villes (une non desservie), 2 livreurs, 4 bijoux (catégorie, prix, description, autres noms), variantes, stock, 2 photos (envoi réel dans le seau `product-media`), 1 parure de 2 bijoux et 1 offre. Chaque valeur a été relue en base.
Défauts corrigés (`b3bf81f`) :
- **Dix méthodes d'écriture ne partaient jamais** (interrupteur « desservie », tarif de ville, stock, bijou, offre, livreur actif, réponses apprises) : elles renvoyaient la requête Supabase sans l'attendre, et une requête Supabase ne part que si on l'attend. C'est le défaut le plus grave de la campagne (un test les attendait, l'écran non).
- **Saisie écrite à chaque touche** : « 90 » pouvait arriver après « 900 » ; « 3 » était enregistré en route vers « 30 ». Écriture 600 ms après la dernière frappe (`Debouncer`).
- **Pas de champ pour le budget** mensuel ni le seuil d'alerte : section « Budget » ajoutée (l'écran Coûts la reprend).
- **Bandeau des horaires calmes** jamais affiché en mode réel : il suit maintenant l'heure et la plage des réglages (plage à cheval sur minuit comprise).
- Impossible d'ajouter une autre écriture à une ville (« Casa ») : bouton « + Écriture ».
- Livreurs toujours rattachés à Agadir : choix des villes desservies à la création.
- Une fiche de bijou encore en chargement écrivait sur **un autre bijou** ; autres noms en double acceptés.
- Les heures suivent l'horloge de l'appareil (`wallClockOffset`), pas l'UTC.

### C — Le bac à sable (6 lignes OK)

Prix saisi (139 DH), photo envoyée, tarif de « Casa » (30 DH, autre nom reconnu), ville inconnue (Oujda) → question pour la vendeuse, « or massif » bloqué par le contrôle (question créée), réinitialisation : 0 conversation réelle, 0 commande en base. Après une question en attente, le bac à sable ne répond plus (comme une vraie conversation).

### D — Les conversations (13 lignes OK, 1 N/A)

Scénarios joués avec des clientes simulées : prix, photo, trois langues (français, darija en lettres latines, lettres arabes), deux clientes en même temps, ville sous un autre nom, prise et remise de la main, non-lus, filtres et recherche, trois messages d'affilée (une seule réponse), « Pourquoi cette réponse ? » (raisons et coût).
Défauts corrigés :
- **Une réponse en darija était bloquée comme « française »** (`9bf063f`) : les mots de la boutique (bague, commande, prix) comptaient comme du français.
- **Question en arabe après des messages latins** : réponse en lettres latines acceptée, car le contrôle comparait avec les cinq derniers messages réunis (`b6393f0`). Le dernier message de la cliente décide maintenant.
- « Livraison à Agadir ? » envoyée à la vendeuse alors qu'Agadir est dans le tableau (`fe0d75b`) : `escalate` renvoie le tarif quand la ville est connue.
- **Deux clientes qui écrivent en même temps : l'une n'était jamais servie** (`d02a2a0`). La file des tours de l'agent est à la politique `short` : sans clé, un seul tour peut attendre pour toute la file. Une clé par conversation (et par commande pour le Patron, et pour les résumés).
- D5 (vocal) reste **N/A** : il faut un vrai téléphone.

### E — Les commandes (12 lignes OK, 1 N/A)

Récapitulatif puis confirmation en français et en darija ; commande « À valider » avec le bon total (prix + livraison, ou parure + livraison) ; validation (statut, stock −1, confirmation envoyée) ; annulation dans les 5 s (statut et stock restitués) ; livreur ; statuts de la préparation au paiement ; commande à la main ; doublon signalé par le Patron ; variante en rupture refusée ; **export CSV**.
Défauts corrigés :
- **Commande restée « Nouvelle » alors que la cliente lisait « enregistrée »** (`fd11ad8`) : le modèle avait oublié `request_confirmation`. Le serveur met maintenant le récapitulatif en file quand la commande est complète.
- Listes et écran commande sans la **ville ni le téléphone de la cliente** (« Karim, . », délai 48 h) (`fe0d75b`) : la commande renseigne sa fiche.
- La feuille « Changer le statut » proposait des statuts que le serveur refuse (422) : elle ne propose plus que les changements permis (`orderTransitions`, miroir de la machine d'états de l'API).
- **L'export était un simple message** : fichier CSV téléchargé (colonnes N°, Cliente, Téléphone, Ville, Adresse, Articles, Total à encaisser), même pour « Excel » (séparateur `;`).
- E12 (le Patron) reste **N/A** : il crée bien des propositions en base (`agent_actions`, jamais de changement de la commande) mais aucun écran ne les montre (jalon M7).

### F — Questions, apprentissage, demandes humaines (9 lignes OK)

Question inconnue → message d'attente → question dans l'écran Questions ; réponse « pour toutes » (reformulée dans la langue de la cliente, ajoutée à « Ce que l'IA a appris ») ; une autre cliente reçoit cette réponse sans nouvelle question (« Utilisée 1 fois ») ; « cas particulier » non appris ; modifier puis supprimer une réponse (l'IA repose la question ensuite) ; ville ajoutée depuis la question ; réclamation, échange, retour dans « À traiter » du bon type, « Marquer comme traité » ; réponse bloquée corrigée et envoyée.
Défauts corrigés (`d02a2a0`, `deaad1d`) :
- **L'IA inventait** « non, pas de livraison le dimanche » : règle ajoutée au prompt (rien en dehors du catalogue, du tableau des villes et de la fiche qualité).
- **L'IA disait « je vérifie » sans poser la question** : personne n'y répondrait jamais. Le serveur crée la question quand la réponse annonce une vérification.
- **« Une vendeuse va s'en occuper » sans demande créée** : le serveur crée la demande (échange, retour, réclamation) à partir des mots de la cliente.
- Écran « À traiter » : « #0 » et « Voir la commande » sans commande, ligne « L'IA a répondu : «  » » vide.
- Réponse bloquée : la raison s'affichait comme « Phrase interdite : « language » » ; elle s'affiche maintenant « Bloquée par le contrôle : … ».

### G — Notifications, pause, horaires calmes (7 lignes OK)

Badges du menu, centre de notifications, écran verrouillé, pause de l'IA (les messages arrivent, l'IA se tait, bandeau rouge ; « Réactiver » la fait répondre), horaires calmes, interrupteurs de notifications.
Défaut corrigé (`3cccd2b`) : un type de notification désactivé dans les réglages restait affiché dans le centre et sur l'écran verrouillé.
À savoir : il n'existe pas de table `notifications` ; le centre se calcule à partir des questions, des commandes et du budget (les notifications push sont prévues au jalon M6).

---

## 4. Les 31 défauts par gravité

Détail (cause, correctif, commit) dans le tableau « Défauts trouvés » de [results.md](results.md).

| Gravité | Défauts (n° du journal) |
|---|---|
| **Données ou clientes perdues** | 12 écritures qui ne partaient jamais · 30 cliente jamais servie quand deux écrivent ensemble · 18 commande « Nouvelle » alors que la cliente est informée · 24 demande d'échange promise et jamais créée · 22 « je vérifie » sans question · 28 fiche bijou qui écrit sur un autre bijou |
| **Écran cassé ou faux** | 1 Coûts, Statistiques, Notifications, Accueil plantés sur base vide · 2 « 1 parure » pour zéro · 3 requête sur la conversation de la démo · 29 ville et téléphone de la cliente absents · 19 statuts refusés par le serveur · 20 export factice · 26 notifications désactivées toujours affichées |
| **Qualité de l'IA** | 15 réponse correcte bloquée comme « française » · 16 changement d'écriture non détecté · 17 ville du tableau envoyée à la vendeuse · 21 règle inventée (prompt, à confirmer par `test:live`) |
| **Fonction absente** | 10 budget · 11 bandeau des horaires calmes · 13 autre écriture d'une ville · 14 villes d'un livreur · 4 introduction · 31 fuseau horaire |
| **Finitions** | 5 salutation · 6 boutons de la démo · 7 formulaire de commande · 8 et 9 textes à vide · 23 « #0 » · 25 raison du blocage · 27 saisie à chaque touche |

---

## 5. Ce qui a changé, par couche

**Base (`supabase/`)** — `20261024100000_conversation_channel.sql` (canal d'une conversation) ; `seed-blank.sql`. La migration `20261024110000_stats_rollup.sql` (calcul des chiffres) vient de la seconde session.

**API (`apps/api`)**
- Envoi par canal : `inbound-message.service.ts`, `process-webhook.handler.ts`, `send-message.handler.ts`.
- Agent de vente (`sales-agent.service.ts`) : récapitulatif mis en file par le serveur (`ensureRecap`), question à la vendeuse créée si l'IA annonce une vérification (`ensureEscalation`), demande humaine créée sur les mots d'échange, retour, réclamation (`ensureHandoff`) ; question de confirmation fixe par langue (`waiting-message.ts`).
- Outils : `escalate` refuse une ville du tableau et renvoie son tarif.
- Contrôle de langue (`text/language.ts`) : mots de boutique retirés des listes, dernier message de la cliente comme référence.
- Prompt (`prompt/v1.ts`) : une règle (rien hors catalogue, tableau, fiche).
- Commandes : la fiche de la cliente reçoit sa ville et son téléphone (`order-draft.service.ts`).
- File : `QueueService.enqueue` accepte une `singletonKey` ; appliquée à `agent-turn`, `summarize-conversation`, `assess-order`.
- Scripts : `real.sh` (avec `FAKE_GRAPH=1`), `simulate.ts` (`SIM_NAME`).

**Application (`apps/app`)**
- Écrans vides : `CostLedger` rempli à zéro (`supabase_shop_repositories.dart`), divisions protégées (`costs_state.dart`, `home_state.dart`), état vide des notifications.
- Écritures : 10 méthodes `async`/`await` ; `core/debouncer.dart` pour les champs de texte (réglages, tarif de ville).
- Réglages : budget et seuil d'alerte (`AiSettings`), bandeau des horaires calmes selon l'horloge, `wallClockOffset`.
- Villes et livreurs : bouton « + Écriture » (`alt_name_sheet.dart`), villes du livreur (`courier_sheet.dart`).
- Commandes : formulaire sans valeurs de démo, feuille de statuts limitée aux transitions permises (`orderTransitions` dans `order.dart`), export CSV réel (`order_export.dart`, `core/file_download_*.dart`).
- Premier lancement : `intro_seen.dart` (`shared_preferences`) et garde de routes.
- Divers : pluriel de zéro dans `app_fr.arb`, salutation, raison d'un blocage (`BlockedDraft.reason`), « À traiter » sans commande, notifications filtrées par réglage, conversation sélectionnée par défaut.

---

## 6. Tests

**Ajoutés (14 cas et 2 assertions)**
- API : deux canaux actifs et canal désactivé (`api-routes`), canal enregistré à la réception (`inbound-messages`), langue d'un message mixte, changement d'écriture, mots de boutique (`language.test`), ville de la cliente et `escalate` d'une ville du tableau (`sales-tools`), récapitulatif, question et demande créés par le serveur (`agent-turn`), un tour par conversation sur une file `short` (`queue`).
- Flutter : zéros d'une boutique neuve et pluriel de zéro (`empty_shop_test`), bandeau des horaires calmes (`quiet_hours_test`), fichier d'export (`order_export_test`), notifications désactivées (`notifications_test`).
- Adaptés : `cities_test` (attente de 600 ms), `supabase_repositories_test` (villes d'un livreur).

**Exécutés pendant la campagne**
- Flutter : 303 tests qui n'ont pas besoin de la base (hors `supabase_repositories`, `live_auth`, scénario de bout en bout) — tous verts ; `flutter analyze` sans remarque.
- API : `agent-turn` (16), `queue` (5), `sales-tools`, `inbound-messages`, `webhook`, `src/text` et `src/modules/sales-agent` — verts ; `api-routes` : 30 sur 31 (le dernier exige la connexion de la vendeuse de démo) ; `typecheck` et `build` verts.

**Non exécutés, et pourquoi** : les tests qui exigent la graine de démo (les 320 tests Flutter complets, un test d'`api-routes`, `sales-context`, la comparaison avec la base, `supabase test db`, le scénario de bout en bout, `npm run test:live`) remettent la base à zéro ou en ont besoin. Les lancer maintenant aurait effacé la campagne.

---

## 7. Commits poussés

| Commit | Contenu |
|---|---|
| `5b8833c` | Étape 0 : graine vierge, remise à zéro, lancement réel, envoi par le canal de la conversation |
| `5ef13f6` | Phase A : écrans vides, introduction, salutation, pluriel de zéro, démo masquée |
| `b3bf81f` | Phase B : écritures jamais lancées, saisie différée, budget, bandeau, livreurs, écritures de ville |
| `cc21531` | Phase C : résultats ; clientes simulées (`FAKE_GRAPH`, `sim.sh`) |
| `9bf063f` | Contrôle de langue : mots de boutique |
| `06a41d7` | *(seconde session)* Calcul des chiffres et du fil « Ce que l'IA vient de faire », raison de blocage lisible |
| `fe0d75b` | Ville et téléphone de la cliente, `escalate` d'une ville connue, statuts permis |
| `fd11ad8` | Récapitulatif mis en file par le serveur |
| `b6393f0` | Phases D et E : résultats, contrôle de langue sur le dernier message, export CSV |
| `d02a2a0` | File : une clé par conversation ; question créée si « je vérifie » ; règle du prompt |
| `deaad1d` | Phase F : résultats, demande humaine créée par le serveur, affichages |
| `3cccd2b` | Phase G : résultats, notifications filtrées par réglage |

---

## 8. Ce qui reste

**Pour terminer la campagne**
1. **H et I** (coûts, statistiques, accueil, transversal) — seconde session.
2. **Vrais téléphones** : installer `cloudflared`, lancer l'API sans `FAKE_GRAPH` (`apps/api/scripts/real.sh`), déclarer `https://<tunnel>/webhooks/whatsapp` chez Meta, ajouter la cliente B. Le jeton de 24 h expire vers le 25/10/2026 à 16 h. À jouer en vrai : D5 (vocal en darija), la réception de la photo (D3), de la confirmation (E3) et de la réponse de la vendeuse (F2) sur WhatsApp.
3. **Passe finale de tous les tests**, dans cet ordre : sauvegarder la base de la campagne (`pg_dump`), `npx supabase db reset` (graine de démo), `flutter test` (320), `npm test`, `npx supabase test db`, scénario de bout en bout, **`npm run test:live`** (le prompt et le contrôle de langue ont changé), puis rétablir la base de la campagne si elle doit continuer. Une première sauvegarde existe dans `/tmp/val-backup-1.dump` (elle ne survit pas à un redémarrage du Mac).
4. **Deux vérifications ouvertes** : la règle du prompt contre les réponses inventées (défaut 21) n'est vérifiable que par `test:live` ; et un test de non-régression des écritures sans `await` (défaut 12) reste à ajouter dans `supabase_repositories_test`.
5. **Comparaison avec le prototype (Playwright)** : à relancer par vous avant la fusion. Elle n'a pas été lancée (consigne) et plusieurs textes visibles en démo ont changé : pluriels de zéro, salutation en arabe (« Salma » au lieu de « سلمى »).

**Fusion** : `develop` puis `main`, par vous, en local (pas de pull request).

---

## 9. Constats non corrigés (à décider)

| Sujet | Constat |
|---|---|
| Tailles | 54 pour une bague, 45 cm pour un collier, posées automatiquement ; la première variante n'a pas de taille ; aucun champ pour les modifier |
| Politique de retour | L'IA ne la cite pas : elle transmet l'échange à la vendeuse (conforme à l'écran « Qualité et règles », écart avec D8 du plan) |
| Annulation de validation | Elle ne retire pas une confirmation déjà partie (la file d'envoi part en moins d'une seconde) |
| Recherche de conversations | Elle porte sur le nom, la ville et le dernier message seulement |
| « Ajouter la ville et répondre » | Sans texte de réponse, le bouton ne fait rien et ne dit rien |
| Horaires calmes | L'IA répond normalement pendant la plage ; « réponse le matin » ne concerne que ce qui attend la vendeuse |
| Qualité d'une réponse | Une réponse sur l'échange était maladroite en darija ; `gpt-4o-mini` peut encore inventer malgré la règle |
| Patron | Propositions créées en base, aucun écran (M7) |
| Export « Excel » | C'est un `.csv` séparé par `;` |
| Messages | Deux messages de la même seconde peuvent s'ordonner dans le désordre (connu) |

---

## 10. Rejouer

```sh
# base vierge (identifiants dans apps/api/.env.seller, ignoré par git)
set -a; . apps/api/.env.seller; set +a; tools/db/reset-blank.sh

# API : vrai modèle + faux Meta (clientes simulées)         # ou, sans FAKE_GRAPH=1 : vrai WhatsApp (tunnel requis)
cd apps/api && npm run build && FAKE_GRAPH=1 scripts/real.sh

# application en mode réel, servie sur le port 8765
cd apps/app && flutter build web --release --dart-define=DATA_SOURCE=live
(cd build/web && python3 -m http.server 8765 --bind 127.0.0.1)

# une cliente simulée écrit
tools/validation/sim.sh 212661000001 Rania text "Salam, bch7al l bague soleil ?"
```

Attention : ne jamais lancer `dart format` sur `apps/app` (il réécrit environ 200 fichiers : le dépôt n'est pas formaté à sa largeur par défaut). Un `git stash` local nommé « dart-format-noise 2 » contient ce bruit et peut être supprimé.
