# Analyse de la Concurrence — Plateformes IA pour le COD au Maroc

> Version 1.0 — 20 octobre 2026
> Concurrents analysés : **Replyk**, **eGrow**, **Yanmo**, **Babliy**
> Document lié : [project-specification.md](project-specification.md)

---

## 1. Résumé

| | Replyk | eGrow | Yanmo | Babliy |
|---|---|---|---|---|
| **Type** | Agent de vente IA + opérations COD | CRM COD très complet (« tout-en-un ») | Inbox WhatsApp + gestion des commandes COD | **A pivoté** : vend maintenant des agents IA marketing |
| **Agent IA (LLM)** | Oui, au centre du produit | Oui, une fonction parmi beaucoup d'autres | **Non** (chatbots à scénarios) | N'est plus le produit |
| **Canaux** | WhatsApp, Instagram, Messenger | WhatsApp, Instagram, Facebook, TikTok, e-mail | WhatsApp uniquement | — |
| **Prix d'entrée** | 29 $/mois + IA au message | 59 $/mois + IA au message | 39 $/mois | 50 $/mois (autre produit) |
| **Menace pour nous** | **Élevée** (même idée, déjà en ligne) | **Élevée** (très complet, nombreuses intégrations) | Moyenne (pas d'IA) | Faible (a quitté le marché) |

**Les 5 conclusions principales :**

1. **L'idée est validée, mais le marché est déjà occupé.** Replyk et eGrow proposent déjà un agent IA en Darija avec les livreurs marocains. Faire « la même chose » ne suffit pas.
2. **Aucun concurrent ne documente une boucle d'apprentissage** du type : l'IA ne sait pas → elle demande au vendeur sur WhatsApp → la réponse est envoyée au client → l'IA la retient. C'est notre **différenciation principale**.
3. **Aucun ne documente de réponses vocales en Darija** (synthèse vocale). Ils comprennent les vocaux, mais répondent en texte. C'est un deuxième différenciateur, à condition que la qualité de la voix soit bonne.
4. **Le coût caché, ce sont les messages WhatsApp.** Depuis le **1er octobre 2026**, Meta fait payer les réponses (au-delà de 1 000 messages gratuits par mois et par numéro). Un agent IA qui envoie beaucoup de petits messages peut coûter plus cher en frais Meta que l'abonnement lui-même. Optimiser ce coût est un avantage concurrentiel réel.
5. **Babliy a abandonné l'agent WhatsApp Darija** pour faire autre chose. Leçon : la technique ne suffit pas, il faut des clients. Notre avantage est d'être **notre propre premier client** (on vend déjà en COD).

---

## 2. Méthode et limites

- Sources : sites officiels des concurrents, pages Product Hunt et Hunted, documentation officielle Meta, consultés le 20 octobre 2026.
- **La plupart des informations viennent des concurrents eux-mêmes** (marketing). Je n'ai trouvé **aucun avis client indépendant** (Trustpilot, Reddit, Product Hunt : zéro avis). Les fonctionnalités annoncées ne sont donc **pas vérifiées**.
- La page « eGrow vs Yanmo » est écrite par eGrow : son jugement sur Yanmo est forcément orienté.
- Recommandation : **créer un compte d'essai** chez Replyk et eGrow (ou payer un mois) et tester avec de vraies conversations en Darija avant de figer nos choix.

---

## 3. Fiches concurrents

### 3.1 Replyk — le concurrent le plus direct

**Positionnement :** agent de vente IA autonome pour les vendeurs COD, marché principal le Maroc. Société : VERSAAS LLC, « Meta Tech Provider » vérifié. Lancé sur Product Hunt en 2026 (1 vote, 0 avis).

**Ce qu'ils annoncent :**
- Inbox unique : WhatsApp, Instagram, Messenger. Connexion par Meta Embedded Signup (numéro existant possible).
- IA en plus de 50 langues, dont Darija, arabe, français et anglais. Comprend le **texte, les vocaux et les photos**.
- Prend les commandes, répond aux questions, gère les objections, **négocie**, recommande des produits.
- **Plusieurs « personnalités »** d'agent au choix.
- **4 niveaux d'auto-vérification** (Solo, Glance, Sweep, Tribunal) : à partir d'un certain niveau, des sous-agents vérifient les réponses et les commandes. Plus de vérification = plus de coût.
- Tâches programmées : relances, rappels, messages promotionnels.
- Reprise en main humaine et **Playground** (bac à sable) pour tester l'agent.
- Plus de 20 statuts de commande, correspondance automatique de la ville avec la liste du livreur, envoi automatique au livreur, rapprochement des paiements.
- **15 livreurs marocains** intégrés : Ameex, Aramex Maroc, ASAP Delivery, Atlas Livraison, Chrono Diali, Coliix, DigyLog, ForceLog, Infinidis, Kargo Express, Olivraison, OzonExpress, Quick Livraison, Sendit, Sonicod.
- Application **Android** : expédition en masse, impression d'étiquettes en Bluetooth, scan des colis. **Pas encore d'application iPhone.**
- Boutiques : Shopify, WooCommerce, YouCan, LightFunnels, Google Sheets.
- Suivi des conversions : Meta Conversions API, TikTok Events API, GA4.
- Campagnes de diffusion WhatsApp, upsells, bundles, multi-boutiques (Pro et plus), 5 rôles d'équipe.

**Prix :** Basic 29 $/mois · Pro 89 $/mois · Enterprise 199 $/mois.
**En plus :** les réponses IA sont payées à l'usage depuis un portefeuille (environ 5 $ pour 1 000 réponses selon leur site), plus des frais par commande, plus les frais Meta.
**Pas d'essai gratuit** : le premier mois est transformé en crédit dans le portefeuille.

**Forces :**
- Produit centré sur l'IA, très proche de notre vision.
- Couverture des livreurs marocains déjà très large.
- Bonne idée de vérification par sous-agents pour éviter les erreurs.
- Application mobile pour la logistique (scan, étiquettes).

**Faiblesses et erreurs à ne pas reproduire :**
- **Coût imprévisible** : abonnement + IA au message + frais par commande + frais Meta. Le vendeur ne sait pas combien il paiera à la fin du mois.
- **Pas d'essai gratuit**, et un remboursement qui déduit le crédit déjà utilisé : ça freine les vendeurs qui débutent.
- Aucune information publique sur ce que fait l'IA quand elle **ne sait pas** répondre, à part la reprise en main humaine.
- **Négociation sans limites documentées** : risque de remises non voulues.
- 20+ statuts : puissant, mais lourd pour un petit vendeur.
- Pas d'application iPhone.
- Produit très récent, **sans aucune preuve publique** (avis, chiffres vérifiés).

---

### 3.2 eGrow — le « tout-en-un » très complet

**Positionnement :** CRM commercial multicanal pour le COD, « Meta Business Partner ». Revendique plus de 200 entreprises clientes et 70 à 95 intégrations. Publie énormément de contenu sur le COD au Maroc (blog, comparatifs).

**Ce qu'ils annoncent :**
- Inbox : WhatsApp, Instagram, Facebook, TikTok, e-mail, chat sur site web.
- **Agent IA** basé sur le catalogue, les prix, les politiques de livraison et la FAQ, en 14 langues. Comprend les **vocaux**. Prend et confirme les commandes, récupère les paniers abandonnés, transfère à un humain.
- **Agent IA « back-office »** autonome avec 16 modèles au choix (GPT, Claude, Gemini).
- **Centre d'appels intégré** : files d'appels, rappel automatique, enregistrement des appels, softphone dans le navigateur (Growth+), **appels WhatsApp répondus par l'IA** (Advanced+).
- Logistique : centre de retours et d'échanges, règles de rupture de stock, **rapprochement des paiements COD**, étiquettes, page publique de suivi, correction des villes.
- Marketing : campagnes WhatsApp/e-mail/Instagram, relance des paniers abandonnés, upsell, moteur de remises.
- **Score de risque client**, détection et fusion des doublons.
- Équipe : rôles, présence, congés, commissions, dépenses, chat interne, performance des agents, enregistrement d'écran.
- Boutiques : Shopify, WooCommerce, YouCan, PrestaShop. Plus de 55 livreurs, API, webhooks, **serveur MCP**, applications iOS et Android.

**Prix :** Starter 59 $ · Growth 99 $ · Advanced 199 $ · Business sur devis.
**En plus :** IA de 0,005 à 0,03 $ par réponse, crédits d'automatisation, messages de campagne, frais Meta et frais de livraison refacturés. **Pas d'essai gratuit** (garantie de remboursement de 7 jours).

**Forces :**
- Le plus complet du marché : il couvre tout le cycle, de la pub à l'argent reçu.
- Gère des cas que la plupart oublient : retours, échanges, réconciliation, score de risque.
- Centre d'appels : la confirmation par téléphone reste très utilisée au Maroc.
- Excellente stratégie de contenu (SEO) qui attire les vendeurs.

**Faiblesses et erreurs à ne pas reproduire :**
- **Trop de fonctionnalités** : RH, congés, point de vente, enregistrement d'écran… Un vendeur seul ou une petite équipe se perd dans l'interface.
- **L'IA n'est qu'une fonction parmi d'autres**, facturée en plus de l'abonnement, avec un prix par réponse qui peut aller jusqu'à 0,03 $.
- Prix d'entrée plus élevé (59 $) et limites sur tout (commandes, crédits, numéros, livreurs).
- Aucune information sur l'apprentissage à partir des réponses du vendeur.
- Comparatifs écrits par eux-mêmes : pas de preuve indépendante de la qualité de l'IA.

---

### 3.3 Yanmo — la gestion COD sans IA

**Positionnement :** plateforme COD centrée sur WhatsApp, pensée pour le marché marocain (domaine .ma, interface en arabe, français et anglais).

**Ce qu'ils annoncent :**
- Inbox WhatsApp (API officielle), **chatbots à scénarios** (pas d'IA générative), réponses automatiques par templates.
- Templates déclenchés par statut (Confirmée, Pas de réponse, Annulée).
- **Envoi de vocaux** depuis la plateforme.
- Gestion des commandes, envoi automatique au livreur, organisation du centre d'appels.
- Stock, meilleures ventes, alertes de stock bas.
- Tableau de bord : taux de livraison, performance des agents.

**Prix :** Starter 39 $ (essai de 14 jours à 1 $) · Growth 69 $ · Professional 149 $.
Limites claires : nombre de commandes, membres d'équipe, automatisations, numéros WhatsApp, livreurs. Dépassements facturés à l'unité (0,05 $ par commande, 5 $ par membre, 5 $ pour 1 000 messages automatiques).

**Forces :**
- **Prix simple et prévisible**, avec un essai presque gratuit.
- Pensé pour le Maroc, simple à comprendre.
- Templates par statut : bonne idée pour automatiser le suivi sans IA.

**Faiblesses et erreurs à ne pas reproduire :**
- **Pas d'IA** : les chatbots à scénarios cassent dès que le client écrit hors script, ce qui arrive constamment en Darija.
- **WhatsApp seulement** : pas d'Instagram, de Facebook ni de TikTok.
- Selon eGrow (source orientée) : la réconciliation des retours et des paiements se fait en dehors de l'outil.

---

### 3.4 Babliy — un concurrent qui a pivoté

**Ce qu'ils proposaient (Product Hunt) :** « agent IA qui vend sur WhatsApp en Darija, 24h/24 ». Catalogue, confirmation des commandes, reprise en main humaine, mode « Copilot » pour tester l'agent, installation en 5 minutes. Le fondateur expliquait que les outils génériques ne gèrent ni les vocaux en Darija ni les flux COD.

**Ce qu'ils proposent aujourd'hui (babliy.ai, vérifié le 20/10/2026) :** des « employés IA » pour le **marketing** (stratégie, design, SEO, prospection, publicités). L'agent WhatsApp Darija n'apparaît plus sur le site.

**Leçons à retenir :**
- Le lancement de l'agent WhatsApp n'a eu **aucune traction visible** (0 vote, 1 seul commentaire, celui du fondateur).
- Hypothèse probable : difficile de se faire une place face à Replyk et eGrow sans canal de distribution ni preuve de résultats.
- **Pour nous :** commencer par notre propre business, mesurer de vrais résultats (taux de confirmation, taux de retour, coût par commande), puis seulement ensuite penser à vendre la plateforme.

---

### 3.5 Autres acteurs repérés (non analysés en détail)

Pendant la recherche, d'autres solutions marocaines sont apparues : **UpConfirm** (confirmation COD automatique sur WhatsApp, Darija), **Dysteme / AIOD** (agent IA WhatsApp, mise en place à partir de 2 800 DH + 300 DH/mois), **CodFlow**, **Micro COD Manager**. Le marché est **encombré** : ça confirme qu'il faut une vraie différence.

---

## 4. Le coût caché : les messages WhatsApp

D'après la **documentation officielle de Meta** :

- **Jusqu'au 30 septembre 2026**, les réponses dans la fenêtre de 24 heures (messages « service ») étaient gratuites.
- **Depuis le 1er octobre 2026**, chaque numéro a **1 000 messages service gratuits par mois**. Au-delà, ils sont **payants**. Les templates « utility » envoyés dans une fenêtre ouverte deviennent aussi payants.
- Le **Maroc a maintenant ses propres tarifs** (il sort de la zone « Reste de l'Afrique »), en **hausse** pour le marketing, l'utility et l'authentification.
- **Exception très importante — Free Entry Point :** quand un client arrive par une **pub Click-to-WhatsApp**, une fenêtre s'ouvre, qui peut durer **jusqu'à 7 jours**, pendant laquelle **tous les messages sont gratuits**.

Ordre de grandeur, selon un article marocain (digitgrow.com, à vérifier sur la grille officielle de Meta) : environ **0,023 $ (≈ 0,23 DH)** par message service ou utility, et environ **0,041 $ (≈ 0,41 DH)** par message marketing.

**Exemple :** 1 000 conversations par mois × 15 messages envoyés par l'IA = 15 000 messages.
Moins les 1 000 gratuits = 14 000 × 0,023 $ ≈ **320 $ par mois de frais Meta**. C'est plus que l'abonnement de n'importe quel concurrent.

**Ce que ça veut dire pour nous :**
1. L'IA doit **regrouper ses réponses** : un seul message court et complet plutôt que trois petits messages à la suite.
2. Il faut **pousser les pubs Click-to-WhatsApp** pour profiter de la fenêtre gratuite (jusqu'à 7 jours).
3. Il faut **suivre ce coût dans le dashboard** (par conversation, par commande) et alerter avant de dépasser un budget.
4. Aucun concurrent ne met en avant cette optimisation : c'est un **argument fort**.

> Autre règle Meta à respecter : les assistants IA « généralistes » ne sont pas autorisés sur l'API WhatsApp Business. Un agent de vente limité au catalogue du vendeur (notre cas) reste autorisé. Raison de plus pour que l'IA refuse les sujets hors contexte (F-IA-04).

---

## 5. Tableau comparatif des fonctionnalités

Légende : ✅ annoncé · ⚠️ partiel ou payant en plus · ❌ absent ou non mentionné · 🎯 notre objectif

| Fonctionnalité | Replyk | eGrow | Yanmo | **Nous** |
|---|---|---|---|---|
| **Canaux** | | | | |
| WhatsApp (API officielle) | ✅ | ✅ | ✅ | 🎯 |
| Instagram + Messenger | ✅ | ✅ | ❌ | 🎯 |
| TikTok | ❌ | ✅ | ❌ | 🎯 (plus tard) |
| Réponses aux commentaires des pubs | ❌ | ❌ | ❌ | 🎯 |
| **Agent IA** | | | | |
| IA générative basée sur le catalogue | ✅ | ✅ | ❌ | 🎯 |
| Darija arabe + Arabizi + FR + EN | ✅ | ✅ (14 langues) | ❌ | 🎯 |
| Comprend les vocaux | ✅ | ✅ | ❌ | 🎯 |
| **Répond en vocal (Darija)** | ❌ | ❌ | ⚠️ (vocaux envoyés à la main) | 🎯 **différenciateur** |
| Comprend les photos et captures | ✅ | ❌ | ❌ | 🎯 |
| Négociation | ✅ (sans limite documentée) | ⚠️ (moteur de remises) | ❌ | 🎯 **avec plafond par produit** |
| Personnalités / ton configurable | ✅ | ❌ | ❌ | 🎯 |
| Auto-vérification des réponses | ✅ (4 niveaux) | ❌ | ❌ | 🎯 |
| **Escalade vers le vendeur sur WhatsApp** | ❌ | ⚠️ (transfert à un humain) | ❌ | 🎯 **différenciateur** |
| **Réponse du vendeur transmise au client** | ❌ | ❌ | ❌ | 🎯 **différenciateur** |
| **Apprentissage à partir des réponses du vendeur** | ❌ | ❌ | ❌ | 🎯 **différenciateur** |
| Reprise en main humaine | ✅ | ✅ | ✅ | 🎯 |
| Bac à sable de test | ✅ | ✅ (copilot) | ❌ | 🎯 |
| **Optimisation du coût des messages WhatsApp** | ❌ | ❌ | ❌ | 🎯 **différenciateur** |
| **Commandes et COD** | | | | |
| Création et confirmation de commande par l'IA | ✅ | ✅ | ⚠️ (scénarios) | 🎯 |
| Variantes et stock | ✅ | ✅ | ✅ | 🎯 |
| Statuts COD complets (injoignable, reporté, retour…) | ✅ (20+) | ✅ | ✅ | 🎯 (simples par défaut, personnalisables) |
| Normalisation des villes | ✅ | ✅ | ❌ | 🎯 |
| Doublons, score de risque, liste noire | ❌ | ✅ | ❌ | 🎯 |
| Relances et re-confirmation | ✅ | ✅ | ✅ | 🎯 |
| Confirmation par appel téléphonique | ❌ | ✅ | ✅ | 🎯 (plus tard) |
| **Livraison et argent** | | | | |
| Intégration des livreurs marocains | ✅ (15) | ✅ (55+ au total) | ✅ | 🎯 |
| Étiquettes, scan des colis | ✅ | ✅ | ❌ | 🎯 |
| Page publique de suivi | ❌ | ✅ | ❌ | 🎯 |
| Rapprochement des paiements COD | ✅ | ✅ | ❌ | 🎯 |
| Bénéfice réel par produit (coût de la pub inclus) | ❌ | ⚠️ | ❌ | 🎯 **différenciateur** |
| **Marketing et pilotage** | | | | |
| Envoi des conversions à Meta / TikTok (CAPI) | ✅ | ✅ | ❌ | 🎯 |
| Campagnes WhatsApp | ✅ | ✅ | ⚠️ | 🎯 (plus tard) |
| Statistiques (confirmation, livraison, retours) | ✅ | ✅ | ✅ | 🎯 |
| **Produit** | | | | |
| Intégration Shopify / YouCan / WooCommerce | ✅ | ✅ | ❌ | 🎯 |
| Application mobile | ⚠️ (Android seul) | ✅ | ❌ | 🎯 (PWA d'abord) |
| Essai gratuit | ❌ | ❌ | ✅ (1 $) | 🎯 |
| **Prix prévisible, IA comprise** | ❌ | ❌ | ✅ (sans IA) | 🎯 **différenciateur** |

---

## 6. Leçons tirées des erreurs des concurrents

| # | Erreur observée | Chez qui | Ce qu'on fait à la place |
|---|---|---|---|
| 1 | **Prix imprévisible** : abonnement + IA au message + frais par commande + frais Meta | Replyk, eGrow | Afficher en direct le coût du mois (IA + Meta), avec budget, alertes et estimation avant de payer |
| 2 | **Trop de fonctionnalités** (RH, congés, point de vente…) qui rendent l'outil compliqué | eGrow | Interface simple par défaut ; les options avancées s'activent seulement si besoin |
| 3 | **Pas d'IA**, chatbots à scénarios qui cassent en Darija | Yanmo | IA générative avec outils contrôlés (prix et stock lus dans la base) |
| 4 | **Rien de documenté** quand l'IA ne sait pas | Tous | Boucle complète : escalade → réponse du vendeur → transmise au client → apprentissage validé |
| 5 | **Négociation sans plafond documenté** | Replyk | Remise maximale par produit, jamais dépassée (vérifiée côté serveur) |
| 6 | **Pas d'essai gratuit** | Replyk, eGrow | Mode démo gratuit sur ses propres produits, sans carte bancaire |
| 7 | **Aucune preuve publique** de la qualité de l'IA | Tous | Mesurer et publier nos propres chiffres (taux de résolution automatique, taux de confirmation) |
| 8 | **Lancement sans clients ni distribution**, puis pivot | Babliy | L'utiliser d'abord sur notre propre business, prouver les résultats, puis vendre |
| 9 | **Beaucoup de messages courts** sans tenir compte du nouveau prix Meta | Non mentionné par les concurrents | Regrouper les réponses, utiliser la fenêtre gratuite des pubs Click-to-WhatsApp, suivre le coût |
| 10 | **20+ statuts** dès le départ | Replyk | 8 statuts clairs par défaut (voir la spécification), possibilité d'en ajouter |
| 11 | **Pas d'application iPhone** | Replyk | Dashboard responsive installable sur le téléphone (PWA) dès le MVP, iOS et Android en même temps |

---

## 7. Liste complète des fonctionnalités pour une plateforme meilleure

Trois niveaux :
- **Parité** : ce que les concurrents ont déjà. Sans ça, on n'est pas crédible.
- **Différenciation** : ce qui nous rend meilleurs.
- **Plus tard** : utile, mais pas prioritaire.

Les identifiants (F-XXX) renvoient au cahier des charges ([project-specification.md](project-specification.md)). Les nouvelles exigences issues de cette analyse sont marquées **NOUVEAU**.

### 7.1 Parité (indispensable)

| Domaine | Fonctionnalité | Réf. |
|---|---|---|
| Canaux | Inbox WhatsApp (API officielle), puis Instagram et Messenger | F-INB-01, F-INB-02 |
| IA | Réponses basées sur le catalogue, multilingues, Darija arabe et latine | F-IA-01, F-IA-03 |
| IA | Compréhension des vocaux et des photos | F-VOC-01, F-IA-06 |
| IA | Reprise en main humaine, pause de l'IA | F-HUM-01 à 04 |
| IA | Bac à sable de test | F-SET-02 |
| Commandes | Création, récapitulatif et confirmation explicite | F-CMD-01, F-CMD-05 |
| Commandes | Variantes et stock en temps réel | F-CAT-02, F-CAT-05 |
| Commandes | Validation du téléphone, normalisation des villes | F-CMD-03, F-CMD-04 |
| Commandes | Statuts COD complets et Kanban | F-KAN-01 |
| Commandes | Relances et re-confirmation | F-REL-01, F-REL-02 |
| Livraison | Intégration API des principaux livreurs marocains (commencer par celui qu'on utilise) | F-LIV-03 |
| Livraison | Rapprochement des paiements COD | F-FIN-01 |
| Marketing | **NOUVEAU** — Envoi des événements « commande confirmée » et « commande livrée » à Meta et TikTok (Conversions API), pour que les pubs s'optimisent sur les ventes réelles et pas seulement sur les messages | F-MKT-01 |
| Boutique | **NOUVEAU** — Import des produits depuis Shopify / YouCan / WooCommerce / Google Sheets | F-INT-01 |
| Mobile | **NOUVEAU** — Dashboard installable sur le téléphone (PWA), avec notifications | F-MOB-01 |

### 7.2 Différenciation (ce qui nous rend meilleurs)

| # | Fonctionnalité | Pourquoi c'est mieux | Réf. |
|---|---|---|---|
| D1 | **Boucle d'apprentissage complète** : escalade vers le WhatsApp du vendeur → réponse transmise au client → le vendeur choisit « règle générale » ou « cas particulier » → l'IA retient | Personne ne le documente. L'IA s'améliore chaque semaine sans reconfigurer quoi que ce soit | F-ESC-01 à 08 |
| D2 | **Réponses vocales en Darija** (si la qualité est validée en Phase 1) | Les clients marocains envoient beaucoup de vocaux ; répondre en vocal paraît plus humain | F-VOC-02 |
| D3 | **NOUVEAU — Optimiseur de coût WhatsApp** : réponses regroupées, suivi du coût par conversation, détection des conversations venues d'une pub Click-to-WhatsApp (fenêtre gratuite), budget mensuel avec alerte | Depuis octobre 2026, c'est souvent le premier poste de dépense | F-COST-01 |
| D4 | **NOUVEAU — Prix tout compris et prévisible** (si la plateforme est vendue un jour) : abonnement avec un volume de réponses IA inclus, pas de portefeuille surprise | Répond à la plus grande faiblesse de Replyk et eGrow | Business |
| D5 | **Négociation encadrée** : remise maximale par produit, vérifiée côté serveur | Évite les remises non voulues | F-IA-08 |
| D6 | **Réponses aux commentaires des pubs** (« prix ? ») avec passage en message privé | Beaucoup de clients commentent au lieu d'écrire en privé | F-INB-04 |
| D7 | **NOUVEAU — Bénéfice réel par produit et par pub** : prix − coût produit − livraison − retours − coût pub − coût IA − frais Meta | Le vendeur sait enfin quel produit et quelle pub rapportent vraiment de l'argent | F-FIN-02, F-STA-03 |
| D8 | **NOUVEAU — Rapport qualité de l'IA** : % de conversations sans intervention, questions non résolues, réponses corrigées par le vendeur | Preuve concrète des résultats (ce qui manque à tous les concurrents) | F-STA-04, F-SET-03 |
| D9 | **NOUVEAU — Vérification avant envoi pour les actions sensibles** : un second contrôle (règles côté serveur, et un second passage IA si nécessaire) avant de créer une commande, d'accorder une remise ou de donner un prix | Reprend la bonne idée de Replyk, mais seulement là où c'est utile, pour limiter le coût | F-IA-13 |
| D10 | **Simplicité** : 8 statuts clairs, interface en français et en arabe, options avancées masquées par défaut | À l'opposé de la complexité d'eGrow | NF |
| D11 | **Score de risque client** : historique des refus, doublons, liste noire, numéro jamais vu | Réduit directement les retours, le vrai coût du COD | F-CMD-06 à 08 |

### 7.3 Plus tard

| Fonctionnalité | Réf. |
|---|---|
| TikTok (selon disponibilité de l'API au Maroc) | F-INB-03 |
| **NOUVEAU** — Confirmation par appel (softphone, puis appels WhatsApp répondus par l'IA) | F-CALL-01 |
| Campagnes WhatsApp vers des clients ayant donné leur accord (opt-in) | F-MKT-02 |
| **NOUVEAU** — Page publique de suivi de commande | F-LIV-06 |
| Étiquettes, scan des colis depuis le téléphone | F-LIV-05 |
| Upsell et bundles | F-IA-09 |
| Équipe multi-utilisateurs, puis multi-boutiques (SaaS) | NF-08 |

---

## 8. Notre positionnement

> **« Le vendeur virtuel qui parle Darija, apprend de vous et ne vous coûte pas de surprises. »**

| Axe | Replyk | eGrow | Yanmo | **Nous** |
|---|---|---|---|---|
| Intelligence | Forte | Moyenne à forte | Faible | **Forte et qui s'améliore toute seule** |
| Simplicité | Moyenne | Faible | Forte | **Forte** |
| Prix prévisible | Faible | Faible | Forte | **Forte** |
| Couverture logistique | Forte | Très forte | Moyenne | Moyenne au départ, puis forte |
| Preuve de résultats | Aucune publique | Contenu marketing | Aucune publique | **Nos propres chiffres réels** |

**Ce qu'on ne doit PAS essayer de faire au début :** égaler eGrow sur tout (RH, point de vente, 55 livreurs). On gagne sur l'**IA qui apprend**, la **simplicité** et le **coût maîtrisé**.

---

## 9. Recommandations et prochaines étapes

1. **Tester Replyk et eGrow** pendant 1 à 2 semaines sur de vraies conversations. Noter précisément où l'IA se trompe en Darija et ce qu'elle fait quand elle ne sait pas.
2. **Mettre à jour le cahier des charges** avec les nouvelles exigences de cette analyse (F-MKT-01, F-INT-01, F-MOB-01, F-COST-01, F-IA-13, F-CALL-01, F-LIV-06) et la nouvelle tarification WhatsApp.
3. **Démarrer la Phase 1** (prototype WhatsApp) en **mesurant dès le premier jour** : coût par conversation (IA + Meta), taux de résolution automatique, taux de confirmation.
4. **Utiliser les pubs Click-to-WhatsApp** pour le prototype, afin de profiter de la fenêtre de messages gratuits.
5. Décider plus tard (après 2 à 3 mois de résultats réels) si la plateforme reste personnelle ou devient un produit SaaS.

---

## 10. Sources

**Concurrents**
- [Replyk — site officiel](https://replyk.io)
- [Replyk — Product Hunt (avis)](https://www.producthunt.com/products/replyk/reviews)
- [Replyk — AI Sales Agent vs Chatbot](https://replyk.io/ai-sales-agent-vs-chatbot/)
- [Replyk — Centre d'aide](https://replyk.io/help/)
- [eGrow — Tarifs](https://www.egrow.com/en/pricing)
- [eGrow — Comparatif eGrow vs Yanmo](https://www.egrow.com/en/egrow-vs-yanmo) (rédigé par eGrow)
- [eGrow — Meilleur logiciel COD tout-en-un au Maroc](https://www.egrow.com/en/blog/best-all-in-one-cod-software-morocco-2026)
- [Yanmo — site officiel](https://yanmo.ma)
- [Babliy — site actuel](https://babliy.ai/)
- [Babliy — fiche Hunted (ancien produit WhatsApp)](https://www.hunted.space/product/babliy)
- [Babliy — Product Hunt](https://www.producthunt.com/p/babliy)

**Autres acteurs**
- [UpConfirm](https://upconfirm.com/en)
- [Dysteme / AIOD](https://dysteme.com/)
- [CodFlow](https://codflow.ma/)
- [Micro COD Manager](https://microcodmanager.com/)

**Tarification WhatsApp**
- [Meta — WhatsApp Business Platform Pricing (officiel)](https://developers.facebook.com/docs/whatsapp/pricing/)
- [Digitgrow — API WhatsApp Business au Maroc : prix réels et changement d'octobre 2026](https://digitgrow.com/blog/automatisation/2026-08-16-whatsapp-api-maroc-prix-acces/)
