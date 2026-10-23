# Plateforme IA de Gestion des Ventes COD — Cahier des Charges

> Version 2.0 — 20 octobre 2026
> Statut : **validé** (décisions prises lors de la session de questions du 20/10/2026)
> Documents liés : [competitive-analysis.md](competitive-analysis.md) · [technical-study.md](../02-architecture/technical-study.md)

---

## 1. Résumé

Une plateforme **personnelle** (dashboard web + application mobile + agent IA) pour vendre des **bijoux fantaisie et plaqué or** en **paiement à la livraison (COD)** au Maroc.

Les clients arrivent par des **pubs Click-to-WhatsApp** (Instagram et Facebook) et écrivent sur **WhatsApp**. Un **agent IA** leur répond à ta place :

- comme un humain : un message court et complet, ton neutre, emojis légers ;
- dans la langue et l'écriture du client (Darija en arabe, Darija en lettres latines, français, anglais) ;
- uniquement à partir de tes données (catalogue, stock, tarifs par ville, offres, fiche qualité) ;
- en comprenant les **messages vocaux** (réponse en texte dans le MVP) ;
- 24h/24.

L'agent **prend la commande**, obtient la **confirmation du client**, puis la place dans le Kanban au statut **À valider**. C'est **toi** qui valides avant l'envoi au livreur.

Quand l'agent ne sait pas répondre, tu reçois une **notification push**. Ta réponse est **transmise au client**, et tu décides si l'IA doit la **retenir pour tous les clients**.

---

## 2. Contexte et problème

### 2.1 Le modèle COD au Maroc

