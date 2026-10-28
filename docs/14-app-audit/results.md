# Journal de l'audit fonctionnel

> Une ligne par fonction essayée ([README](README.md)). Statut : **OK**, **KO** (ce qui s'est passé, la cause) ou **N/A**. Un KO corrigé garde sa trace : date, cause et commit du correctif, puis OK.

| # | Écran | Fonction | Statut | Date | Notes |
|---|---|---|---|---|---|
| 1 | Catégories | Supprimer une catégorie qui vient d'être créée | OK (était KO) | 28/10/2026 | Signalé par le propriétaire : la catégorie restait affichée jusqu'au rechargement. **Cause (confirmée)** : `watchQuery` s'abonnait avec le filtre `shop_id=eq.…` ; Supabase ne transmet pas une suppression à un abonnement filtré (la ligne supprimée ne contient que sa clé). Valait pour **toutes** les tables suivies. **Correction** : un abonnement `DELETE` sans filtre par table, qui relance seulement la relecture (filtrée par les politiques de la base). Test `deletions reach a stream that stays open` (catégorie, bijou, variante, pack, offre, ville, livreur, phrase interdite) : 3 échecs avant, 3 réussites après. Commit : voir l'historique de `supabase_support.dart` |
| 2 | Toutes les listes | Suppression faite sur un autre appareil ou par l'API | OK (était KO) | 28/10/2026 | Même cause et même correction que la ligne 1 (variante, pack, offre, ville, livreur, phrase interdite supprimés par le client Supabase directement, flux resté ouvert) |
