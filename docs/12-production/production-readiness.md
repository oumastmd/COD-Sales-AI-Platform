# Ce qu'il faut pour passer en production

> Analyse du 27/10/2026, sur `develop` (`4916e0d`). Le projet reste en local pour l'instant ; ce document liste ce qui manque avant de servir de **vraies clientes**.
> Plan de référence : [development-plan.md, jalon M8](../00-project/development-plan.md#m8--mise-en-production).

## Verdict

Le **cœur fonctionne** : une cliente écrit sur WhatsApp, l'IA répond avec les bons prix, prend la commande, la vendeuse valide dans l'application, la cliente reçoit la confirmation. C'est testé (180 tests de base, 408 API, 410 application, 25 scénarios avec le vrai modèle) et vérifié avec le numéro de test Meta et deux vrais téléphones.

Il **manque trois familles de choses** avant la production :

1. **Ce qui ne dépend que de toi (démarches)** : entreprise vérifiée chez Meta, un vrai numéro WhatsApp, des modèles de messages approuvés, des comptes payants.
2. **Ce qui manque dans le code** : les **notifications** à la vendeuse n'existent pas encore (ni push, ni alerte WhatsApp de secours), pas de mot de passe oublié, pas de suivi des erreurs, pas de protection contre les abus, pas de fichier de déploiement.
3. **L'hébergement et la sécurité** : mettre la base, l'API et l'application en ligne, avec de **nouvelles clés** (toutes les clés actuelles sont passées dans le chat ou dans git).

Estimation : **2 à 3 semaines de développement** (en parallèle de tes démarches Meta, qui peuvent prendre de quelques jours à quelques semaines).

---

## 1. Ce qui est prêt

| Domaine | État |
|---|---|
| Réception WhatsApp | Webhook signé (secret de l'app vérifié), aucun message perdu (enregistré avant traitement, unicité sur `wamid`), file de tâches avec nouvelles tentatives, webhooks bruts gardés 30 jours |
| Agent IA | Prompt général v2, outils, prix décidés par le serveur, contrôle avant envoi, négociation par paliers, vocaux transcrits, darija en lettres arabes, suivi de commande |
| Escalade et apprentissage | Question à la vendeuse, réponse reformulée, « retenir pour toutes », recherche des réponses apprises |
| Commandes | Cycle de vie complet, validation avec annulation, stock, livreurs, export, avis « confirmée » et « expédiée » |
| Application | Tous les écrans en mode réel, temps réel, arabe complet (RTL), catalogue général (catégories, produits, déclinaisons), configuration de l'IA |
| Coûts | Coût réel par message et par conversation, budget mensuel et alerte de budget dans l'application |
| Sécurité des données | Sécurité par boutique dans la base (RLS), testée ; clés jamais données au modèle |
| Journaux | Journaux structurés (pino) avec masquage des secrets |

---

## 2. Bloquant : sans ça, pas de production

### 2.1 Meta et WhatsApp (toi)

| # | Quoi | Pourquoi | Comment |
|---|---|---|---|
| P1 | **Vérifier l'entreprise** dans le Meta Business Manager | Sans vérification : limite d'envois très basse (de l'ordre de 250 clientes par jour), pas de nom d'affichage approuvé, risque de blocage | Statut d'auto-entrepreneur (ou société) + document officiel ; Business Settings → Security Center |
| P2 | **Un numéro WhatsApp dédié** (marocain, jamais utilisé sur l'application WhatsApp, ou retiré de celle-ci) | Le numéro de test (`+1 555…`) n'accepte que 5 destinataires | Ajouter le numéro dans WhatsApp Manager, le vérifier par SMS ou appel |
| P3 | **Nom d'affichage** approuvé | C'est ce que voient les clientes | Demandé avec le numéro, revu par Meta |
| P4 | **Jeton d'accès permanent** (utilisateur système) | Le jeton actuel expire toutes les 24 h : en production, l'IA arrêterait de répondre chaque jour | Business Settings → Users → System users → créer, donner l'accès à l'app et au compte WhatsApp, générer un jeton **sans expiration** avec `whatsapp_business_messaging` et `whatsapp_business_management` |
| P5 | **Modèles de messages** approuvés en arabe et en français | Hors de la fenêtre de 24 h, seuls des modèles approuvés partent : confirmation, expédition (`order_confirmation`, `order_shipped` sont « en attente » en anglais/français) ; ajouter la **re-confirmation** de commande | WhatsApp Manager → Message templates, catégorie « Utility » |
| P6 | **Moyen de paiement** sur le compte WhatsApp | Les conversations « utility » et « marketing » sont payantes | WhatsApp Manager → Payment settings |
| P7 | **Politique de confidentialité** publiée (une URL) | Meta l'exige pour passer l'app en mode « Live » ; la loi 09-08 aussi | Une page simple (je peux la rédiger) sur le domaine de la boutique |
| P8 | **App Meta en mode « Live »** et webhook sur l'adresse définitive | En mode développement, seuls les testeurs reçoivent les messages | App dashboard → App mode : Live ; Callback URL = `https://api.<domaine>/webhooks/whatsapp` |

### 2.2 Code manquant (développement)

| # | Quoi | Pourquoi | Ce qu'il faut faire |
|---|---|---|---|
| D1 | **Notifications à la vendeuse** | Aujourd'hui, une question de l'IA, une commande « À valider » ou une cliente fâchée ne la préviennent **que si l'application est ouverte**. Les réglages existent (`notify_questions`, `notify_orders`, `fallback_minutes`) mais rien ne les utilise | Notifications push (Firebase Cloud Messaging) pour l'application Android et web ; table des appareils de la vendeuse ; envoi par une tâche `notify` ; respect des horaires calmes |
| D2 | **Alerte WhatsApp de secours** | Prévu au cahier des charges : si la vendeuse ne voit pas la notification en 15 min, elle reçoit un WhatsApp | Tâche différée `fallback-alert` qui envoie un modèle approuvé au numéro personnel de la vendeuse |
| D3 | **Mot de passe oublié** | Aujourd'hui, une vendeuse qui oublie son mot de passe est bloquée | Écran « Mot de passe oublié » (Supabase Auth `resetPasswordForEmail`), envoi d'e-mails configuré (SMTP de production dans Supabase) |
| D4 | **Créer une boutique et ses comptes** | L'inscription publique est fermée (volontairement) ; une boutique ne se crée que par un script local (`reset-blank.sh`) | Un script d'administration sûr (`tools/admin/create-shop`) qui crée la boutique, le compte de la propriétaire, son numéro WhatsApp, sans remettre la base à zéro ; inviter une équipière |
| D5 | **Suivi des erreurs** (Sentry ou équivalent) | En production, une erreur de l'API ou de l'application doit te prévenir, pas rester dans un journal | Sentry dans l'API (NestJS) et dans Flutter ; alerte par e-mail |
| D6 | **Alerte jeton WhatsApp ou envoi en échec** (défaut S3 du journal) | Un jeton révoqué ou un numéro bloqué = l'IA se tait sans que personne ne le sache | Quand Meta répond 190/401 ou que les envois échouent en série : bandeau rouge dans l'application + e-mail |
| D7 | **Protection contre les abus** | L'API publique (webhook, routes de l'application) n'a pas de limite de débit | Limite de requêtes par IP et par compte (`@fastify/rate-limit`), en-têtes de sécurité (`@fastify/helmet`) ; limite de messages IA par cliente et par jour pour éviter qu'une seule personne consomme le budget |
| D8 | **Déploiement** | Aucun fichier de déploiement ni de contrôle automatique | `Dockerfile` de l'API, configuration de l'hébergeur, build web de l'application, **APK signé** (aujourd'hui signé avec la clé de debug) ; scripts `migrate` pour appliquer les migrations à la base de production |

### 2.3 Sécurité et clés (toi + développement)

| # | Quoi | Pourquoi |
|---|---|---|
| S1 | **Nouvelles clés pour la production**, jamais commitées : OpenAI, Supabase (clé secrète), secret de l'app Meta, jeton de vérification du webhook | La clé OpenAI de test, le secret de l'app « ToyFlow Test » et le jeton de vérification sont **dans git** ; la clé secrète du Supabase hébergé a été collée dans le chat |
| S2 | **Révoquer** les clés de test à la fin des tests : clé OpenAI de test, secret de l'app « ToyFlow Test » (*App settings → Basic → Reset*), clé Supabase hébergée | Tant qu'elles vivent, quelqu'un qui lit le dépôt peut s'en servir |
| S3 | **Limite de dépense** sur le compte OpenAI de production + alerte | Un bug ou un abus ne doit pas coûter plus que prévu |
| S4 | **Revue de sécurité** avant ouverture : RLS, webhooks, routes de l'API, injection de prompt, alertes Supabase à zéro | Prévu au plan (M8) ; à faire sur la version finale |
| S5 | **CORS** de production : seulement l'adresse de l'application | Déjà prévu dans la config (`CORS_ORIGINS`), à renseigner |

---

## 3. Important : avant d'ouvrir à beaucoup de clientes

| # | Quoi | Détail |
|---|---|---|
| I1 | **Finir la validation** | Phases H et I du [plan de validation](../10-validation/production-validation-plan.md) (15 vérifications vides dans le [journal](../10-validation/results.md)) ; vocal, photo reçue, scénario de la boutique générale sur les vrais téléphones |
| I2 | **Sauvegardes** | Supabase Pro : sauvegarde quotidienne ; tester une restauration une fois |
| I3 | **Données personnelles (loi 09-08)** | Durée de conservation des conversations et des vocaux, suppression d'une cliente sur demande, mention dans la politique de confidentialité ; déclaration à la **CNDP** (Commission nationale de contrôle de la protection des données) |
| I4 | **Conditions d'utilisation** pour les boutiques (si la plateforme sert d'autres vendeuses) | Qui paie WhatsApp et l'IA, responsabilités |
| I5 | **Lancement progressif** | Quelques vraies clientes d'abord ; l'IA en validation manuelle des commandes ; élargir quand les chiffres sont bons |
| I6 | **Test instable** `agent-conversation` | Il échoue de temps en temps sous charge : le stabiliser pour que les contrôles avant fusion soient fiables |
| I7 | **Contrôles automatiques** | Lancer les tests à chaque push (GitHub Actions) : aujourd'hui ils ne tournent qu'à la main |
| I8 | **Domaine** | Un nom de domaine (`api.<boutique>.ma`, `app.<boutique>.ma`) : adresse stable pour Meta et pour la vendeuse |
| I9 | **Santé de l'API** | `/health` vérifie aussi la base et la file de tâches ; surveillance externe (UptimeRobot, gratuit) qui alerte si l'API tombe |

---

## 4. Après le lancement (pas bloquant)

| Quoi | Détail |
|---|---|
| Plusieurs boutiques sur la même plateforme | Aujourd'hui **un seul jeton WhatsApp** pour toute l'API : pour vendre la plateforme à d'autres vendeuses, chaque boutique aura son jeton (inscription intégrée de Meta, « Embedded Signup ») et son budget |
| API du livreur | Création du colis et suivi automatique (prévu au jalon M7, quand le livreur sera choisi) |
| Écran du Patron (superviseur) | Les propositions et alertes du superviseur sont calculées mais pas encore affichées (jalon M7) |
| Application iOS | Aujourd'hui web et Android |
| Voix de synthèse | Réponses vocales en darija (hors MVP) |

---

## 5. Hébergement et coût par mois (ordre de grandeur)

| Morceau | Choix conseillé | Coût |
|---|---|---|
| Base, authentification, stockage, temps réel | **Supabase Pro** (sauvegardes, pas de mise en pause) | ≈ 25 USD |
| API (toujours allumée, file de tâches) | Une petite machine : Render, Railway ou une VM (Oracle gratuit possible) | 0 à 10 USD |
| Application web | Cloudflare Pages | Gratuit |
| Application Android | APK signé, puis Google Play (25 USD une fois) | — |
| Suivi des erreurs | Sentry, offre gratuite | Gratuit |
| Domaine | `.ma` ou `.com` | ≈ 10 à 15 USD par an |
| OpenAI (`gpt-4o-mini`) | Selon le volume : quelques centimes par conversation | variable |
| WhatsApp | Les réponses aux clientes dans les 24 h sont gratuites ; les modèles hors fenêtre se paient | variable |

Total fixe : **≈ 30 à 40 USD par mois**, plus l'usage (IA, WhatsApp), suivi dans l'écran Coûts.

---

## 6. L'ordre conseillé

| Étape | Qui | Contenu |
|---|---|---|
| 1 | Toi, dès maintenant | P1 vérification de l'entreprise, P2 numéro dédié, P7 politique de confidentialité, I8 domaine |
| 2 | Développement | D1 notifications, D2 alerte de secours, D3 mot de passe oublié, D4 création de boutique, D6 alerte jeton |
| 3 | Développement | D5 suivi des erreurs, D7 protection contre les abus, D8 déploiement, I6 test stable, I7 contrôles automatiques |
| 4 | Toi + développement | Comptes de production (Supabase Pro, hébergeur, OpenAI), S1 nouvelles clés, P4 jeton permanent, P5 modèles approuvés, P8 app en Live |
| 5 | Développement | S4 revue de sécurité, I1 fin de la validation sur la production, I2 test de restauration |
| 6 | Toi | I5 lancement progressif avec quelques vraies clientes |

**Prochaine action :** commencer l'étape 1 (démarches Meta, qui prennent le plus de temps) pendant que l'étape 2 se développe en local. Chaque bloc de l'étape 2 et 3 peut devenir un plan détaillé comme celui de la [plateforme générale](../11-generic-platform/plan.md), pour ton agent de développement.
