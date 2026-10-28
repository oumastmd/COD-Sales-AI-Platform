# Journal de l'audit fonctionnel

> Une ligne par fonction essayée ([README](README.md)). Statut : **OK**, **KO** (ce qui s'est passé, la cause) ou **N/A**. Un KO corrigé garde sa trace : date, cause et commit du correctif, puis OK.

| # | Écran | Fonction | Statut | Date | Notes |
|---|---|---|---|---|---|
| 1 | Catégories | Supprimer une catégorie qui vient d'être créée | KO | 28/10/2026 | Signalé par le propriétaire : la catégorie reste affichée jusqu'au rechargement. Piste : les suppressions ne passent pas par le temps réel filtré (voir README) |
