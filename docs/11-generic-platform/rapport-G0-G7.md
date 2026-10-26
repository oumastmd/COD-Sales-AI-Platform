# Rapport : plateforme générale et arabe complet, étapes G0 à G7

> Branche `feat/generic-catalog`, 26/10/2026. Rien n'est fusionné dans `develop` ni `main`.
> Plan suivi : [plan.md](plan.md). Détail jour par jour : [CHANGELOG](../../CHANGELOG.md).

## En bref

| | |
|---|---|
| Étapes terminées | G0 à G6, G7 (en attente de la validation des captures par le propriétaire) |
| Étapes restantes | G8 (données de démo et de test), G9 (validation complète et fusion) |
| Tests (base remise à zéro) | **180** tests de base, **407** API, **410** application, `flutter analyze` sans erreur |
| Vrai modèle (`test:live`) | **24/25**, un échec expliqué plus bas |
| Volume | 13 commits, 221 fichiers, +10 652 / −3 276 lignes |

La plateforme n'est plus liée aux bijoux. Chaque boutique crée ses catégories et ses produits avec leurs déclinaisons. Elle décrit sa boutique et donne ses instructions à l'IA. L'application est entièrement en arabe quand on la met en arabe. La règle d'or ne change pas : le serveur décide des prix, et le contrôle avant envoi reste en place.

## Ce qui a été fait, étape par étape

### G0. Décisions

Les huit décisions G-01 à G-08 ont été confirmées par le propriétaire. Les quatre premières :

- **G-02** : 2 options au plus par produit.
- **G-04** : les règles fixes sont affichées mais ne se modifient pas.
- **G-06** : un catalogue est « grand » au-delà de 80 produits.

