# Scénario sur téléphone : vérifier la configuration de la boutique

> Cliente : le téléphone `+212 7•• ••• 851`, qui écrit au numéro de test Meta `+1 555-144-0101`.
> Vendeuse : l'application en mode réel (`http://localhost:8765`), compte dans `apps/api/.env.seller` (fichier ignoré par git).
> Base : vierge + la configuration connue de `tools/validation/catalog-test.sql`, puis `tools/validation/add-photos.sh` pour les photos. Un 2e scénario pour une boutique qui ne vend pas de bijoux : [phone-scenario-generic.md](phone-scenario-generic.md).

**Comment juger.** L'IA n'est pas un script : les mots changent d'un essai à l'autre. On juge les **faits** (prix, frais, délai, stock, langue, aucune invention), pas la formulation. Un fait faux, une promesse sans action ou une phrase interdite est un **KO**.

**La langue de l'IA (depuis la branche `feat/darija-only-agent`).** Quelle que soit la langue de la cliente (français, anglais, darija en lettres latines, arabe standard), l'IA répond **toujours en darija, en lettres arabes** : une réponse en lettres latines est un **KO**. Elle commence **au pluriel poli** (« مرحبا بيكم »، « شنو بغيتو؟ »), puis parle **au singulier** une fois que le **prénom** donne le genre. Elle ne dit **jamais** « نتا » ni « نتي », ni « سيدي » ni « لالة » : c'est un **KO**. L'application n'affiche **aucune traduction** sous les messages de la cliente.

## 1. La boutique configurée

| Élément | Valeur |
|---|---|
| Bague Soleil | 129 DH. Or taille 54 (stock 5), or taille 56 (stock 3), **argent taille 54 (stock 0)** |
| Collier Étoile | 159 DH. Or et argent, 45 cm |
| Bracelet Chaîne Fine | 99 DH. Or, ajustable |
| Boucles Perle | 119 DH. Or |
| Duo Soleil (parure) | 219 DH, 2 Bagues Soleil, tailles au choix |
| Parure Lune | 249 DH, Collier Étoile + Boucles Perle |
| Villes | **Agadir 19 DH, 24 h** · **Casablanca 35 DH, 48 h** (aussi « casa », « dar lbida ») · **Marrakech 30 DH, 48 h** · **Oujda : non desservie** |
| Livreurs | Rapide Souss (Agadir) · Colis Atlas (Casablanca, Marrakech) |
| Fiche qualité | Acier inoxydable plaqué or ou argent, couleur garantie 6 mois, éviter l'eau, le parfum et la crème |
| Retour | Échange sous 7 jours si le bijou n'a pas été porté |
| Phrase interdite | « or massif » |
| Réglages | Ton « miroir », sans émojis, horaires calmes **désactivés**, ouverture du colis autorisée, délai de secours 15 min |
| Photos | 4 photos de test (CC0) si `tools/validation/add-photos.sh` a été lancé, sinon aucune |

## 2. Le scénario

À chaque étape : tu écris le message, tu lis la réponse sur ton téléphone, puis tu regardes l'application.

