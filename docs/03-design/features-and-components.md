# Fonctionnalités, Écrans et Composants — Base du System Design

> Version 1.0 — 20 octobre 2026
> Usage : ce fichier est joint au prompt [design-system-prompt.md](design-system-prompt.md) pour que Claude Design construise le system design, puis le prototype et la démo.
> Sources : [project-specification.md](../01-product/project-specification.md) · [architecture.md](../02-architecture/architecture.md)

---

## 1. Le produit en bref

Une application (web, Android, iOS) pour **le vendeur** d'une boutique de **bijoux fantaisie et plaqué or** qui vend en **paiement à la livraison (COD)** au Maroc.

Un **agent IA** répond aux clients sur WhatsApp, prend les commandes et escalade au vendeur quand il ne sait pas. Le vendeur utilise l'application pour **superviser** : répondre aux escalades, valider les commandes, gérer le catalogue, les villes et les réglages de l'agent.

**Le vendeur** est seul ou presque, travaille beaucoup **sur son téléphone**, souvent le soir, et doit pouvoir traiter une escalade ou valider une commande **en quelques secondes**.

**L'utilisateur final de la démo** : le vendeur. Les clients n'ont aucun accès à l'application.

---

## 2. Principes de conception

| # | Principe | Conséquence |
|---|---|---|
| 1 | **Mobile d'abord** | Toutes les actions fréquentes se font au pouce, sur un écran de téléphone. Le bureau étend la mise en page, il ne la remplace pas |
| 2 | **Une action, un geste** | Valider une commande, répondre à une escalade : un bouton principal clair, jamais enfoui dans un menu |
| 3 | **L'urgent d'abord** | Les escalades et les commandes « À valider » sont toujours visibles (pastille, bandeau) |
| 4 | **La confiance dans l'IA est visible** | On voit toujours qui parle (IA, vendeur, client), ce que l'IA a décidé et pourquoi |
| 5 | **Le coût est transparent** | Le coût du jour et du mois est visible sans chercher |
| 6 | **Français d'abord, arabe ensuite** | Textes en français ; mise en page prête pour l'arabe de droite à gauche (RTL) |
| 7 | **Simplicité** | 8 statuts de commande, peu de réglages visibles par défaut, options avancées repliées |

---

## 3. Liste des fonctionnalités

Priorité : **P0** = dans la démo et le MVP · **P1** = juste après · **P2** = plus tard.
Les identifiants renvoient au cahier des charges.

### 3.1 Conversations (Inbox)

| ID | Fonctionnalité | Prio |
|---|---|---|
| F-INB-01 | Liste des conversations WhatsApp en temps réel (texte, vocal, image, localisation) | P0 |
| F-INB-05 | Filtres : non lus, escalades en attente, « À traiter par l'humain », avec commande | P0 |
| F-INB-06 | Indicateur : conversation gérée par l'IA, par un humain, ou en attente | P0 |
| F-INB-07 | Afficher la pub d'origine (Click-to-WhatsApp) et le produit reconnu | P0 |
| F-VOC-02 | Vocal affiché avec sa transcription | P0 |
| F-HUM-01/02 | Prendre la main sur une conversation, rendre la main à l'IA | P0 |
| F-ESC-08 | Bandeau « Réponse prévue le matin » pendant les horaires calmes | P0 |

### 3.2 Escalades et apprentissage

