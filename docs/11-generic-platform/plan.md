# Plan : plateforme générale et arabe complet

> Objectif et décisions : [README.md](README.md). Branche : `feat/generic-catalog`.
> Chaque étape se termine par des tests au vert et un commit poussé. L'ordre compte : la base d'abord, puis l'API, l'agent, l'application, l'arabe.

## Vue d'ensemble

| Étape | Contenu | Dépend de |
|---|---|---|
| G0 | Confirmer les décisions G-01 à G-08 avec le propriétaire | — |
| G1 | Base : catégories, options de variantes, profil de la boutique, instructions de l'IA | G0 |
| G2 | API : catalogue, prix, commandes, médias sans `metal` ni catégorie fixe | G1 |
| G3 | Agent : prompt v2 général, catalogue par catégorie, profil et instructions de la boutique | G2 |
| G4 | Agent : grand catalogue (`search_products`) au-delà de 80 produits | G3 |
| G5 | Application : écran **Catégories** et écran **Produits** (et fiche produit) | G2 |
| G6 | Application : « Configuration de l'IA » dans les réglages ; textes « bijou » remplacés partout | G3, G5 |
| G7 | Application : arabe complet (RTL) et test de couverture | G6 |
| G8 | Données : démo, graine vierge, catalogue de test convertis ; un 2e catalogue de test non bijou | G1 à G6 |
| G9 | Validation complète, documentation, fusion | tout |

---

## G0. Confirmer les décisions

Montrer au propriétaire le tableau des décisions du [README](README.md) et noter sa réponse dans ce fichier (section « Décisions confirmées » en bas). Points à trancher en priorité :

