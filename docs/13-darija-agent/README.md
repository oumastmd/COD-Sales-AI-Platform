# L'agent parle seulement la darija, en lettres arabes

> Branche : `feat/darija-only-agent` (créée depuis `develop`, 27/10/2026).
> Conception : Claude. Développement : l'agent de développement, en suivant [plan.md](plan.md) étape par étape.

## L'objectif

La plateforme sert des **boutiques marocaines** qui vendent à des **clientes marocaines**. Aujourd'hui, l'agent répond en français à une cliente qui écrit en français, et la plateforme traduit en français ce que disent les clientes.

Le propriétaire veut :

1. **L'agent parle seulement la darija, en lettres arabes**, avec toutes les clientes, quoi qu'elles écrivent : français, anglais, darija en lettres latines, arabe standard. Il comprend tout, il répond toujours en darija en lettres arabes.
2. **Le français n'existe que dans l'interface** de la plateforme (l'application en français ou en arabe, par i18n), **jamais dans la conversation avec la cliente**.
3. **Plus de traduction en français** des messages des clientes dans les conversations de la plateforme : la vendeuse est marocaine, elle lit la darija.
4. **L'agent commence toujours au pluriel poli** (« مرحبا بيكم »، « شنو بغيتو؟ »). Il ne dit **ni « سيدي » ni « لالة »**. Quand il connaît le genre de la personne par son **prénom**, il lui parle au **singulier** (masculin ou féminin). Il n'emploie jamais les pronoms « نتا » ou « نتي ».
5. **Ne rien casser** : la règle d'or (le serveur décide des prix), le contrôle avant envoi et toutes les suites de tests restent au vert.

## Décisions de conception (proposées, à confirmer à l'étape R0)

| # | Décision | Pourquoi |
|---|---|---|
| R-01 | L'agent répond **toujours en darija en lettres arabes**, quelle que soit la langue de la cliente | Demande du propriétaire ; la darija en lettres latines donne des phrases peu claires |
| R-02 | **Confirmée par le propriétaire (27/10/2026)** : toujours commencer **au pluriel poli** (« مرحبا بيكم »، « شنو بغيتو؟ »، « عندكم »). **Pas de « سيدي » ni de « لالة »**. Dès que le **prénom** donne le genre (« smiti Khadija », « ana Karim »), passer au **singulier** de ce genre (« بغيتي » pour une femme ou un homme selon l'accord, « مرحبا بيك »). Les pronoms « نتا / نتي / انتا / انتي / نتايا / نتيا » restent interdits dans tous les cas | Respect ; ne pas deviner le genre ; le pluriel poli est naturel au Maroc |
| R-03 | Le **serveur** l'impose dans le contrôle avant envoi : une réponse qui n'est pas en lettres arabes, qui contient « نتا / نتي… », ou « سيدي / لالة » comme forme d'adresse, est refusée et refaite (comme un montant inventé). Le pluriel avant le prénom reste une consigne du prompt (difficile à vérifier sans faux refus) | Le prompt seul ne suffit pas ; le contrôle garantit la règle |
| R-04 | **Plus de traduction en français des messages des clientes** (textes et vocaux) : la file `translate-message` et `translation_fr` ne sont plus utilisées ; l'application n'affiche plus de traduction. Les colonnes restent en base (aucune donnée supprimée) | Demande du propriétaire ; et moins d'appels au modèle |
| R-05 | Les **questions de l'IA à la vendeuse** et les **demandes « à traiter »** gardent leur texte pour la vendeuse en français et en arabe (`question_fr`/`question_ar`, `summary`/`summary_ar`) : ce sont des textes de l'**interface**, affichés dans la langue de l'application | Le français reste permis dans la présentation de la plateforme |
| R-06 | La **réponse de la vendeuse** (écrite en français, en arabe ou en darija) est toujours reformulée **en darija en lettres arabes** avant de partir | Une seule langue côté cliente |
| R-07 | Les **messages fixes** (attente, récapitulatif, remerciement, confirmation et expédition de commande) n'existent plus qu'en darija en lettres arabes, **au pluriel poli** (ils partent sans savoir le genre). Les **modèles Meta** sont créés **en arabe** (`ar`) | Même règle pour les messages écrits d'avance |
| R-08 | Les **consignes internes** du modèle (prompt, champs `next` des outils) restent écrites en français : la cliente ne les voit jamais, et le contrôle avant envoi garantit la langue de sortie | Réécrire tout le prompt en arabe est risqué et ne change rien pour la cliente |
| R-09 | `conversations.language` reste (langue **détectée** de la cliente, pour les statistiques), mais ne choisit plus la langue de la réponse | Pas de migration destructive |

## Résultat (27/10/2026)

Étapes R0 à R8 faites sur `feat/darija-only-agent`, rien n'est fusionné.

| Suite (base remise à zéro avant chacune) | Résultat |
|---|---|
| `npx supabase test db` | 185 tests (180 + 5 nouveaux : `16_knowledge_forms`) |
| `npm test` (`apps/api`) | 429 tests (+1 ignoré) |
| `npm run test:live` (vrai modèle `gpt-4o-mini`) | 31/31 (nouveau `darija.live.ts` : 6 scénarios, réussis deux fois de suite) ; un test sur 31 échoue de temps en temps tout seul (réponse du modèle) |
| `flutter analyze` / `flutter test` | aucune erreur / 412 tests (+1 ignoré) |
| Scénario de bout en bout (`--dart-define=E2E=true`) | réussi |

**Restent à faire par le propriétaire** : (1) créer chez Meta les modèles `order_confirmation_ar` et `order_shipped_ar` (voir `plan.md` R2) ; sans eux, la confirmation et l'expédition ne partent hors de la fenêtre de 24 h qu'avec une erreur ; (2) la validation sur de vrais téléphones (R8 point 2), avec [phone-scenario.md](../10-validation/phone-scenario.md) ; (3) fusionner quand tout est validé.

**Ce qui a été décidé en route** (non prévu par le plan) :

- Les réponses apprises ne sont plus retrouvées par la traduction française : chaque réponse a deux vecteurs (sa question, et sa question avec ses versions en darija arabe et latine) et la darija en lettres latines d'une cliente est aussi comparée en lettres arabes (voir `plan.md` R5 et le CHANGELOG pour les mesures).
- Le récapitulatif de commande que la cliente lit (« ملخص الطلب ديالكم »، « المجموع »، « التوصيل ل »…) est aussi en darija.
- Si le modèle est indisponible, la réponse de la vendeuse part telle qu'elle l'a écrite (une réponse vaut mieux que rien).
- Dans le bac à sable de démonstration, une réponse apprise est donnée telle que la vendeuse l'a écrite (elle n'est pas reformulée) ; en mode réel, le serveur la reformule.

## Ce qu'il y a dans ce dossier

| Fichier | Contenu |
|---|---|
| [plan.md](plan.md) | Les étapes R0 à R8 : pour chacune, les fichiers à changer, ce qui change, les tests, et quand l'étape est terminée |

## Règles pour l'agent de développement

- Lire [CLAUDE.md](../../CLAUDE.md) avant de commencer : **pas de pull request**, commit et push directs sur `feat/darija-only-agent`.
- **Ne rien casser** : une étape = tous les tests au vert avant la suivante, chaque suite sur une base fraîchement remise à zéro (`npx supabase db reset`, puis `npx supabase test db`, `npm test` dans `apps/api`, `flutter analyze` et `flutter test` dans `apps/app`). Une suite à la fois : la suite API écrit des coûts en base.
- Tout changement du prompt, des outils ou du contrôle avant envoi : `npm run test:live` et le résultat dans le message de commit.
- Ne jamais lancer `dart format` sur `apps/app`.
- Ne pas fusionner dans `develop` ni `main` : le propriétaire le demandera.
- Écrire l'avancement dans [tasks.md](../00-project/tasks.md) et [CHANGELOG.md](../../CHANGELOG.md).