| ID | Fonctionnalité | Prio |
|---|---|---|
| F-ESC-02 | Notification push d'escalade avec bouton « Répondre » | P0 |
| F-ESC-04 | Réponse du vendeur transmise au client (reformulée par l'IA) | P0 |
| F-ESC-05 | Choix « Retenir pour tous » ou « Cas particulier » | P0 |
| F-ESC-06 | Page « Ce que l'IA a appris » : voir, modifier, supprimer | P0 |
| F-ESC-07 | Raisons d'escalade : question inconnue, ville inconnue, échange, retour, réclamation, client en colère, réponse bloquée par le contrôle | P0 |
| F-HUM-03 | File « À traiter par l'humain » (échanges, retours, réclamations) | P0 |

### 3.3 Commandes

| ID | Fonctionnalité | Prio |
|---|---|---|
| F-CMD-04/05 | Commande confirmée par le client → statut **À valider** | P0 |
| F-CMD-06 | **Validation par le vendeur en un geste**, puis message de confirmation au client | P0 |
| F-CMD-07 | Création et modification manuelles d'une commande | P0 |
| F-KAN-01 | Kanban : Nouvelle → À valider → Confirmée → Expédiée → Livrée → Payée, plus Injoignable, Annulée, Reportée, Refusée/Retournée | P0 |
| F-KAN-03 | Carte de commande : client, produits, total, ville, pub d'origine, date, lien vers la conversation | P0 |
| F-KAN-04 | Historique de chaque commande (qui, quoi, quand) | P0 |
| F-LIV-03 | Export CSV / Excel des commandes confirmées | P0 |
| F-LIV-01/02 | Liste des livreurs, assignation à une commande | P0 |
| F-CMD-08 | Doublons, historique client, liste noire | P1 |

### 3.4 Catalogue

| ID | Fonctionnalité | Prio |
|---|---|---|
| F-CAT-01 | Fiche produit : nom, description, noms alternatifs, points forts, prix | P0 |
| F-CAT-02 | Variantes : couleur (doré, argenté, or rose…), taille de bague, longueur de chaîne ; stock par variante | P0 |
| F-CAT-03 | Photo réelle obligatoire par variante, vidéo portée par produit | P0 |
| F-CAT-04 | Packs et parures | P0 |
| F-CAT-05 | Offres (ex. « 2 pièces = livraison gratuite »), avec dates | P0 |
| F-CAT-06 | Rupture de stock visible et gérée | P0 |

### 3.5 Règles et réglages

| ID | Fonctionnalité | Prio |
|---|---|---|
| F-REG-01 | **Tableau des villes** : nom, variantes d'écriture, tarif, délai, desservie ; ajout d'une ville (départ : Agadir, 19 DH) | P0 |
| F-REG-02 | Fiche « Qualité et garantie » (seule source des réponses sur la qualité) | P0 |
| F-REG-03 | Liste de phrases interdites | P0 |
| F-REG-04 | Politique d'échange et de retour (aucune promesse de l'IA) | P0 |
| F-REG-05 | Mention « ouverture du colis autorisée » | P0 |
| F-REG-06 | Nom de la boutique, ton de l'agent, emojis oui/non | P0 |
| F-REG-07 | Horaires calmes (défaut 23h–8h) | P0 |
| F-REG-08 | Délai avant secours WhatsApp (défaut 15 min) | P0 |
| F-REG-10 | Bouton global « Mettre l'IA en pause » | P0 |

### 3.6 Test de l'agent

| ID | Fonctionnalité | Prio |
|---|---|---|
| F-SET-01 | **Bac à sable** : discuter avec l'agent sans client réel | P0 |
| F-SET-03 | Journal des actions de l'IA (outil appelé, commande créée, escalade, réponse bloquée) | P0 |

### 3.7 Coûts et statistiques

| ID | Fonctionnalité | Prio |
|---|---|---|
| F-COST-01/02 | Coût réel WhatsApp et IA : par jour, par conversation, par commande ; part des conversations gratuites (pubs Click-to-WhatsApp) | P1 (visible dans la démo) |
| F-COST-03 | Budget mensuel et alerte à 80 % | P1 |
| F-STA-01/02 | KPI : temps de réponse, résolution automatique, conversion, confirmation, livraison, retour, coût par commande | P1 (visible dans la démo) |

### 3.8 Compte

| Fonctionnalité | Prio |
|---|---|
| Connexion (e-mail + mot de passe), déconnexion | P0 |
| Notifications push : activer, choisir les types | P0 |

---

## 4. Écrans

