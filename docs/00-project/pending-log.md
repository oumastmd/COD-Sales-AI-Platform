# Journal des tâches à reprendre

> Ce qui a été commencé puis mis en attente, avec où on s'est arrêté et comment reprendre.
> Une ligne se ferme (✅) quand la tâche est reprise et terminée. Le suivi général reste dans [tasks.md](tasks.md).

---

## 1. M2, étape 9 — essai réel avec Meta (en attente depuis le 23/10/2026)

**Pourquoi c'est arrêté :** Meta ne donne qu'**un seul numéro de test WhatsApp** par compte. Le numéro de test du compte (`+1 555-144-0101`) appartenait à l'ancien portfolio **ToyFlow**, ce qui fait échouer « Claim test number » sur l'app COD Agent (« An error occurred while creating the test account »).

**Ce qui est déjà fait (23/10/2026) :**

| Élément | État | Référence |
|---|---|---|
| Application Meta « COD Agent » | Créée, cas d'usage « Connect with customers through WhatsApp » | ID de l'app `2195463811183983` |
| Portfolio professionnel « COD Agent » | Créé, **non vérifié** (pas nécessaire pour le numéro de test) | ID `1073179335762329` |
| Portfolio « ToyFlow » (inutilisé : aucune app, Page ni compte publicitaire) | **Suppression programmée** le 23/10, effective sous 24 h, annulable d'ici là (Business info → « Don't delete business ») | ID `1254526119482388` |
| Backend (étapes 0 à 8) | Terminé, testé avec le simulateur, fusionné dans `develop` et `main` | [m2-backend-plan.md](../06-backend/m2-backend-plan.md) |

**Pour reprendre (dans l'ordre) :**

| # | Tâche | Qui |
|---|---|---|
| 1 | Vérifier que ToyFlow a bien disparu de [business.facebook.com](https://business.facebook.com/) (à partir du 24/10/2026) | Claude |
| 2 | App COD Agent → WhatsApp → *Step 1. Try it out* → **Claim test number** | Claude |
| 3 | Ajouter le téléphone de test comme destinataire autorisé (code reçu par WhatsApp) | Vendeuse (avec Claude) |
| 4 | Mettre dans `apps/api/.env` : `WHATSAPP_ACCESS_TOKEN` (jeton temporaire de 24 h), `WHATSAPP_APP_SECRET` (App settings → Basic), `WHATSAPP_VERIFY_TOKEN` (choisi par nous), et l'identifiant du numéro dans `whatsapp_channels` | Vendeuse (les clés ne passent pas par le chat) |
| 5 | Installer Cloudflare Tunnel, lancer le backend en local, déclarer l'adresse du webhook et le jeton de vérification chez Meta, s'abonner au champ `messages` | Claude |
| 6 | Essai : message du téléphone → en base et dans l'application ; réponse depuis l'application → reçue ; statuts et coût enregistrés ; webhook renvoyé → ignoré | Claude + vendeuse |
| 7 | Garder quelques webhooks réels anonymisés comme exemples de test ; vérifier les noms des champs `referral` et `pricing` et la durée de la fenêtre gratuite des pubs ; corriger le simulateur si besoin | Claude |

**Si ça bloque encore après la suppression de ToyFlow :** passer par *Step 2. Production setup* avec un vrai numéro dédié (jamais utilisé sur WhatsApp), ou contacter le support Meta.

**À prévoir plus tard (M8) :** le jeton temporaire expire en 24 h ; en production il faudra un **jeton permanent d'utilisateur système** et la **vérification du portfolio**.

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
