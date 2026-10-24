import { z } from 'zod';
import { CITY_NOT_GIVEN, cityWasGiven, defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

export const getDeliveryFee = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'get_delivery_fee',
    "Tarif et délai de livraison d'une ville, d'après le tableau de la boutique. Reconnaît les écritures de la cliente (agadir, اكادير, casa...). Si la ville est inconnue ou non desservie, ne cite aucun tarif : appelle escalate (reason city).",
    z.object({ city_text: z.string().min(1).max(120).describe('La ville comme la cliente l\'a écrite') }),
    async ({ city_text }) => {
      const match = await deps.delivery.resolveCity(deps.database.db, state.shopId, city_text);
      const names = [city_text, ...(match.status === 'unknown' ? [] : [match.city.name, ...match.city.altNames])];
      if (!(await cityWasGiven(deps, state, names))) return CITY_NOT_GIVEN;
      if (match.status === 'unknown') return { ok: true, status: 'unknown', next: 'escalate avec reason city, sans promettre ni tarif ni délai' };
      if (match.status === 'not_served') return { ok: true, status: 'not_served', city: match.city.name, next: 'escalate avec reason city, sans promettre ni tarif ni délai' };
      return { ok: true, status: 'found', city: match.city.name, feeDh: match.city.feeDh, deliveryHours: match.city.deliveryHours };
    },
  );
