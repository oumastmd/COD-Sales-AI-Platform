// The screens of the prototype and where each lives in the Flutter app.
// `proto` is the state set on the prototype's component (`window.__dc`); `route` is the hash address in Flutter.
// `only` limits a screen to one layout.
export const SCREENS = [
  { id: 'home', proto: { screen: 'home' }, route: '/' },
  { id: 'convs', lists: true, proto: { screen: 'convs' }, route: '/conversations' },
  { id: 'esc', lists: true, proto: { screen: 'esc', escIdx: 0 }, route: '/questions' },
  { id: 'human', lists: true, proto: { screen: 'human' }, route: '/a-traiter' },
  { id: 'orders', lists: true, proto: { screen: 'orders' }, route: '/commandes' },
  { id: 'order', proto: { screen: 'order', orderId: 1045 }, route: '/commandes/1045' },
  { id: 'validate', proto: { screen: 'validate' }, route: '/validation' },
  { id: 'catalog', lists: true, proto: { screen: 'catalog' }, route: '/catalogue' },
  { id: 'product', proto: { screen: 'product', productId: 'p1', pmetal: null }, route: '/catalogue/p1' },
  { id: 'packs', proto: { screen: 'packs' }, route: '/packs' },
  { id: 'cities', lists: true, proto: { screen: 'cities' }, route: '/villes' },
  { id: 'couriers', proto: { screen: 'couriers' }, route: '/livreurs' },
  { id: 'settings', proto: { screen: 'settings' }, route: '/reglages' },
  { id: 'rules', proto: { screen: 'rules' }, route: '/regles' },
  { id: 'learned', lists: true, proto: { screen: 'learned' }, route: '/appris' },
  { id: 'sandbox', proto: { screen: 'sandbox' }, route: '/bac-a-sable' },
  { id: 'costs', proto: { screen: 'costs' }, route: '/couts' },
  { id: 'stats', proto: { screen: 'stats' }, route: '/statistiques' },
  { id: 'notifs', proto: { screen: 'notifs' }, route: '/notifications' },
  { id: 'more', proto: { screen: 'more' }, route: '/plus', only: 'mobile' },
  { id: 'intro', proto: { screen: 'intro' }, route: '/bienvenue' },
  { id: 'login', proto: { screen: 'login' }, route: '/connexion' },
  { id: 'conv', proto: { call: ['openConv', 'c3'] }, route: '/conversations/c3' },
  { id: 'lock', proto: { screen: 'lock' }, route: '/verrouillage' },
];

export const LAYOUTS = {
  mobile: { viewport: { width: 390, height: 844 }, board: 'Main', params: { depart: 'accueil' } },
  desktop: { viewport: { width: 1280, height: 800 }, board: 'Main', params: { layout: 'desktop', depart: 'accueil' } },
};
