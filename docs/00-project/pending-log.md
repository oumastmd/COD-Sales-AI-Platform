# Journal des tâches à reprendre

> Ce qui a été commencé puis mis en attente, avec où on s'est arrêté et comment reprendre.
> Une ligne se ferme (✅) quand la tâche est reprise et terminée. Le suivi général reste dans [tasks.md](tasks.md).

---

## 1. M2, étape 9 — essai réel avec Meta (✅ fait le 23/10/2026)

**Blocage initial :** Meta ne donne qu'**un seul numéro de test WhatsApp** par compte développeur. Le numéro de test (`+1 555-144-0101`) appartenait à l'ancien portfolio **ToyFlow**, ce qui faisait échouer « Claim test number » sur une app d'un autre portfolio.

**Solution retenue : réutiliser ToyFlow plutôt que le supprimer.** La suppression programmée de ToyFlow a été annulée (Business info → « Don't delete business »). Une nouvelle app Meta a été créée **dans le portfolio ToyFlow lui-même**, ce qui lui donne accès direct à son numéro de test existant, sans quota à libérer.

| Élément | État | Référence |
|---|---|---|
| Portfolio « ToyFlow » | Suppression annulée, conservé comme portfolio de test | ID `1254526119482388` |
| Application Meta « ToyFlow Test » | Créée dans le portfolio ToyFlow, cas d'usage WhatsApp | ID de l'app `3238240746370042` |
| Numéro de test | `+1 555-144-0101`, abonné aux webhooks de « ToyFlow Test » (`POST /{waba-id}/subscribed_apps`) | WABA `1241690767942725`, phone number id `1005362919333493` |
| Webhook | Callback déclaré via Cloudflare Tunnel, jeton de vérification OK, abonné au champ `messages` | — |
| App Meta « COD Agent » (abandonnée pour le test) | Reste créée mais inutilisée (pas de numéro de test disponible pour un 2ᵉ portfolio) | ID `2195463811183983` |
| Backend (étapes 0 à 8) | Terminé, testé avec le simulateur, fusionné dans `develop` et `main` | [m2-backend-plan.md](../06-backend/m2-backend-plan.md) |

**Essai de bout en bout, confirmé par la vendeuse :** message envoyé depuis son WhatsApp personnel → reçu par le webhook (signature valide) → enregistré en base → l'agent IA répond en darija → message renvoyé à la vendeuse → **reçu et lu sur son téléphone**.

**Bug découvert pendant le test (à corriger plus tard, non bloquant) :** `send-message.handler.ts` choisit « un » canal WhatsApp actif du magasin (`whatsapp_channels`) sans le lier à celui par lequel le webhook est arrivé. En local, le canal de démo du seed (`100000000000001`) et le vrai canal de test (`1005362919333493`) étaient actifs en même temps ; l'envoi a pris le mauvais et Meta l'a refusé (« Object with ID ... does not exist »). Corrigé pour ce test en désactivant le canal de démo en base locale ; `npx supabase db reset` le réactivera. **À faire avant la production :** faire correspondre l'envoi au canal du message/de la conversation plutôt qu'à « un canal actif du magasin ».

**Pour relancer l'essai une autre fois :**
1. `cd apps/api && node --env-file=.env --env-file=.env.openai-test dist/main.js` (avec `DATABASE_URL` vers la base locale).
2. `cloudflared tunnel --url http://127.0.0.1:3000` (nouvelle adresse à chaque lancement).
3. Redéclarer l'adresse et le jeton de vérification dans l'app **ToyFlow Test** (*Step 2. Production setup* → Configure Webhooks).
4. Vérifier `whatsapp_channels` : un seul canal actif pour le magasin, sinon désactiver le canal de démo.

**Reste à faire (item 7 du plan initial) :** garder quelques webhooks réels anonymisés comme exemples de test ; vérifier les noms des champs `referral` et `pricing` et la durée de la fenêtre gratuite des pubs ; corriger le simulateur si besoin.

**À prévoir plus tard (M8) :** le jeton d'accès utilisé est temporaire (24 h) ; en production il faudra un **jeton permanent d'utilisateur système** et la **vérification du portfolio**.

---

## 2. Clés

**Clé OpenAI de test : fournie et validée (23/10/2026).**

| Élément | Détail |
|---|---|
| Où | `apps/api/.env.openai-test` (**commitée volontairement**, décision de la vendeuse : dépôt privé, clé temporaire, limite de dépense de **3 $**) |
| Validée | Liste des modèles (réponse 200) et un appel réel à `gpt-4o-mini` réussi le 23/10/2026 |
| Usage | Seulement les tests en direct de M3 (`npm run test:live`) et les essais du bac à sable |
| Après les tests | **La révoquer** sur [platform.openai.com/api-keys](https://platform.openai.com/api-keys) et supprimer le fichier ; la clé de production ira dans `.env` (jamais commitée) |

**Reste à faire :**

| # | Tâche | Qui |
|---|---|---|
| 1 | Régénérer la clé secrète Supabase du projet hébergé (collée dans le chat), mettre à jour `apps/api/.env` | Vendeuse |
| 2 | Révoquer la clé OpenAI de test à la fin de M3 | Vendeuse |


**Clés WhatsApp de test commitées (24/10/2026) :** `apps/api/.env.whatsapp-test` (jeton de 24 h, secret de l'app « ToyFlow Test », jeton de vérification) est commité volontairement, décision de la vendeuse, pour que l'agent de test fasse la validation en conditions réelles. À régénérer ou révoquer en fin de campagne : le secret de l'app (*App settings → Basic → Reset*) et le jeton (il expire seul). La clé secrète du projet Supabase hébergé n'est **pas** dedans.
---

## 3. Option mise de côté : WhatsApp non officiel par QR code (décision du 23/10/2026)

**Pourquoi on la note :** pour passer en production avec l'API officielle de Meta, il faut les informations et les documents d'une entreprise (vérification du portfolio). La vendeuse ne veut pas être bloquée par cette démarche pendant la phase de test. Cette option reste **en réserve, non utilisée** : elle ne sera étudiée qu'une fois le système bien testé et confirmé, et les documents préparés.

**Principe :** une passerelle non officielle (par exemple **Evolution API**, open source, ou **Green-API**, avec une offre gratuite pour développeurs) relie un vrai numéro WhatsApp par **QR code**, comme WhatsApp Web.

| Étape | Ce qui se passe |
|---|---|
| Connexion | Le QR code est scanné depuis le téléphone ; aucune entreprise, aucun document, aucune validation Meta |
| Réception | La passerelle intercepte les messages et les envoie à notre serveur (un webhook, comme aujourd'hui) |
| Envoi | Notre agent répond par l'API de la passerelle |

**Avantages pour un test avec 10 à 20 premiers clients :** opérationnel en quelques minutes, gratuit ou presque, pas de coût par message, et on peut valider l'essentiel (le darija est-il bien compris, le taux de confirmation monte-t-il, y a-t-il des bugs).

**Risques à garder en tête (non cités dans la note d'origine) :**
- Ces passerelles **ne sont pas autorisées par WhatsApp** : le numéro peut être **banni**. À réserver à un numéro dont on peut se passer.
- Pas de stabilité garantie 24 h/24 : une mise à jour de WhatsApp peut casser la passerelle.
- Pas de modèles de messages officiels ni de statuts de coût fiables.
- Les données de test passent par un intermédiaire ; ne pas y brancher de vrais clients sans l'avoir mesuré.

**Quand passer à l'API officielle :** au-delà d'environ 50 à 100 confirmations par jour, pour vendre le système à d'autres e-commerçants, ou pour une stabilité garantie sans risque de bannissement. Il faudra alors un statut (auto-entrepreneur ou société), la vérification du portfolio et un jeton permanent d'utilisateur système (voir M8).

**Pour l'utiliser plus tard :** ajouter un second « fournisseur de canal » derrière la même interface que Meta (réception d'un webhook normalisé, envoi par API), sans toucher à l'agent ni au reste du backend. Le choix du fournisseur se fera à ce moment-là.
