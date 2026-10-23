# Prompt pour Claude Design — Prototype et démo de la plateforme

> Version 1.0 — 21 octobre 2026
> Utilisation : copier le texte de la section « Prompt » dans Claude Design et joindre le **design system** (le dossier [`design-system/`](../../design-system/) du dépôt, ou l'artefact Design System « COD Agent » sur claude.ai).
> Ce prompt ne décrit volontairement **pas** le contenu des écrans : il donne les besoins, les fonctions et les relations. La composition, la mise en page et les idées d'interaction sont laissées à la créativité de Claude Design.

---

## Prompt (à copier dans Claude Design)

````text
Tu es un designer produit de très haut niveau, spécialiste des applications mobiles et web modernes. Fais le meilleur travail de ta carrière : je veux un prototype qui fasse dire « WOW » dès les premières secondes, tout en restant un vrai outil de travail, rapide et clair.

# Ce que je te demande

Imagine et conçois le **prototype interactif complet** de ma plateforme, avec des **données simulées réalistes**, pour en faire une **démo**.

- Utilise le **design system « COD Agent »** joint : tokens, couleurs, typographie, icônes, logo, illustrations et composants. C'est ta base et ta référence visuelle.
- **Tu as carte blanche sur tout le reste** : la composition des écrans, la hiérarchie, les interactions, les animations, les micro-interactions et les idées nouvelles. Je ne te donne pas le contenu des écrans, seulement ce que chaque écran doit permettre de faire. À toi d'imaginer la meilleure façon de le faire.
- Si un composant du design system ne suffit pas, ou si une meilleure idée demande un **nouveau composant**, **crée-le**. Il doit rester cohérent avec les tokens et le style du design system, et tu le documentes (nom, rôle, variantes, états) pour que je puisse l'ajouter ensuite au design system.
- Relie tout : chaque écran, chaque bouton, chaque notification mène quelque part. Le prototype doit se **parcourir comme une vraie application**.

# Le produit

Une plateforme personnelle pour une vendeuse de **bijoux fantaisie et plaqué or** qui vend en **paiement à la livraison (COD)** au Maroc.

- Ses clientes arrivent par des **publicités Instagram et Facebook** qui ouvrent directement **WhatsApp**.
- Un **agent IA** leur répond à sa place, 24h/24, en darija (lettres arabes ou latines), en français ou en anglais. Il présente les bijoux, envoie les photos, donne les prix et les tarifs de livraison, et prend la commande.
- Quand l'IA ne sait pas répondre, elle **pose la question à la vendeuse**. La réponse de la vendeuse est envoyée à la cliente, et la vendeuse peut demander à l'IA de **la retenir pour toutes les prochaines clientes**.
- Quand une cliente confirme, la commande attend la **validation de la vendeuse** avant de partir chez le livreur.
- La vendeuse travaille surtout **sur son téléphone, souvent le soir**. Elle doit traiter une question ou valider une commande **en quelques secondes**. Elle utilise aussi l'application sur un ordinateur pour gérer le catalogue et suivre ses commandes.

**La promesse** : « Votre boutique répond toute seule, vous gardez la main. »

# Qui utilise l'application

Une seule personne : **la vendeuse** (propriétaire de la boutique). Les clientes n'ont aucun accès à l'application ; elles parlent seulement avec l'IA sur WhatsApp.

# Les services de la plateforme

Ce que la plateforme sait faire en coulisses. Le prototype doit rendre ces services **visibles et compréhensibles**, sans jargon technique.

| Service | Ce qu'il fait |
|---|---|
| **Agent IA de vente** | Répond aux clientes sur WhatsApp dans leur langue et leur écriture ; présente les produits, envoie la photo de la variante demandée et la vidéo si la cliente hésite ; propose les offres de pack ; ne négocie pas |
| **Compréhension des vocaux** | Transcrit les messages vocaux des clientes ; la vendeuse voit le vocal et sa transcription |
| **Reconnaissance de la publicité** | Sait de quelle publicité vient la cliente, donc de quel bijou elle parle |
| **Contrôle avant envoi** | Vérifie chaque réponse de l'IA avant de l'envoyer : aucun prix, tarif ou promesse inventé ; aucune phrase interdite (par exemple « or massif ») ; une réponse non conforme est bloquée et transformée en question pour la vendeuse |
| **Escalade et apprentissage** | Question inconnue, ville inconnue, échange, retour, réclamation, cliente mécontente : l'IA prévient la cliente qu'elle vérifie, puis demande à la vendeuse. La vendeuse choisit « Retenir pour toutes les clientes » ou « Cas particulier » |
| **Notifications** | Alertes push pour une question de l'IA et pour une commande à valider ; silence pendant les horaires calmes (par défaut 23h–8h) ; alerte WhatsApp de secours si la vendeuse ne répond pas après un délai |
| **Commandes** | Collecte des informations, récapitulatif, confirmation de la cliente, validation par la vendeuse, suivi jusqu'au paiement |
| **Catalogue et stock** | Bijoux avec variantes (couleur du métal, taille de bague, longueur de chaîne), stock par variante, packs et parures, offres datées ; photo réelle obligatoire pour chaque variante |
| **Villes et livraison** | Tarif et délai de livraison par ville ; une ville inconnue n'a jamais de prix inventé |
| **Livreurs et export** | Liste des livreurs, assignation aux commandes, export des commandes confirmées |
| **Suivi des coûts** | Coût réel des messages WhatsApp et de l'IA, par jour et par commande ; part des conversations gratuites (venues des publicités) ; budget du mois |
| **Statistiques** | Temps de réponse, part des conversations gérées seule par l'IA, conversion, confirmation, livraison, retours, coût par commande |
| **Bac à sable** | Tester l'IA comme une cliente, sans risque, et voir ce qu'elle décide et pourquoi |
| **Pause de l'IA** | Couper l'IA d'un geste, partout dans l'application |

# Les écrans et leur fonction

Pour chaque écran, je te donne uniquement **ce qu'il doit permettre**. La forme, le contenu exact et la mise en page sont à toi. Tu peux fusionner, découper ou ajouter des écrans si c'est meilleur pour la vendeuse : dis-le et explique pourquoi.

| # | Écran | Ce qu'il doit permettre |
|---|---|---|
| 1 | **Premier lancement et connexion** | Se connecter ; comprendre en quelques secondes ce que fait l'application |
| 2 | **Accueil** | Savoir immédiatement ce qui demande une action maintenant, comment va la journée et combien elle coûte ; voir que l'IA travaille |
| 3 | **Conversations** | Trouver n'importe quelle discussion ; distinguer celles que l'IA gère, celles qui attendent la vendeuse et celles à traiter par un humain |
| 4 | **Conversation** | Suivre une discussion entre une cliente et l'IA ; écouter un vocal et lire sa transcription ; voir la publicité d'origine et la commande en cours ; prendre la main et la rendre à l'IA |
| 5 | **Questions de l'IA (escalades)** | Répondre très vite à une question de l'IA, avec le contexte utile ; choisir si l'IA doit retenir la réponse pour toutes les clientes |
| 6 | **À traiter par un humain** | Gérer les échanges, retours et réclamations que l'IA ne traite jamais |
| 7 | **Commandes** | Voir toutes les commandes par statut et les faire avancer ; repérer les commandes bloquées |
| 8 | **Détail d'une commande** | Tout savoir sur une commande, voir son historique (qui a fait quoi), assigner un livreur, changer son statut |
| 9 | **Validation des commandes** | Valider les commandes en attente le plus vite possible, une après l'autre, avec la possibilité d'annuler juste après |
| 10 | **Catalogue** | Voir tous les bijoux, leur stock et ce qui manque (rupture, photo manquante) |
| 11 | **Fiche d'un bijou** | Créer ou modifier un bijou, ses variantes, ses photos et sa vidéo, ses noms alternatifs (comme les clientes les écrivent) |
| 12 | **Packs et offres** | Créer des parures et des offres avec des dates |
| 13 | **Villes et livraison** | Gérer les tarifs et délais par ville ; ajouter une ville demandée par une cliente |
| 14 | **Livreurs et export** | Gérer les livreurs et exporter les commandes confirmées |
| 15 | **Réglages de l'IA** | Nom de la boutique, ton de l'IA, horaires calmes, délai de l'alerte de secours, mention « ouverture du colis autorisée », pause de l'IA |
| 16 | **Qualité et règles** | Écrire ce que l'IA a le droit de dire sur la qualité et la garantie ; gérer les phrases interdites ; la règle sur les échanges et retours |
| 17 | **Ce que l'IA a appris** | Voir, corriger ou supprimer tout ce que l'IA a retenu des réponses de la vendeuse |
| 18 | **Bac à sable** | Discuter avec l'IA comme une cliente et voir ses décisions (outils utilisés, contrôles réussis ou bloqués) |
| 19 | **Coûts** | Comprendre ce que coûtent l'IA et WhatsApp, et comment dépenser moins |
| 20 | **Statistiques** | Voir les performances de la boutique et de l'IA dans le temps |
| 21 | **Notifications** | Les alertes push sur l'écran verrouillé et dans l'application, qui ouvrent directement le bon écran |

# Les relations à faire vivre dans le prototype

Ces liens doivent fonctionner dans le prototype. Pour chacun, simule les changements d'état (compteurs, statuts, listes qui se mettent à jour).

1. **Question de l'IA** : notification → écran des questions → réponse de la vendeuse → la réponse apparaît dans la conversation de la cliente → si « Retenir pour toutes », elle apparaît dans « Ce que l'IA a appris ».
2. **Nouvelle commande** : la cliente confirme dans la conversation → la commande passe « À valider » → notification et compteur → validation → la commande passe « Confirmée » dans les commandes → message de confirmation visible dans la conversation.
3. **Ville inconnue** : une cliente demande une ville absente → question de l'IA → la vendeuse peut **ajouter la ville avec son tarif** depuis la question → la ville apparaît dans « Villes et livraison ».
4. **Réponse bloquée** : l'IA prépare une phrase interdite → le contrôle la bloque → elle apparaît dans le journal du bac à sable et devient une question pour la vendeuse ; les phrases interdites sont modifiables dans « Qualité et règles ».
5. **Photo manquante** : une variante sans photo est signalée dans le catalogue et dans la fiche du bijou ; l'IA ne peut pas l'envoyer.
6. **Prendre la main** : depuis une conversation, la vendeuse prend la main, l'IA se met en pause pour cette cliente, puis la vendeuse lui rend la main.
7. **Pause globale de l'IA** : accessible partout ; quand elle est active, toute l'application le montre clairement.
8. **Horaires calmes** : pendant la nuit, l'application montre que les notifications sont suspendues et que les clientes sont prévenues d'une réponse le matin.
9. **Échange ou réclamation** : la conversation part dans « À traiter par un humain ».
10. **Coûts** : chaque conversation et chaque commande montrent ce qu'elles ont coûté, et l'écran des coûts explique la part gratuite venue des publicités.
11. **Accueil** : chaque élément de l'accueil mène à l'écran qui permet d'agir.

# Les besoins de la vendeuse (à garder en tête à chaque choix)

- **Vitesse** : les deux actions les plus fréquentes (répondre à une question de l'IA, valider une commande) doivent prendre quelques secondes, au pouce.
- **Confiance** : elle doit toujours savoir qui a parlé (la cliente, l'IA ou elle), ce que l'IA a fait et pourquoi. L'IA ne doit jamais paraître incontrôlable.
- **Calme** : elle passe des heures dans l'application, le soir. Rien de criard, de l'urgent clairement visible, le reste discret.
- **Fierté** : c'est l'outil de sa boutique de bijoux ; il doit être beau et donner envie de l'ouvrir.
- **Langues** : interface en français ; messages des clientes dans leur langue d'origine (darija arabe ou latine, français) ; un **interrupteur pour passer l'interface en arabe de droite à gauche**.
- **Thème sombre** pour le soir, en plus du thème clair.

# Les données simulées

Crée un jeu de données **fictif mais crédible**, cohérent d'un écran à l'autre (la même cliente, la même commande et le même bijou se retrouvent partout). Au minimum :

- **Boutique** : nom provisoire « COD Agent » (marque blanche), Agadir comme ville principale.
- **Bijoux** : 6 à 8 bijoux (bagues, colliers, bracelets, boucles d'oreilles, au moins une parure), variantes doré / argenté / or rose, tailles de bague, longueurs de chaîne ; prix entre 79 et 249 DH ; au moins une rupture de stock et une photo manquante.
- **Villes** : Agadir (19 DH, 24 h) et 5 autres grandes villes du Maroc avec des tarifs plausibles ; une ville inconnue demandée par une cliente.
- **Clientes** : environ 25, avec des prénoms marocains variés et des numéros au format +212 6xx xx xx xx.
- **Conversations** : en darija (lettres arabes et latines) et en français ; au moins 3 vocaux avec leur transcription ; plusieurs venues de publicités.
- **Questions de l'IA** : au moins 4, avec des raisons différentes (question inconnue, ville inconnue, réponse bloquée, réclamation).
- **Commandes** : environ 30, réparties dans tous les statuts (Nouvelle, À valider, Confirmée, En préparation, Expédiée, Livrée, Payée, Injoignable, Annulée, Reportée, Refusée / Retournée, Doublon suspect).
- **Livreurs** : 2.
- **Ce que l'IA a appris** : 6 à 8 réponses retenues.
- **Coûts et statistiques** : 30 jours d'historique plausibles (un coût total d'environ 1 500 DH par mois et environ 1,7 DH par commande en production).

# La démo

Prévois un **mode démo guidé** (par exemple un bouton discret qui lance le scénario) qui raconte en environ 3 minutes :

1. Une cliente arrive par une publicité et pose une question en darija par vocal ; l'IA répond seule.
2. L'IA ne connaît pas une réponse : notification, la vendeuse répond en quelques secondes et demande à l'IA de la retenir.
3. La cliente confirme sa commande : notification, validation en un geste.
4. La commande avance dans le suivi des commandes.
5. Un coup d'œil sur l'accueil et les coûts : tout est sous contrôle.

Les messages doivent **arriver en direct** pendant la démo (l'IA qui écrit, les compteurs qui changent), pour qu'on sente la plateforme vivante.

# Ambition : moderne et WOW

- Je veux une application qui paraisse **en avance** : des interactions fluides, des transitions qui ont du sens, des micro-interactions soignées, des visualisations de données élégantes, une sensation de produit vivant.
- Surprends-moi : invente les composants et les interactions qui rendent ces tâches plus rapides et plus agréables que dans n'importe quel outil existant. Les concurrents (Replyk, eGrow, Yanmo) sont des tableaux de bord classiques et chargés : fais l'inverse.
- Le « WOW » doit servir la vendeuse : plus rapide, plus clair, plus rassurant. Jamais de l'effet pour l'effet.

# Règles à respecter

- Le **design system** reste la référence : tokens, couleurs, typographie, icônes, logo, ton des textes. Si tu t'en écartes, dis où et pourquoi.
- **Mobile d'abord** (390 × 844), avec une version **bureau** (1280 × 800) qui étend la mise en page.
- Accessibilité : contraste AA minimum, cibles tactiles d'au moins 44 px, focus visible, statuts jamais signalés par la couleur seule, animations réduites si l'utilisatrice le demande.
- Chaque liste a ses états **vide, chargement et erreur**.
- Textes en français, courts, au vouvoiement, avec des verbes d'action sur les boutons. Pas de lorem ipsum, pas d'emoji dans l'interface.
- L'IA est un assistant discret et fiable : pas de robot, pas d'étincelles, pas de cerveau lumineux.

# Livrables

1. Le **prototype interactif** complet, mobile et bureau, avec tous les écrans reliés et les données simulées.
2. Le **mode démo guidé** de 3 minutes.
3. La **carte de navigation** : tous les écrans et les liens entre eux.
4. La liste des **nouveaux composants** que tu as créés, documentés (nom, rôle, variantes, états), prêts à être ajoutés au design system.
5. Un **récapitulatif de tes choix** : tes meilleures idées, les écrans que tu as fusionnés ou ajoutés, les points sur lesquels tu veux mon avis.

Si une information manque, fais le meilleur choix et dis-le. Ne me pose pas de questions avant d'avoir produit une première version complète.
````

---

## Fichiers à joindre

| Fichier | Obligatoire | Intérêt |
|---|---|---|
| Design system « COD Agent » ([`design-system/`](../../design-system/) ou l'artefact sur claude.ai) | Oui | Tokens, composants, icônes, logo, illustrations, ton |
| [../project-specification.md](../01-product/project-specification.md) | Optionnel | Contexte métier complet, si Claude Design a besoin de détails |

Ne pas joindre [features-and-components.md](features-and-components.md) : il associe déjà des composants à chaque écran, et le but de ce prompt est de laisser Claude Design imaginer la composition des écrans lui-même.

## Après le prototype

1. Parcourir le prototype et le mode démo ; noter ce qui doit changer.
2. Ajouter au design system les nouveaux composants retenus.
3. Répondre aux questions ouvertes du design system ([14-choix-et-questions.md](../../design-system/guide/14-choix-et-questions.md)) et à celles du prototype.
4. Ensuite seulement : développement (base de données, backend, application Flutter).
