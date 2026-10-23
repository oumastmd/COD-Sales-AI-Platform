import { editDistance, normalizeText } from '../../text/normalize.js';
import type { DeliveryCity } from './delivery.service.js';

export type CityMatch =
  | { status: 'found'; city: DeliveryCity }
  /** The city is in the table but the shop does not deliver there. */
  | { status: 'not_served'; city: DeliveryCity }
  /** Not in the table (or ambiguous): the AI must not quote anything and asks the seller. */
  | { status: 'unknown' };

/** Spelling mistakes tolerated by the length of the name: none for short names, one then two for longer ones. */
const tolerance = (name: string): number => (name.length <= 4 ? 0 : name.length <= 8 ? 1 : 2);

/**
 * Recognises the city a customer typed (« agadir », « اكادير », « f gadir », « marakech ») in the delivery table, by its name
 * or one of its other spellings. Three passes, most certain first: the whole text, the name inside the text, a near spelling
 * of a word of the text. A tie between two cities is « unknown »: the seller decides, the AI never picks.
 */
export function matchCity(cities: DeliveryCity[], text: string): CityMatch {
  const query = normalizeText(text);
  if (!query) return { status: 'unknown' };
  const names = cities.flatMap((city) => [city.name, ...city.altNames].map((name) => ({ city, name: normalizeText(name) })).filter((n) => n.name));

  const result = (city: DeliveryCity): CityMatch => ({ status: city.served ? 'found' : 'not_served', city });
  const only = (cityIds: Set<string>): DeliveryCity | null => {
    if (cityIds.size !== 1) return null;
    return cities.find((c) => c.id === [...cityIds][0]) ?? null;
  };

  const exact = only(new Set(names.filter((n) => n.name === query).map((n) => n.city.id)));
  if (exact) return result(exact);

  const padded = ` ${query} `;
  const contained = names.filter((n) => padded.includes(` ${n.name} `));
  if (contained.length > 0) {
    const longest = Math.max(...contained.map((n) => n.name.length));
    const best = only(new Set(contained.filter((n) => n.name.length === longest).map((n) => n.city.id)));
    return best ? result(best) : { status: 'unknown' };
  }

  const words = query.split(' ');
  let bestDistance = Infinity;
  let bestCities = new Set<string>();
  for (const n of names) {
    const size = n.name.split(' ').length;
    for (let start = 0; start + size <= words.length; start++) {
      const distance = editDistance(words.slice(start, start + size).join(' '), n.name);
      if (distance > tolerance(n.name)) continue;
      if (distance < bestDistance) {
        bestDistance = distance;
        bestCities = new Set([n.city.id]);
      } else if (distance === bestDistance) {
        bestCities.add(n.city.id);
      }
    }
  }
  const near = only(bestCities);
  return near ? result(near) : { status: 'unknown' };
}