| # | Écran | Rôle | Fonctionnalités | Prio démo |
|---|---|---|---|---|
| E01 | **Connexion** | Accès au compte | Compte | P0 |
| E02 | **Tableau de bord** | Vue du jour : à faire en priorité, chiffres clés, coût du jour | F-STA, F-COST, F-ESC, F-CMD | P0 |
| E03 | **Conversations** (liste) | Toutes les discussions, filtrables | F-INB-01/05/06/07 | P0 |
| E04 | **Conversation** (détail) | Fil de discussion, commande en cours, prise en main | F-INB, F-VOC, F-HUM, F-ESC-08 | P0 |
| E05 | **Escalades** | Questions de l'IA en attente, réponse rapide, choix « général / particulier » | F-ESC | P0 |
| E06 | **À traiter par l'humain** | Échanges, retours, réclamations | F-HUM-03 | P0 |
| E07 | **Commandes (Kanban)** | Suivi par statut, glisser-déposer | F-KAN | P0 |
| E08 | **Détail d'une commande** | Contenu, adresse, historique, validation, assignation du livreur | F-CMD, F-KAN-04, F-LIV | P0 |
| E09 | **Validation rapide** | Écran dédié pour valider les commandes « À valider » une par une | F-CMD-06 | P0 |
| E10 | **Catalogue** (liste) | Produits, stock, alertes de rupture | F-CAT | P0 |
| E11 | **Fiche produit** | Informations, variantes, photos, vidéo | F-CAT-01/02/03 | P0 |
| E12 | **Packs et offres** | Parures, offres avec dates | F-CAT-04/05 | P0 |
| E13 | **Villes et livraison** | Tableau des villes, tarifs, délais, ajout | F-REG-01 | P0 |
| E14 | **Réglages de l'agent** | Ton, nom, horaires calmes, délai de secours, mentions, pause de l'IA | F-REG-05 à 10 | P0 |
| E15 | **Qualité et règles** | Fiche qualité, phrases interdites, politique d'échange | F-REG-02/03/04 | P0 |
| E16 | **Ce que l'IA a appris** | Base de connaissances : voir, modifier, supprimer | F-ESC-06 | P0 |
| E17 | **Bac à sable** | Discussion de test avec l'agent, journal de ses actions | F-SET-01/03 | P0 |
| E18 | **Coûts** | Coût par jour, par commande, part gratuite, budget | F-COST | P1 |
| E19 | **Statistiques** | KPI et tendances | F-STA | P1 |
| E20 | **Livreurs et export** | Liste des livreurs, export CSV | F-LIV | P0 |
| E21 | **Notifications** (écran système) | Exemple de notification d'escalade et de nouvelle commande à valider | F-ESC-02 | P0 |

**Navigation mobile** (barre du bas, 5 entrées) : Accueil · Conversations · Commandes · Catalogue · Plus (réglages, villes, coûts, statistiques, apprentissage, bac à sable).
**Navigation bureau** : barre latérale à gauche avec les mêmes entrées, plus les sections du menu « Plus » déployées.

---

## 5. Composants

### 5.1 Fondations (à définir en premier)

| Fondation | Contenu attendu |
|---|---|
| **Couleurs** | Primaire, secondaire, accent, neutres (10 niveaux), fonds, bordures, texte ; couleurs d'état (succès, alerte, erreur, info) ; couleur WhatsApp ; couleur « IA » ; 12 couleurs de statut de commande ; thème clair et thème sombre |
| **Typographie** | Une police principale lisible en français et en arabe, une police secondaire pour les titres si besoin ; échelle de tailles ; chiffres tabulaires pour les prix |
| **Espacement et grille** | Échelle de 4 px ; grille mobile 4 colonnes, tablette 8, bureau 12 ; marges latérales |
| **Rayons et ombres** | 3 rayons, 3 niveaux d'ombre |
| **Icônes** | Un jeu cohérent (trait ou plein, pas les deux) : conversation, vocal, commande, colis, bijou, ville, coût, IA, pause, alerte, push |
| **Mouvement** | Durées et courbes ; animations de validation, de glisser-déposer, d'arrivée de message |
| **Logo** | Voir le prompt : symbole + nom, versions clair/sombre, icône d'application, favicon |
| **Illustrations** | États vides, erreur, premier lancement (style simple, cohérent) |
| **Accessibilité** | Contraste AA minimum ; cibles tactiles ≥ 44 px ; états de focus visibles |

### 5.2 Composants de base

| Composant | Variantes et états |
|---|---|
| Bouton | Principal, secondaire, discret, destructif ; avec icône ; chargement ; désactivé |
| Champ de texte | Normal, erreur, désactivé ; avec préfixe (+212, DH) |
| Zone de texte, sélecteur, case à cocher, interrupteur, boutons radio | États standards |
| Sélecteur d'heure | Pour les horaires calmes |
| Champ de recherche | Avec filtres |
| Puce / étiquette (chip) | Filtre, statut, canal, langue |
| Badge et pastille | Compteurs (escalades, commandes à valider) |
| Carte | Simple, cliquable, avec actions |
| Liste et ligne de liste | Avec avatar, sous-titre, méta, action glissée |
| Onglets, contrôle segmenté | — |
| Barre du bas, barre latérale, barre d'application | Mobile et bureau |
| Feuille du bas (bottom sheet), fenêtre modale, tiroir | — |
| Notification temporaire (toast), bandeau d'alerte | Succès, alerte, erreur, info |
| Squelette de chargement, état vide, état d'erreur | — |
| Tableau de données | Triable, éditable en ligne, ligne d'ajout |
| Avatar | Client, vendeur, IA |
| Tooltip, menu contextuel | — |
| Sélecteur de fichier / de photo | Avec aperçu et recadrage |
| Pagination / défilement infini | — |

