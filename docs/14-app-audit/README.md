# Audit fonctionnel de l'application : chaque fonction, chaque écran

> Branche : `feat/app-functional-audit` (créée depuis `develop`, 28/10/2026). Travail de l'agent de développement.
> Conception : Claude. Les corrections de l'agent de vente (conversation WhatsApp) sont faites ailleurs, sur `feat/sales-agent-fusha` : **ne pas toucher** à `apps/api/src/modules/sales-agent/` ni à `apps/api/test/live/` sur cette branche.

## Pourquoi

Le propriétaire a trouvé un défaut que les tests n'ont pas vu : **une catégorie créée puis supprimée reste affichée** dans l'écran Catégories (il faut recharger la page). Les tests vérifient le code, pas ce que la vendeuse voit vraiment après chaque action. Le même défaut existe probablement ailleurs.

Objectif : **essayer chaque fonction de l'application en vrai** (mode réel, base locale, API), vérifier ce qui se passe **dans l'écran, dans la base et sur un 2e écran ouvert**, corriger chaque défaut avec un test qui l'aurait attrapé.

## Piste pour le premier défaut (à vérifier, pas à croire)

Les écrans se mettent à jour par le temps réel de Supabase : `apps/app/lib/data/supabase/supabase_support.dart` s'abonne à chaque table avec le filtre `shop_id=eq.<boutique>` (`PostgresChangeFilter`). **Supabase ne transmet pas les suppressions (`DELETE`) à un abonnement filtré** : l'ancienne ligne ne contient que la clé primaire, le filtre ne peut pas la reconnaître. Donc **aucune suppression** ne met l'écran à jour, sur aucune table : catégories, produits, variantes, packs, offres, villes, livreurs, réponses apprises, phrases interdites…

Correction à étudier :
1. Après une action de la vendeuse (créer, modifier, supprimer), le dépôt relit lui-même la liste concernée (ne pas dépendre du temps réel pour sa propre action).
2. Pour les suppressions faites ailleurs (2e appareil, API) : un abonnement `DELETE` **sans filtre** par table, qui déclenche seulement une relecture (la relecture, elle, reste filtrée par la sécurité de la base : aucune donnée d'une autre boutique n'arrive).
3. Un test qui échoue avant la correction : créer puis supprimer une catégorie via le dépôt Supabase réel (`test/data/supabase_repositories_test.dart`) et vérifier que le flux émet la liste sans elle.

## Méthode, pour chaque fonction

| Vérifier | Comment |
|---|---|
| L'écran | L'action donne un retour (chargement, toast de succès ou d'erreur), le bouton ne se clique pas deux fois, la liste change **sans recharger la page** |
| La base | La ligne attendue existe, a changé ou a disparu (`docker exec … psql`) ; rien d'autre n'a bougé |
| Un 2e écran | Un 2e onglet ouvert sur la même boutique se met à jour tout seul (temps réel) |
| Le journal de l'API | Pas d'erreur (`/tmp/api-real.log` ou la sortie de `scripts/real.sh`) ; la bonne route a répondu |
| L'arabe | La même action, application en arabe : textes, sens droite-gauche |
| Le cas d'erreur | Champ vide, valeur trop longue, doublon, réseau coupé : message clair, rien de cassé |

**Tests de l'audit** (`apps/app/test/live/`) : la vraie application sur la vraie pile locale (écran + base + 2e appareil ; l'API de `test/e2e/e2e-server.test.ts` avec modèle scripté et faux Meta). Hors du lancement par défaut :

```
npx supabase db reset && flutter test --dart-define=LIVE=true --concurrency=1 test/live
```

Remettre la base à zéro ensuite (ces tests modifient la boutique de démonstration).

Lancement à la main : `npx supabase db reset` puis `tools/db/reset-blank.sh` (identifiants dans `apps/api/.env.seller`), `tools/validation/catalog-test.sql`, `tools/validation/add-photos.sh`, `apps/api/scripts/real.sh` (ou `FAKE_GRAPH=1` pour ne rien envoyer à WhatsApp), application : `flutter run -d web-server --web-port 8765 --dart-define=DATA_SOURCE=live`. Les clientes peuvent être simulées : `tools/validation/sim.sh`.

## La liste à couvrir

Chaque ligne = une vérification dans [results.md](results.md) (OK / KO + ce qui s'est passé + commit du correctif).

| Écran | Fonctions à essayer |
|---|---|
| Bienvenue, connexion, verrouillage | Premier lancement, connexion juste / fausse, déconnexion, verrouillage et retour |
| Accueil | Chiffres du jour, « Ce que l'IA vient de faire », liens vers chaque file, mise à jour en direct quand une cliente écrit |
| Conversations | Liste, non lus, recherche, filtres ; ouvrir, lu / non lu ; **Prendre la main**, écrire, **Rendre la main** ; pause de l'IA ; vocal, photo, récapitulatif, « pourquoi » d'un message ; message en échec et sa raison |
| Questions de l'IA | Répondre « pour toutes » / « cas particulier », la question quitte la file, badge ; 2 clics rapides ; ajouter une ville depuis une question de ville |
| À traiter | Marquer traité, la file et le badge changent |
| Validation | Valider, **Annuler** pendant 5 s, valider de nouveau ; stock avant / après ; confirmation envoyée |
| Commandes et détail | Filtres, recherche, chaque changement de statut, choix du livreur, historique, commande créée à la main, export |
| **Produits** | Créer (0, 1, 2 options), modifier, désactiver, **supprimer**, filtres (catégorie, rupture, photos manquantes), recherche ; stock et photo d'une variante ; supprimer une variante |
| **Catégories** | Créer, renommer, décrire, réordonner, désactiver, **supprimer** (vide et non vide) |
| Packs et offres | Créer, modifier, activer / désactiver, **supprimer** un pack et une offre |
| Villes | Ajouter, tarif, délai, desservie / non, **supprimer** |
| Livreurs | Ajouter, villes servies, activer, **supprimer** ; export |
| Configuration de l'IA | Profil, instructions, « texte par défaut », ton, emojis, négociation ; quitter l'écran juste après avoir tapé |
| Informations produits et règles | Fiche, politique de retour, phrases interdites : ajouter et **supprimer** |
| Ce que l'IA a appris | Modifier, désactiver, **supprimer** une réponse |
| Bac à sable | Envoyer, vocal, remise à zéro ; rien ne touche aux vraies données |
| Coûts, Statistiques | Chiffres cohérents avec la séance ; périodes |
| Notifications | Liste, lu / non lu, état vide |
| Réglages | Chaque interrupteur et chaque champ : enregistré, relu après rechargement |
| Plus, navigation | Chaque lien du menu (mobile et bureau), retour arrière, liens profonds (`/produits/<id>`), ancienne adresse `/catalogue` |

## Règles

- Lire [CLAUDE.md](../../CLAUDE.md) : pas de pull request, commit et push directs sur `feat/app-functional-audit` ; ne jamais lancer `dart format` sur `apps/app`.
- **Chaque défaut** : une ligne KO dans `results.md`, la cause, un **test qui échoue avant la correction**, la correction, la ligne passe à OK avec le commit.
- Corriger la cause commune une fois (ex. les suppressions en temps réel) plutôt qu'écran par écran.
- Chaque suite sur une base fraîchement remise à zéro, une à la fois : `npx supabase test db`, `npm test` (apps/api), `flutter analyze`, `flutter test`.
- Ne pas fusionner dans `develop` ni `main` : le propriétaire le demandera.
- Résumé en français à la fin de chaque écran terminé : vérifications faites, défauts trouvés et corrigés, tests.
