# EscalationCard

La carte d’escalade est le cœur du produit : la question du client, pourquoi l’IA escalade, le contexte, une réponse en un geste.

## Structure
1. En-tête : client (avatar, nom, numéro, âge de la question) + raison (`cod-tag`, icône + mot).
2. Corps : phrase de l’IA (« L’IA ne connaît pas la réponse… »), question citée en grand (`body-lg`) + traduction, contexte d’une ligne, réponses rapides (chips).
3. Pied : zone de réponse, contrôle segmenté « Retenir pour tous / Cas particulier » (par défaut : Retenir pour tous, sauf réclamation, retour et client en colère → Cas particulier), bouton principal « Envoyer au client ».

## Comportement
- Envoyer → toast « Réponse envoyée… » avec « Annuler » 5 s → la carte se replie en état « Envoyée ».
- « Retenir pour tous » crée une connaissance (voir KnowledgeCard).
- Raisons : question inconnue, ville inconnue, échange, retour, réclamation, client en colère, réponse bloquée par le contrôle.