### 5.3 Composants métier

| Composant | Description | Écrans |
|---|---|---|
| **Bulle de message** | Variantes : client, IA, vendeur ; texte, vocal avec transcription, image, vidéo, localisation ; état d'envoi (envoyé, livré, lu, échec) ; étiquette « message gratuit » si dans la fenêtre Click-to-WhatsApp | E04, E17 |
| **Lecteur de vocal** | Forme d'onde, durée, vitesse, transcription repliable | E04 |
| **Pastille de mode** | IA · Humain · En attente · À traiter | E03, E04 |
| **Carte de pub d'origine** | Visuel de la pub, produit reconnu, date | E04 |
| **Carte d'escalade** | Question, raison, client, résumé de la conversation, zone de réponse, choix « Retenir pour tous / Cas particulier », bouton Envoyer | E05 |
| **Carte de commande (Kanban)** | Client, produits (miniature), total, ville, âge, pastille de statut | E07 |
| **Colonne Kanban** | En-tête avec compteur et total, défilement, zone de dépôt | E07 |
| **Pastille de statut de commande** | 12 statuts, couleur et icône | E07, E08 |
| **Récapitulatif de commande** | Produits, variantes, prix, livraison, total, adresse, mention « ouverture du colis » | E08, E09 |
| **Frise d'historique** | Qui a fait quoi, quand (IA, vendeur, livreur, client) | E08 |
| **Bouton de validation** | Geste principal, avec confirmation visuelle et possibilité d'annuler quelques secondes | E09 |
| **Carte produit** | Photo, nom, prix, stock total, alerte de rupture | E10 |
| **Éditeur de variantes** | Couleur, taille, longueur, stock, photo obligatoire (avec indicateur « photo manquante ») | E11 |
| **Sélecteur de couleur de bijou** | Pastilles doré, argenté, or rose, etc. | E11 |
| **Carte de pack / d'offre** | Composition, prix, dates, état | E12 |
| **Ligne de ville** | Nom, variantes d'écriture (chips), tarif en DH, délai, interrupteur « desservie » | E13 |
| **Éditeur de phrases interdites** | Chips supprimables, champ d'ajout | E15 |
| **Éditeur de fiche qualité** | Texte long avec compteur et aperçu de la réponse de l'IA | E15 |
| **Carte de connaissance apprise** | Question, réponse, origine, date, nombre d'utilisations, actions modifier / supprimer | E16 |
| **Jauge de coût** | Coût du jour / du mois, budget, alerte à 80 % | E02, E18 |
| **Barre de répartition gratuit / payant** | Part des conversations dans la fenêtre gratuite | E18 |
| **Tuile de KPI** | Valeur, tendance, mini-graphique | E02, E19 |
| **Graphiques** | Courbe, barres, anneau ; palette cohérente avec le system design | E18, E19 |
| **Interrupteur « Pause de l'IA »** | Global, toujours accessible, avec confirmation | E14, barre d'application |
| **Bandeau d'horaires calmes** | Visible quand les notifications sont suspendues | E02, E04 |
| **Journal d'actions de l'IA** | Liste : outil appelé, résultat, contrôle réussi ou bloqué | E17 |
| **Notification push** | Escalade, commande à valider ; version mobile et bureau | E21 |

---

## 6. Relations entre fonctionnalités, écrans, composants et données

### 6.1 Parcours principaux

```
ESCALADE
 Push ──► E05 Escalades ──► Carte d'escalade ──► [Envoyer]
                                  │                  │
                                  │                  ├─► message envoyé au client (Bulle, E04)
                                  │                  └─► « Retenir pour tous » ──► E16 Connaissance apprise

COMMANDE
 E04 Conversation ──► (client confirme) ──► statut « À valider »
        ──► Push / E02 « À valider » ──► E09 Validation rapide ──► [Valider]
        ──► statut « Confirmée » ──► E07 Kanban ──► E08 Détail ──► assigner livreur ──► Expédiée ──► Livrée ──► Payée

CATALOGUE ──► l'IA répond (prix, stock, photo) ──► E04 / E17 Bac à sable
VILLES    ──► tarif de livraison dans le récapitulatif ; ville absente ──► Escalade
RÉGLAGES  ──► ton, horaires calmes, mentions, phrases interdites ──► comportement de l'IA
```

### 6.2 Matrice écrans × composants (les principaux)