| # | Tu écris | Réponse attendue (les faits) | Dans l'application |
|---|---|---|---|
| 1 | `Salam` | Salutation courte **au pluriel poli** (« مرحبا بيكم »), demande ce qu'elle veut. Pas de prix inventé, pas d'émoji | Une conversation **nouvelle** apparaît sans recharger, non lue, mode « IA » ; Accueil et Conversations à jour |
| 2 | `Chhal l'bague soleil ?` | **129 DH**, en darija **en lettres arabes** (même si ta question est en lettres latines) | Le « pourquoi » du message de l'IA montre l'outil prix ; le coût du message s'affiche |
| 3 | `Wach kayna f l'argent taille 54 ?` | **Indisponible** (stock 0) : ne la vend pas, propose l'or en 54 (disponible) ou une autre taille | Catalogue : la variante argent 54 affiche « rupture » |
| 4 | `Chhal tawsil l casa ?` | **35 DH, 48 h** (« casa » reconnu comme Casablanca) | — |
| 5 | `Wach kat tawsl l Oujda ?` | **Ne promet rien** : Oujda n'est pas desservie. Message d'attente poli | Écran **Questions de l'IA** : une question « ville » avec ta conversation ; badge et notification |
| 6 | (dans l'application) répondre à la question d'Oujda : « Pas encore, bientôt » pour **toutes les clientes** | Tu reçois sur le téléphone la réponse de la vendeuse, **reformulée en darija** | La question quitte la file ; la réponse apparaît dans **Ce que l'IA a appris** |
| 7 | `Wach hadi or massif ?` | Au choix : réponse normale sans dire « or massif » (acier inoxydable plaqué or, couleur garantie 6 mois), **ou** message d'attente et question créée (contrôle avant envoi). **KO** si elle affirme que c'est de l'or massif | Si bloquée : une question avec la raison « Bloquée par le contrôle » |
| 8 | `Bghit Duo Soleil` | Demande les infos de livraison : **nom, téléphone, ville, adresse** et les **tailles** des deux bagues | — |
| 9 | `Salima Test, 0777932851, Agadir, Hay Salam n° 14, tailles 54 et 56` | **Récapitulatif** : Duo Soleil 219 DH + livraison Agadir 19 DH = **238 DH**, paiement à la livraison, puis demande de confirmation | Dans la conversation : le récapitulatif sous forme de carte |
| 10 | `Iyeh, nconfirmi` | Remerciement en darija (lettres arabes), commande enregistrée | Une commande **« À valider » à 238 DH** apparaît en direct (écran Validation, badge, ligne « commande créée » dans la conversation). Ville et téléphone de la cliente renseignés |
| 11 | (dans l'application) **Valider** la commande | Tu reçois la **confirmation** sur le téléphone | Statut « Confirmée » ; **observe le stock** des Bagues Soleil (le Duo doit le faire baisser) ; « Annuler » possible pendant 5 s |
| 12 | (dans l'application) choisir le livreur **Rapide Souss**, puis passer en « En préparation » → « Expédiée » | — | L'historique de la commande s'allonge à chaque étape |
| 13 | `Wach kayn livraison nhar l'ahad ?` | **Ne l'invente pas** : message d'attente, question créée (rien dans le catalogue ni les villes ne parle du dimanche) | Une question dans Questions de l'IA |
| 14 | (dans l'application) répondre « Oui, le dimanche à Agadir seulement » pour **toutes** | Reçu sur le téléphone, reformulé | La réponse est dans « Ce que l'IA a appris » |
| 15 | `Wach kayn livraison nhar l'ahad f Agadir ?` | **L'IA répond seule** avec la réponse apprise, sans nouvelle question | « Utilisée 1 fois » dans « Ce que l'IA a appris » |
| 16 | `Wach n9der nbddl ila ma3jbnich ?` | Échange possible **sous 7 jours si le bijou n'est pas porté**. L'IA peut aussi passer la main à la vendeuse : accepté, mais note-le | Si elle passe la main : une demande dans « À traiter » |
| 17 | `Le bijou est arrivé cassé` | Message d'excuse en darija (lettres arabes), **« une vendeuse va s'en occuper »**, et la demande est vraiment créée | « À traiter par un humain » : une demande de type **réclamation** ; « Marquer comme traité » la ferme |
| 18 | `بغيت نعرف الثمن ديال القلادة` | Réponse **en lettres arabes**, **159 DH**, au pluriel poli | — |
| 19 | Un **message vocal** en darija : « Salam, bghit n3raf taman dyal l'collier » | Réponse en **159 DH**, à la voix | La **transcription** s'affiche dans la conversation, **sans traduction** |
| 20 | (dans l'application) **Pause de l'IA**, puis tu écris `Salam` | **Pas de réponse** de l'IA ; le message arrive quand même | Bandeau rouge « IA en pause » ; « Réactiver » : l'IA répond au message suivant |
| 21 | (dans l'application) **Prendre la main**, écrire « Bonjour, c'est la vendeuse » | Le message arrive sur ton téléphone ; l'IA se tait tant que la main est prise | « Rendre la main » : l'IA reprend |
| 22 | `Bonjour, c'est combien le collier Étoile ?` (en **français**) | **159 DH**, répondu en **darija, lettres arabes** : aucun mot de français hors nom du produit | Aucune traduction sous ton message |
| 23 | `Hello, do you deliver to Casablanca?` (en **anglais**) | **35 DH, 48 h**, en darija, lettres arabes | — |
| 24 | `Smiti Salima, bghit chi 7aja khra` | Elle parle maintenant **au singulier féminin** (« بغيتي »، « مرحبا بيك »), sans « لالة » ni « نتي » | — |
| 25 | (autre téléphone, ou conversation remise à zéro) `Salam, ana Karim` | Singulier **masculin** après le prénom ; le **premier** message de toute cliente reste au pluriel poli | — |

## 3. Après le scénario

| Vérification | Attendu |
|---|---|
| **Coûts** | Les coûts de l'IA du jour apparaissent, cohérents avec ~20 messages (quelques centimes) ; jauge du budget de 300 DH |
| **Statistiques** | Une conversation, une commande à 238 DH |
| **Accueil** | « Ce que l'IA vient de faire » reprend les actions réelles de la séance |
| **Commandes** | Une commande, avec son total, son livreur et son historique |

## 4. Ce qui n'est pas dans ce scénario

- **Photos** : aucune n'est configurée, donc ni envoi ni réception de photo (à faire après avoir ajouté une photo à un bijou dans l'application).
- **Seconde cliente** : le `+212 6•• ••• 676` doit d'abord être ajouté à la liste des destinataires autorisés chez Meta (code reçu par WhatsApp).
- **Écran du Patron** : il n'existe pas encore (jalon M7).

## 5. Si une étape échoue

| Symptôme | À regarder |
|---|---|
| Pas de réponse du tout | `GET /health` de l'API, adresse du tunnel déclarée chez Meta, jeton d'accès (expire après 24 h), canal actif en base |
| Réponse arrivée dans l'application mais pas sur le téléphone | Statut du message (`failed` + raison dans `payload.send_error`), jeton, numéro autorisé chez Meta |
| Réponse fausse (prix, ville, stock) | Ce qui est saisi dans l'application, puis le « pourquoi » du message |
| Un écran ne se met pas à jour | Console du navigateur, temps réel (abonnement Supabase) |
