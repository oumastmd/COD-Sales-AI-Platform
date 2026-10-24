# Fautes relevées pendant les essais sur téléphone

> Collecte pendant les séances sur le vrai WhatsApp (base vierge + `tools/validation/catalog-test.sql`). On joue d'abord, on **corrige ensuite en un lot**.
> Après toute correction du prompt, des outils ou du contrôle avant envoi : `npm run test:live` dans `apps/api` (résultat dans le message de commit).
> Gravité : **A** donnée fausse ou promesse sans action · **B** incompréhension ou réponse inutile · **C** finition.

## Séance 1 (24/10/2026, téléphones `…851` et `…676`)

### L'agent de vente

| # | Gravité | Ce que la cliente a écrit | Ce que l'IA a fait | Attendu | État |
|---|---|---|---|---|---|
| L1 | A | « Bghit n3ref les offres kamlin » | « Ma 3ndnach chi offres » (aucun outil consulté) alors qu'il y a 2 packs (Duo Soleil 219 DH, Parure Lune 249 DH) | Présenter les packs ; consulter le catalogue avant de répondre | À corriger |
| L2 | B | « Bghit **lowlani** fihom » puis « glt lik lowlani f la list li 3titini » (le premier de la liste) | A compris « photos » et répondu « ma 3ndich les photos », **deux fois la même phrase** | Comprendre « le premier » = Bague Soleil, ou demander une précision ; ne jamais répéter la même réponse à une cliente qui reformule | À corriger |
| L3 | A | 9 bagues demandées | Propose 9 pièces en 54 ou 56 sans dire que le stock total est de 8 (5 + 3) | Dire le stock disponible | À corriger |
| L4 | A | « Les 3 pièces en 54 » | « Kayna 3 pièces » en 54 (il y en a 5) : confusion avec la 56 | Stock exact | À corriger |
| L5 | A | Aucune ville donnée | « Livraison l'**Casablanca** 35 DH » : ville inventée | Demander la ville avant de chiffrer la livraison | À corriger |
| L6 | A | « Baisse le prix, 300 DH, ou livraison gratuite » | Répète « total 422 DH, je confirme ? » sans répondre ni passer la main | Dire que le prix est fixé, ou poser une question à la vendeuse (négociation) | À corriger |
| L7 | A | « Bouskoura diar izdihar » | Garde « Casablanca » dans le récapitulatif ; Bouskoura n'est pas dans le tableau des villes | Ville inconnue : poser une question à la vendeuse | À corriger |
| L8 | C | « Salam » (client « Mohamed », a écrit « khouya ») | « Kif **dayra** » (féminin) | Ne pas supposer le genre | À corriger |
| L9 | C | « Salam » juste après une commande | Ne se souvient pas de la commande #1001 | Rappeler la commande en cours | À corriger |
| L10 | B | Question « كفاش مطلية بالذهب شحال من عيار » (arabe) ; la vendeuse répond en darija latine | La réponse part **telle quelle, en lettres latines** (« hadi 9ilada chabiha b deheb… ») à une cliente qui écrit en lettres arabes | La réponse est reformulée dans la langue **et l'écriture** de la cliente (ici lettres arabes). À vérifier si la reformulation a échoué ou a été sautée (voir U2) | À corriger |

### Envoi WhatsApp et serveur

| # | Gravité | Constat | Cause | Correctif prévu | État |
|---|---|---|---|---|---|
| S1 | A | Confirmation de commande #1001 jamais reçue (statut « échec ») | Erreur Meta #132001 : le modèle `order_confirmation` (fr) n'existe pas dans le compte WhatsApp ; le code ne passe pas non plus de paramètres (numéro, total) au modèle | Dans la fenêtre de 24 h, envoyer un **message texte** ; hors fenêtre, un modèle créé chez Meta avec ses paramètres | À corriger |
| S2 | B | Messages vers `…676` en échec | Erreur Meta #131030 : numéro absent de la liste des destinataires du numéro de test | Numéro ajouté (24/10 vers 21 h). L'application devrait **afficher la raison** d'un échec d'envoi, pas seulement « échec » | Numéro réglé ; affichage de la raison à faire |
| S3 | B | Le jeton Meta expire toutes les 24 h : les réponses cessent sans signal | Limite du numéro de test | Alerte visible dans l'application quand Meta répond 190 (jeton invalide) | À décider |

### Application de la vendeuse

| # | Gravité | Constat | Cause (journal de l'API) | Correctif prévu | État |
|---|---|---|---|---|---|
| U1 | A | Écran « Questions de l'IA », bouton **« Envoyer à la cliente »** : le message part, mais le bouton ne réagit pas (pas d'état appuyé ni de chargement), aucune notification (toast) d'information, et il **reste actif** : on clique plusieurs fois | 4 clics = 4 requêtes `POST /escalations/:id/answer` : 1 réponse 200 et 3 réponses 409 (« déjà répondu »). Le serveur a protégé la cliente (aucun doublon), l'application non | Au premier clic : désactiver le bouton, afficher un état de chargement, puis un toast « Réponse envoyée à la cliente » ou le message d'erreur. Traiter un 409 comme « déjà envoyée » sans erreur | À corriger |
| U2 | A | La même requête **met 20 secondes** à répondre (13 à 17 s pour les clics suivants, qui attendent la première) | `responseTime` 20 394 ms pour la réponse 200 : la reformulation dans la langue de la cliente, l'envoi et l'apprentissage se font avant de répondre | Mesurer chaque étape ; répondre vite et faire le reste en tâche de fond (file), ou afficher une progression | À mesurer puis corriger |
| U3 | B | **À contrôler sur tous les boutons d'action** : valider, annuler la validation, changer de statut, choisir un livreur, prendre ou rendre la main, marquer comme traité, envoyer un message. Même défaut probable | — | Un composant bouton commun : état de chargement, désactivation pendant l'appel, toast de succès ou d'erreur | À auditer |
| U4 | A | Après avoir répondu à une question, **elle reste affichée** dans l'écran « Questions de l'IA » (et la commande liée, si elle existe, ne doit pas rester non plus dans les files « à traiter ») | En base la question est bien `answered` (`answered_at` 20:06:12) : le serveur a fini, l'application n'a pas retiré la carte ni mis à jour le badge | Dès la réponse du serveur (ou 409 « déjà répondu »), retirer la question de la pile, baisser le badge du menu, passer à la suivante ; vérifier que la mise à jour en temps réel couvre le changement de statut | À corriger |

### À ajouter pendant la séance

| # | Gravité | Ce qui s'est passé | Attendu | État |
|---|---|---|---|---|
| | | | | |