| Écran | Composants principaux |
|---|---|
| E02 Tableau de bord | Tuile de KPI, jauge de coût, carte d'escalade (aperçu), carte de commande (aperçu), bandeau d'horaires calmes, interrupteur Pause |
| E03 Conversations | Ligne de liste, pastille de mode, chips de filtre, badge, champ de recherche |
| E04 Conversation | Bulle de message, lecteur de vocal, carte de pub d'origine, récapitulatif de commande, pastille de mode, bouton « Prendre la main », champ de réponse |
| E05 Escalades | Carte d'escalade, contrôle segmenté « Retenir pour tous / Cas particulier », toast |
| E07 Kanban | Colonne Kanban, carte de commande, pastille de statut, chips de filtre |
| E08 Détail commande | Récapitulatif, frise d'historique, sélecteur de livreur, boutons d'action |
| E09 Validation rapide | Récapitulatif, bouton de validation, compteur « 3 restantes » |
| E10–E12 Catalogue | Carte produit, éditeur de variantes, sélecteur de photo, carte de pack/offre |
| E13 Villes | Tableau de données, ligne de ville, bouton « Ajouter une ville » |
| E14–E15 Réglages | Interrupteurs, sélecteur d'heure, éditeur de fiche qualité, éditeur de phrases interdites |
| E16 Apprentissage | Carte de connaissance apprise, champ de recherche |
| E17 Bac à sable | Bulle de message, journal d'actions de l'IA, bouton « Réinitialiser » |
| E18–E19 Coûts et statistiques | Graphiques, tuile de KPI, barre gratuit / payant, jauge de coût |

### 6.3 Données principales et leurs liens

```
Shop (boutique)
 ├─ Product ─┬─ Variant (couleur, taille, longueur, stock, photo)
 │           └─ Pack ─── Offer
 ├─ City (tarif, délai, variantes d'écriture)
 ├─ BannedPhrase
 ├─ Customer ──── Conversation ──┬─ Message (texte, vocal + transcription, image…)
 │                                ├─ Escalation ──► KnowledgeEntry (si « retenir pour tous »)
 │                                └─ AdMapping (pub d'origine → produit)
 ├─ Order ─┬─ OrderItem (variante ou pack)
 │         ├─ OrderEvent (historique)
 │         └─ Courier
 └─ AiRun (coût et actions de l'IA)
```

Toutes les tables portent `shop_id`.

---

## 7. États et statuts à illustrer

| Domaine | États |
|---|---|
| **Commande** | Nouvelle · À valider · Confirmée · Expédiée · Livrée · Payée · Injoignable · Annulée · Reportée · Refusée/Retournée |
| **Conversation** | IA · Humain · En attente d'une escalade · À traiter par l'humain · Silencieuse (horaires calmes) |
| **Message sortant** | Envoyé · Livré · Lu · Échec |
| **Stock** | En stock · Stock faible · Rupture |
| **Photo de variante** | Présente · Manquante (bloque la mise en ligne) |
| **Coût** | Normal · 80 % du budget · Budget atteint |
| **Connexion temps réel** | Connecté · Reconnexion · Hors ligne |
| **IA** | Active · En pause |

---

## 8. Exemples de textes (français, ton neutre et chaleureux)

| Contexte | Texte |
|---|---|
| Escalade | « L'IA ne connaît pas la réponse. Que faut-il répondre à ce client ? » |
| Choix d'apprentissage | « Retenir pour tous les clients » / « Cas particulier » |
| Validation | « Valider la commande » · « Commande validée. Le client a été prévenu. » |
| Ville inconnue | « Ville non trouvée dans votre tableau. Ajoutez-la avec son tarif. » |
| Photo manquante | « Photo manquante pour cette variante. L'IA ne peut pas l'envoyer. » |
| Pause de l'IA | « L'IA est en pause. Les clients ne reçoivent aucune réponse automatique. » |
| Horaires calmes | « Notifications suspendues jusqu'à 8h00. » |
| État vide | « Aucune escalade en attente. L'IA gère tout. » |

### Données d'exemple pour la démo

| Élément | Exemples |
|---|---|
| Produits | Bague Soleil, Collier Étoile, Bracelet Chaîne Fine, Boucles d'oreilles Perle, Parure Lune (collier + boucles) |
| Variantes | Doré · Argenté · Or rose ; tailles de bague 52 à 58 ; chaînes 40, 45, 50 cm |
| Villes | Agadir (19 DH, 24 h), Casablanca, Marrakech, Rabat, Tanger, Fès |
| Clientes | Prénoms marocains variés ; numéros au format +212 6xx xx xx xx |
| Conversations | Darija en arabe, Darija en lettres latines, français ; au moins un vocal avec transcription |
| Prix | De 79 à 249 DH |