| Problème | Conséquence |
|---|---|
| Beaucoup de messages répétitifs (« wach ba9i ? », « bch7al ? », « wach kayt7ell ? ») | Le vendeur passe ses journées à répondre au lieu de vendre |
| Réponses lentes, surtout le soir (quand les pubs tournent) | Le client part chez un concurrent |
| Commandes non confirmées, fausses commandes, refus à la livraison | Frais de livraison et de retour perdus |
| Doutes sur la qualité (« wach l'or kayban ? ») propres aux bijoux fantaisie | Refus du colis si la promesse n'était pas exacte |

### 2.2 Ce que la plateforme change

- Une seule interface, un agent qui répond en moins d'une minute à toute heure.
- Des commandes propres (téléphone valide, ville reconnue, récapitulatif confirmé).
- Une vision claire : commandes, livraisons, coûts, ce que l'IA a appris.

---

## 3. Objectifs et indicateurs

### 3.1 Objectifs

1. Répondre à chaque client en **moins d'une minute**, à toute heure.
2. Réduire le travail manuel sur les conversations d'au moins **80 %**.
3. Augmenter le taux de confirmation et réduire le taux de retour.
4. Garder le coût total (IA + WhatsApp) **sous 2 DH par commande**.

### 3.2 Indicateurs (KPI)

| Indicateur | Définition |
|---|---|
| Temps de première réponse | Délai entre le message du client et la première réponse |
| Taux de résolution automatique | % de conversations traitées sans intervention humaine |
| Taux de conversion | Conversations → commandes |
| Taux de confirmation | Commandes → commandes validées |
| Taux de livraison / de retour | Commandes expédiées → livrées / refusées ou retournées |
| Coût par commande | (OpenAI + messages WhatsApp payants + hébergement) / commandes |
| Part des conversations gratuites | % de conversations dans la fenêtre gratuite Click-to-WhatsApp |

---

## 4. Décisions validées

| # | Décision | Détail |
|---|---|---|
| D-01 | **Usage personnel d'abord** | Une colonne `shop_id` sur les tables principales pour pouvoir passer en SaaS plus tard, sans aucun travail SaaS maintenant |
| D-02 | **Pas de test des concurrents** | On construit directement ; nos propres tests servent de référence |
| D-03 | **MVP 100 % WhatsApp** | Instagram, Facebook et TikTok dans une phase ultérieure |
| D-04 | **Pubs en Click-to-WhatsApp** | Fenêtre de messages gratuits ; produit reconnu grâce à la pub d'origine |
| D-05 | **Nouveau numéro WhatsApp** | Numéro de test Meta pendant le développement, puis un numéro dédié. Le numéro actuel du vendeur ne change pas |
| D-06 | **Statut auto-entrepreneur à créer** | Nécessaire pour la vérification Meta. Vérifier si un compte Meta Business existe déjà. Ne bloque pas le développement |
| D-07 | **Code direct, sans n8n** | Backend TypeScript, frontend et application mobile en **Flutter** (un seul code pour le web, Android et iOS) |
| D-08 | **Choix techniques détaillés dans l'étude technique** | Framework backend, base de données (Supabase en premier candidat), hébergement : voir [technical-study.md](../02-architecture/technical-study.md) |
| D-09 | **Modèle IA choisi par benchmark** | gpt-4o-mini, gpt-6-luna et d'autres modèles économiques, avec une couche d'abstraction pour changer de fournisseur |
| D-10 | **Jeu de test créé de zéro** | 60 à 80 scénarios réalistes rédigés par Claude et relus par le vendeur ; les vraies conversations des tests sont ajoutées ensuite |
| D-11 | **Validation humaine des commandes** | Statut « À valider » ; passage en automatique quand le système sera fiable |
| D-12 | **Vocal : compréhension seulement** | Transcription dès le MVP ; réponse vocale testée à part, activée seulement si la qualité est bonne en Darija |
| D-13 | **Boucle d'apprentissage dans le MVP** | Escalade → réponse transmise au client → « retenir pour tous » ou « cas particulier » |
| D-14 | **Escalades par notification push** | Bouton « Répondre » dans l'application ; WhatsApp en secours après un délai réglable (15 min par défaut) |
| D-15 | **Interface en français** | Traduction (dont l'arabe, de droite à gauche) prévue dans la structure |
| D-16 | **Produits : bijoux fantaisie / plaqué or** | Moins de 50 références ; catalogue complet dans le cache du modèle |
| D-17 | **Variantes** | Couleur (doré, argenté, or rose…), taille de bague, longueur de chaîne ; packs et parures |
| D-18 | **Fiche qualité et phrases interdites** | L'IA ne promet que ce qui est écrit ; une liste de phrases interdites est contrôlée par le serveur |
| D-19 | **Photos et vidéos obligatoires** | Une photo réelle par variante et une vidéo portée par produit |
| D-20 | **Offres de pack, pas de négociation** | Négociation encadrée prévue plus tard |
| D-21 | **Tarif de livraison par ville** | Tableau modifiable, avec ajout de villes. Premier test : **Agadir, 19 DH** |
| D-22 | **Ville inconnue = escalade** | L'IA ne donne jamais un tarif qui n'est pas dans le tableau |
| D-23 | **Échanges, retours, réclamations = humain** | L'IA ne promet rien ; la conversation va dans « À traiter par l'humain » |
| D-24 | **Ouverture du colis autorisée** | Avant paiement, pour réduire les refus (à confirmer avec le livreur) |
| D-25 | **Horaires calmes réglables** | Par défaut 23h–8h : pas de notification ; le client est prévenu que la réponse arrive le matin |
| D-26 | **Nom de boutique et ton modifiables** | Dans les réglages. Ton neutre qui imite le client par défaut |
| D-27 | **Offres gratuites au départ** | Offres gratuites de chaque service ; compte API OpenAI du vendeur, limite de 5 $ |
| D-28 | **Livreur choisi plus tard** | Export des commandes en attendant l'intégration API |

---

## 5. Utilisateurs et rôles

| Rôle | Description | Accès |
|---|---|---|
| **Vendeur (Admin)** | Propriétaire de la boutique | Tout |
| **Agent IA** | Vendeur virtuel | Lecture du catalogue et des règles ; actions uniquement par des outils contrôlés par le serveur |
| **Client final** | Écrit sur WhatsApp | Aucun accès au dashboard |
| **Livreur** | Transporte et encaisse | Aucun accès ; export puis intégration API |
| **Agent de confirmation** | Employé (plus tard) | Inbox et commandes, sans réglages ni finances |

---

## 6. Parcours client type

**Conversation après une pub Click-to-WhatsApp pour une parure plaqué or :**

1. Le client clique sur la pub : WhatsApp s'ouvre avec un message prérempli. Le webhook reçoit la **référence de la pub**, et l'agent sait de quelle parure il s'agit.
2. **Client** : « Salam, bch7al hadi ? »
3. **Agent** : « Wa alaykoum salam, merhba bik ✨ Had la parure (collier + boucles) b 199 DH. Kayna b doré o argenté. Bghiti nsiftlik tsawer ? »
4. **Client** envoie un vocal : « Wach kayt7ell l'or ? »
5. L'agent transcrit le vocal et répond **uniquement** avec la fiche qualité (par exemple « plaqué or, garantie couleur X mois, à éviter avec l'eau et le parfum »), plus la **photo réelle** de la variante dorée.
6. **Client** : « Mzyan, bghit wa7da f Agadir. »
7. L'agent lit le tarif d'Agadir dans le tableau (19 DH), collecte le nom, l'adresse et le téléphone, puis envoie **un seul message récapitulatif** : produit, variante, prix, livraison, total, adresse, et « vous pourrez ouvrir le colis avant de payer ».
8. **Client** : « Ah. » La commande passe au statut **À valider**.
9. Tu valides en un geste dans l'application. Le client reçoit la confirmation, puis plus tard les informations du livreur.

**Variantes :**
- **Ville absente du tableau** : « Ghadi nt2akkd lik mn tawsil l [ville] o nrje3 lik. » Tu reçois une notification push, ta réponse est transmise au client, et tu peux ajouter la ville au tableau.
- **Demande d'échange ou réclamation** : « Safi, wa7ed men l'équipe ghadi ytwasel m3ak. » La conversation passe dans **À traiter par l'humain**.
- **Il est 1h du matin** : l'agent répond normalement. S'il doit escalader, il prévient le client que la réponse arrivera le matin, et la notification attend la fin des horaires calmes.

---

## 7. Exigences fonctionnelles

**P0** = MVP · **P1** = juste après le MVP · **P2** = plus tard.

### 7.1 Inbox

| ID | Exigence | Priorité |
|---|---|---|
| F-INB-01 | Recevoir et afficher les messages WhatsApp (texte, vocal, image, localisation) en temps réel | P0 |
| F-INB-02 | Instagram (DM) et Facebook Messenger | P2 |
| F-INB-03 | TikTok (selon la disponibilité de l'API au Maroc) | P2 |
| F-INB-04 | Répondre aux commentaires des pubs et inviter en message privé | P2 |
| F-INB-05 | Filtres : non lus, escalades en attente, « À traiter par l'humain », avec commande | P0 |
| F-INB-06 | Indicateur visible : conversation gérée par l'IA ou par un humain | P0 |
| F-INB-07 | Lire la **référence de la pub d'origine** (Click-to-WhatsApp) et l'associer à un produit | P0 |

### 7.2 Agent IA

| ID | Exigence | Priorité |
|---|---|---|
| F-IA-01 | Répondre dans la même langue et la même écriture que le client | P0 |
| F-IA-02 | **Un seul message court et complet** par tour, ton neutre, emojis légers. Les messages du client envoyés à la suite sont regroupés avant de répondre | P0 |
| F-IA-03 | Ne répondre qu'à partir des données du vendeur ; prix, stock et tarifs **uniquement via des outils** | P0 |
| F-IA-04 | Refuser poliment les sujets hors contexte (exigence de Meta et protection de la marque) | P0 |
| F-IA-05 | Envoyer la **photo de la variante** demandée, et la **vidéo** si le client hésite | P0 |
| F-IA-06 | Reconnaître un produit à partir d'une photo ou d'une capture envoyée par le client | P1 |
| F-IA-07 | Reconnaître le produit à partir de la pub d'origine | P0 |
| F-IA-08 | **Pas de négociation** dans le MVP ; seules les offres de pack configurées sont proposées | P0 |
| F-IA-09 | Négociation encadrée par un plafond de remise par produit | P2 |
| F-IA-10 | Comprendre une localisation WhatsApp envoyée par le client | P1 |
| F-IA-11 | Gérer plusieurs produits et packs dans une même commande | P0 |
| F-IA-12 | Répondre 24h/24 | P0 |
| F-IA-13 | **Contrôle avant envoi** par le serveur : phrases interdites, montants qui correspondent au catalogue, au tableau des villes et aux offres. Une réponse non conforme est régénérée ou envoyée en escalade | P0 |
| F-IA-14 | Questions sur la qualité : réponse **uniquement** à partir de la fiche « Qualité et garantie » | P0 |

### 7.3 Vocal

| ID | Exigence | Priorité |
|---|---|---|
| F-VOC-01 | Transcrire les vocaux du client | P0 |
| F-VOC-02 | Afficher la transcription à côté du vocal dans l'inbox | P0 |
| F-VOC-03 | Transcription incertaine : demander au client de répéter ou d'écrire | P0 |
| F-VOC-04 | Réponse vocale (synthèse), activable seulement après validation de la qualité en Darija | P2 |

### 7.4 Catalogue, stock et offres

| ID | Exigence | Priorité |
|---|---|---|
| F-CAT-01 | Produits : nom, description, prix, noms alternatifs (« 3e9d », « collier », « sansla »…), points forts | P0 |
| F-CAT-02 | Variantes : **couleur**, **taille de bague**, **longueur de chaîne**, avec un stock par variante | P0 |
| F-CAT-03 | **Photo réelle obligatoire par variante**, vidéo portée par produit | P0 |
| F-CAT-04 | **Packs et parures** (ensemble de produits à un prix défini) | P0 |
| F-CAT-05 | **Offres** configurables (ex. « 2 pièces = livraison gratuite », « la 2e à -50 % »), avec dates de validité | P0 |
| F-CAT-06 | Variante en rupture : jamais vendue ; l'IA propose une alternative disponible | P0 |
| F-CAT-07 | Stock décrémenté à la validation, réincrémenté en cas d'annulation ou de retour | P1 |
| F-CAT-08 | Prix d'achat par produit, pour le bénéfice réel | P1 |
| F-CAT-09 | Import depuis Google Sheets, YouCan ou Shopify | P2 |

### 7.5 Règles business et réglages

| ID | Exigence | Priorité |
|---|---|---|
| F-REG-01 | **Tableau des villes** : nom, variantes d'écriture, tarif, délai, desservie oui/non ; ajout et modification d'une ville. Données initiales : **Agadir, 19 DH** | P0 |
| F-REG-02 | **Fiche « Qualité et garantie »** (texte libre, seule source des réponses sur la qualité) | P0 |
| F-REG-03 | **Liste de phrases interdites** (ex. « or massif », « ne noircit jamais », « garanti à vie »), contrôlée par le serveur | P0 |
| F-REG-04 | **Politique d'échange et de retour** : aucune promesse de l'IA ; envoi vers « À traiter par l'humain » | P0 |
| F-REG-05 | Mention **« ouverture du colis autorisée »** dans le récapitulatif (activable) | P0 |
| F-REG-06 | **Nom de la boutique** et **ton de l'agent** (emojis oui/non, style) modifiables | P0 |
| F-REG-07 | **Horaires calmes** réglables (par défaut 23h–8h) | P0 |
| F-REG-08 | **Délai avant secours WhatsApp** pour les escalades (par défaut 15 min) | P0 |
| F-REG-09 | Règles libres en texte | P0 |
| F-REG-10 | Bouton global « mettre l'IA en pause » | P0 |

### 7.6 Escalade et apprentissage

| ID | Exigence | Priorité |
|---|---|---|
| F-ESC-01 | L'IA ne sait pas : elle prévient le client (« je vérifie et je reviens vers vous ») au lieu d'inventer | P0 |
| F-ESC-02 | **Notification push** au vendeur : question, client, résumé de la conversation, bouton « Répondre » | P0 |
| F-ESC-03 | Secours WhatsApp si pas de réponse après le délai réglable (hors horaires calmes) | P1 |
| F-ESC-04 | Réponse du vendeur **transmise au client**, adaptée à sa langue et à son style | P0 |
| F-ESC-05 | Choix **« retenir pour tous »** ou **« cas particulier »** ; seules les réponses générales vont dans la base de connaissances | P0 |
| F-ESC-06 | Page « Ce que l'IA a appris » : voir, modifier, supprimer | P0 |
| F-ESC-07 | Escalade aussi pour : échange, retour, réclamation, client en colère, ville inconnue, réponse refusée par le contrôle F-IA-13 | P0 |
| F-ESC-08 | Pendant les horaires calmes, le client est prévenu que la réponse arrivera le matin | P0 |

### 7.7 Reprise en main humaine

| ID | Exigence | Priorité |
|---|---|---|
| F-HUM-01 | Prendre la main sur une conversation (l'IA se met en pause pour ce client) | P0 |
| F-HUM-02 | Rendre la main à l'IA | P0 |
| F-HUM-03 | File **« À traiter par l'humain »** (échanges, retours, réclamations) | P0 |

### 7.8 Commandes

| ID | Exigence | Priorité |
|---|---|---|
| F-CMD-01 | Collecter : nom, téléphone, ville, adresse, produits, variantes, quantités | P0 |
| F-CMD-02 | Valider le téléphone : 10 chiffres commençant par 06 ou 07, ou +212 6 / +212 7 ; normaliser | P0 |
| F-CMD-03 | Reconnaître la ville grâce aux variantes d'écriture du tableau | P0 |
| F-CMD-04 | **Un message récapitulatif** complet et une **confirmation explicite** du client | P0 |
| F-CMD-05 | Commande confirmée par le client → statut **À valider** | P0 |
| F-CMD-06 | **Validation par le vendeur en un geste** (application ou web), puis message de confirmation au client | P0 |
| F-CMD-07 | Création et modification manuelles d'une commande | P0 |
| F-CMD-08 | Doublons, historique client, liste noire | P1 |

### 7.9 Kanban

```
Nouvelle ─► À valider ─► Confirmée ─► Expédiée ─► Livrée ─► Payée
   │            │             │            │
   │            │             │            ├─► Reportée
   │            │             │            └─► Refusée / Retournée
   │            └─────────────┴─► Annulée
   └─► Injoignable
```

| ID | Exigence | Priorité |
|---|---|---|
| F-KAN-01 | Tableau Kanban avec ces statuts | P0 |
| F-KAN-02 | Statuts mis à jour par l'IA (Nouvelle, À valider) et par le vendeur (glisser-déposer) | P0 |
| F-KAN-03 | Carte : client, produits, total, ville, pub d'origine, date, lien vers la conversation | P0 |
| F-KAN-04 | Historique de chaque commande (qui, quoi, quand) | P0 |
| F-KAN-05 | Statuts mis à jour par l'API du livreur | P1 |

### 7.10 Livraison

| ID | Exigence | Priorité |
|---|---|---|
| F-LIV-01 | Liste des livreurs (nom, téléphone, villes) | P0 |
| F-LIV-02 | Assigner un livreur à une commande | P0 |
| F-LIV-03 | **Export** (CSV / Excel) des commandes confirmées | P0 |
| F-LIV-04 | Intégration API du livreur choisi | P1 |
| F-LIV-05 | Étiquettes, scan des colis, page publique de suivi | P2 |

### 7.11 Notifications au client

| ID | Exigence | Priorité |
|---|---|---|
| F-NOT-01 | Confirmation après validation du vendeur : récapitulatif et montant total | P0 |
| F-NOT-02 | Expédition : nom et téléphone du livreur, suivi | P1 |
| F-NOT-03 | Re-confirmation la veille de l'expédition, relances, passage en « Injoignable » | P1 |

### 7.12 Coûts

| ID | Exigence | Priorité |
|---|---|---|
| F-COST-01 | Enregistrer le **coût réel** de chaque message WhatsApp (catégorie, gratuit ou payant, d'après les webhooks de statut) et de chaque appel IA | P0 |
| F-COST-02 | Tableau de bord des coûts : par jour, par conversation, par commande ; part des conversations gratuites | P1 |
| F-COST-03 | Budget mensuel et alerte à 80 % | P1 |

### 7.13 Statistiques et marketing

| ID | Exigence | Priorité |
|---|---|---|
| F-STA-01 | KPI du §3.2 par jour, semaine, mois | P1 |
| F-STA-02 | Rapport qualité de l'IA : résolution automatique, questions non résolues, réponses corrigées | P1 |
| F-STA-03 | Bénéfice réel par produit et par pub | P2 |
| F-MKT-01 | Envoi des événements « commande validée » et « livrée » à Meta (Conversions API) | P2 |

### 7.14 Test et qualité de l'agent

| ID | Exigence | Priorité |
|---|---|---|
| F-SET-01 | **Bac à sable** : discuter avec l'agent dans le dashboard sans client réel | P0 |
| F-SET-02 | **Jeu de test** (60 à 80 scénarios) lancé automatiquement pour comparer les modèles et vérifier chaque modification | P0 |
| F-SET-03 | Journal des actions de l'IA (outil appelé, commande créée, escalade, réponse refusée) | P0 |

---

## 8. Exigences non fonctionnelles

| ID | Catégorie | Exigence |
|---|---|---|
| NF-01 | Performance | Réponse texte en moins de 10 s (après le regroupement des messages) ; réponse à un vocal en moins de 20 s |
| NF-02 | Fiabilité | Aucun message perdu (file d'attente, nouvelles tentatives) ; chaque webhook traité une seule fois |
| NF-03 | Sécurité | Signature des webhooks Meta vérifiée ; clés API côté serveur uniquement, dans un `.env` exclu de git |
| NF-04 | Données personnelles | Loi marocaine 09-08 (CNDP) : finalité, durée de conservation, suppression sur demande |
| NF-05 | Coûts | Limite de dépense OpenAI de 5 $ pendant le développement |
| NF-06 | Multi-boutiques | `shop_id` sur les tables principales, sans autre travail SaaS |
| NF-07 | Plateformes | Une seule application Flutter : web (dashboard), Android et iOS |
| NF-08 | Langue | Interface en français, structure de traduction prête (arabe RTL plus tard) |

---

## 9. Contraintes des plateformes

### 9.1 WhatsApp (Meta WhatsApp Cloud API)

- **Numéro de test** gratuit fourni par Meta pour le développement (il peut écrire à quelques numéros de test, sans vérification de l'entreprise).
- Passage en production : compte Meta Business **vérifié** (statut auto-entrepreneur), nouveau numéro dédié, nom d'affichage approuvé.
- **Fenêtre de 24 heures** : réponse libre pendant 24 h après le dernier message du client ; ensuite, uniquement des **templates validés par Meta**.
- **Tarifs Maroc officiels (depuis le 1er octobre 2026)** :

| Catégorie | Prix par message |
|---|---|
| Service (réponse dans la fenêtre de 24 h) | 0,0230 $ après **1 000 gratuits par mois et par numéro** |
| Utility (confirmation, expédition) | 0,0230 $ |
| Authentification | 0,0230 $ |
| Marketing | 0,0414 $ |

- **Fenêtre gratuite des pubs Click-to-WhatsApp** : si le client arrive par une pub Click-to-WhatsApp **sur mobile** et qu'on répond dans les 24 h, **tous les messages sont gratuits** pendant une fenêtre qui peut aller jusqu'à **7 jours**.
- Les assistants IA « généralistes » sont interdits sur l'API WhatsApp Business ; un agent de vente limité au catalogue est autorisé.
- **Ne jamais utiliser** de solutions non officielles (Baileys, WhatsApp Web automatisé).

### 9.2 Fournisseur IA

- Compte API OpenAI du vendeur (crédit déjà disponible), limite de 5 $ pendant le développement.
- Modèles candidats et prix officiels (par million de tokens) :

| Modèle | Entrée | Entrée en cache | Sortie |
|---|---|---|---|
| gpt-6-luna | 0,10 $ | 0,01 $ | 0,50 $ |
| gpt-4o-mini | 0,15 $ | 0,075 $ | 0,60 $ |
| gpt-4.1-nano | 0,10 $ | 0,025 $ | 0,40 $ |
| gpt-5-mini (modèle de raisonnement) | 0,25 $ | 0,025 $ | 2,00 $ |

- Transcription : gpt-4o-mini-transcribe à 0,003 $ par minute.

---

## 10. Estimation des coûts (production, 100 nouveaux clients par jour)

**Hypothèses :** 3 000 conversations par mois · 30 % de conversion (≈ 900 commandes) · 8 messages de l'IA par conversation · ≈ 30 s de vocal par conversation · ≈ 4 500 tokens par réponse, dont 3 000 en cache · ≈ 1,5 appel au modèle par message · 2 templates utility par commande hors fenêtre gratuite.

| Poste | Réaliste (85 % via Click-to-WhatsApp) | Pire cas (aucune fenêtre gratuite) |
|---|---|---|
| IA texte (gpt-4o-mini) | ≈ 20 $ | ≈ 20 $ |
| Transcription | ≈ 5 $ | ≈ 5 $ |
| WhatsApp : conversations | ≈ 60 $ | ≈ 530 $ |
| WhatsApp : templates de suivi | ≈ 40 $ | ≈ 40 $ |
| Hébergement (estimation, voir l'étude technique) | ≈ 30 $ | ≈ 30 $ |
| **Total par mois** | **≈ 155 $ (≈ 1 500 DH)** | **≈ 625 $ (≈ 6 000 DH)** |
| **Par commande** | **≈ 1,7 DH** | **≈ 6,7 DH** |

**Pendant le développement :** quasiment gratuit (numéro de test Meta, offres gratuites, quelques centimes d'IA).

**Conclusion :** l'IA coûte peu. Ce qui décide la facture, c'est la part de clients qui arrivent par une pub Click-to-WhatsApp, et le nombre de messages envoyés.

---

## 11. Modèle de données (simplifié)

Toutes les tables principales ont une colonne `shop_id`.

| Entité | Champs principaux |
|---|---|
| **Shop** | nom, ton de l'agent, horaires calmes, délai de secours WhatsApp, fiche qualité, ouverture du colis oui/non, IA en pause oui/non |
| **Product** | nom, description, noms alternatifs, points forts, prix, prix d'achat, vidéo, actif |
| **Variant** | product_id, couleur, taille de bague, longueur de chaîne, stock, photo (obligatoire) |
| **Pack** | nom, prix, liste de variantes ou de produits |
| **Offer** | type, conditions, avantage, dates |
| **City** | nom, variantes d'écriture, tarif, délai, desservie |
| **BannedPhrase** | texte, langue |
| **AdMapping** | identifiant de la pub, product_id |
| **Customer** | nom, téléphone normalisé, identifiant WhatsApp, ville, notes |
| **Conversation** | customer_id, mode (IA / humain / à traiter), pub d'origine, fenêtre gratuite jusqu'à |
| **Message** | conversation_id, direction, type, contenu, transcription, identifiant WhatsApp, coût, catégorie Meta |
| **Order** | customer_id, statut, ville, adresse, frais de livraison, total, livreur |
| **OrderItem** | order_id, variant_id ou pack_id, quantité, prix unitaire |
| **OrderEvent** | order_id, ancien statut, nouveau statut, auteur, date |
| **Courier** | nom, téléphone, villes |
| **Escalation** | conversation_id, raison, question, réponse du vendeur, portée (générale / particulière), statut |
| **KnowledgeEntry** | question, réponse, embedding, source, actif |
| **AiRun** | conversation_id, modèle, tokens, coût, outils appelés, résultat du contrôle |

---

## 12. Risques et mesures

| Risque | Mesure |
|---|---|
| L'IA invente un prix, un tarif ou une promesse sur la qualité | Outils, contrôle avant envoi (F-IA-13), phrases interdites, fiche qualité |
| Mauvaise compréhension de la Darija (surtout en Arabizi) | Benchmark sur le jeu de test ; escalade si doute |
| Coût WhatsApp plus élevé que prévu | Pubs Click-to-WhatsApp, regroupement des messages, suivi du coût réel (F-COST-01) |
| Vérification Meta lente | Développement sur le numéro de test ; statut auto-entrepreneur lancé tout de suite |
| L'IA apprend une mauvaise information | Choix « général / particulier » et page d'édition |
| Mauvais tarif pour une ville | Escalade pour toute ville absente du tableau |
| Bannissement du numéro | API officielle uniquement, pas de messages non sollicités |
| Concurrents (Replyk, eGrow) | Usage personnel d'abord ; différenciation par l'apprentissage, la maîtrise des coûts et la simplicité |

---

## 13. Roadmap

### Étape 0 — Préparation (en parallèle)
- Demande du statut auto-entrepreneur ; vérifier l'existence d'un compte Meta Business.
- Créer l'application Meta et récupérer le numéro de test WhatsApp.
- Photos réelles par variante et vidéos portées.
- **Étude technique** ([technical-study.md](../02-architecture/technical-study.md)).

### Étape 1 — Agent IA et benchmark
- Jeu de 60 à 80 scénarios (relu par le vendeur).
- Agent avec outils, contrôle avant envoi, fiche qualité, tableau des villes (Agadir).
- Comparaison des modèles sur le jeu de test (qualité, coût, rapidité).

### Étape 2 — MVP WhatsApp
- Webhooks WhatsApp, file d'attente, regroupement des messages, transcription.
- Application Flutter : inbox, catalogue, villes, réglages, Kanban, validation des commandes, bac à sable.
- Escalade par notification push, transmission au client, apprentissage.
- Suivi du coût réel.
- Toutes les exigences **P0**.

### Étape 3 — Mise en production
- Vérification Meta, nouveau numéro, templates utility validés.
- Choix du livreur, export puis intégration API.
- Relances, re-confirmation, notifications d'expédition, tableau de bord des coûts.

### Étape 4 — Croissance
- Instagram et Messenger, réponses aux commentaires.
- Statistiques, bénéfice réel, Conversions API.
- Réponse vocale (si la qualité est validée), négociation encadrée.

---

## 14. Questions encore ouvertes

1. Choix du **livreur** (et de son API).
2. Contenu exact de la **fiche « Qualité et garantie »** et de la liste de phrases interdites (à rédiger par le vendeur).
3. **Nom de la boutique** (modifiable dans les réglages).
4. Choix techniques : framework, base de données, hébergement → [technical-study.md](../02-architecture/technical-study.md).

---

## Annexe — Historique

| Version | Date | Changements |
|---|---|---|
| 1.0 | 20/10/2026 | Première version à partir de la description initiale |
| 2.0 | 20/10/2026 | Décisions de la session de questions ; bijoux fantaisie ; MVP WhatsApp ; Flutter ; statut « À valider » ; tarifs par ville ; tarifs officiels Meta et OpenAI ; estimation des coûts ; nouvelles exigences issues de l'analyse concurrentielle |
