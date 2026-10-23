# 05 — Base de données (M1)

**Contenu**

| Fichier | Rôle |
|---|---|
| [database.md](database.md) | Le schéma (27 tables), la sécurité par boutique, comment lancer la base en local, les données de démo, les tests, le passage sur Supabase hébergé |
| [database-app-mapping.md](database-app-mapping.md) | Comment chaque écran de l'application lira la base, le jour où elle y sera branchée |

**Ce qui a été fait :** le 22/10, 8 migrations, 27 tables, sécurité (RLS) sur chaque table, données de démo de l'application chargées, 112 tests. Le 23/10, Supabase local installé sur ce Mac (Colima, sans Docker Desktop). Rien n'est encore envoyé sur Supabase hébergé.

**Pourquoi :** une base sûre dès le départ (chaque boutique ne voit que ses données) et testable entièrement en local, sans risque ni coût.
