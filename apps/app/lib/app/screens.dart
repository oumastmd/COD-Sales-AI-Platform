import '../l10n/app_localizations.dart';
import '../ui/components/cod_icon.dart';

/// The 24 screens of the prototype (`SCREENS`), with their web address.
enum AppScreen {
  home('/', CodIcons.home),
  conversations('/conversations', CodIcons.conversation),
  conversation('/conversations/:id', CodIcons.conversation),
  questions('/questions', CodIcons.bell),
  human('/a-traiter', CodIcons.inbox),
  orders('/commandes', CodIcons.order),
  order('/commandes/:id', CodIcons.order),
  validation('/validation', CodIcons.clock),
  catalog('/catalogue', CodIcons.ring),
  product('/catalogue/:id', CodIcons.ring),
  packs('/packs', CodIcons.tagOffer),
  cities('/villes', CodIcons.city),
  couriers('/livreurs', CodIcons.truck),
  settings('/reglages', CodIcons.sliders),
  rules('/regles', CodIcons.shield),
  learned('/appris', CodIcons.book),
  sandbox('/bac-a-sable', CodIcons.flask),
  costs('/couts', CodIcons.cost),
  stats('/statistiques', CodIcons.chart),
  notifications('/notifications', CodIcons.bell),
  more('/plus', CodIcons.more),
  intro('/bienvenue', CodIcons.home),
  login('/connexion', CodIcons.user),
  lock('/verrouillage', CodIcons.bell);

  const AppScreen(this.path, this.icon);

  final String path;
  final CodIcons icon;

  /// Address of a detail screen (`/commandes/1045`).
  String location([Object? id]) => id == null ? path : path.replaceFirst(':id', '$id');

  /// Shown outside the app frame (no sidebar, no tab bar).
  bool get outsideShell => this == intro || this == login || this == lock;

  /// The 5 destinations of the mobile tab bar; the bar only shows on them.
  static const tabs = [home, conversations, orders, catalog, more];

  /// The tab lit for this screen on mobile (`rootTabs`).
  AppScreen get tab => switch (this) {
    home => home,
    conversations || conversation => conversations,
    orders || order || validation => orders,
    catalog || product || packs => catalog,
    _ => more,
  };

  /// The sidebar entry lit for this screen on desktop (`sideMap`).
  AppScreen get sideEntry => switch (this) {
    conversation => conversations,
    order => orders,
    product => catalog,
    _ => this,
  };

  String label(AppLocalizations l) => switch (this) {
    home => l.navHome,
    conversations => l.navConversations,
    conversation => l.navConversation,
    questions => l.navQuestions,
    human => l.navHuman,
    orders => l.navOrders,
    order => l.navOrder,
    validation => l.navValidation,
    catalog => l.navCatalog,
    product => l.navProduct,
    packs => l.navPacks,
    cities => l.navCities,
    couriers => l.navCouriers,
    settings => l.navSettings,
    rules => l.navRules,
    learned => l.navLearned,
    sandbox => l.navSandbox,
    costs => l.navCosts,
    stats => l.navStats,
    notifications => l.navNotifications,
    more => l.navMore,
    intro => l.navIntro,
    login => l.navLogin,
    lock => l.navLock,
  };
}

enum NavSection { shop, ai, tracking }

extension NavSectionLabel on NavSection {
  String label(AppLocalizations l) => switch (this) {
    NavSection.shop => l.navSectionShop,
    NavSection.ai => l.navSectionAi,
    NavSection.tracking => l.navSectionTracking,
  };
}

/// The screens listed under each section of the sidebar (`sideDefs`) and of « Plus » (`MO.groups`).
const sideSections = {
  NavSection.shop: [
    AppScreen.home,
    AppScreen.questions,
    AppScreen.conversations,
    AppScreen.human,
    AppScreen.orders,
    AppScreen.validation,
    AppScreen.catalog,
    AppScreen.packs,
    AppScreen.cities,
    AppScreen.couriers,
  ],
  NavSection.ai: [AppScreen.settings, AppScreen.rules, AppScreen.learned, AppScreen.sandbox],
  NavSection.tracking: [AppScreen.costs, AppScreen.stats, AppScreen.notifications],
};

const moreSections = {
  NavSection.shop: [AppScreen.questions, AppScreen.human, AppScreen.validation, AppScreen.packs, AppScreen.cities, AppScreen.couriers],
  NavSection.ai: [AppScreen.settings, AppScreen.rules, AppScreen.learned, AppScreen.sandbox],
  NavSection.tracking: [AppScreen.costs, AppScreen.stats, AppScreen.notifications],
};
