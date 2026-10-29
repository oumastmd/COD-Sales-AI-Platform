# Menus cliquables dans WhatsApp (semi-bot)

> Branche `feat/interactive-messages` (29/10/2026), construite sur `feat/sales-agent-fusha` et l'audit fonctionnel (`feat/app-functional-audit`). Idée du propriétaire : la cliente touche des boutons plutôt que d'écrire, la conversation est plus simple et mieux maîtrisée.

## Ce que voit la cliente

| Moment | Ce qui part sur WhatsApp |
|---|---|
| Première réponse d'une conversation | La salutation de l'IA, puis 3 boutons : **العروض والباقات**, **المنتجات**, **التحدث مع البائع** |
| Elle touche « المنتجات » | Une liste des catégories (nombre de produits) |
| Elle touche une catégorie | Une liste de ses produits (prix, « الأكثر طلبا »), meilleures ventes d'abord |
| Elle touche un produit | Sa photo, puis son prix, ce qui est en stock, « paiement à la livraison », et 3 boutons : **اطلب الآن**, **منتجات أخرى**, **العروض والباقات** |
| Elle touche « العروض والباقات » | Les offres en cours (dans le texte) et la liste des packs avec leur prix |
| Elle touche un pack | Les photos des produits du pack, son prix, **اطلب الآن** |
| « اطلب الآن » | L'IA reprend la commande (déclinaison si besoin, nom, téléphone, ville, adresse) |
| Le récapitulatif | Avec deux boutons : **تأكيد الطلب** et **تعديل الطلب** |
| « تأكيد الطلب » | La commande part à la vendeuse (« À valider »), message de remerciement |
| « التحدث مع البائع » | L'IA passe la main à la vendeuse |

Elle peut toujours écrire librement : l'IA répond comme avant, et peut elle-même ajouter un menu à sa réponse (outil `show_menu`).

## Qui fait quoi

| Action | Qui | Coût IA |
|---|---|---|
| Parcourir (offres, catégories, produits, packs) | **Le serveur**, sans appel au modèle : noms et prix exacts, rien à contrôler | 0 |
| « تأكيد الطلب » | **Le serveur** envoie la commande à la vendeuse (le modèle disait « commande confirmée » sans rien faire) | 0 |
| « اطلب الآن », « تعديل الطلب », « التحدث مع البائع », un message écrit | L'IA, qui lit « [bouton choisi : …] » dans l'historique | normal |

## Ce qui a changé

| Côté | Fichiers |
|---|---|
| Base | `20261029100000_message_kind_choices.sql` (type de message `choices`), `20261029100100_interactive_messages.sql` (contenu d'un menu vérifié, `shop_settings.quick_replies_enabled`, contrainte des types de message) |
| API | `modules/sales-agent/menus/` (menus construits depuis le catalogue, limites de Meta : 3 boutons de 20 caractères, 10 lignes de 24), `tools/show-menu.ts`, `sales-agent.service.ts` (réponse du serveur à un bouton, menu de la première réponse, « تأكيد الطلب »), `agent-delivery.service.ts`, `outbound/send-message.handler.ts` et `whatsapp/graph-client.ts` (`sendInteractive`), `whatsapp/inbound-message*.ts` (un bouton touché = un texte avec `payload.reply`), bac à sable (`replyId`) |
| Prompt | v3.1 : section « Menus cliquables » |
| Application | `ChoicesMessage`, `CodChoices` (composant du design system), conversation (menus et « choix touché »), bac à sable (on touche les boutons comme la cliente), Configuration de l'IA (interrupteur « Menus cliquables »), textes fr et ar |

## Tests

- Base 185, API 445, application 421 (base remise à zéro à chaque suite).
- `test/menus.test.ts` : menu de la première réponse ; « المنتجات » → catégories → produits → fiche, **sans appel au modèle** ; « اطلب الآن » lu par l'IA ; `show_menu` ; boutons du récapitulatif et « تأكيد الطلب » qui crée la commande ; menus coupés ; format envoyé à l'API de Meta.
- Vrai modèle : 38/38 sur un essai, 37/38 sur l'autre (« où est ma commande », variation du modèle). `CONVERSATION_OUT=<fichier> npm run test:live -- test/live/conversation.live.ts -t taps` joue la conversation entière avec des boutons.

## À savoir

- Les boutons et listes ne partent que dans la fenêtre de 24 h après le dernier message de la cliente (c'est toujours le cas pour une réponse). Hors fenêtre : modèles approuvés seulement.
- Un produit sans photo : la fiche part sans photo.
- La vendeuse coupe les menus dans **Configuration de l'IA → Menus cliquables** : tout redevient texte.
