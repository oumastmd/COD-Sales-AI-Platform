// Ported from LEARNED0, QUALITY0, BANNED0 and the return policy of initState()
// in prototype/canvas/Main.dc.html.
import '../../models/knowledge.dart';
import 'seed_time.dart';

/// The 7 answers the AI already learned.
List<LearnedAnswer> seedLearned() => [
  LearnedAnswer(
    id: 'L1',
    question: 'Vous livrez le dimanche ?',
    answer: 'Oui à Agadir, le dimanche aussi. Dans les autres villes, du lundi au samedi.',
    sourceCustomer: 'Hind B.',
    date: date(2, 10),
    uses: 14,
  ),
  LearnedAnswer(
    id: 'L2',
    question: 'Je peux payer par virement ou par carte ?',
    answer: 'Le paiement se fait uniquement à la livraison, en espèces.',
    sourceCustomer: 'Amal Z.',
    date: date(28, 9),
    uses: 22,
  ),
  LearnedAnswer(
    id: 'L3',
    question: 'La bague est réglable ?',
    answer: 'Non, chaque bague a sa taille, de 52 à 58. Nous vous aidons à trouver la vôtre.',
    sourceCustomer: 'Wiam N.',
    date: date(5, 10),
    uses: 9,
  ),
  LearnedAnswer(
    id: 'L4',
    question: 'Vous avez une boutique physique ?',
    answer: 'Nous vendons uniquement en ligne, avec livraison partout au Maroc.',
    sourceCustomer: 'Siham D.',
    date: date(30, 9),
    uses: 11,
  ),
  LearnedAnswer(
    id: 'L5',
    question: 'Je peux commander pour quelqu’un d’autre ?',
    answer: 'Oui. Donnez le nom, l’adresse et le téléphone de la personne qui reçoit.',
    sourceCustomer: 'Btissam K.',
    date: date(9, 10),
    uses: 6,
  ),
  LearnedAnswer(
    id: 'L6',
    question: 'Le bijou est livré dans une boîte ?',
    answer: 'Oui, chaque bijou est livré dans une pochette en velours.',
    sourceCustomer: 'Chaimae R.',
    date: date(26, 9),
    uses: 17,
  ),
  LearnedAnswer(
    id: 'L7',
    question: 'Je peux changer l’adresse après la commande ?',
    answer: 'Oui, tant que la commande n’est pas expédiée. Écrivez-nous ici.',
    sourceCustomer: 'Asmae F.',
    date: date(14, 10),
    uses: 3,
  ),
];

ShopRules seedRules() => const ShopRules(
  quality:
      'Bijoux en acier inoxydable, plaqué or (doré et or rose) ou finition argentée. Couleur garantie 6 mois en usage normal. Conseils : éviter l’eau, le parfum et la crème ; ranger le bijou dans sa pochette. Ce ne sont pas des bijoux en or massif.',
  banned: ['or massif', 'ne noircit jamais', 'garanti à vie', 'or 18 carats', '100 % hypoallergénique'],
  returnPolicy:
      'Échange possible sous 7 jours si le bijou n’a pas été porté. Bijou abîmé à la réception : renvoi d’un neuf, sans frais, sur photo.',
);