Elles sont notées dans [plan.md](plan.md#décisions-confirmées).

### G1. Base de données (migration `20261025100000_generic_catalog.sql`)

- **Catégories** : la table `categories` est propre à chaque boutique, avec sa sécurité et la mise à jour en temps réel. Elle remplace la liste fixe des catégories de bijoux. Une catégorie qui a des produits ne se supprime pas : on la désactive.
- **Déclinaisons** : chaque produit a jusqu'à deux options (« Couleur », « Taille », « Contenance »…), à la place de la finition et de la taille propres aux bijoux.
- **Commandes** : une ligne de commande garde une copie du libellé de sa variante (`variant_label`, « Doré · 54 »). La commande ne change donc pas si le produit est modifié ensuite.
- **Profil de la boutique** : `store_kind`, `store_profile`, `ai_instructions`.
- **Données existantes** : elles sont converties sans perte. Les données de démo bijoux restent comme exemple.

### G2. API

Le catalogue, les prix, les commandes, les envois de photos et les statistiques n'utilisent plus `metal` ni de catégorie fixe. Une commande créée à la main peut viser une variante précise.

### G3. Prompt v2

Le texte donné à l'IA est dans cet ordre :

1. les règles fixes de la plateforme ;
2. la boutique ;
3. le catalogue rangé par catégorie ;
4. en dernier, les instructions de la vendeuse, avec la règle « si une instruction contredit une règle fixe, la règle fixe gagne ».

Chaque réponse garde la version des instructions qui l'a écrite (`v2.0+empreinte`). Un nouveau jeu de tests sur le vrai modèle utilise une boutique qui ne vend pas de bijoux.

### G4. Grand catalogue

Au-delà de 80 produits, le prompt ne contient que les catégories et les meilleures ventes. L'IA cherche le reste avec le nouvel outil `search_products`. Les prix trouvés par cet outil passent le contrôle des montants.

### G5. Écrans Produits et Catégories

- **Produits** (`/produits`) : filtres par catégorie, recherche, « rupture » et « photos manquantes ». L'ajout d'un produit se fait en 3 étapes ; l'application crée toutes les combinaisons d'options (2 × 2 valeurs = 4 variantes).
- **Catégories** (`/categories`) : ajouter, renommer, décrire, réordonner, désactiver, supprimer si vide.
- **Design** : uniquement les composants existants du design system.
- L'ancienne adresse `/catalogue` mène à `/produits`. La page Packs reste séparée.

### G6. Configuration de l'IA

L'écran `/configuration-ia` contient :

- le métier et la description de la boutique ;
- les instructions de vente, avec un compteur et un bouton « Revenir au texte par défaut » ;
- le ton, les emojis et la négociation ;
- les règles fixes en lecture seule, fournies par `GET /ai/rules` ;
- un lien vers le bac à sable.

Ce qui est tapé s'enregistre après une pause, et l'IA l'applique dès le message suivant. Il ne reste plus de « bijou » dans les textes de l'application.

### G7. Arabe complet

- **Traductions** : les 988 textes de l'application sont en arabe, contre 37 avant. Un test échoue si un texte manque ou si ses variables diffèrent du français.
- **Formats** : les montants (« درهم »), les délais et les dates suivent la langue.
- **« Pourquoi cette réponse ? »** : le serveur envoie des codes, et l'application les écrit dans la langue de la vendeuse.
- **Questions de l'IA et demandes « à traiter »** : le serveur les traduit aussi en arabe (`question_ar`, `summary_ar`, migration `20261026100000_question_ar.sql`), et l'application les affiche en arabe.
- **Test des écrans** : chacun des 25 écrans est ouvert en arabe, sur mobile et sur bureau. Le test vérifie le sens droite-gauche et l'absence de texte d'interface en français.
- **Captures** : 50 captures dans [captures-ar/](captures-ar/), générées par `tools/parity/captures-ar.mjs`.

## Relecture et corrections (après G7)

Deux relectures indépendantes du code ont été faites, l'une sur la base et l'API, l'autre sur l'application. Chaque point a été vérifié avant d'être corrigé, et les défauts confirmés ont été corrigés avec un test quand c'était possible.

| # | Défaut | Conséquence avant correction |
|---|---|---|
| 1 | Configuration de l'IA : texte tapé juste avant de quitter l'écran | Perdu (erreur à la fermeture) |
| 2 | Configuration de l'IA : ton ou négociation choisi pendant la pause de saisie | L'ancienne valeur pouvait revenir |
| 3 | Mode réel : résumé arabe des demandes « à traiter » non lu | L'arabe ne s'affichait jamais |
| 4 | Carte question en arabe | Montrait la traduction française des mots de la cliente |
| 5 | Fiche produit juste après « Créer » (mode réel) | Champs remplis avec un autre produit |
| 6 | Nom de catégorie déjà utilisé | Erreur sans message ; catégorie orpheline si la création du produit échouait |
| 7 | Champs sans limite de longueur | Refus de la base sans explication |
| 8 | Recherche de produits au retour sur l'écran | Case vide mais filtre toujours actif |
| 9 | Filtre sur une catégorie désactivée | Filtre invisible |
| 10 | Ordre des variantes en mode réel | Alphabétique (L · M · S) au lieu de l'ordre de création ; nouvelle colonne `variants.sort_order` |
| 11 | Réordonner les catégories rapidement | Deux déplacements pouvaient s'annuler |
| 12 | `search_products` | Un mot en trop ou un pluriel ne trouvait rien |
| 13 | « Pourquoi » des avis de commande (confirmée, expédiée) | Restait en français en dur ; maintenant des codes traduits |
| 14 | Base de données | Migration non protégée sans la fonction temps réel de Supabase ; 2e valeur de variante possible sans la 1re ; variante d'une pub pouvant appartenir à un autre produit |

**Petits ajustements :**

- La traduction arabe accepte des textes de 2 000 caractères (1 000 avant).
- La version du prompt ne change plus pour de simples espaces.
- Les questions de démo ont leur texte arabe.
- Le message de commande de démo garde « DH ».

## Ce qui reste à faire ou à décider

| Sujet | Détail |
|---|---|
| **Captures arabes** | À relire et valider par le propriétaire ; G7 se clôt avec cette validation. Les traductions ont été faites par l'agent et méritent une relecture. |
| **Photos de démo absentes (local)** | Après `npx supabase db reset`, les photos de la démo ne sont pas dans le stockage local. Quand le vrai modèle envoie une photo, le tour plante : c'est l'échec du scénario 4 de `test:live`. Correction prévue en G8 (`add-photos.sh`). |
| **Photo manquante en production** | Si la photo d'une variante manque dans le stockage, le tour de l'IA plante et la cliente ne reçoit rien. Ce défaut existait avant la branche. Proposition : envoyer la réponse sans la photo. Décision du propriétaire attendue. |
| **Test instable** | `agent-conversation` (API) échoue de temps en temps, comme avant la branche. Quand il échoue, il fait aussi échouer le test du superviseur ; relancés, les deux passent. |
| **Alertes de risque du superviseur** | Leurs textes restent en français, mais l'application ne les affiche nulle part aujourd'hui. |
| **Contenu de la boutique** | Les noms de produits, les messages et les instructions restent dans la langue où ils ont été écrits : ce sont des données, pas des textes d'interface. |
| **G8** | Données de démo et de test : graines vide et démo, `catalog-test.sql`, une 2e boutique de test qui ne vend pas de bijoux, `add-photos.sh`, un 2e scénario téléphone. |
| **G9** | Validation complète (toutes les suites, `test:live`, e2e, vrai téléphone), documentation, puis fusion par le propriétaire. |

## Résultat de `test:live` (vrai modèle `gpt-4o-mini`)

- **Après la relecture** : 24/25. Les deux échecs vus viennent de deux lancements différents :
  - le vocal en darija a dépassé le délai de 60 s, puis il est passé au lancement suivant ;
  - le scénario 4 (commande jusqu'à « À valider ») plante sur les photos de démo absentes du stockage local.
- **Lancements précédents** : 25/25 en G4, 24/25 en G3 et en G7. Les échecs venaient des variations du modèle, pas d'un changement de code.


## Suite du 26/10/2026 : G8 et G9 (Claude)

Vérifié après la relecture de l'agent, sur une base remise à zéro à chaque suite : **180** tests de base, **408** API, **410** application (`flutter analyze` sans erreur), `test:live` **25/25**.

| Point | Fait |
|---|---|
| G8, catalogue de test bijoux | `tools/validation/catalog-test.sql` converti au nouveau modèle (catégories, options Finition / Taille, profil de la boutique), mêmes prix et stocks : le [scénario téléphone](../10-validation/phone-scenario.md) ne change pas |
| G8, 2e boutique non bijou | `tools/validation/catalog-test-generic.sql` : parfums, petit électroménager, soins ; produits à 0, 1 et 2 options, ruptures, un pack, une offre, instructions de la vendeuse. Scénario : [phone-scenario-generic.md](../10-validation/phone-scenario-generic.md) |
| G8, photos | `tools/validation/add-photos.sh` ne met les photos que sur les 4 bijoux ; les autres produits restent sans photo |
| Photo absente du stockage | **Corrigé** : le tour ne plante plus, la réponse part sans la photo (test ajouté dans `agent-conversation`) |
| `get_order_status` | **Corrigé** : quand le modèle passe un numéro que personne n'a donné, l'outil renvoie les vraies commandes de la cliente au lieu de « introuvable » (le scénario « où est ma commande » échouait 2 fois sur 3 avec le vrai modèle). Une commande d'une autre cliente n'est toujours jamais exposée (test) |
| Tests de l'application | Un test a échoué une fois parce que j'avais lancé la suite API sur la même base (elle écrit des coûts) : relancé sur base neuve, il passe. Toujours une suite à la fois sur une base neuve |

Reste pour le propriétaire : relire les captures arabes, choisir ce qui se fait des deux points ouverts (alertes du superviseur en français, test `agent-conversation` instable), puis demander la fusion.
