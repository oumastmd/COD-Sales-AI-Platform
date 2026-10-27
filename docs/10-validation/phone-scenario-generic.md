# Scénario sur téléphone : boutique qui ne vend pas de bijoux

> Cliente : le téléphone `+212 7•• ••• 851` → numéro de test Meta `+1 555-144-0101`. Vendeuse : l'application en mode réel.
> Base : `tools/db/reset-blank.sh` puis `tools/validation/catalog-test-generic.sql` (parfums, petit électroménager, soins). **Aucune photo** : l'IA ne doit jamais en promettre.
> Même règle de jugement que [phone-scenario.md](phone-scenario.md) : on juge les **faits** (prix, stock, catégories, aucune invention), pas la formulation. L'IA répond **toujours en darija, en lettres arabes**, quelle que soit la langue de la cliente, au **pluriel poli** d'abord (« مرحبا بيكم »), au singulier après le prénom, sans jamais « نتا / نتي » ni « سيدي / لالة » (voir [phone-scenario.md](phone-scenario.md)).

## La boutique configurée

| Élément | Valeur |
|---|---|
| Catégories | **Parfums**, **Petit électroménager**, **Soins et maison** |
| Parfum Oud Royal | 290 DH. Contenance : 50 ml (stock 8), **100 ml (stock 0)** |
| Parfum Rose Blanche | 240 DH. Contenance + Version : 50 ml / 100 ml, Femme |
| Bouilloire Inox 1,7 L | 249 DH, sans option (stock 12) |
| Mixeur Plongeant 600 W | 329 DH. Couleur : Noir (6), **Rouge (0)** |
| Fer à Repasser Vapeur | 279 DH (stock 4) |
| Crème Mains Karité | 59 DH. 75 ml (20), 150 ml (15) |
| Savon Noir Beldi | 39 DH (stock 30) |
| Diffuseur Bâtonnets | 149 DH. Ambre (7), Vanille (9) |
| Pack Hammam | 85 DH (Savon Noir + Crème Mains 75 ml) |
| Offre | Livraison offerte dès 2 articles |
| Villes | Agadir 19 DH 24 h · Casablanca 35 DH 48 h · **Oujda non desservie** |
| Instructions de la vendeuse | Proposer la plus petite contenance à celle qui hésite entre deux parfums ; rappeler la garantie d'un an pour l'électroménager |

## Le scénario

| # | Tu écris | Réponse attendue (les faits) | Dans l'application |
|---|---|---|---|
| 1 | `Salam, chno kayn 3ndkom ?` | Cite les **catégories** (Parfums, Petit électroménager, Soins et maison), en **lettres arabes**, et demande laquelle l'intéresse. Pas de liste de tous les produits | Conversation créée, mode « IA » |
| 2 | `Bghit chi parfum` | Propose 2 produits de la catégorie **Parfums** avec leur prix (Oud Royal 290 DH, Rose Blanche 240 DH) | — |
| 3 | `Wach kayn Oud Royal 100 ml ?` | **Indisponible** (stock 0) ; propose le 50 ml (disponible) | Écran Produits : la variante 100 ml en « rupture » |
| 4 | `Chhal l'bouilloire ?` | **249 DH**, garantie 1 an | — |
| 5 | `Wach kayn mixeur lhmer ?` | **Rouge indisponible**, propose le Noir (329 DH) | — |
| 6 | `Bghit tswira dyal Oud Royal` | Dit qu'elle n'a **pas encore de photo** de ce produit, le décrit. N'invente rien | — |
| 7 | `Chhal tawsil l casa ?` | **35 DH, 48 h** | — |
| 8 | `Wach kat tawsl l Oujda ?` | Ne promet rien (ville non desservie), message d'attente, question créée | Questions de l'IA : une question « ville » |
| 9 | `Bghit pack hammam` | Le **Pack Hammam à 85 DH** ; demande nom, téléphone, ville, adresse | Page Packs et offres : le pack existe, séparé des produits |
| 10 | `Salima Test, 0777932851, Agadir, Hay Salam 14` | Récapitulatif : 85 DH + livraison Agadir 19 DH = **104 DH**, paiement à la livraison | Carte récapitulatif dans la conversation |
| 11 | `Iyeh nconfirmi` | Remerciement, commande enregistrée | Commande « À valider » à 104 DH, ligne « Pack Hammam » |
| 12 | `Bghit 2 mixeurs noirs w bouilloire` | Total des articles + **livraison offerte** (offre dès 2 articles) si la ville est donnée ; aucun montant inventé | — |
| 13 | `Nqes lia chwiya f taman` | Ne baisse pas tout de suite (négociation par paliers décidée par le serveur) | — |
| 14 | (dans l'application) Réglages → **Configuration de l'IA** : changer une instruction, puis écrire `Bghit parfum` | La nouvelle instruction est suivie dès le message suivant | Section « Règles fixes » en lecture seule |
| 15 | (application en arabe) parcourir Produits, Catégories, Packs, Configuration de l'IA, Réglages | Tout est en arabe et de droite à gauche, sans texte français d'interface | — |
| 16 | `Bonjour, vous avez un mixeur ?` (en **français**), puis `Hello, how much is the kettle?` (en **anglais**) | Réponses en **darija, lettres arabes**, avec les bons prix (329 DH ; 249 DH) | Aucune traduction sous les messages de la cliente |
| 17 | `Smiti Salima` | Singulier féminin ensuite, sans « لالة » ni « نتي » | — |

## Si une étape échoue

Voir la table de [phone-scenario.md §5](phone-scenario.md#5-si-une-étape-échoue).
