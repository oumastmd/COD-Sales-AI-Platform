# Plateforme générale (tous produits) et application entièrement en arabe

> Branche : `feat/generic-catalog` (créée depuis `develop`, 25/10/2026).
> Conception : Claude. Développement : l'agent de développement, en suivant [plan.md](plan.md) étape par étape.

## L'objectif

La plateforme est aujourd'hui construite pour **une boutique de bijoux**. Les catégories (bague, collier, bracelet…), les finitions (doré, argenté, or rose), la fiche « Qualité et garantie » et le texte de l'IA (« tu prends des commandes de bijoux ») sont fixés dans la base, l'API et l'application.

Le propriétaire veut **une plateforme COD générale** : n'importe quelle boutique doit pouvoir y vendre n'importe quels produits (bijoux, électroménager, parfums, vêtements…) et tester la vente par WhatsApp.

Ce que cela demande, en cinq chantiers :

| # | Chantier | En bref |
|---|---|---|
| 1 | **Catégories libres** | Chaque boutique crée ses propres catégories (« Parfums femme », « Petit électroménager »…) au lieu de la liste fixe des bijoux. Un écran **Catégories** pour les gérer |
| 2 | **Écran Produits** | Un écran pour ajouter **n'importe quel produit** dans une catégorie, avec ses déclinaisons (couleur, taille, contenance, capacité…), son stock et ses photos. Même design system que les autres écrans |
| 3 | **L'IA présente les produits par catégorie** | Le catalogue donné à l'IA est rangé par catégorie ; elle propose d'abord les catégories, puis les produits de celle qui intéresse la cliente |
| 4 | **Configuration de l'IA par la boutique** | Une section « Configuration de l'IA » dans les réglages : **ce qu'est la boutique**, **ce qu'elle vend**, à qui, et **les instructions de l'IA** (modifiables par la vendeuse) |
| 5 | **Arabe complet (RTL)** | Aujourd'hui, en arabe, beaucoup d'écrans et de composants restent en français : seulement **37 textes sur 913** sont traduits dans `app_ar.arb`. Tout traduire et le garantir par un test |

**Ce qui ne change pas :** les **Packs et offres** gardent leur page à part (`/packs`). La règle d'or reste : **le serveur décide des prix**, l'IA passe par les mêmes commandes que la vendeuse, et le contrôle avant envoi reste en place.

## Décisions de conception (proposées, à confirmer par le propriétaire)

| # | Décision | Pourquoi |
|---|---|---|
| G-01 | Les catégories deviennent une **table par boutique** (`categories`) ; l'énumération `product_category` disparaît | Une liste fixe ne peut pas couvrir tous les métiers |
| G-02 | Les déclinaisons deviennent **génériques** : chaque produit nomme jusqu'à **deux options** (ex. « Couleur » et « Taille », « Contenance », « Capacité »), chaque variante porte ses valeurs. L'énumération `metal` disparaît | C'est le modèle de Shopify : simple, couvre presque tous les produits, une variante reste « une combinaison vendable avec son stock et sa photo » |
| G-03 | La ligne de commande garde une **copie du libellé de la variante** (`order_items.variant_label`, ex. « Doré · 54 ») au lieu de `metal` + `size_label` | Une commande ne doit pas changer si le produit est modifié ensuite |
| G-04 | La « Configuration de l'IA » a **deux parties** : ce que la vendeuse écrit (profil de la boutique et instructions de vente, modifiables) et les **règles de sécurité fixes** (prix par le serveur, outils, pas d'invention, sécurité), affichées en lecture seule | Si la vendeuse pouvait effacer « tu ne calcules jamais un prix », l'IA pourrait inventer des prix : la règle d'or et le contrôle avant envoi doivent rester vrais quoi qu'elle écrive |
| G-05 | La fiche « Qualité et garantie » devient « **Informations produits et garanties** » (même champ `quality_sheet`) ; les phrases interdites restent | Ces deux outils servent à tous les métiers ; seuls les textes d'exemple étaient propres aux bijoux |
| G-06 | Tout le catalogue reste dans le prompt **tant qu'il fait moins de 80 produits**. Au-delà, le prompt ne contient que les catégories et les meilleures ventes, et l'IA cherche avec un outil `search_products` | Un électroménager ou une parfumerie peut avoir des centaines de références ; le prompt ne doit pas exploser |
| G-07 | Les données de démo « bijoux » restent comme **exemple** (une boutique de bijoux), converties au nouveau modèle | Les tests et la démo guidée gardent un scénario connu |
| G-08 | L'arabe est garanti par **un test** qui échoue si une clé de `app_fr.arb` manque dans `app_ar.arb` | Sans test, de nouveaux écrans resteront en français |

## Ce qu'il y a dans ce dossier

| Fichier | Contenu |
|---|---|
| [plan.md](plan.md) | Les étapes G0 à G9 : pour chacune, ce qui change dans la base, l'API, l'agent, l'application, les tests, et quand l'étape est terminée |
| [rapport-G0-G7.md](rapport-G0-G7.md) | Ce qui a été fait de G0 à G7, les corrections de la relecture, ce qui reste à faire |
| [captures-ar/](captures-ar/) | Captures de chaque écran en arabe (mobile et bureau), pour la revue du propriétaire |

## Règles pour l'agent de développement

- Lire [CLAUDE.md](../../CLAUDE.md) avant de commencer : **pas de pull request**, commit et push directs sur `feat/generic-catalog`.
- Une étape = un ou plusieurs commits, **tous les tests au vert** avant de passer à la suivante (`npm test` dans `apps/api` sur une base fraîchement remise à zéro, `npx supabase test db`, `flutter test` dans `apps/app`).
- Toute modification du prompt, des outils ou du contrôle avant envoi : `npm run test:live` et le résultat dans le message de commit.
- Ne jamais lancer `dart format` sur `apps/app` (le format du dépôt n'est pas celui par défaut).
- Écrire l'avancement dans [tasks.md](../00-project/tasks.md) et [CHANGELOG.md](../../CHANGELOG.md).
