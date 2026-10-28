# L'agent de vente : arabe standard simple, objectif vendre

> Branche `feat/sales-agent-fusha` (28/10/2026). Prompt `v3.0`. Décision du propriétaire : l'agent est un vendeur courtois dont le but est de vendre ; il répond en **arabe standard simple et poli (fus'ha)**, jamais en darija, quelle que soit la langue de la personne.

## Ce qui a été constaté (conversation réelle)

| Constat | Correction |
|---|---|
| Il répondait en darija, des phrases peu naturelles (« غادي نتأكد ») | Arabe standard simple ; contrôle avant envoi : deux mots de darija (ديال، واش، شنو، بغيت…) = réponse refusée et refaite |
| Il disait « وعليكم السلام » une fois puis re-saluait à chaque message | Il salue une seule fois ; une réponse qui commence par une salutation alors que la cliente n'a pas salué est refusée |
| Une demande hors sujet (« cherche-moi sur Google ») recevait une réponse longue | Une phrase polie qui décline, puis il ramène aussitôt vers un produit, un pack ou une offre du catalogue |
| Il recopiait la liste des variantes et des stocks | Interdit : pas de liste, pas d'astérisques, au plus 2 ou 3 choix dans la phrase (contrôle avant envoi) |
| « Je n'ai pas de photo du pack » alors que les produits en ont | `send_media` accepte une variante, un produit (`p_`) ou un pack (`pk_`) ; une photo absente du stockage ne bloque plus la réponse |
| Il ne vendait pas : réponse sèche puis rien | Chaque réponse propose l'étape suivante (photo, offre, pack, commande) ; il rassure (paiement à la livraison, ouverture du colis) |
| « ghalia bzaf » : « je vais demander une remise » sans rien faire | Il appelle `negotiate` tout de suite (le serveur décide) |
| Coordonnées données, mais commande non enregistrée (« سأقوم بتسجيل الطلب ») | Si elle donne son téléphone et que rien n'est enregistré, la réponse est refusée et l'outil doit être appelé |
| Noms de produits traduits ou collés à une lettre arabe (« بague ») | Les noms restent comme dans le catalogue, séparés par un espace (contrôle avant envoi) |

## Règles du prompt v3.0 (`apps/api/src/modules/sales-agent/prompt/v2.ts`)

1. Langue : comprendre toutes les langues, répondre toujours en arabe standard simple, lettres arabes.
2. Adresse : une seule personne, au **singulier** (masculin par défaut, féminin si le prénom est féminin) ; ni darija, ni « سيدي / لالة ».
3. Salutations marocaines : « وعليكم السلام ورحمة الله وبركاته » à « السلام عليكم » ; une seule fois.
4. Objectif : vendre. Chaque réponse fait avancer vers une photo, une offre, un pack ou la commande.
5. Hors sujet : jamais d'engagement, retour immédiat vers le catalogue.

## Tests

- Unitaires et base : 185 (base), 431 (API) sur une base remise à zéro.
- Vrai modèle (`npm run test:live`) : **37/37**. `test/live/fusha.live.ts` (arabe standard, singulier, féminin / masculin, hors sujet), `test/live/conversation.live.ts` (conversations complètes imprimées pour lecture : `CONVERSATION_OUT=<fichier> npm run test:live -- test/live/conversation.live.ts`).

## À savoir

La base locale est partagée avec l'API réelle (`scripts/real.sh`) : **arrêter l'API réelle avant de lancer les tests** (elle consomme les tâches des tests et les fait échouer).