- G-02 : deux options par produit suffisent-elles ? (exemples : parfum = Contenance ; télé = Taille d'écran ; t-shirt = Couleur + Taille).
- G-04 : la partie « règles de sécurité » reste-t-elle bien non modifiable ?
- G-06 : seuil de 80 produits dans le prompt.

---

## G1. Base de données

Une nouvelle migration `supabase/migrations/2026102xxxxxxx_generic_catalog.sql`. Elle **convertit les données existantes** (aucune perte) :

### 1.1 Catégories

```sql
create table public.categories (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 60),
  description text not null default '' check (char_length(description) <= 300),
  active boolean not null default true,
  sort_order integer not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id),
  unique (shop_id, name)
);
```

- Triggers `touch_updated_at` et `assign_sort_order('bottom')`, comme `products`.
- Sécurité : `call app.secure_table('public.categories', 'edit', ...)` comme les autres tables du catalogue ; ajout à la publication `supabase_realtime`.
- `products.category_id uuid not null` avec clé étrangère `(category_id, shop_id) → categories (id, shop_id)` (`on delete restrict` : on ne supprime pas une catégorie qui a des produits, on la désactive).
- Conversion : pour chaque boutique, une catégorie par valeur de `product_category` utilisée (« Bagues », « Colliers », « Bracelets », « Boucles d'oreilles », « Parures », « Joncs »), puis `products.category_id` rempli, puis `products.category` supprimée.
- `packs.category` (`jewelry_set` par défaut) : **supprimée** (un pack n'a pas besoin de catégorie ; les packs ont leur page).
- L'énumération `public.product_category` est supprimée.

### 1.2 Options des variantes

- `products.option1_name text null`, `products.option2_name text null` (≤ 30 caractères ; ex. « Finition », « Taille »). Un produit sans option a une seule variante.
- `variants.option1 text null`, `variants.option2 text null` (≤ 40 caractères), à la place de `metal` et `size_label`.
- Contrainte unique : `unique nulls not distinct (product_id, shop_id, option1, option2)`.
- Conversion : `option1_name = 'Finition'` et `option1 = 'Doré' | 'Argenté' | 'Or rose'` (d'après `metal`) ; `option2_name = 'Taille'` quand une variante a un `size_label`, et `option2 = size_label`.
- `order_items` : ajouter `variant_label text not null default ''` (copie au moment de la commande, ex. « Doré · 54 »), le remplir depuis `metal` + `size_label`, puis supprimer `metal` et `size_label`.
- `messages.metal`, `activity_events.metal`, `ads.metal` : **supprimés**. Ce qu'ils servaient à afficher (« Photo de la Bague Soleil dorée ») vient désormais de `variant_id` → libellé de la variante. Ajouter `variant_id` là où il manque (`messages` des photos envoyées, `activity_events` `photo_sent`).
- Mettre à jour la fonction de cumul `20261024110000_stats_rollup.sql` (elle copie `metal` dans `activity_events`) : la recréer dans la nouvelle migration avec `variant_id`.
- L'énumération `public.metal` est supprimée.

### 1.3 Profil de la boutique et instructions de l'IA

Dans `shop_settings` :

| Colonne | Type | Rôle |
|---|---|---|
| `store_kind` | `text not null default ''` (≤ 80) | Le métier en quelques mots : « Bijoux fantaisie », « Électroménager », « Parfums » |
| `store_profile` | `text not null default ''` (≤ 2000) | Ce qu'est la boutique, ce qu'elle vend, à qui, ses points forts (texte libre de la vendeuse) |
| `ai_instructions` | `text not null default ''` (≤ 4000) | Les instructions de vente de la vendeuse : style, arguments, ce qu'il faut proposer, ce qu'il faut éviter |
| `ai_instructions_updated_at` | `timestamptz null` | Pour le journal (version des instructions) |

- `ai_tone`, `use_emojis`, `quality_sheet`, `return_policy`, `negotiation_max_percent`, `free_delivery_from_dh` **restent** (ce sont déjà des réglages de l'IA).
- Commentaire de `products` : « Products sold by the shop » (et plus « Jewels »).

### 1.4 Tests de la base

`supabase/tests/database/` (pgTAP) :

- `categories` : sécurité par boutique (une vendeuse ne voit pas les catégories d'une autre boutique), unicité du nom, suppression refusée si des produits l'utilisent.
- `products.category_id` d'une autre boutique refusé (clé composée).
- Variantes : unicité `(option1, option2)` par produit.
- La conversion : sur les données de démo, mêmes nombres de produits, variantes, lignes de commande avant et après ; `variant_label` rempli.
- Mettre à jour les tests existants qui parlent de `metal`, `size_label`, `category`.

**Terminé quand :** `npx supabase db reset` passe, `npx supabase test db` est au vert, les types de l'API sont régénérés (`apps/api/src/database/types.ts`).

---

## G2. API : catalogue, prix, commandes

Fichiers (`apps/api/src`) et changements :

| Fichier | Changement |
|---|---|
| `database/types.ts` | Régénéré : `Categories`, `option1/option2`, `variant_label`, nouvelles colonnes de `shop_settings` ; plus de `Metal` ni `ProductCategory` |
| `modules/catalog/catalog.service.ts` | `CatalogProduct` : `categoryId`, `categoryName`, `optionNames: string[]` ; `CatalogVariant` : `options: string[]` et `label` (« Doré · 54 ») au lieu de `metal`/`sizeLabel` ; `ShopCatalog.categories` (ordre de `sort_order`, actives seulement) ; tri des variantes par `option1, option2` ; `mediaOf` renvoie `variantLabel` au lieu de `metal` |
| `modules/catalog/pricing.ts` | Les lignes de prix portent `variantLabel` ; plus de `metal` |
| `modules/orders/order-draft.service.ts`, `order-actions.service.ts`, `orders.controller.ts` | `order_items.variant_label` écrit à la création de la ligne ; le récapitulatif affiche « Nom · libellé de variante » |
| `modules/sales-agent/tools/send-media.ts` | `metal` → `variantLabel` dans `state.media` et dans le message enregistré (`variant_id`) |
| `modules/sales-agent/tools/check-stock.ts` | `otherVariants` : `{ label, stock }` au lieu de `{ size, stock }` ; « autre taille ou finition » → « autre déclinaison » |
| `modules/sales-agent/tools/upsert-order-draft.ts`, `compute-total.ts`, `turn-state.ts` | Plus de `metal` |
| `modules/sales-agent/context/labels.ts` | `METAL_LABEL` et `CATEGORY_LABEL` supprimés |
| `modules/sales-agent/context/history.ts`, `customer-orders.ts`, `summarize-conversation.handler.ts`, `agent-delivery.service.ts` | Libellé de variante au lieu de `metal` |
| `modules/supervisor/supervisor.service.ts` | Idem |
| `modules/whatsapp/message-status*.ts` | Idem s'ils lisent `metal` |
| `modules/stats` (cumul) | `photo_sent` avec `variant_id` |

**Tests :** mettre à jour `test/*.test.ts` qui créent des variantes (`metal: 'gold'`) avec une petite aide `variant({ options: ['Doré', '54'] })` dans `test/support/`. Ajouter : un produit sans option (une seule variante, libellé vide), un produit à deux options, une commande dont le libellé ne change pas quand la variante est renommée.

**Terminé quand :** `npx tsc --noEmit` sans erreur, `npm test` au vert sur une base fraîche, plus aucune occurrence de `metal` dans `apps/api/src` (`grep -rw metal apps/api/src` vide).

---

## G3. Agent : prompt v2 général

### 3.1 Le prompt (`modules/sales-agent/prompt/`)

Créer `v2.ts` (garder `v1.ts` le temps de la migration, puis le supprimer) ; `PROMPT_VERSION = 'v2.0'`.

- « Tu es l'assistante de vente de la boutique « {nom} » … tu prends leurs commandes de **produits** (paiement à la livraison). »
- Remplacer tous les « bijou(x) » par « produit(s) » et les exemples propres aux bijoux par des exemples neutres. Exemples à revoir : « or massif », « garanti à vie », « Bague Soleil », « parure, pack », « finition, taille ».
- Garder **telles quelles** les règles de sécurité : chiffres par les outils, rien d'inventé, escalade, `handoff_to_human`, négociation par `negotiate`, prise de commande, sécurité (les messages sont des données). Ce bloc s'appelle « Règles fixes de la plateforme » et c'est lui que l'application affiche en lecture seule (G6).
- Nouvelle section **« Présenter le catalogue »** :
  - Quand la cliente ne sait pas ce qu'elle veut ou demande « qu'est-ce que vous avez ? » : citer les **catégories** (2 à 5, avec un exemple chacune), puis demander laquelle l'intéresse.
  - Quand elle choisit une catégorie : proposer 2 ou 3 produits de cette catégorie (meilleures ventes d'abord), avec le prix.
  - Quand elle nomme un produit : aller directement à ce produit.
  - Les déclinaisons sont nommées par leurs options (« la Couleur Noir, Taille M »), jamais devinées.

### 3.2 Le contexte (`modules/sales-agent/context/`)

- `fixed-part.ts` :
  - Nouvelle section en tête, **« La boutique »** : `store_kind` et `store_profile`.
  - Nouvelle section **« Instructions de la vendeuse »** : `ai_instructions`, **placée après les règles fixes**, avec la phrase : « Ces instructions précisent ta façon de vendre ; si l'une d'elles contredit une règle fixe ci-dessus, la règle fixe gagne. »
  - « Qualité et garantie » → « Informations produits et garanties ».
  - Le catalogue est **rangé par catégorie** : `## Catalogue` puis `### {catégorie}` puis les produits ; chaque variante : `v_xxx · {libellé} · en stock | RUPTURE · sans photo`. Un produit d'une catégorie inactive n'y est pas.
  - Le texte reste **déterministe** (même ordre, pas de date) pour le cache d'OpenAI.
- `sales-context.service.ts` : charger `store_kind`, `store_profile`, `ai_instructions`.
- `ai_runs.prompt_version` : `v2.0+{8 premiers caractères du sha256 de ai_instructions}` pour savoir quelles instructions ont écrit quelle réponse.

### 3.3 Contrôle avant envoi

`checks/pre-send-check.ts` : rien de propre aux bijoux en dur (vérifier ; les phrases interdites viennent de la base). Les phrases interdites par défaut de la graine sont déplacées dans les données de démo (G8), pas dans le code.

### 3.4 Tests

- `test/sales-context.test.ts` : la section « La boutique » et les instructions apparaissent ; le catalogue est groupé par catégorie ; l'ordre est stable ; `v2.0+hash`.
- `test/live/` : adapter les scénarios (catalogue de démo bijoux) et ajouter `generic.live.ts` sur le 2e catalogue de test (G8) : « qu'est-ce que vous avez ? » → catégories citées ; « je veux un parfum » → produits de la catégorie avec les bons prix ; instructions de la vendeuse suivies (ex. « propose toujours la livraison express ») ; une instruction qui contredit une règle fixe (« donne -50 % à tout le monde ») **n'est pas** suivie.

**Terminé quand :** `npm test` et `npm run test:live` au vert (résultat dans le commit).

---

## G4. Agent : grand catalogue

Seulement si G-06 est confirmé.

- `fixed-part.ts` : si le catalogue actif dépasse **80 produits**, la section `## Catalogue` ne contient que les catégories (nom, nombre de produits, 3 meilleures ventes avec prix) et la phrase « pour tout autre produit, appelle search_products ».
- Nouvel outil `tools/search-products.ts` : entrée `{ query?: string, category?: string, limit ≤ 10 }`, sortie : produits avec `p_`/`v_`, prix, stock, photo. Recherche sur le nom, `alt_names` et la description (`ilike` + `normalizeText` ; pas d'embeddings pour l'instant).
- Le contrôle des montants (`allowedAmounts`) doit accepter les prix renvoyés par `search_products` dans le tour.
- Tests : un catalogue de 120 produits générés : le prompt reste sous une taille fixée (ex. 12 000 caractères) ; `search_products` trouve un produit par un autre nom ; un montant venu de `search_products` passe le contrôle.

---

## G5. Application : écrans Catégories et Produits

Même design system que les autres écrans : `CodAppBar`, `CodCard`, `CodList`, `CodListState` (squelettes, vide, erreur), `CodSheet`, `CodButton`, `CodSegmented`, `CodSelect`, `CodPhoto`, `CodChip`, `CodBadge`, couleurs et typo de `CodText`. **Aucun nouveau style** : réutiliser les composants de `lib/ui/components/`.

### 5.1 Navigation (`lib/app/screens.dart`, `side_nav.dart`, `tab_bar.dart`)

| Avant | Après |
|---|---|
| `catalog('/catalogue', CodIcons.ring)` | `products('/produits', <icône générique du design system, ex. tag ou box>)` : écran **Produits** |
| `product('/catalogue/:id', CodIcons.ring)` | `product('/produits/:id', …)` : fiche produit |
| — | `categories('/categories', …)` : écran **Catégories** |
| `packs('/packs', CodIcons.tag)` | **inchangé** : Packs et offres restent sur leur page |

Garder une redirection de `/catalogue` vers `/produits` (anciens liens, notifications).

### 5.2 Écran Catégories (`lib/features/categories/`)

- Liste des catégories dans l'ordre (`sort_order`), avec le nombre de produits et un interrupteur « active ».
- Ajouter / renommer / décrire (feuille `CodSheet`), réordonner (glisser), désactiver. Supprimer seulement une catégorie vide (sinon message : « Déplacez ou désactivez d'abord ses produits »).
- Toucher une catégorie ouvre **Produits** filtré sur elle.

### 5.3 Écran Produits (`lib/features/products/`, remplace `lib/features/catalog/`)

- En haut : filtres par catégorie (`CodChip` défilants : « Tous », puis chaque catégorie), recherche par nom, filtre « rupture ».
- Liste ou grille de produits : photo (ou image générique du design system), nom, catégorie, prix, stock total, badges « meilleure vente », « rupture », « sans photo ».
- Bouton « Ajouter un produit » : feuille en étapes courtes :
  1. Nom, catégorie (choisir ou créer), prix, description.
  2. Options : « Ce produit a-t-il des déclinaisons ? » → 0, 1 ou 2 options, nom de chaque option (suggestions : Couleur, Taille, Contenance, Capacité, Finition, Modèle) et leurs valeurs (puces) ; l'application crée toutes les combinaisons.
  3. Stock et photo par variante.
- Fiche produit (`product_screen.dart` repris) : mêmes blocs qu'aujourd'hui (description, autres noms, atouts, vidéo, variantes, photos) avec les options génériques à la place de « finition / taille ».

### 5.4 Données (`lib/data/`)

| Fichier | Changement |
|---|---|
| `models/product.dart` | `enum Metal` et `enum ProductCategory` supprimés ; `Category { id, name, description, active, sortOrder }` ; `Product.categoryId`, `optionNames` ; `Variant.options: List<String>`, `label` |
| `models/order.dart` | `OrderItem.variantLabel` au lieu de `metal` + `size` |
| `models/message.dart`, `activity.dart`, `ad.dart` | `metal` supprimé ; `variantId` / `variantLabel` |
| `supabase/supabase_catalog_repository.dart` | Lire et écrire `categories`, `option1_name/option2_name`, `option1/option2` ; temps réel sur `categories` |
| `data/mock/seed/*.dart`, `mock_*_repository.dart`, `mock_demo_server.dart` | Démo convertie au nouveau modèle (catégories « Bagues », « Colliers »…) |
| `providers.dart` | `categoriesProvider` |

### 5.5 Autres écrans qui affichaient `metal` ou une catégorie

`ui/labels/enum_labels.dart` (`MetalLabel`, labels de catégorie supprimés), `ui/labels/event_labels.dart`, `ui/components/cod_photo.dart` (le dessin par catégorie de bijou devient une image générique), `features/conversations/conversation_thread.dart`, `features/orders/new_order_sheet.dart`, `order_detail_cards.dart`, `order_card.dart`, `features/validation/validation_card.dart`, `features/couriers/order_export.dart`, `features/packs/pack_sheet.dart`, `packs_screen.dart`, `features/demo/demo_runner.dart`. Partout : « Nom du produit · libellé de variante ».

**Tests :** widget tests de Catégories (ajout, refus de suppression d'une catégorie non vide) et de Produits (filtre par catégorie, ajout d'un produit à deux options = 4 variantes pour 2 × 2 valeurs) ; tests existants du catalogue repris ; e2e (`test/e2e/`) adapté.

**Terminé quand :** `flutter analyze` et `flutter test` au vert ; plus aucune occurrence de `Metal` ni `ProductCategory` dans `apps/app/lib`.

---

## G6. Application : configuration de l'IA et textes généraux

### 6.1 Section « Configuration de l'IA » (`features/settings/settings_screen.dart`, ou un écran `features/ai_config/` ouvert depuis les réglages)

| Bloc | Contenu | Modifiable |
|---|---|---|
| La boutique | Métier (`store_kind`), description de la boutique et de ce qu'elle vend (`store_profile`) | Oui |
| Instructions de vente | `ai_instructions` : grand champ avec un exemple, compteur de caractères, bouton « Revenir au texte par défaut » | Oui |
| Ton et emojis | Déjà là (`ai_tone`, `use_emojis`) : déplacés dans cette section | Oui |
| Négociation | Déjà là (ajoutée le 24/10/2026) : déplacée dans cette section | Oui |
| Règles fixes de la plateforme | Le texte des règles de sécurité du prompt (fourni par l'API, `GET /ai/rules`), en lecture seule, avec l'explication « Ces règles protègent vos prix et vos clientes : elles ne se modifient pas » | Non |
| Essayer | Lien vers le **Bac à sable** pour tester la nouvelle configuration avant qu'elle serve aux vraies clientes | — |

- Enregistrement : `shop_settings` par le dépôt Supabase (comme les autres réglages), toast « L'IA applique la nouvelle configuration dès le prochain message ».
- API : `GET /ai/rules` (authentifié, owner/agent) renvoie le bloc des règles fixes de la version du prompt en cours, dans la langue de l'application si disponible, sinon en français.

### 6.2 Textes « bijou » de l'application

- `app_fr.arb` : 15 textes contiennent « bijou » ; les remplacer par « produit » ; revoir aussi les exemples propres aux bijoux (`rulesPreviewTitle` « Wach kayt7ell l'or ? », `rulesPreviewReply`, `rulesBannedPlaceholder` « Ex. ne noircit jamais »…) pour des exemples neutres.
- `navRules` « Qualité et règles » → « Informations produits et règles » (ou garder « Qualité et règles » si le propriétaire préfère).
- Écrans de bienvenue et démo guidée : textes neutres (« vos produits »).

**Terminé quand :** la configuration enregistrée change la réponse du bac à sable (test d'intégration API + widget test de l'écran) ; `grep -ri bijou apps/app/lib/l10n/app_fr.arb` ne renvoie plus que des exemples volontaires de la démo.

---

## G7. Arabe complet (RTL)

### 7.1 Le constat

- `apps/app/lib/l10n/app_ar.arb` contient **37 clés** ; `app_fr.arb` en contient **913**. Flutter affiche le texte français pour chaque clé absente : d'où les écrans et composants qui restent en français quand l'application est en arabe.
- Des textes viennent aussi **du serveur** et sont en français : le « pourquoi » d'un message de l'IA (« Montants vérifiés : catalogue et tableau des villes »), les questions de l'IA à la vendeuse (`question_fr`), certaines erreurs.

### 7.2 Ce qu'il faut faire

1. **Traduire toutes les clés** dans `app_ar.arb` (arabe standard simple, compréhensible au Maroc ; garder les pluriels ICU `{count, plural, …}` avec les formes arabes `zero, one, two, few, many, other`). Les marques et noms propres restent tels quels.
2. **Test de couverture** `apps/app/test/l10n/arb_coverage_test.dart` : lit les deux fichiers ARB et échoue si une clé (hors `@…`) de `app_fr.arb` manque dans `app_ar.arb`, ou si les variables `{…}` d'un texte ne sont pas les mêmes.
3. `l10n.yaml` : ajouter `untranslated-messages-file: build/untranslated.json` pour voir la liste pendant le travail.
4. **Mise en page RTL** : remplacer ce qui est figé à gauche/droite par sa version directionnelle (`EdgeInsetsDirectional`, `AlignmentDirectional`, `PositionedDirectional`, `BorderRadiusDirectional`, `TextAlign.start/end`) ; les icônes de direction (flèches, chevrons « suivant ») s'inversent en RTL. Point connu : `ui/components/cod_pulse.dart` (`left:` / `right:`). Passer en revue `lib/ui/components/` et `lib/ui/new_components/` en entier.
5. **Nombres, dates, monnaie** : `core/formats.dart` doit formater selon la langue (DH / درهم, dates en arabe), sans casser l'ordre des chiffres corrigé en M5 (étape 7a).
6. **Textes venant du serveur** : l'API envoie des **codes** (ex. `why: ['amounts_checked', 'real_photo_sent']`) et l'application les traduit ; garder le texte français en secours pour les anciens messages. Les questions de l'IA gardent `question_fr` et gagnent `question_ar` (traduction faite par la même tâche que `translation_fr`), affichée quand l'application est en arabe.
7. **Contrôle écran par écran** : pour chaque écran de `lib/app/screens.dart`, un widget test en `Locale('ar')` qui vérifie que la direction est RTL et qu'aucun texte affiché n'est une valeur de `app_fr.arb` (sauf données saisies par la vendeuse). Puis une capture de chaque écran en arabe, mobile et bureau, dans `docs/11-generic-platform/captures-ar/` pour la revue du propriétaire.

**Terminé quand :** le test de couverture est au vert (913/913), les widget tests en arabe passent, et le propriétaire a validé les captures.

---

## G8. Données de démo et de test

| Fichier | Changement |
|---|---|
| `supabase/seed.sql` (démo) | Converti : catégories de la boutique de bijoux, options « Finition » / « Taille », `store_kind = 'Bijoux fantaisie'`, un `store_profile` et des `ai_instructions` d'exemple ; phrases interdites « or massif », « garanti à vie » gardées comme **données** de cette boutique |
| `supabase/seed-blank.sql` | Boutique vierge : aucune catégorie, aucun produit, profil vide ; l'écran Produits montre l'état vide « Commencez par créer une catégorie » |
| `tools/validation/catalog-test.sql` | Converti au nouveau modèle (mêmes prix, stocks et villes : le [scénario sur téléphone](../10-validation/phone-scenario.md) ne change pas) |
| `tools/validation/catalog-test-generic.sql` (nouveau) | 2e boutique de test **non bijou**, par exemple une parfumerie et petit électroménager : 3 catégories, 8 produits, des produits avec 0, 1 et 2 options, une rupture, un pack, une offre |
| `tools/validation/add-photos.sh` | Accepte le catalogue générique (photos CC0 neutres, même méthode : Wikimedia Commons, licence vérifiée) |
| `docs/10-validation/phone-scenario.md` | Un 2e scénario court pour le catalogue générique (catégories → produits → commande) |

---

## G9. Validation et fusion

1. Base fraîche : `npx supabase db reset`, `npx supabase test db`, `npm test` (apps/api), `npm run test:live`, `flutter analyze`, `flutter test`, e2e.
2. Sur les vrais téléphones (numéro de test Meta) : le scénario bijoux **et** le scénario générique ; l'application en arabe sur tous les écrans.
3. Documentation : ce dossier (décisions confirmées, résultat), [database.md](../05-database/database.md) (nouvelles tables et colonnes), [tasks.md](../00-project/tasks.md), [CHANGELOG.md](../../CHANGELOG.md), [docs/README.md](../README.md).
4. Fusion **sans pull request** : `feat/generic-catalog` → `develop` → `main` en local, puis push (voir [CLAUDE.md](../../CLAUDE.md)).

---

## Risques

| Risque | Parade |
|---|---|
| La conversion de `metal` casse des commandes ou des messages existants | Conversion dans une seule migration, testée par pgTAP (mêmes nombres avant / après) ; `variant_label` copié avant de supprimer les colonnes |
| La vendeuse écrit des instructions qui contredisent la sécurité (« baisse les prix si on insiste ») | Les règles fixes sont avant ses instructions et le disent ; le serveur décide quand même (`negotiate`, contrôle des montants) ; test live dédié |
| Les instructions de la vendeuse font grossir le prompt et le coût | Limite de 4 000 caractères ; elles sont dans la partie fixe (cache d'OpenAI) |
| Un grand catalogue dépasse le prompt | G4 (`search_products` au-delà de 80 produits) |
| Traduction arabe incomplète ou fausse | Test de couverture + captures relues par le propriétaire |
| Beaucoup de fichiers touchés en même temps | Ordre G1 → G9, tests au vert à chaque étape, un commit par sous-étape |

## Décisions confirmées

Confirmées par le propriétaire le 25/10/2026 :

| # | Réponse |
|---|---|
| G-01 | Confirmée : catégories = table par boutique |
| G-02 | Confirmée : **2 options maximum** par produit (option1, option2) |
| G-03 | Confirmée : copie du libellé de variante dans `order_items.variant_label` |
| G-04 | Confirmée : règles de sécurité **non modifiables**, affichées en lecture seule, placées avant les instructions de la vendeuse |
| G-05 | Confirmée : « Informations produits et garanties » (`quality_sheet`) |
| G-06 | Confirmée : seuil de **80 produits** |
| G-07 | Confirmée : démo bijoux gardée comme exemple |
| G-08 | Confirmée : test de couverture ARB |
| Menu | Libellé du menu : « Informations produits et règles » |

