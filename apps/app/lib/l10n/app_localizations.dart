import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('fr'),
  ];

  /// Application name, shown in the browser tab and the task switcher.
  ///
  /// In fr, this message translates to:
  /// **'COD Agent'**
  String get appTitle;

  /// Internal page showing every component in all its states, light and dark.
  ///
  /// In fr, this message translates to:
  /// **'Galerie des composants'**
  String get galleryTitle;

  /// No description provided for @galleryThemeLight.
  ///
  /// In fr, this message translates to:
  /// **'Clair'**
  String get galleryThemeLight;

  /// No description provided for @galleryThemeDark.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get galleryThemeDark;

  /// No description provided for @gallerySectionButtons.
  ///
  /// In fr, this message translates to:
  /// **'Boutons'**
  String get gallerySectionButtons;

  /// No description provided for @gallerySectionFields.
  ///
  /// In fr, this message translates to:
  /// **'Champs'**
  String get gallerySectionFields;

  /// No description provided for @gallerySectionChips.
  ///
  /// In fr, this message translates to:
  /// **'Puces et étiquettes'**
  String get gallerySectionChips;

  /// No description provided for @gallerySectionBadges.
  ///
  /// In fr, this message translates to:
  /// **'Badges'**
  String get gallerySectionBadges;

  /// No description provided for @gallerySectionCards.
  ///
  /// In fr, this message translates to:
  /// **'Cartes'**
  String get gallerySectionCards;

  /// No description provided for @gallerySectionLists.
  ///
  /// In fr, this message translates to:
  /// **'Listes'**
  String get gallerySectionLists;

  /// No description provided for @gallerySectionAvatars.
  ///
  /// In fr, this message translates to:
  /// **'Avatars'**
  String get gallerySectionAvatars;

  /// No description provided for @gallerySectionChoices.
  ///
  /// In fr, this message translates to:
  /// **'Contrôle segmenté et interrupteurs'**
  String get gallerySectionChoices;

  /// No description provided for @gallerySectionSheet.
  ///
  /// In fr, this message translates to:
  /// **'Feuille du bas'**
  String get gallerySectionSheet;

  /// No description provided for @gallerySectionToasts.
  ///
  /// In fr, this message translates to:
  /// **'Toasts'**
  String get gallerySectionToasts;

  /// No description provided for @gallerySectionBanners.
  ///
  /// In fr, this message translates to:
  /// **'Bandeaux'**
  String get gallerySectionBanners;

  /// No description provided for @gallerySectionStates.
  ///
  /// In fr, this message translates to:
  /// **'États'**
  String get gallerySectionStates;

  /// No description provided for @gallerySectionIcons.
  ///
  /// In fr, this message translates to:
  /// **'Icônes'**
  String get gallerySectionIcons;

  /// No description provided for @gallerySectionLogo.
  ///
  /// In fr, this message translates to:
  /// **'Logo'**
  String get gallerySectionLogo;

  /// No description provided for @gallerySectionIllustrations.
  ///
  /// In fr, this message translates to:
  /// **'Illustrations'**
  String get gallerySectionIllustrations;

  /// No description provided for @galleryStateDisabled.
  ///
  /// In fr, this message translates to:
  /// **'Désactivé'**
  String get galleryStateDisabled;

  /// No description provided for @commonLoading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement en cours'**
  String get commonLoading;

  /// No description provided for @galleryStateLoading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement'**
  String get galleryStateLoading;

  /// No description provided for @sampleValidateOrder.
  ///
  /// In fr, this message translates to:
  /// **'Valider la commande'**
  String get sampleValidateOrder;

  /// No description provided for @sampleEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get sampleEdit;

  /// No description provided for @sampleExport.
  ///
  /// In fr, this message translates to:
  /// **'Exporter'**
  String get sampleExport;

  /// No description provided for @sampleSeeConversation.
  ///
  /// In fr, this message translates to:
  /// **'Voir la conversation'**
  String get sampleSeeConversation;

  /// No description provided for @sampleDeleteCity.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la ville'**
  String get sampleDeleteCity;

  /// No description provided for @sampleCancelOrder.
  ///
  /// In fr, this message translates to:
  /// **'Annuler la commande'**
  String get sampleCancelOrder;

  /// No description provided for @sampleRetry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get sampleRetry;

  /// No description provided for @sampleSendToCustomer.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer à la cliente'**
  String get sampleSendToCustomer;

  /// No description provided for @samplePauseAi.
  ///
  /// In fr, this message translates to:
  /// **'Mettre l’IA en pause'**
  String get samplePauseAi;

  /// No description provided for @sampleTakeOver.
  ///
  /// In fr, this message translates to:
  /// **'Prendre la main'**
  String get sampleTakeOver;

  /// No description provided for @sampleLater.
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get sampleLater;

  /// No description provided for @sampleNotifications.
  ///
  /// In fr, this message translates to:
  /// **'Notifications, 7 nouvelles'**
  String get sampleNotifications;

  /// No description provided for @sampleBack.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get sampleBack;

  /// No description provided for @sampleSearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get sampleSearch;

  /// No description provided for @sampleEmail.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail'**
  String get sampleEmail;

  /// No description provided for @sampleEmailValue.
  ///
  /// In fr, this message translates to:
  /// **'salma@boutique.ma'**
  String get sampleEmailValue;

  /// No description provided for @samplePhone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get samplePhone;

  /// No description provided for @samplePhoneHelp.
  ///
  /// In fr, this message translates to:
  /// **'10 chiffres, en commençant par 6 ou 7.'**
  String get samplePhoneHelp;

  /// No description provided for @samplePhoneError.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone invalide : 10 chiffres commençant par 06 ou 07.'**
  String get samplePhoneError;

  /// No description provided for @sampleFee.
  ///
  /// In fr, this message translates to:
  /// **'Tarif'**
  String get sampleFee;

  /// No description provided for @sampleShopName.
  ///
  /// In fr, this message translates to:
  /// **'Nom de la boutique'**
  String get sampleShopName;

  /// No description provided for @sampleQuality.
  ///
  /// In fr, this message translates to:
  /// **'Fiche qualité'**
  String get sampleQuality;

  /// No description provided for @sampleQualityPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Ce que l’IA a le droit de dire sur la qualité et la garantie.'**
  String get sampleQualityPlaceholder;

  /// No description provided for @sampleComposePlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Écrire comme une cliente…'**
  String get sampleComposePlaceholder;

  /// No description provided for @sampleChipAll.
  ///
  /// In fr, this message translates to:
  /// **'Toutes'**
  String get sampleChipAll;

  /// No description provided for @sampleChipUnread.
  ///
  /// In fr, this message translates to:
  /// **'Non lues'**
  String get sampleChipUnread;

  /// No description provided for @sampleChipQuestions.
  ///
  /// In fr, this message translates to:
  /// **'Questions'**
  String get sampleChipQuestions;

  /// No description provided for @sampleChipTodo.
  ///
  /// In fr, this message translates to:
  /// **'À traiter'**
  String get sampleChipTodo;

  /// No description provided for @sampleChipWithOrder.
  ///
  /// In fr, this message translates to:
  /// **'Avec commande'**
  String get sampleChipWithOrder;

  /// No description provided for @sampleChipCasa.
  ///
  /// In fr, this message translates to:
  /// **'casa'**
  String get sampleChipCasa;

  /// No description provided for @sampleChipRemoveCasa.
  ///
  /// In fr, this message translates to:
  /// **'Retirer casa'**
  String get sampleChipRemoveCasa;

  /// No description provided for @sampleTagYou.
  ///
  /// In fr, this message translates to:
  /// **'Vous'**
  String get sampleTagYou;

  /// No description provided for @sampleTagAi.
  ///
  /// In fr, this message translates to:
  /// **'IA'**
  String get sampleTagAi;

  /// No description provided for @sampleTagFree.
  ///
  /// In fr, this message translates to:
  /// **'Message gratuit'**
  String get sampleTagFree;

  /// No description provided for @sampleTagWaiting.
  ///
  /// In fr, this message translates to:
  /// **'Question en attente'**
  String get sampleTagWaiting;

  /// No description provided for @sampleTagOutOfStock.
  ///
  /// In fr, this message translates to:
  /// **'Rupture'**
  String get sampleTagOutOfStock;

  /// No description provided for @sampleTagReady.
  ///
  /// In fr, this message translates to:
  /// **'Prêt pour l’IA'**
  String get sampleTagReady;

  /// No description provided for @sampleTagUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Question inconnue'**
  String get sampleTagUnknown;

  /// No description provided for @sampleTagBestSeller.
  ///
  /// In fr, this message translates to:
  /// **'Meilleure vente'**
  String get sampleTagBestSeller;

  /// No description provided for @sampleTagNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle'**
  String get sampleTagNew;

  /// No description provided for @sampleCardTitle.
  ///
  /// In fr, this message translates to:
  /// **'Commandes à valider'**
  String get sampleCardTitle;

  /// No description provided for @sampleCardText.
  ///
  /// In fr, this message translates to:
  /// **'640 DH · il y a 2 h 40'**
  String get sampleCardText;

  /// No description provided for @sampleCardInteractive.
  ///
  /// In fr, this message translates to:
  /// **'Questions de l’IA'**
  String get sampleCardInteractive;

  /// No description provided for @sampleCardInteractiveText.
  ///
  /// In fr, this message translates to:
  /// **'La plus ancienne : il y a 2 h'**
  String get sampleCardInteractiveText;

  /// No description provided for @sampleCardSelected.
  ///
  /// In fr, this message translates to:
  /// **'Carte sélectionnée'**
  String get sampleCardSelected;

  /// No description provided for @sampleRowNora.
  ///
  /// In fr, this message translates to:
  /// **'Nora A. · Marrakech'**
  String get sampleRowNora;

  /// No description provided for @sampleRowNoraText.
  ///
  /// In fr, this message translates to:
  /// **'IA : Je vérifie et je reviens vers vous très vite.'**
  String get sampleRowNoraText;

  /// No description provided for @sampleRowHajar.
  ///
  /// In fr, this message translates to:
  /// **'Hajar M. · Casablanca'**
  String get sampleRowHajar;

  /// No description provided for @sampleRowHajarText.
  ///
  /// In fr, this message translates to:
  /// **'IA : Ghadi nt2akkd lik o nrje3 lik daba.'**
  String get sampleRowHajarText;

  /// No description provided for @sampleRowKhadija.
  ///
  /// In fr, this message translates to:
  /// **'Khadija E. · Agadir'**
  String get sampleRowKhadija;

  /// No description provided for @sampleRowKhadijaText.
  ///
  /// In fr, this message translates to:
  /// **'Ah confirmi'**
  String get sampleRowKhadijaText;

  /// No description provided for @sampleRemember.
  ///
  /// In fr, this message translates to:
  /// **'Retenir pour toutes les clientes'**
  String get sampleRemember;

  /// No description provided for @sampleParticular.
  ///
  /// In fr, this message translates to:
  /// **'Cas particulier'**
  String get sampleParticular;

  /// No description provided for @sample7Days.
  ///
  /// In fr, this message translates to:
  /// **'7 jours'**
  String get sample7Days;

  /// No description provided for @sample30Days.
  ///
  /// In fr, this message translates to:
  /// **'30 jours'**
  String get sample30Days;

  /// No description provided for @sampleQuietHours.
  ///
  /// In fr, this message translates to:
  /// **'Horaires calmes'**
  String get sampleQuietHours;

  /// No description provided for @sampleAgadirServed.
  ///
  /// In fr, this message translates to:
  /// **'Agadir desservie'**
  String get sampleAgadirServed;

  /// No description provided for @sampleEveningRecap.
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif du soir'**
  String get sampleEveningRecap;

  /// No description provided for @sampleAddCity.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une ville'**
  String get sampleAddCity;

  /// No description provided for @sampleCity.
  ///
  /// In fr, this message translates to:
  /// **'Ville'**
  String get sampleCity;

  /// No description provided for @sampleAddCityConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter la ville'**
  String get sampleAddCityConfirm;

  /// No description provided for @sampleShowToast.
  ///
  /// In fr, this message translates to:
  /// **'Afficher un toast'**
  String get sampleShowToast;

  /// No description provided for @sampleToastSent.
  ///
  /// In fr, this message translates to:
  /// **'Réponse envoyée à la cliente.'**
  String get sampleToastSent;

  /// No description provided for @sampleToastValidated.
  ///
  /// In fr, this message translates to:
  /// **'Commande validée. La cliente a été prévenue.'**
  String get sampleToastValidated;

  /// No description provided for @sampleUndo.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get sampleUndo;

  /// No description provided for @sampleToastPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Photo ajoutée. L’IA peut maintenant l’envoyer.'**
  String get sampleToastPhoto;

  /// The 08:00 time is part of the sample text.
  ///
  /// In fr, this message translates to:
  /// **'Horaires calmes · notifications suspendues jusqu’à 08:00. Les clientes sont prévenues d’une réponse le matin.'**
  String get sampleBannerQuiet;

  /// No description provided for @sampleBannerPaused.
  ///
  /// In fr, this message translates to:
  /// **'L’IA est en pause. Les clientes ne reçoivent aucune réponse automatique.'**
  String get sampleBannerPaused;

  /// No description provided for @sampleResume.
  ///
  /// In fr, this message translates to:
  /// **'Réactiver'**
  String get sampleResume;

  /// No description provided for @sampleBannerOffline.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne · reconnexion en cours. Les messages reçus s’afficheront dès le retour du réseau.'**
  String get sampleBannerOffline;

  /// No description provided for @sampleEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune conversation ici.'**
  String get sampleEmptyTitle;

  /// No description provided for @sampleEmptyText.
  ///
  /// In fr, this message translates to:
  /// **'Changez de filtre ou de recherche.'**
  String get sampleEmptyText;

  /// No description provided for @sampleEmptyEscTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune escalade en attente.'**
  String get sampleEmptyEscTitle;

  /// No description provided for @sampleEmptyEscText.
  ///
  /// In fr, this message translates to:
  /// **'L’IA gère tout. Vous serez prévenue dès qu’elle a une question.'**
  String get sampleEmptyEscText;

  /// No description provided for @sampleErrorTitle.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les conversations.'**
  String get sampleErrorTitle;

  /// No description provided for @sampleErrorText.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez la connexion, rien n’est perdu : les messages arriveront dès le retour du réseau.'**
  String get sampleErrorText;

  /// Currency after an amount; « درهم » in Arabic.
  ///
  /// In fr, this message translates to:
  /// **'DH'**
  String get unitDh;

  /// Fixed Moroccan prefix of phone fields.
  ///
  /// In fr, this message translates to:
  /// **'+212'**
  String get phonePrefix;

  /// No description provided for @timeJustNow.
  ///
  /// In fr, this message translates to:
  /// **'à l’instant'**
  String get timeJustNow;

  /// No description provided for @timeYesterday.
  ///
  /// In fr, this message translates to:
  /// **'hier'**
  String get timeYesterday;

  /// No description provided for @timeToday.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui'**
  String get timeToday;

  /// No description provided for @timeAgo.
  ///
  /// In fr, this message translates to:
  /// **'il y a {duration}'**
  String timeAgo(String duration);

  /// No description provided for @durationMinutes.
  ///
  /// In fr, this message translates to:
  /// **'{minutes} min'**
  String durationMinutes(int minutes);

  /// No description provided for @durationHours.
  ///
  /// In fr, this message translates to:
  /// **'{hours} h'**
  String durationHours(int hours);

  /// No description provided for @durationHoursMinutes.
  ///
  /// In fr, this message translates to:
  /// **'{hours} h {minutes}'**
  String durationHoursMinutes(int hours, String minutes);

  /// No description provided for @durationDays.
  ///
  /// In fr, this message translates to:
  /// **'{days} j'**
  String durationDays(int days);

  /// No description provided for @orderStatusNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle'**
  String get orderStatusNew;

  /// No description provided for @orderStatusToValidate.
  ///
  /// In fr, this message translates to:
  /// **'À valider'**
  String get orderStatusToValidate;

  /// No description provided for @orderStatusConfirmed.
  ///
  /// In fr, this message translates to:
  /// **'Confirmée'**
  String get orderStatusConfirmed;

  /// No description provided for @orderStatusPreparing.
  ///
  /// In fr, this message translates to:
  /// **'En préparation'**
  String get orderStatusPreparing;

  /// No description provided for @orderStatusShipped.
  ///
  /// In fr, this message translates to:
  /// **'Expédiée'**
  String get orderStatusShipped;

  /// No description provided for @orderStatusDelivered.
  ///
  /// In fr, this message translates to:
  /// **'Livrée'**
  String get orderStatusDelivered;

  /// No description provided for @orderStatusPaid.
  ///
  /// In fr, this message translates to:
  /// **'Payée'**
  String get orderStatusPaid;

  /// No description provided for @orderStatusUnreachable.
  ///
  /// In fr, this message translates to:
  /// **'Injoignable'**
  String get orderStatusUnreachable;

  /// No description provided for @orderStatusPostponed.
  ///
  /// In fr, this message translates to:
  /// **'Reportée'**
  String get orderStatusPostponed;

  /// No description provided for @orderStatusCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Annulée'**
  String get orderStatusCancelled;

  /// No description provided for @orderStatusReturned.
  ///
  /// In fr, this message translates to:
  /// **'Refusée / Retournée'**
  String get orderStatusReturned;

  /// No description provided for @orderStatusDuplicate.
  ///
  /// In fr, this message translates to:
  /// **'Doublon suspect'**
  String get orderStatusDuplicate;

  /// No description provided for @languageDarijaLatin.
  ///
  /// In fr, this message translates to:
  /// **'Darija latine'**
  String get languageDarijaLatin;

  /// No description provided for @languageDarijaArabic.
  ///
  /// In fr, this message translates to:
  /// **'Darija arabe'**
  String get languageDarijaArabic;

  /// No description provided for @languageFrench.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get languageFrench;

  /// No description provided for @escalationReasonUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Question inconnue'**
  String get escalationReasonUnknown;

  /// No description provided for @escalationReasonCity.
  ///
  /// In fr, this message translates to:
  /// **'Ville inconnue'**
  String get escalationReasonCity;

  /// No description provided for @escalationReasonBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Réponse bloquée'**
  String get escalationReasonBlocked;

  /// No description provided for @escalationReasonComplaint.
  ///
  /// In fr, this message translates to:
  /// **'Réclamation'**
  String get escalationReasonComplaint;

  /// No description provided for @humanKindComplaint.
  ///
  /// In fr, this message translates to:
  /// **'Réclamation'**
  String get humanKindComplaint;

  /// No description provided for @humanKindExchange.
  ///
  /// In fr, this message translates to:
  /// **'Échange'**
  String get humanKindExchange;

  /// No description provided for @humanKindReturn.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get humanKindReturn;

  /// No description provided for @adNetworkInstagram.
  ///
  /// In fr, this message translates to:
  /// **'Instagram'**
  String get adNetworkInstagram;

  /// No description provided for @adNetworkFacebook.
  ///
  /// In fr, this message translates to:
  /// **'Facebook'**
  String get adNetworkFacebook;

  /// No description provided for @adFormatStory.
  ///
  /// In fr, this message translates to:
  /// **'Story'**
  String get adFormatStory;

  /// No description provided for @adFormatReel.
  ///
  /// In fr, this message translates to:
  /// **'Reel'**
  String get adFormatReel;

  /// No description provided for @adFormatPost.
  ///
  /// In fr, this message translates to:
  /// **'Publication'**
  String get adFormatPost;

  /// No description provided for @orderEventCreated.
  ///
  /// In fr, this message translates to:
  /// **'L’IA a créé la commande après la confirmation de la cliente'**
  String get orderEventCreated;

  /// No description provided for @orderEventValidated.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez validé la commande · confirmation envoyée'**
  String get orderEventValidated;

  /// No description provided for @orderEventCourierPreparing.
  ///
  /// In fr, this message translates to:
  /// **'Livreur assigné : {courier} · en préparation'**
  String orderEventCourierPreparing(String courier);

  /// No description provided for @orderEventPickedUp.
  ///
  /// In fr, this message translates to:
  /// **'Colis récupéré par {courier}'**
  String orderEventPickedUp(String courier);

  /// No description provided for @orderEventDelivered.
  ///
  /// In fr, this message translates to:
  /// **'Livrée à la cliente'**
  String get orderEventDelivered;

  /// No description provided for @orderEventPaid.
  ///
  /// In fr, this message translates to:
  /// **'Paiement encaissé : {amount}'**
  String orderEventPaid(String amount);

  /// No description provided for @orderEventDuplicateCheck.
  ///
  /// In fr, this message translates to:
  /// **'Contrôle : {note}'**
  String orderEventDuplicateCheck(String note);

  /// No description provided for @orderEventStatus.
  ///
  /// In fr, this message translates to:
  /// **'Statut : {status}'**
  String orderEventStatus(String status);

  /// No description provided for @orderEventCourier.
  ///
  /// In fr, this message translates to:
  /// **'Livreur assigné : {courier}'**
  String orderEventCourier(String courier);

  /// No description provided for @orderEventManual.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez créé la commande manuellement'**
  String get orderEventManual;

  /// No description provided for @systemAdArrival.
  ///
  /// In fr, this message translates to:
  /// **'Arrivée par la pub « {ad} » · {network}'**
  String systemAdArrival(String ad, String network);

  /// No description provided for @systemEscalated.
  ///
  /// In fr, this message translates to:
  /// **'Question envoyée à la vendeuse · {reason}'**
  String systemEscalated(String reason);

  /// No description provided for @systemAwaitingPhone.
  ///
  /// In fr, this message translates to:
  /// **'L’IA attend le numéro de téléphone · commande #{id} « {status} »'**
  String systemAwaitingPhone(int id, String status);

  /// No description provided for @systemIncompleteDetails.
  ///
  /// In fr, this message translates to:
  /// **'Commande #{id} « {status} » · informations incomplètes'**
  String systemIncompleteDetails(int id, String status);

  /// No description provided for @systemTakenOver.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez pris la main · l’IA est en pause pour cette cliente'**
  String get systemTakenOver;

  /// No description provided for @systemHandedBack.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez rendu la main à l’IA'**
  String get systemHandedBack;

  /// No description provided for @systemOrderCreated.
  ///
  /// In fr, this message translates to:
  /// **'L’IA a créé la commande #{id} · {status}'**
  String systemOrderCreated(int id, String status);

  /// No description provided for @systemReplyBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Contrôle : réponse bloquée (« {word} ») · rien n’a été envoyé'**
  String systemReplyBlocked(String word);

  /// No description provided for @systemRoutedToHuman.
  ///
  /// In fr, this message translates to:
  /// **'Envoyée dans « À traiter par un humain » · {kind}'**
  String systemRoutedToHuman(String kind);

  /// No description provided for @activityOrderAwaitingPhone.
  ///
  /// In fr, this message translates to:
  /// **'L’IA a créé la commande #{id} · {customer} · en attente du téléphone'**
  String activityOrderAwaitingPhone(int id, String customer);

  /// No description provided for @activityAiAsked.
  ///
  /// In fr, this message translates to:
  /// **'L’IA a répondu à {customer} puis vous a posé une question'**
  String activityAiAsked(String customer);

  /// No description provided for @activityOrderToValidate.
  ///
  /// In fr, this message translates to:
  /// **'Commande #{id} confirmée par {customer} · {amount} à valider'**
  String activityOrderToValidate(int id, String customer, String amount);

  /// No description provided for @activityReplyBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Contrôle : réponse bloquée (« {word} ») pour {customer}'**
  String activityReplyBlocked(String word, String customer);

  /// No description provided for @activityPhotoSent.
  ///
  /// In fr, this message translates to:
  /// **'Photo {product} envoyée à {customer}'**
  String activityPhotoSent(String product, String customer);

  /// No description provided for @activitySellerAnswered.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez répondu à {customer}'**
  String activitySellerAnswered(String customer);

  /// No description provided for @activitySellerAnsweredRemembered.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez répondu à {customer} · retenu pour toutes'**
  String activitySellerAnsweredRemembered(String customer);

  /// No description provided for @activitySellerValidated.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez validé la commande #{id} · {customer}'**
  String activitySellerValidated(int id, String customer);

  /// No description provided for @testCustomer.
  ///
  /// In fr, this message translates to:
  /// **'une cliente test'**
  String get testCustomer;

  /// No description provided for @learnedFrom.
  ///
  /// In fr, this message translates to:
  /// **'Réponse à {customer}'**
  String learnedFrom(String customer);

  /// No description provided for @offerDates.
  ///
  /// In fr, this message translates to:
  /// **'Du {from} au {to}'**
  String offerDates(String from, String to);

  /// No description provided for @packSold.
  ///
  /// In fr, this message translates to:
  /// **'{count} {gender, select, masculine{vendus} other{vendues}} ce mois'**
  String packSold(int count, String gender);

  /// No description provided for @packSoldNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle'**
  String get packSoldNew;

  /// No description provided for @navMain.
  ///
  /// In fr, this message translates to:
  /// **'Navigation principale'**
  String get navMain;

  /// No description provided for @navHome.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navHome;

  /// No description provided for @navProducts.
  ///
  /// In fr, this message translates to:
  /// **'Produits'**
  String get navProducts;

  /// No description provided for @navConversations.
  ///
  /// In fr, this message translates to:
  /// **'Conversations'**
  String get navConversations;

  /// No description provided for @navConversation.
  ///
  /// In fr, this message translates to:
  /// **'Conversation'**
  String get navConversation;

  /// No description provided for @navOrders.
  ///
  /// In fr, this message translates to:
  /// **'Commandes'**
  String get navOrders;

  /// No description provided for @navOrder.
  ///
  /// In fr, this message translates to:
  /// **'Commande'**
  String get navOrder;

  /// No description provided for @navProduct.
  ///
  /// In fr, this message translates to:
  /// **'Fiche produit'**
  String get navProduct;

  /// No description provided for @navCategories.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get navCategories;

  /// No description provided for @navMore.
  ///
  /// In fr, this message translates to:
  /// **'Plus'**
  String get navMore;

  /// No description provided for @navQuestions.
  ///
  /// In fr, this message translates to:
  /// **'Questions de l’IA'**
  String get navQuestions;

  /// No description provided for @navHuman.
  ///
  /// In fr, this message translates to:
  /// **'À traiter par un humain'**
  String get navHuman;

  /// No description provided for @navValidation.
  ///
  /// In fr, this message translates to:
  /// **'Validation'**
  String get navValidation;

  /// No description provided for @navPacks.
  ///
  /// In fr, this message translates to:
  /// **'Packs et offres'**
  String get navPacks;

  /// No description provided for @navCities.
  ///
  /// In fr, this message translates to:
  /// **'Villes et livraison'**
  String get navCities;

  /// No description provided for @navCouriers.
  ///
  /// In fr, this message translates to:
  /// **'Livreurs et export'**
  String get navCouriers;

  /// No description provided for @navSettings.
  ///
  /// In fr, this message translates to:
  /// **'Réglages de l’IA'**
  String get navSettings;

  /// No description provided for @navRules.
  ///
  /// In fr, this message translates to:
  /// **'Informations produits et règles'**
  String get navRules;

  /// No description provided for @navLearned.
  ///
  /// In fr, this message translates to:
  /// **'Ce que l’IA a appris'**
  String get navLearned;

  /// No description provided for @navSandbox.
  ///
  /// In fr, this message translates to:
  /// **'Bac à sable'**
  String get navSandbox;

  /// No description provided for @navCosts.
  ///
  /// In fr, this message translates to:
  /// **'Coûts'**
  String get navCosts;

  /// No description provided for @navStats.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques'**
  String get navStats;

  /// No description provided for @navNotifications.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get navNotifications;

  /// No description provided for @navIntro.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue'**
  String get navIntro;

  /// No description provided for @navLogin.
  ///
  /// In fr, this message translates to:
  /// **'Connexion'**
  String get navLogin;

  /// No description provided for @navLock.
  ///
  /// In fr, this message translates to:
  /// **'Écran verrouillé'**
  String get navLock;

  /// No description provided for @navSectionShop.
  ///
  /// In fr, this message translates to:
  /// **'Boutique'**
  String get navSectionShop;

  /// No description provided for @navSectionAi.
  ///
  /// In fr, this message translates to:
  /// **'L’IA'**
  String get navSectionAi;

  /// No description provided for @navSectionTracking.
  ///
  /// In fr, this message translates to:
  /// **'Suivi'**
  String get navSectionTracking;

  /// No description provided for @navBack.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get navBack;

  /// No description provided for @navClose.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get navClose;

  /// No description provided for @sidebarPoweredBy.
  ///
  /// In fr, this message translates to:
  /// **'propulsé par COD Agent'**
  String get sidebarPoweredBy;

  /// No description provided for @aiActive.
  ///
  /// In fr, this message translates to:
  /// **'IA active'**
  String get aiActive;

  /// No description provided for @aiPaused.
  ///
  /// In fr, this message translates to:
  /// **'IA en pause'**
  String get aiPaused;

  /// No description provided for @demoGuided.
  ///
  /// In fr, this message translates to:
  /// **'Démo guidée'**
  String get demoGuided;

  /// No description provided for @demoStarting.
  ///
  /// In fr, this message translates to:
  /// **'La démo commence.'**
  String get demoStarting;

  /// No description provided for @demoChapter1.
  ///
  /// In fr, this message translates to:
  /// **'La cliente arrive'**
  String get demoChapter1;

  /// No description provided for @demoChapter2.
  ///
  /// In fr, this message translates to:
  /// **'Une question pour vous'**
  String get demoChapter2;

  /// No description provided for @demoChapter3.
  ///
  /// In fr, this message translates to:
  /// **'Commande validée'**
  String get demoChapter3;

  /// No description provided for @demoChapter4.
  ///
  /// In fr, this message translates to:
  /// **'Le suivi'**
  String get demoChapter4;

  /// No description provided for @demoChapter5.
  ///
  /// In fr, this message translates to:
  /// **'Sous contrôle'**
  String get demoChapter5;

  /// No description provided for @demoBarTitle.
  ///
  /// In fr, this message translates to:
  /// **'Démo · {chapter}'**
  String demoBarTitle(String chapter);

  /// No description provided for @demoPause.
  ///
  /// In fr, this message translates to:
  /// **'Mettre la démo en pause'**
  String get demoPause;

  /// No description provided for @demoResume.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre la démo'**
  String get demoResume;

  /// No description provided for @demoNext.
  ///
  /// In fr, this message translates to:
  /// **'Étape suivante'**
  String get demoNext;

  /// No description provided for @demoQuit.
  ///
  /// In fr, this message translates to:
  /// **'Quitter la démo'**
  String get demoQuit;

  /// No description provided for @demoEndLabel.
  ///
  /// In fr, this message translates to:
  /// **'Fin de la démo'**
  String get demoEndLabel;

  /// No description provided for @demoEndTitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre boutique répond toute seule, vous gardez la main.'**
  String get demoEndTitle;

  /// No description provided for @demoEndText.
  ///
  /// In fr, this message translates to:
  /// **'Une vente de {sale}, une question apprise pour toujours, {whatsapp} de WhatsApp.'**
  String demoEndText(String sale, String whatsapp);

  /// No description provided for @demoReplay.
  ///
  /// In fr, this message translates to:
  /// **'Rejouer'**
  String get demoReplay;

  /// No description provided for @demoExplore.
  ///
  /// In fr, this message translates to:
  /// **'Explorer librement'**
  String get demoExplore;

  /// No description provided for @demoPushConversationTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle conversation'**
  String get demoPushConversationTitle;

  /// No description provided for @demoPushConversationBody.
  ///
  /// In fr, this message translates to:
  /// **'Rania E. · via la pub « Bague Soleil »'**
  String get demoPushConversationBody;

  /// No description provided for @demoPushQuestionBody.
  ///
  /// In fr, this message translates to:
  /// **'Rania E. : une carte avec un prénom ?'**
  String get demoPushQuestionBody;

  /// No description provided for @demoPushOrderTitle.
  ///
  /// In fr, this message translates to:
  /// **'Commande à valider'**
  String get demoPushOrderTitle;

  /// No description provided for @demoPushOrderBody.
  ///
  /// In fr, this message translates to:
  /// **'#1049 · Rania E. · 148 DH'**
  String get demoPushOrderBody;

  /// No description provided for @demoCapArrives.
  ///
  /// In fr, this message translates to:
  /// **'Il est 21:42. Une cliente clique sur une publicité Instagram « Bague Soleil ».'**
  String get demoCapArrives;

  /// No description provided for @demoCapOpens.
  ///
  /// In fr, this message translates to:
  /// **'La conversation s’ouvre : l’IA sait déjà de quel produit elle parle.'**
  String get demoCapOpens;

  /// No description provided for @demoCapVoice.
  ///
  /// In fr, this message translates to:
  /// **'Elle envoie un vocal en darija. L’IA le transcrit.'**
  String get demoCapVoice;

  /// No description provided for @demoCapAiAnswers.
  ///
  /// In fr, this message translates to:
  /// **'L’IA répond seule, à partir de votre catalogue, et envoie la vraie photo.'**
  String get demoCapAiAnswers;

  /// No description provided for @demoCapUnknown.
  ///
  /// In fr, this message translates to:
  /// **'La cliente pose une question que l’IA ne connaît pas.'**
  String get demoCapUnknown;

  /// No description provided for @demoCapEscalates.
  ///
  /// In fr, this message translates to:
  /// **'Au lieu d’inventer, l’IA prévient la cliente et vous pose la question.'**
  String get demoCapEscalates;

  /// No description provided for @demoCapNotifyQuestion.
  ///
  /// In fr, this message translates to:
  /// **'Notification. Un geste pour répondre.'**
  String get demoCapNotifyQuestion;

  /// No description provided for @demoCapAnswerFrench.
  ///
  /// In fr, this message translates to:
  /// **'Vous répondez en français. L’IA l’adapte en darija pour la cliente.'**
  String get demoCapAnswerFrench;

  /// No description provided for @demoCapRemember.
  ///
  /// In fr, this message translates to:
  /// **'« Retenir pour toutes les clientes » : l’IA saura répondre la prochaine fois.'**
  String get demoCapRemember;

  /// No description provided for @demoCapLearned.
  ///
  /// In fr, this message translates to:
  /// **'La réponse est déjà dans « Ce que l’IA a appris ».'**
  String get demoCapLearned;

  /// No description provided for @demoCapInfo.
  ///
  /// In fr, this message translates to:
  /// **'La cliente donne ses informations.'**
  String get demoCapInfo;

  /// No description provided for @demoCapRecap.
  ///
  /// In fr, this message translates to:
  /// **'Un seul récapitulatif, avec le tarif d’Agadir lu dans votre tableau.'**
  String get demoCapRecap;

  /// No description provided for @demoCapToValidate.
  ///
  /// In fr, this message translates to:
  /// **'La commande passe « À valider ». Notification.'**
  String get demoCapToValidate;

  /// No description provided for @demoCapValidate.
  ///
  /// In fr, this message translates to:
  /// **'Validation en un geste.'**
  String get demoCapValidate;

  /// No description provided for @demoCapConfirmation.
  ///
  /// In fr, this message translates to:
  /// **'La cliente reçoit sa confirmation, aussitôt.'**
  String get demoCapConfirmation;

  /// No description provided for @demoCapTracking.
  ///
  /// In fr, this message translates to:
  /// **'La commande avance dans le suivi des commandes.'**
  String get demoCapTracking;

  /// No description provided for @demoCapPreparing.
  ///
  /// In fr, this message translates to:
  /// **'Livreur assigné : elle passe « En préparation ».'**
  String get demoCapPreparing;

  /// No description provided for @demoCapShipped.
  ///
  /// In fr, this message translates to:
  /// **'Puis « Expédiée ».'**
  String get demoCapShipped;

  /// No description provided for @demoCapTrace.
  ///
  /// In fr, this message translates to:
  /// **'Chaque étape est tracée : qui a fait quoi, et quand.'**
  String get demoCapTrace;

  /// No description provided for @demoCapHome.
  ///
  /// In fr, this message translates to:
  /// **'L’accueil : compteurs à jour, coût du jour visible, l’IA travaille.'**
  String get demoCapHome;

  /// No description provided for @demoCapCosts.
  ///
  /// In fr, this message translates to:
  /// **'Coûts : cette vente a coûté 0 DH de WhatsApp, grâce à la fenêtre gratuite de la pub.'**
  String get demoCapCosts;

  /// No description provided for @demoCapEnd.
  ///
  /// In fr, this message translates to:
  /// **'Votre boutique répond toute seule, vous gardez la main.'**
  String get demoCapEnd;

  /// No description provided for @themeDark.
  ///
  /// In fr, this message translates to:
  /// **'Thème sombre'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In fr, this message translates to:
  /// **'Thème clair'**
  String get themeLight;

  /// No description provided for @languageToArabic.
  ///
  /// In fr, this message translates to:
  /// **'العربية · RTL'**
  String get languageToArabic;

  /// No description provided for @languageToFrench.
  ///
  /// In fr, this message translates to:
  /// **'Interface en français'**
  String get languageToFrench;

  /// No description provided for @nightSimulate.
  ///
  /// In fr, this message translates to:
  /// **'Simuler la nuit (01:12)'**
  String get nightSimulate;

  /// No description provided for @nightBack.
  ///
  /// In fr, this message translates to:
  /// **'Revenir au soir (21:42)'**
  String get nightBack;

  /// No description provided for @bannerPaused.
  ///
  /// In fr, this message translates to:
  /// **'L’IA est en pause. Les clientes ne reçoivent aucune réponse automatique.'**
  String get bannerPaused;

  /// No description provided for @bannerResume.
  ///
  /// In fr, this message translates to:
  /// **'Réactiver'**
  String get bannerResume;

  /// No description provided for @bannerQuiet.
  ///
  /// In fr, this message translates to:
  /// **'Horaires calmes · notifications suspendues jusqu’à {time}. Les clientes sont prévenues d’une réponse le matin.'**
  String bannerQuiet(String time);

  /// No description provided for @bannerOffline.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne · reconnexion en cours. Les messages reçus s’afficheront dès le retour du réseau.'**
  String get bannerOffline;

  /// No description provided for @pauseSheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mettre l’IA en pause ?'**
  String get pauseSheetTitle;

  /// No description provided for @pauseSheetText.
  ///
  /// In fr, this message translates to:
  /// **'L’IA est en pause. Les clientes ne reçoivent aucune réponse automatique.'**
  String get pauseSheetText;

  /// No description provided for @pauseSheetHint.
  ///
  /// In fr, this message translates to:
  /// **'Les messages arrivent toujours dans Conversations. Vous répondez vous-même jusqu’à la réactivation.'**
  String get pauseSheetHint;

  /// No description provided for @pauseConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Mettre l’IA en pause'**
  String get pauseConfirm;

  /// No description provided for @pauseCancel.
  ///
  /// In fr, this message translates to:
  /// **'Laisser l’IA répondre'**
  String get pauseCancel;

  /// No description provided for @toastPaused.
  ///
  /// In fr, this message translates to:
  /// **'L’IA est en pause. Vous répondez vous-même.'**
  String get toastPaused;

  /// No description provided for @toastResumed.
  ///
  /// In fr, this message translates to:
  /// **'L’IA est réactivée. Elle répond de nouveau.'**
  String get toastResumed;

  /// No description provided for @moreDemoSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'3 minutes : de la pub à la commande validée'**
  String get moreDemoSubtitle;

  /// No description provided for @moreDisplay.
  ///
  /// In fr, this message translates to:
  /// **'Affichage'**
  String get moreDisplay;

  /// No description provided for @moreArabic.
  ///
  /// In fr, this message translates to:
  /// **'Interface en arabe (droite à gauche)'**
  String get moreArabic;

  /// No description provided for @moreNightSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Pour voir les horaires calmes'**
  String get moreNightSubtitle;

  /// No description provided for @moreLogout.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get moreLogout;

  /// No description provided for @screenComingSoon.
  ///
  /// In fr, this message translates to:
  /// **'Écran à venir.'**
  String get screenComingSoon;

  /// No description provided for @enterApp.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir COD Agent'**
  String get enterApp;

  /// No description provided for @valueSeconds.
  ///
  /// In fr, this message translates to:
  /// **'{value} s'**
  String valueSeconds(String value);

  /// No description provided for @valuePercent.
  ///
  /// In fr, this message translates to:
  /// **'{value} %'**
  String valuePercent(String value);

  /// No description provided for @valuePoints.
  ///
  /// In fr, this message translates to:
  /// **'{value} pts'**
  String valuePoints(String value);

  /// No description provided for @homeGreetingDay.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour {name}'**
  String homeGreetingDay(String name);

  /// No description provided for @homeGreetingEvening.
  ///
  /// In fr, this message translates to:
  /// **'Bonsoir {name}'**
  String homeGreetingEvening(String name);

  /// No description provided for @homeDate.
  ///
  /// In fr, this message translates to:
  /// **'{date} · {time}'**
  String homeDate(String date, String time);

  /// No description provided for @homeDemoLabel.
  ///
  /// In fr, this message translates to:
  /// **'Lancer la démo guidée'**
  String get homeDemoLabel;

  /// No description provided for @homePulseTitle.
  ///
  /// In fr, this message translates to:
  /// **'L’IA répond en ce moment'**
  String get homePulseTitle;

  /// No description provided for @homePulseSub.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 conversation en cours} =1{1 conversation en cours} other{{count} conversations en cours}} · dernière réponse il y a {seconds} s'**
  String homePulseSub(int count, int seconds);

  /// No description provided for @homePulsePausedTitle.
  ///
  /// In fr, this message translates to:
  /// **'L’IA est en pause'**
  String get homePulsePausedTitle;

  /// No description provided for @homePulsePausedSub.
  ///
  /// In fr, this message translates to:
  /// **'Aucune réponse automatique. Vous répondez vous-même.'**
  String get homePulsePausedSub;

  /// No description provided for @homePulseQuietTitle.
  ///
  /// In fr, this message translates to:
  /// **'L’IA répond, vous dormez'**
  String get homePulseQuietTitle;

  /// No description provided for @homePulseQuietSub.
  ///
  /// In fr, this message translates to:
  /// **'Questions gardées pour {time} · clientes prévenues'**
  String homePulseQuietSub(String time);

  /// No description provided for @homePause.
  ///
  /// In fr, this message translates to:
  /// **'Pause'**
  String get homePause;

  /// No description provided for @homeTodoTitle.
  ///
  /// In fr, this message translates to:
  /// **'À faire maintenant'**
  String get homeTodoTitle;

  /// No description provided for @homeTodoNothing.
  ///
  /// In fr, this message translates to:
  /// **'Rien en attente'**
  String get homeTodoNothing;

  /// No description provided for @homeTodoCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} éléments'**
  String homeTodoCount(int count);

  /// No description provided for @homeAllClearTitle.
  ///
  /// In fr, this message translates to:
  /// **'Tout est à jour.'**
  String get homeAllClearTitle;

  /// No description provided for @homeAllClearText.
  ///
  /// In fr, this message translates to:
  /// **'Aucune question en attente. L’IA gère tout.'**
  String get homeAllClearText;

  /// No description provided for @homeOldestQuestionSub.
  ///
  /// In fr, this message translates to:
  /// **'La plus ancienne : {ago}'**
  String homeOldestQuestionSub(String ago);

  /// No description provided for @homeNoQuestion.
  ///
  /// In fr, this message translates to:
  /// **'Aucune en attente'**
  String get homeNoQuestion;

  /// No description provided for @homeToValidateTitle.
  ///
  /// In fr, this message translates to:
  /// **'Commandes à valider'**
  String get homeToValidateTitle;

  /// No description provided for @homeToValidateSub.
  ///
  /// In fr, this message translates to:
  /// **'{amount} · {age}'**
  String homeToValidateSub(String amount, String age);

  /// No description provided for @homeAllValidated.
  ///
  /// In fr, this message translates to:
  /// **'Tout est validé'**
  String get homeAllValidated;

  /// No description provided for @homeHumanTitle.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 demande à traiter par un humain} =1{1 demande à traiter par un humain} other{{count} demandes à traiter par un humain}}'**
  String homeHumanTitle(int count);

  /// No description provided for @homeOldestQuestionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Question la plus ancienne'**
  String get homeOldestQuestionTitle;

  /// No description provided for @homeAnswer.
  ///
  /// In fr, this message translates to:
  /// **'Répondre'**
  String get homeAnswer;

  /// No description provided for @homeSandboxWho.
  ///
  /// In fr, this message translates to:
  /// **'Bac à sable'**
  String get homeSandboxWho;

  /// No description provided for @homeActivityTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ce que l’IA vient de faire'**
  String get homeActivityTitle;

  /// No description provided for @homeSeeAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout voir'**
  String get homeSeeAll;

  /// No description provided for @homeToday.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui'**
  String get homeToday;

  /// No description provided for @homeStats.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques'**
  String get homeStats;

  /// No description provided for @homeKpiOrders.
  ///
  /// In fr, this message translates to:
  /// **'Commandes'**
  String get homeKpiOrders;

  /// No description provided for @homeKpiRevenue.
  ///
  /// In fr, this message translates to:
  /// **'Chiffre du jour'**
  String get homeKpiRevenue;

  /// No description provided for @homeKpiFirstReply.
  ///
  /// In fr, this message translates to:
  /// **'1re réponse'**
  String get homeKpiFirstReply;

  /// No description provided for @homeKpiAiHandled.
  ///
  /// In fr, this message translates to:
  /// **'Gérées par l’IA'**
  String get homeKpiAiHandled;

  /// No description provided for @homeDeltaVsYesterday.
  ///
  /// In fr, this message translates to:
  /// **'{value} vs hier'**
  String homeDeltaVsYesterday(String value);

  /// No description provided for @homeDayCost.
  ///
  /// In fr, this message translates to:
  /// **'Coût du jour'**
  String get homeDayCost;

  /// No description provided for @homePerOrder.
  ///
  /// In fr, this message translates to:
  /// **'{amount} par commande'**
  String homePerOrder(String amount);

  /// No description provided for @homeFreeShare.
  ///
  /// In fr, this message translates to:
  /// **'{percent} gratuites'**
  String homeFreeShare(String percent);

  /// No description provided for @homeMonthSoFar.
  ///
  /// In fr, this message translates to:
  /// **'Ce mois : {amount} sur {budget}'**
  String homeMonthSoFar(String amount, String budget);

  /// No description provided for @homeBudgetAlert.
  ///
  /// In fr, this message translates to:
  /// **'Alerte à {percent} %'**
  String homeBudgetAlert(int percent);

  /// No description provided for @homeShortcuts.
  ///
  /// In fr, this message translates to:
  /// **'Raccourcis'**
  String get homeShortcuts;

  /// No description provided for @homeShortcutSandbox.
  ///
  /// In fr, this message translates to:
  /// **'Tester l’IA dans le bac à sable'**
  String get homeShortcutSandbox;

  /// No description provided for @homeShortcutLock.
  ///
  /// In fr, this message translates to:
  /// **'Voir l’écran verrouillé'**
  String get homeShortcutLock;

  /// No description provided for @actionRetry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get actionRetry;

  /// No description provided for @listErrorHint.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez la connexion, rien n’est perdu : les messages arriveront dès le retour du réseau.'**
  String get listErrorHint;

  /// No description provided for @convCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} au total'**
  String convCount(int count);

  /// No description provided for @convSearchPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une cliente, une ville, un produit'**
  String get convSearchPlaceholder;

  /// No description provided for @convSearchLabel.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get convSearchLabel;

  /// No description provided for @convFilterAll.
  ///
  /// In fr, this message translates to:
  /// **'Toutes'**
  String get convFilterAll;

  /// No description provided for @convFilterUnread.
  ///
  /// In fr, this message translates to:
  /// **'Non lues'**
  String get convFilterUnread;

  /// No description provided for @convFilterQuestions.
  ///
  /// In fr, this message translates to:
  /// **'Questions'**
  String get convFilterQuestions;

  /// No description provided for @convFilterToHandle.
  ///
  /// In fr, this message translates to:
  /// **'À traiter'**
  String get convFilterToHandle;

  /// No description provided for @convFilterWithOrder.
  ///
  /// In fr, this message translates to:
  /// **'Avec commande'**
  String get convFilterWithOrder;

  /// No description provided for @convFilterSeller.
  ///
  /// In fr, this message translates to:
  /// **'Vous'**
  String get convFilterSeller;

  /// No description provided for @convFilterAi.
  ///
  /// In fr, this message translates to:
  /// **'IA'**
  String get convFilterAi;

  /// No description provided for @modeSeller.
  ///
  /// In fr, this message translates to:
  /// **'Vous'**
  String get modeSeller;

  /// No description provided for @modeWaiting.
  ///
  /// In fr, this message translates to:
  /// **'Question en attente'**
  String get modeWaiting;

  /// No description provided for @modeToHandle.
  ///
  /// In fr, this message translates to:
  /// **'À traiter'**
  String get modeToHandle;

  /// No description provided for @modeAiPaused.
  ///
  /// In fr, this message translates to:
  /// **'IA en pause'**
  String get modeAiPaused;

  /// No description provided for @modeAi.
  ///
  /// In fr, this message translates to:
  /// **'IA'**
  String get modeAi;

  /// No description provided for @previewAi.
  ///
  /// In fr, this message translates to:
  /// **'IA : {text}'**
  String previewAi(String text);

  /// No description provided for @previewSeller.
  ///
  /// In fr, this message translates to:
  /// **'Vous : {text}'**
  String previewSeller(String text);

  /// No description provided for @previewVoice.
  ///
  /// In fr, this message translates to:
  /// **'Vocal · {duration}'**
  String previewVoice(String duration);

  /// No description provided for @previewPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Photo envoyée'**
  String get previewPhoto;

  /// No description provided for @previewRecap.
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif de commande'**
  String get previewRecap;

  /// No description provided for @choicesList.
  ///
  /// In fr, this message translates to:
  /// **'Liste de choix'**
  String get choicesList;

  /// No description provided for @choiceTapped.
  ///
  /// In fr, this message translates to:
  /// **'Choix touché dans un menu'**
  String get choiceTapped;

  /// No description provided for @whyMenuServer.
  ///
  /// In fr, this message translates to:
  /// **'Menu construit par le serveur à partir du catalogue (noms et prix exacts)'**
  String get whyMenuServer;

  /// No description provided for @aiConfigQuickReplies.
  ///
  /// In fr, this message translates to:
  /// **'Menus cliquables'**
  String get aiConfigQuickReplies;

  /// No description provided for @aiConfigQuickRepliesHelp.
  ///
  /// In fr, this message translates to:
  /// **'Offres, catégories, produits et confirmation de commande en boutons que la cliente touche. Les menus de navigation ne coûtent aucun appel à l’IA.'**
  String get aiConfigQuickRepliesHelp;

  /// No description provided for @sandboxTapHint.
  ///
  /// In fr, this message translates to:
  /// **'Touchez un choix pour jouer la cliente'**
  String get sandboxTapHint;

  /// No description provided for @convLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les conversations.'**
  String get convLoadError;

  /// No description provided for @convEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune conversation ici.'**
  String get convEmptyTitle;

  /// No description provided for @convEmptyHint.
  ///
  /// In fr, this message translates to:
  /// **'Changez de filtre ou de recherche.'**
  String get convEmptyHint;

  /// No description provided for @convOrderTag.
  ///
  /// In fr, this message translates to:
  /// **'#{id} · {status}'**
  String convOrderTag(int id, String status);

  /// No description provided for @convOrderTagTotal.
  ///
  /// In fr, this message translates to:
  /// **'#{id} · {status} · {amount}'**
  String convOrderTagTotal(int id, String status, String amount);

  /// No description provided for @convAdArrival.
  ///
  /// In fr, this message translates to:
  /// **'Arrivée par une publicité'**
  String get convAdArrival;

  /// No description provided for @convAdTitle.
  ///
  /// In fr, this message translates to:
  /// **'« {name} » · {network} {format}'**
  String convAdTitle(String name, String network, String format);

  /// No description provided for @convAdProduct.
  ///
  /// In fr, this message translates to:
  /// **'Produit reconnu : {product} · {date}'**
  String convAdProduct(String product, String date);

  /// No description provided for @convCostFree.
  ///
  /// In fr, this message translates to:
  /// **'Gratuit jusqu’au {date} · {amount}'**
  String convCostFree(String date, String amount);

  /// No description provided for @convCost.
  ///
  /// In fr, this message translates to:
  /// **'Coût : {amount}'**
  String convCost(String amount);

  /// No description provided for @whoAi.
  ///
  /// In fr, this message translates to:
  /// **'IA'**
  String get whoAi;

  /// No description provided for @whoAiTemplate.
  ///
  /// In fr, this message translates to:
  /// **'IA · confirmation automatique'**
  String get whoAiTemplate;

  /// No description provided for @whoSeller.
  ///
  /// In fr, this message translates to:
  /// **'Vous'**
  String get whoSeller;

  /// No description provided for @whoSellerRelayed.
  ///
  /// In fr, this message translates to:
  /// **'Vous · reformulé par l’IA'**
  String get whoSellerRelayed;

  /// No description provided for @convAiTyping.
  ///
  /// In fr, this message translates to:
  /// **'L’IA écrit…'**
  String get convAiTyping;

  /// No description provided for @voicePlay.
  ///
  /// In fr, this message translates to:
  /// **'Écouter le vocal'**
  String get voicePlay;

  /// No description provided for @voicePause.
  ///
  /// In fr, this message translates to:
  /// **'Mettre en pause le vocal'**
  String get voicePause;

  /// No description provided for @transcriptShow.
  ///
  /// In fr, this message translates to:
  /// **'Lire la transcription'**
  String get transcriptShow;

  /// No description provided for @transcriptHide.
  ///
  /// In fr, this message translates to:
  /// **'Masquer la transcription'**
  String get transcriptHide;

  /// No description provided for @photoReal.
  ///
  /// In fr, this message translates to:
  /// **'Photo réelle'**
  String get photoReal;

  /// No description provided for @recapTitle.
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif de commande'**
  String get recapTitle;

  /// No description provided for @recapTotal.
  ///
  /// In fr, this message translates to:
  /// **'Total'**
  String get recapTotal;

  /// No description provided for @recapParcelOpening.
  ///
  /// In fr, this message translates to:
  /// **'Vous pourrez ouvrir le colis avant de payer.'**
  String get recapParcelOpening;

  /// No description provided for @metaFree.
  ///
  /// In fr, this message translates to:
  /// **'Message gratuit'**
  String get metaFree;

  /// No description provided for @metaTemplate.
  ///
  /// In fr, this message translates to:
  /// **'Modèle WhatsApp'**
  String get metaTemplate;

  /// No description provided for @deliveryRead.
  ///
  /// In fr, this message translates to:
  /// **'Lu'**
  String get deliveryRead;

  /// No description provided for @deliveryDelivered.
  ///
  /// In fr, this message translates to:
  /// **'Livré'**
  String get deliveryDelivered;

  /// No description provided for @deliveryFailed.
  ///
  /// In fr, this message translates to:
  /// **'Échec'**
  String get deliveryFailed;

  /// No description provided for @sendFailNotAllowed.
  ///
  /// In fr, this message translates to:
  /// **'Ce numéro n’est pas dans la liste des destinataires autorisés du numéro de test Meta.'**
  String get sendFailNotAllowed;

  /// No description provided for @sendFailToken.
  ///
  /// In fr, this message translates to:
  /// **'Le jeton d’accès WhatsApp a expiré : il faut le renouveler chez Meta.'**
  String get sendFailToken;

  /// No description provided for @sendFailTemplate.
  ///
  /// In fr, this message translates to:
  /// **'Le modèle de message n’existe pas encore chez Meta (ou n’est pas approuvé).'**
  String get sendFailTemplate;

  /// No description provided for @sendFailWindow.
  ///
  /// In fr, this message translates to:
  /// **'Plus de 24 h depuis son dernier message : seul un modèle approuvé peut lui être envoyé.'**
  String get sendFailWindow;

  /// No description provided for @sendFailNoNumber.
  ///
  /// In fr, this message translates to:
  /// **'Aucun numéro WhatsApp actif pour envoyer ce message.'**
  String get sendFailNoNumber;

  /// No description provided for @sendFailOther.
  ///
  /// In fr, this message translates to:
  /// **'WhatsApp a refusé ce message.'**
  String get sendFailOther;

  /// No description provided for @deliverySent.
  ///
  /// In fr, this message translates to:
  /// **'Envoyé'**
  String get deliverySent;

  /// No description provided for @whyButton.
  ///
  /// In fr, this message translates to:
  /// **'Pourquoi cette réponse ?'**
  String get whyButton;

  /// No description provided for @convComposePlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Écrire à {name}…'**
  String convComposePlaceholder(String name);

  /// No description provided for @convComposeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Votre message'**
  String get convComposeLabel;

  /// No description provided for @convSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get convSend;

  /// No description provided for @convSellerReplying.
  ///
  /// In fr, this message translates to:
  /// **'Vous répondez. L’IA est en pause pour cette cliente.'**
  String get convSellerReplying;

  /// No description provided for @convGiveBack.
  ///
  /// In fr, this message translates to:
  /// **'Rendre la main à l’IA'**
  String get convGiveBack;

  /// No description provided for @convTakeOver.
  ///
  /// In fr, this message translates to:
  /// **'Prendre la main'**
  String get convTakeOver;

  /// No description provided for @convAiReplying.
  ///
  /// In fr, this message translates to:
  /// **'L’IA répond à cette cliente.'**
  String get convAiReplying;

  /// No description provided for @convAiPausedShop.
  ///
  /// In fr, this message translates to:
  /// **'L’IA est en pause pour toute la boutique.'**
  String get convAiPausedShop;

  /// No description provided for @convQuietNote.
  ///
  /// In fr, this message translates to:
  /// **'Réponse prévue le matin : la cliente a été prévenue.'**
  String get convQuietNote;

  /// No description provided for @convWaiting.
  ///
  /// In fr, this message translates to:
  /// **'L’IA attend votre réponse pour continuer.'**
  String get convWaiting;

  /// No description provided for @convToHandle.
  ///
  /// In fr, this message translates to:
  /// **'À traiter par un humain. L’IA ne promet rien.'**
  String get convToHandle;

  /// No description provided for @toastTakenOver.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez la main. L’IA ne répond plus à cette cliente.'**
  String get toastTakenOver;

  /// No description provided for @toastHandedBack.
  ///
  /// In fr, this message translates to:
  /// **'L’IA reprend la conversation.'**
  String get toastHandedBack;

  /// No description provided for @questionsPending.
  ///
  /// In fr, this message translates to:
  /// **'{count} en attente'**
  String questionsPending(int count);

  /// No description provided for @questionsLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les questions.'**
  String get questionsLoadError;

  /// No description provided for @questionsEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune question en attente.'**
  String get questionsEmptyTitle;

  /// No description provided for @questionsEmptyText.
  ///
  /// In fr, this message translates to:
  /// **'L’IA gère tout. Vous serez prévenue dès qu’elle aura besoin de vous.'**
  String get questionsEmptyText;

  /// No description provided for @questionsSeeLearned.
  ///
  /// In fr, this message translates to:
  /// **'Voir ce que l’IA a appris'**
  String get questionsSeeLearned;

  /// No description provided for @questionPosition.
  ///
  /// In fr, this message translates to:
  /// **'Question {pos} sur {count}'**
  String questionPosition(int pos, int count);

  /// No description provided for @questionPrev.
  ///
  /// In fr, this message translates to:
  /// **'Question précédente'**
  String get questionPrev;

  /// No description provided for @questionNext.
  ///
  /// In fr, this message translates to:
  /// **'Question suivante'**
  String get questionNext;

  /// No description provided for @questionSeeConversation.
  ///
  /// In fr, this message translates to:
  /// **'Voir la conversation'**
  String get questionSeeConversation;

  /// No description provided for @questionWrote.
  ///
  /// In fr, this message translates to:
  /// **'La cliente a écrit'**
  String get questionWrote;

  /// No description provided for @questionSandboxCustomer.
  ///
  /// In fr, this message translates to:
  /// **'Cliente test (bac à sable)'**
  String get questionSandboxCustomer;

  /// No description provided for @questionBlockedReason.
  ///
  /// In fr, this message translates to:
  /// **'Bloquée par le contrôle : {reason}. La cliente n’a rien reçu de faux.'**
  String questionBlockedReason(String reason);

  /// No description provided for @questionBlockedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réponse de l’IA bloquée avant envoi'**
  String get questionBlockedTitle;

  /// No description provided for @questionBlockedWord.
  ///
  /// In fr, this message translates to:
  /// **'Phrase interdite : « {word} ». La cliente n’a rien reçu de faux.'**
  String questionBlockedWord(String word);

  /// No description provided for @questionManageBanned.
  ///
  /// In fr, this message translates to:
  /// **'Gérer les phrases interdites'**
  String get questionManageBanned;

  /// No description provided for @questionCityMissing.
  ///
  /// In fr, this message translates to:
  /// **'{city} n’est pas dans votre tableau des villes.'**
  String questionCityMissing(String city);

  /// No description provided for @questionCityFee.
  ///
  /// In fr, this message translates to:
  /// **'Tarif de livraison'**
  String get questionCityFee;

  /// No description provided for @questionCityFeeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Tarif'**
  String get questionCityFeeLabel;

  /// No description provided for @questionCityDelay.
  ///
  /// In fr, this message translates to:
  /// **'Délai'**
  String get questionCityDelay;

  /// No description provided for @questionCityAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter {city} au tableau des villes en envoyant'**
  String questionCityAdd(String city);

  /// No description provided for @questionComplaintNote.
  ///
  /// In fr, this message translates to:
  /// **'Cette demande reste aussi dans « À traiter par un humain ».'**
  String get questionComplaintNote;

  /// No description provided for @questionYourReply.
  ///
  /// In fr, this message translates to:
  /// **'Votre réponse'**
  String get questionYourReply;

  /// No description provided for @questionReplyPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Écrivez en français, l’IA l’adapte à la cliente.'**
  String get questionReplyPlaceholder;

  /// No description provided for @questionPreviewTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ce que la cliente recevra'**
  String get questionPreviewTitle;

  /// No description provided for @questionPreviewAdapted.
  ///
  /// In fr, this message translates to:
  /// **'Adapté par l’IA à la langue et au ton de la cliente.'**
  String get questionPreviewAdapted;

  /// No description provided for @questionPreviewWillAdapt.
  ///
  /// In fr, this message translates to:
  /// **'L’IA reformulera votre texte en darija avant l’envoi.'**
  String get questionPreviewWillAdapt;

  /// No description provided for @questionRememberTitle.
  ///
  /// In fr, this message translates to:
  /// **'L’IA doit-elle retenir cette réponse ?'**
  String get questionRememberTitle;

  /// No description provided for @questionRememberAll.
  ///
  /// In fr, this message translates to:
  /// **'Retenir pour toutes les clientes'**
  String get questionRememberAll;

  /// No description provided for @questionParticular.
  ///
  /// In fr, this message translates to:
  /// **'Cas particulier'**
  String get questionParticular;

  /// No description provided for @questionScopeGeneral.
  ///
  /// In fr, this message translates to:
  /// **'La réponse ira dans « Ce que l’IA a appris ». Vous pourrez la modifier ou la supprimer.'**
  String get questionScopeGeneral;

  /// No description provided for @questionScopeParticular.
  ///
  /// In fr, this message translates to:
  /// **'Réponse envoyée à cette cliente seulement. L’IA ne la réutilisera pas.'**
  String get questionScopeParticular;

  /// No description provided for @questionSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer à la cliente'**
  String get questionSend;

  /// No description provided for @questionSendAddCity.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter {city} et répondre'**
  String questionSendAddCity(String city);

  /// No description provided for @questionNeedText.
  ///
  /// In fr, this message translates to:
  /// **'Écrivez une réponse ou choisissez une suggestion.'**
  String get questionNeedText;

  /// No description provided for @questionSentGeneral.
  ///
  /// In fr, this message translates to:
  /// **'Réponse envoyée. L’IA la retient pour toutes les clientes.'**
  String get questionSentGeneral;

  /// No description provided for @questionSentParticular.
  ///
  /// In fr, this message translates to:
  /// **'Réponse envoyée à la cliente.'**
  String get questionSentParticular;

  /// No description provided for @questionAlreadyAnswered.
  ///
  /// In fr, this message translates to:
  /// **'Cette question a déjà reçu une réponse.'**
  String get questionAlreadyAnswered;

  /// No description provided for @questionCityAdded.
  ///
  /// In fr, this message translates to:
  /// **'{city} ajoutée aux villes.'**
  String questionCityAdded(String city);

  /// No description provided for @actionSee.
  ///
  /// In fr, this message translates to:
  /// **'Voir'**
  String get actionSee;

  /// No description provided for @validationLeft.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 restante} =1{1 restante} other{{count} restantes}}'**
  String validationLeft(int count);

  /// No description provided for @validationDoneTitle.
  ///
  /// In fr, this message translates to:
  /// **'Tout est validé.'**
  String get validationDoneTitle;

  /// No description provided for @validationDoneText.
  ///
  /// In fr, this message translates to:
  /// **'Les clientes ont reçu leur confirmation. Les commandes attendent le livreur.'**
  String get validationDoneText;

  /// No description provided for @validationSeeOrders.
  ///
  /// In fr, this message translates to:
  /// **'Voir les commandes'**
  String get validationSeeOrders;

  /// No description provided for @validationConfirmedBy.
  ///
  /// In fr, this message translates to:
  /// **'#{id} · confirmée par la cliente {ago}'**
  String validationConfirmedBy(int id, String ago);

  /// No description provided for @validationCheckPhone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone valide · {phone}'**
  String validationCheckPhone(String phone);

  /// No description provided for @validationCheckCity.
  ///
  /// In fr, this message translates to:
  /// **'Ville connue · {city} · {fee} · {delay}'**
  String validationCheckCity(String city, String fee, String delay);

  /// No description provided for @validationFreeShipping.
  ///
  /// In fr, this message translates to:
  /// **'livraison offerte'**
  String get validationFreeShipping;

  /// No description provided for @validationCheckCityMissing.
  ///
  /// In fr, this message translates to:
  /// **'Ville hors tableau'**
  String get validationCheckCityMissing;

  /// No description provided for @validationCheckStock.
  ///
  /// In fr, this message translates to:
  /// **'Variantes en stock · montants vérifiés par le contrôle'**
  String get validationCheckStock;

  /// No description provided for @validationCheckRecap.
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif confirmé par la cliente dans WhatsApp'**
  String get validationCheckRecap;

  /// No description provided for @validationCheckOther.
  ///
  /// In fr, this message translates to:
  /// **'Autre commande en cours pour cette cliente'**
  String get validationCheckOther;

  /// No description provided for @validationCheckFirst.
  ///
  /// In fr, this message translates to:
  /// **'Première commande de cette cliente'**
  String get validationCheckFirst;

  /// No description provided for @validationAddress.
  ///
  /// In fr, this message translates to:
  /// **'{street} · {city}'**
  String validationAddress(String street, String city);

  /// No description provided for @validationAddressDefault.
  ///
  /// In fr, this message translates to:
  /// **'Adresse complète dans le récapitulatif'**
  String get validationAddressDefault;

  /// No description provided for @validationReread.
  ///
  /// In fr, this message translates to:
  /// **'Relire la conversation'**
  String get validationReread;

  /// No description provided for @validationCta.
  ///
  /// In fr, this message translates to:
  /// **'Valider la commande'**
  String get validationCta;

  /// No description provided for @validationLater.
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get validationLater;

  /// No description provided for @validationCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler la commande'**
  String get validationCancel;

  /// No description provided for @validationConvWith.
  ///
  /// In fr, this message translates to:
  /// **'Conversation avec {name}'**
  String validationConvWith(String name);

  /// No description provided for @validationConvFromAd.
  ///
  /// In fr, this message translates to:
  /// **'Venue de la pub « {ad} » · {language}'**
  String validationConvFromAd(String ad, String language);

  /// No description provided for @validationConvNoWhatsapp.
  ///
  /// In fr, this message translates to:
  /// **'Commande créée hors WhatsApp'**
  String get validationConvNoWhatsapp;

  /// No description provided for @validationOpen.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir'**
  String get validationOpen;

  /// No description provided for @validationWhoCustomer.
  ///
  /// In fr, this message translates to:
  /// **'Cliente · '**
  String get validationWhoCustomer;

  /// No description provided for @validationWhoAi.
  ///
  /// In fr, this message translates to:
  /// **'IA · '**
  String get validationWhoAi;

  /// No description provided for @validationWhoSeller.
  ///
  /// In fr, this message translates to:
  /// **'Vous · '**
  String get validationWhoSeller;

  /// No description provided for @validationVoiceText.
  ///
  /// In fr, this message translates to:
  /// **'Vocal {duration} : « {transcript} »'**
  String validationVoiceText(String duration, String transcript);

  /// No description provided for @validationPhotoText.
  ///
  /// In fr, this message translates to:
  /// **'Photo envoyée · {caption}'**
  String validationPhotoText(String caption);

  /// No description provided for @validationRecapText.
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif · total {total} · {address}'**
  String validationRecapText(String total, String address);

  /// No description provided for @toastValidated.
  ///
  /// In fr, this message translates to:
  /// **'Commande validée. La cliente a été prévenue.'**
  String get toastValidated;

  /// No description provided for @toastUndo.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get toastUndo;

  /// No description provided for @toastValidationUndone.
  ///
  /// In fr, this message translates to:
  /// **'Validation annulée. La commande attend de nouveau.'**
  String get toastValidationUndone;

  /// No description provided for @toastOrderStatus.
  ///
  /// In fr, this message translates to:
  /// **'#{id} · {status}'**
  String toastOrderStatus(int id, String status);

  /// No description provided for @ordersNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle'**
  String get ordersNew;

  /// No description provided for @ordersExport.
  ///
  /// In fr, this message translates to:
  /// **'Exporter'**
  String get ordersExport;

  /// No description provided for @ordersToValidateTitle.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 commande à valider} =1{1 commande à valider} other{{count} commandes à valider}}'**
  String ordersToValidateTitle(int count);

  /// No description provided for @ordersToValidateSub.
  ///
  /// In fr, this message translates to:
  /// **'{amount} au total · validez en un geste'**
  String ordersToValidateSub(String amount);

  /// No description provided for @ordersToValidateAction.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get ordersToValidateAction;

  /// No description provided for @ordersTabStuck.
  ///
  /// In fr, this message translates to:
  /// **'Bloquées'**
  String get ordersTabStuck;

  /// No description provided for @ordersEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune commande dans ce statut.'**
  String get ordersEmptyTitle;

  /// No description provided for @ordersLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les commandes.'**
  String get ordersLoadError;

  /// No description provided for @orderAdTag.
  ///
  /// In fr, this message translates to:
  /// **'Pub'**
  String get orderAdTag;

  /// No description provided for @orderStuckWaiting.
  ///
  /// In fr, this message translates to:
  /// **'En attente depuis {age}'**
  String orderStuckWaiting(String age);

  /// No description provided for @orderStuckShipped.
  ///
  /// In fr, this message translates to:
  /// **'Expédiée depuis {age}'**
  String orderStuckShipped(String age);

  /// No description provided for @orderStuckCheck.
  ///
  /// In fr, this message translates to:
  /// **'À vérifier'**
  String get orderStuckCheck;

  /// No description provided for @orderStuckBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Bloquée'**
  String get orderStuckBlocked;

  /// No description provided for @orderNext.
  ///
  /// In fr, this message translates to:
  /// **'Passer à « {status} »'**
  String orderNext(String status);

  /// No description provided for @ordersColumnDone.
  ///
  /// In fr, this message translates to:
  /// **'Livrée · Payée'**
  String get ordersColumnDone;

  /// No description provided for @ordersColumnExceptions.
  ///
  /// In fr, this message translates to:
  /// **'Exceptions'**
  String get ordersColumnExceptions;

  /// No description provided for @ordersColumnDrop.
  ///
  /// In fr, this message translates to:
  /// **'Déposez une commande ici'**
  String get ordersColumnDrop;

  /// No description provided for @orderStatusSheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Changer le statut'**
  String get orderStatusSheetTitle;

  /// No description provided for @orderStatusCurrent.
  ///
  /// In fr, this message translates to:
  /// **'Statut actuel'**
  String get orderStatusCurrent;

  /// No description provided for @newOrderTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle commande'**
  String get newOrderTitle;

  /// No description provided for @newOrderCustomer.
  ///
  /// In fr, this message translates to:
  /// **'Cliente'**
  String get newOrderCustomer;

  /// No description provided for @newOrderCustomerPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Prénom et nom'**
  String get newOrderCustomerPlaceholder;

  /// No description provided for @newOrderPhone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get newOrderPhone;

  /// No description provided for @newOrderPhonePlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'06 12 34 56 78'**
  String get newOrderPhonePlaceholder;

  /// No description provided for @newOrderCity.
  ///
  /// In fr, this message translates to:
  /// **'Ville'**
  String get newOrderCity;

  /// No description provided for @newOrderProduct.
  ///
  /// In fr, this message translates to:
  /// **'Produit'**
  String get newOrderProduct;

  /// No description provided for @newOrderVariant.
  ///
  /// In fr, this message translates to:
  /// **'Variante'**
  String get newOrderVariant;

  /// No description provided for @newOrderSummary.
  ///
  /// In fr, this message translates to:
  /// **'{product} + livraison {city}'**
  String newOrderSummary(String product, String city);

  /// No description provided for @newOrderHint.
  ///
  /// In fr, this message translates to:
  /// **'Commande prise par téléphone ou en boutique : elle est créée « Confirmée » et suit le même parcours.'**
  String get newOrderHint;

  /// No description provided for @newOrderCreate.
  ///
  /// In fr, this message translates to:
  /// **'Créer la commande'**
  String get newOrderCreate;

  /// No description provided for @toastOrderNameMissing.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez le nom de la cliente.'**
  String get toastOrderNameMissing;

  /// No description provided for @toastOrderPhoneInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone invalide : 10 chiffres commençant par 06 ou 07.'**
  String get toastOrderPhoneInvalid;

  /// No description provided for @toastOrderCreated.
  ///
  /// In fr, this message translates to:
  /// **'Commande #{id} créée · {amount}.'**
  String toastOrderCreated(int id, String amount);

  /// No description provided for @actionOpen.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir'**
  String get actionOpen;

  /// No description provided for @catalogAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get catalogAdd;

  /// No description provided for @catalogFilterAll.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get catalogFilterAll;

  /// No description provided for @catalogFilterOut.
  ///
  /// In fr, this message translates to:
  /// **'Ruptures'**
  String get catalogFilterOut;

  /// No description provided for @catalogFilterPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Photos manquantes'**
  String get catalogFilterPhoto;

  /// No description provided for @catalogPacksCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 pack} =1{1 pack} other{{count} packs}}'**
  String catalogPacksCount(int count);

  /// No description provided for @catalogActiveOffers.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 offre active} =1{1 offre active} other{{count} offres actives}}'**
  String catalogActiveOffers(int count);

  /// No description provided for @catalogAlertOut.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 variante en rupture} =1{1 variante en rupture} other{{count} variantes en rupture}}'**
  String catalogAlertOut(int count);

  /// No description provided for @catalogAlertPhoto.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 photo manquante (l’IA ne peut pas l’envoyer)} =1{1 photo manquante (l’IA ne peut pas l’envoyer)} other{{count} photos manquantes (l’IA ne peut pas l’envoyer)}}'**
  String catalogAlertPhoto(int count);

  /// No description provided for @catalogEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit ici.'**
  String get catalogEmptyTitle;

  /// No description provided for @catalogEmptyHint.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez votre premier produit avec une photo réelle par variante.'**
  String get catalogEmptyHint;

  /// No description provided for @catalogLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger le catalogue.'**
  String get catalogLoadError;

  /// No description provided for @catalogBestSeller.
  ///
  /// In fr, this message translates to:
  /// **'Meilleure vente'**
  String get catalogBestSeller;

  /// No description provided for @catalogStockLine.
  ///
  /// In fr, this message translates to:
  /// **'{stock} en stock · {variants}'**
  String catalogStockLine(int stock, String variants);

  /// No description provided for @catalogOutBadge.
  ///
  /// In fr, this message translates to:
  /// **'{count} en rupture'**
  String catalogOutBadge(int count);

  /// No description provided for @catalogMissingPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Photo manquante'**
  String get catalogMissingPhoto;

  /// No description provided for @catalogReady.
  ///
  /// In fr, this message translates to:
  /// **'Prêt pour l’IA'**
  String get catalogReady;

  /// No description provided for @variantCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 variante} =1{1 variante} other{{count} variantes}}'**
  String variantCount(int count);

  /// No description provided for @pieceCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 pièce} =1{1 pièce} other{{count} pièces}}'**
  String pieceCount(int count);

  /// No description provided for @productSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get productSave;

  /// No description provided for @productPhotoNote.
  ///
  /// In fr, this message translates to:
  /// **'Une photo réelle par variante est obligatoire. La vidéo portée est envoyée si la cliente hésite.'**
  String get productPhotoNote;

  /// No description provided for @productName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get productName;

  /// No description provided for @productPrice.
  ///
  /// In fr, this message translates to:
  /// **'Prix'**
  String get productPrice;

  /// No description provided for @productDescription.
  ///
  /// In fr, this message translates to:
  /// **'Description'**
  String get productDescription;

  /// No description provided for @productAltNames.
  ///
  /// In fr, this message translates to:
  /// **'Noms alternatifs'**
  String get productAltNames;

  /// No description provided for @productAltHint.
  ///
  /// In fr, this message translates to:
  /// **'Comme les clientes l’écrivent. L’IA reconnaît le produit avec ces mots.'**
  String get productAltHint;

  /// No description provided for @productAltPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Ex. khatem, خاتم'**
  String get productAltPlaceholder;

  /// No description provided for @productAltFieldLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau nom alternatif'**
  String get productAltFieldLabel;

  /// No description provided for @productAltAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get productAltAdd;

  /// No description provided for @productAltRemove.
  ///
  /// In fr, this message translates to:
  /// **'Retirer {name}'**
  String productAltRemove(String name);

  /// No description provided for @productPoints.
  ///
  /// In fr, this message translates to:
  /// **'Points forts'**
  String get productPoints;

  /// No description provided for @productVariants.
  ///
  /// In fr, this message translates to:
  /// **'Variantes et stock'**
  String get productVariants;

  /// No description provided for @productVariantOut.
  ///
  /// In fr, this message translates to:
  /// **'Rupture · l’IA propose une autre variante'**
  String get productVariantOut;

  /// No description provided for @productVariantLow.
  ///
  /// In fr, this message translates to:
  /// **'Stock faible'**
  String get productVariantLow;

  /// No description provided for @productStockLess.
  ///
  /// In fr, this message translates to:
  /// **'Retirer une pièce'**
  String get productStockLess;

  /// No description provided for @productStockMore.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une pièce'**
  String get productStockMore;

  /// No description provided for @productAddPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter la photo'**
  String get productAddPhoto;

  /// No description provided for @productRealPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Photo réelle'**
  String get productRealPhoto;

  /// No description provided for @productAddVariant.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une variante :'**
  String get productAddVariant;

  /// No description provided for @productMissingWarning.
  ///
  /// In fr, this message translates to:
  /// **'Photo manquante pour une variante. L’IA ne peut pas l’envoyer.'**
  String get productMissingWarning;

  /// No description provided for @toastProductSaved.
  ///
  /// In fr, this message translates to:
  /// **'Produit enregistré. L’IA utilise déjà ces informations.'**
  String get toastProductSaved;

  /// No description provided for @toastProductCreated.
  ///
  /// In fr, this message translates to:
  /// **'Produit créé. Ajoutez la photo réelle de chaque variante.'**
  String get toastProductCreated;

  /// No description provided for @toastPhotoAdded.
  ///
  /// In fr, this message translates to:
  /// **'Photo ajoutée. L’IA peut maintenant l’envoyer.'**
  String get toastPhotoAdded;

  /// No description provided for @toastVariantAdded.
  ///
  /// In fr, this message translates to:
  /// **'Variante {label} ajoutée. Photo réelle obligatoire avant la mise en ligne.'**
  String toastVariantAdded(String label);

  /// No description provided for @packsCreateOffer.
  ///
  /// In fr, this message translates to:
  /// **'Créer une offre'**
  String get packsCreateOffer;

  /// No description provided for @packsSectionPacks.
  ///
  /// In fr, this message translates to:
  /// **'Packs'**
  String get packsSectionPacks;

  /// No description provided for @packsCreatePack.
  ///
  /// In fr, this message translates to:
  /// **'Créer un pack'**
  String get packsCreatePack;

  /// No description provided for @packsFixedPrices.
  ///
  /// In fr, this message translates to:
  /// **'Prix fixes : l’IA propose le pack, elle ne négocie pas.'**
  String get packsFixedPrices;

  /// No description provided for @packsSectionOffers.
  ///
  /// In fr, this message translates to:
  /// **'Offres'**
  String get packsSectionOffers;

  /// No description provided for @packsOffersHint.
  ///
  /// In fr, this message translates to:
  /// **'Proposées par l’IA pendant leurs dates'**
  String get packsOffersHint;

  /// No description provided for @offerStateEnded.
  ///
  /// In fr, this message translates to:
  /// **'Terminée'**
  String get offerStateEnded;

  /// No description provided for @offerStateScheduled.
  ///
  /// In fr, this message translates to:
  /// **'Programmée'**
  String get offerStateScheduled;

  /// No description provided for @offerStateActive.
  ///
  /// In fr, this message translates to:
  /// **'Active'**
  String get offerStateActive;

  /// No description provided for @offerStateOff.
  ///
  /// In fr, this message translates to:
  /// **'Désactivée'**
  String get offerStateOff;

  /// No description provided for @offerToggle.
  ///
  /// In fr, this message translates to:
  /// **'Activer {name}'**
  String offerToggle(String name);

  /// No description provided for @packSheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Créer un pack'**
  String get packSheetTitle;

  /// No description provided for @packName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du pack'**
  String get packName;

  /// No description provided for @packNamePlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Pack Duo'**
  String get packNamePlaceholder;

  /// No description provided for @packItems.
  ///
  /// In fr, this message translates to:
  /// **'Produits inclus'**
  String get packItems;

  /// No description provided for @packItemsSummary.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 produit} =1{1 produit} other{{count} produits}} · {sum} séparément'**
  String packItemsSummary(int count, String sum);

  /// No description provided for @packItemsNone.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez au moins deux produits.'**
  String get packItemsNone;

  /// No description provided for @packPrice.
  ///
  /// In fr, this message translates to:
  /// **'Prix du pack'**
  String get packPrice;

  /// No description provided for @packCreate.
  ///
  /// In fr, this message translates to:
  /// **'Créer le pack'**
  String get packCreate;

  /// No description provided for @toastPackInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Donnez un nom, au moins deux produits et un prix.'**
  String get toastPackInvalid;

  /// No description provided for @toastPackCreated.
  ///
  /// In fr, this message translates to:
  /// **'Pack créé. L’IA peut le proposer dès maintenant.'**
  String get toastPackCreated;

  /// No description provided for @offerSheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Créer une offre'**
  String get offerSheetTitle;

  /// No description provided for @offerType.
  ///
  /// In fr, this message translates to:
  /// **'Type d’offre'**
  String get offerType;

  /// No description provided for @offerTypeShip.
  ///
  /// In fr, this message translates to:
  /// **'Livraison offerte'**
  String get offerTypeShip;

  /// No description provided for @offerTypeHalf.
  ///
  /// In fr, this message translates to:
  /// **'2e à −50 %'**
  String get offerTypeHalf;

  /// No description provided for @offerTypePrice.
  ///
  /// In fr, this message translates to:
  /// **'Prix spécial'**
  String get offerTypePrice;

  /// No description provided for @offerFrom.
  ///
  /// In fr, this message translates to:
  /// **'Début'**
  String get offerFrom;

  /// No description provided for @offerTo.
  ///
  /// In fr, this message translates to:
  /// **'Fin'**
  String get offerTo;

  /// No description provided for @offerHint.
  ///
  /// In fr, this message translates to:
  /// **'L’IA proposera cette offre pendant ces dates, sans jamais négocier au-delà.'**
  String get offerHint;

  /// No description provided for @offerCreate.
  ///
  /// In fr, this message translates to:
  /// **'Créer l’offre'**
  String get offerCreate;

  /// No description provided for @toastOfferCreated.
  ///
  /// In fr, this message translates to:
  /// **'Offre créée. L’IA la proposera pendant ces dates.'**
  String get toastOfferCreated;

  /// No description provided for @toastOfferDatesInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez les dates au format jour/mois, par exemple 01/11.'**
  String get toastOfferDatesInvalid;

  /// No description provided for @citiesAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get citiesAdd;

  /// No description provided for @citiesRequestTitle.
  ///
  /// In fr, this message translates to:
  /// **'{city} demandée par {customer}'**
  String citiesRequestTitle(String city, String customer);

  /// No description provided for @citiesRequestSub.
  ///
  /// In fr, this message translates to:
  /// **'L’IA n’a donné aucun tarif : elle attend le vôtre.'**
  String get citiesRequestSub;

  /// No description provided for @citiesRule.
  ///
  /// In fr, this message translates to:
  /// **'L’IA ne donne jamais un tarif absent de ce tableau. Une ville inconnue devient une question pour vous.'**
  String get citiesRule;

  /// No description provided for @citiesNewTag.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle'**
  String get citiesNewTag;

  /// No description provided for @citiesFeeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Tarif {name}'**
  String citiesFeeLabel(String name);

  /// No description provided for @citiesServedLabel.
  ///
  /// In fr, this message translates to:
  /// **'{name} desservie'**
  String citiesServedLabel(String name);

  /// No description provided for @citiesCaption.
  ///
  /// In fr, this message translates to:
  /// **'Interrupteur : ville desservie. Tarifs modifiables directement.'**
  String get citiesCaption;

  /// No description provided for @citiesEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune ville.'**
  String get citiesEmptyTitle;

  /// No description provided for @citiesEmptyHint.
  ///
  /// In fr, this message translates to:
  /// **'Commencez par Agadir, 19 DH, 24 h.'**
  String get citiesEmptyHint;

  /// No description provided for @citiesLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les villes.'**
  String get citiesLoadError;

  /// No description provided for @citySheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une ville'**
  String get citySheetTitle;

  /// No description provided for @cityAltSheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Autre écriture de {city}'**
  String cityAltSheetTitle(String city);

  /// No description provided for @cityAltAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter l’écriture'**
  String get cityAltAdd;

  /// No description provided for @citiesAddAlt.
  ///
  /// In fr, this message translates to:
  /// **'+ Écriture'**
  String get citiesAddAlt;

  /// No description provided for @toastCityAltAdded.
  ///
  /// In fr, this message translates to:
  /// **'« {alt} » reconnue pour {city}.'**
  String toastCityAltAdded(String alt, String city);

  /// No description provided for @cityName.
  ///
  /// In fr, this message translates to:
  /// **'Ville'**
  String get cityName;

  /// No description provided for @cityAlts.
  ///
  /// In fr, this message translates to:
  /// **'Variantes d’écriture'**
  String get cityAlts;

  /// No description provided for @cityAltsPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Séparées par des virgules'**
  String get cityAltsPlaceholder;

  /// No description provided for @cityFee.
  ///
  /// In fr, this message translates to:
  /// **'Tarif'**
  String get cityFee;

  /// No description provided for @cityDelay.
  ///
  /// In fr, this message translates to:
  /// **'Délai'**
  String get cityDelay;

  /// No description provided for @cityAddButton.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter la ville'**
  String get cityAddButton;

  /// No description provided for @toastCityInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez la ville et son tarif.'**
  String get toastCityInvalid;

  /// No description provided for @toastCityAdded.
  ///
  /// In fr, this message translates to:
  /// **'{city} ajoutée. L’IA peut maintenant donner ce tarif.'**
  String toastCityAdded(String city);

  /// No description provided for @toastCityOff.
  ///
  /// In fr, this message translates to:
  /// **'{city} n’est plus desservie. L’IA le dira aux clientes.'**
  String toastCityOff(String city);

  /// No description provided for @toastCityOn.
  ///
  /// In fr, this message translates to:
  /// **'{city} est de nouveau desservie.'**
  String toastCityOn(String city);

  /// No description provided for @settingsPauseOnTitle.
  ///
  /// In fr, this message translates to:
  /// **'L’IA répond aux clientes'**
  String get settingsPauseOnTitle;

  /// No description provided for @settingsPauseOnSub.
  ///
  /// In fr, this message translates to:
  /// **'Coupez-la d’un geste, partout dans l’application.'**
  String get settingsPauseOnSub;

  /// No description provided for @settingsPausedTitle.
  ///
  /// In fr, this message translates to:
  /// **'L’IA est en pause'**
  String get settingsPausedTitle;

  /// No description provided for @settingsPausedSub.
  ///
  /// In fr, this message translates to:
  /// **'Aucune réponse automatique. Réactivez-la d’un geste.'**
  String get settingsPausedSub;

  /// No description provided for @settingsAiSwitch.
  ///
  /// In fr, this message translates to:
  /// **'IA active'**
  String get settingsAiSwitch;

  /// No description provided for @settingsSectionShop.
  ///
  /// In fr, this message translates to:
  /// **'Boutique et ton'**
  String get settingsSectionShop;

  /// No description provided for @settingsShopName.
  ///
  /// In fr, this message translates to:
  /// **'Nom de la boutique'**
  String get settingsShopName;

  /// No description provided for @settingsShopHint.
  ///
  /// In fr, this message translates to:
  /// **'Affiché aux clientes. « propulsé par COD Agent » reste en petit.'**
  String get settingsShopHint;

  /// No description provided for @settingsTone.
  ///
  /// In fr, this message translates to:
  /// **'Ton de l’IA'**
  String get settingsTone;

  /// No description provided for @settingsToneMirror.
  ///
  /// In fr, this message translates to:
  /// **'Imite la cliente'**
  String get settingsToneMirror;

  /// No description provided for @settingsToneWarm.
  ///
  /// In fr, this message translates to:
  /// **'Chaleureux'**
  String get settingsToneWarm;

  /// No description provided for @settingsToneSober.
  ///
  /// In fr, this message translates to:
  /// **'Sobre'**
  String get settingsToneSober;

  /// No description provided for @settingsToneMirrorHint.
  ///
  /// In fr, this message translates to:
  /// **'Neutre, reprend la langue et le style de la cliente (par défaut).'**
  String get settingsToneMirrorHint;

  /// No description provided for @settingsToneWarmHint.
  ///
  /// In fr, this message translates to:
  /// **'Plus de formules de politesse, toujours court.'**
  String get settingsToneWarmHint;

  /// No description provided for @settingsToneSoberHint.
  ///
  /// In fr, this message translates to:
  /// **'Phrases brèves, sans formule.'**
  String get settingsToneSoberHint;

  /// No description provided for @settingsEmojis.
  ///
  /// In fr, this message translates to:
  /// **'Emojis dans les réponses'**
  String get settingsEmojis;

  /// No description provided for @settingsEmojisSub.
  ///
  /// In fr, this message translates to:
  /// **'Légers, jamais plus d’un par message'**
  String get settingsEmojisSub;

  /// No description provided for @settingsParcel.
  ///
  /// In fr, this message translates to:
  /// **'« Ouverture du colis autorisée »'**
  String get settingsParcel;

  /// No description provided for @settingsParcelSub.
  ///
  /// In fr, this message translates to:
  /// **'Mention ajoutée au récapitulatif de commande'**
  String get settingsParcelSub;

  /// No description provided for @settingsSectionQuiet.
  ///
  /// In fr, this message translates to:
  /// **'Horaires calmes et alertes'**
  String get settingsSectionQuiet;

  /// No description provided for @settingsQuiet.
  ///
  /// In fr, this message translates to:
  /// **'Horaires calmes'**
  String get settingsQuiet;

  /// No description provided for @settingsQuietSub.
  ///
  /// In fr, this message translates to:
  /// **'Pas de notification ; la cliente est prévenue d’une réponse le matin.'**
  String get settingsQuietSub;

  /// No description provided for @settingsFrom.
  ///
  /// In fr, this message translates to:
  /// **'De'**
  String get settingsFrom;

  /// No description provided for @settingsTo.
  ///
  /// In fr, this message translates to:
  /// **'À'**
  String get settingsTo;

  /// No description provided for @settingsFallback.
  ///
  /// In fr, this message translates to:
  /// **'Alerte WhatsApp de secours'**
  String get settingsFallback;

  /// No description provided for @settingsFallbackSub.
  ///
  /// In fr, this message translates to:
  /// **'Si vous ne répondez pas à une question de l’IA après ce délai (hors horaires calmes).'**
  String get settingsFallbackSub;

  /// No description provided for @settingsSectionBudget.
  ///
  /// In fr, this message translates to:
  /// **'Budget'**
  String get settingsSectionBudget;

  /// No description provided for @settingsBudget.
  ///
  /// In fr, this message translates to:
  /// **'Budget mensuel de l’IA'**
  String get settingsBudget;

  /// No description provided for @settingsBudgetHint.
  ///
  /// In fr, this message translates to:
  /// **'L’écran Coûts compare le mois à ce montant.'**
  String get settingsBudgetHint;

  /// No description provided for @settingsBudgetAlert.
  ///
  /// In fr, this message translates to:
  /// **'Seuil d’alerte'**
  String get settingsBudgetAlert;

  /// No description provided for @settingsBudgetAlertSub.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes prévenue quand le mois atteint ce pourcentage du budget.'**
  String get settingsBudgetAlertSub;

  /// No description provided for @settingsSectionNegotiation.
  ///
  /// In fr, this message translates to:
  /// **'Négociation'**
  String get settingsSectionNegotiation;

  /// No description provided for @settingsNegotiationMax.
  ///
  /// In fr, this message translates to:
  /// **'Remise maximale que l’IA peut accorder'**
  String get settingsNegotiationMax;

  /// No description provided for @settingsNegotiationMaxSub.
  ///
  /// In fr, this message translates to:
  /// **'L’IA marchande comme une vraie vendeuse : elle résiste d’abord, puis lâche par paliers jusqu’à cette limite. Au-delà, elle vous pose la question. « Aucune » : prix ferme.'**
  String get settingsNegotiationMaxSub;

  /// No description provided for @settingsNegotiationNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucune'**
  String get settingsNegotiationNone;

  /// No description provided for @settingsFreeDelivery.
  ///
  /// In fr, this message translates to:
  /// **'Livraison offerte dès'**
  String get settingsFreeDelivery;

  /// No description provided for @settingsFreeDeliveryHint.
  ///
  /// In fr, this message translates to:
  /// **'Montant d’achat à partir duquel la livraison est offerte. Laissez vide pour ne jamais l’offrir.'**
  String get settingsFreeDeliveryHint;

  /// No description provided for @settingsSectionPush.
  ///
  /// In fr, this message translates to:
  /// **'Notifications push'**
  String get settingsSectionPush;

  /// No description provided for @settingsNotifQuestions.
  ///
  /// In fr, this message translates to:
  /// **'Questions de l’IA'**
  String get settingsNotifQuestions;

  /// No description provided for @settingsNotifQuestionsSub.
  ///
  /// In fr, this message translates to:
  /// **'Avec le bouton « Répondre »'**
  String get settingsNotifQuestionsSub;

  /// No description provided for @settingsNotifOrders.
  ///
  /// In fr, this message translates to:
  /// **'Commandes à valider'**
  String get settingsNotifOrders;

  /// No description provided for @settingsNotifOrdersSub.
  ///
  /// In fr, this message translates to:
  /// **'Avec le bouton « Valider »'**
  String get settingsNotifOrdersSub;

  /// No description provided for @settingsNotifBudget.
  ///
  /// In fr, this message translates to:
  /// **'Alerte de budget'**
  String get settingsNotifBudget;

  /// No description provided for @settingsNotifBudgetSub.
  ///
  /// In fr, this message translates to:
  /// **'À 80 % du budget du mois'**
  String get settingsNotifBudgetSub;

  /// No description provided for @settingsNotifRecap.
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif du soir'**
  String get settingsNotifRecap;

  /// No description provided for @settingsNotifRecapSub.
  ///
  /// In fr, this message translates to:
  /// **'Chaque jour à 22:00'**
  String get settingsNotifRecapSub;

  /// No description provided for @settingsSectionMore.
  ///
  /// In fr, this message translates to:
  /// **'Aller plus loin'**
  String get settingsSectionMore;

  /// No description provided for @rulesQualityLabel.
  ///
  /// In fr, this message translates to:
  /// **'Fiche « Informations produits et garanties »'**
  String get rulesQualityLabel;

  /// No description provided for @rulesQualityHelp.
  ///
  /// In fr, this message translates to:
  /// **'La seule source des réponses de l’IA sur la matière, la qualité et la garantie.'**
  String get rulesQualityHelp;

  /// No description provided for @rulesQualityField.
  ///
  /// In fr, this message translates to:
  /// **'Fiche d’informations produits'**
  String get rulesQualityField;

  /// No description provided for @rulesPreviewTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aperçu · « Wach kayn l’garantie ? »'**
  String get rulesPreviewTitle;

  /// No description provided for @rulesPreviewReply.
  ///
  /// In fr, this message translates to:
  /// **'Iyeh, kayn garantie dyal 6 chhour f l’usage 3adi. Ila bghiti chi 7aja okhra, ana hna.'**
  String get rulesPreviewReply;

  /// No description provided for @rulesPreviewFallback.
  ///
  /// In fr, this message translates to:
  /// **'L’IA répondra uniquement avec ce que dit votre fiche : « {text}… »'**
  String rulesPreviewFallback(String text);

  /// No description provided for @rulesBannedLabel.
  ///
  /// In fr, this message translates to:
  /// **'Phrases interdites'**
  String get rulesBannedLabel;

  /// No description provided for @rulesBannedHelp.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiées par le serveur avant chaque envoi. Une réponse qui les contient est bloquée.'**
  String get rulesBannedHelp;

  /// No description provided for @rulesBannedPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Ex. garanti à vie'**
  String get rulesBannedPlaceholder;

  /// No description provided for @rulesBannedField.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle phrase interdite'**
  String get rulesBannedField;

  /// No description provided for @rulesBannedAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get rulesBannedAdd;

  /// No description provided for @rulesBannedRemove.
  ///
  /// In fr, this message translates to:
  /// **'Retirer {phrase}'**
  String rulesBannedRemove(String phrase);

  /// No description provided for @rulesBlockedStat.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} réponse bloquée cette semaine} other{{count} réponses bloquées cette semaine}}, dont {top} pour « {word} ».'**
  String rulesBlockedStat(int count, int top, String word);

  /// No description provided for @rulesPolicyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Échanges, retours et réclamations'**
  String get rulesPolicyTitle;

  /// No description provided for @rulesPolicyText.
  ///
  /// In fr, this message translates to:
  /// **'L’IA ne promet jamais d’échange ni de remboursement. Elle répond « quelqu’un de l’équipe va vous contacter » et place la conversation dans « À traiter par un humain ».'**
  String get rulesPolicyText;

  /// No description provided for @rulesPolicyLabel.
  ///
  /// In fr, this message translates to:
  /// **'Votre politique (pour vous et votre équipe)'**
  String get rulesPolicyLabel;

  /// No description provided for @rulesGoHuman.
  ///
  /// In fr, this message translates to:
  /// **'Voir la file « À traiter »'**
  String get rulesGoHuman;

  /// No description provided for @rulesSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get rulesSave;

  /// No description provided for @toastRulesSaved.
  ///
  /// In fr, this message translates to:
  /// **'Règles enregistrées. L’IA les applique dès maintenant.'**
  String get toastRulesSaved;

  /// No description provided for @toastBannedRemoved.
  ///
  /// In fr, this message translates to:
  /// **'« {phrase} » retirée des phrases interdites.'**
  String toastBannedRemoved(String phrase);

  /// No description provided for @toastBannedAdded.
  ///
  /// In fr, this message translates to:
  /// **'Phrase interdite ajoutée. Le contrôle s’applique tout de suite.'**
  String get toastBannedAdded;

  /// No description provided for @learnedCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} réponse} other{{count} réponses}}'**
  String learnedCount(int count);

  /// No description provided for @learnedSearchLabel.
  ///
  /// In fr, this message translates to:
  /// **'Chercher'**
  String get learnedSearchLabel;

  /// No description provided for @learnedSearchPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Chercher une question ou une réponse'**
  String get learnedSearchPlaceholder;

  /// No description provided for @learnedIntro.
  ///
  /// In fr, this message translates to:
  /// **'Chaque réponse que vous avez choisi de « retenir pour toutes les clientes ». L’IA l’utilise telle quelle, reformulée en darija pour la cliente.'**
  String get learnedIntro;

  /// No description provided for @learnedEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rien pour l’instant.'**
  String get learnedEmptyTitle;

  /// No description provided for @learnedEmptyHint.
  ///
  /// In fr, this message translates to:
  /// **'Quand vous répondez à une question de l’IA, choisissez « Retenir pour toutes les clientes ».'**
  String get learnedEmptyHint;

  /// No description provided for @learnedLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les connaissances.'**
  String get learnedLoadError;

  /// No description provided for @learnedQuestion.
  ///
  /// In fr, this message translates to:
  /// **'Question'**
  String get learnedQuestion;

  /// No description provided for @learnedNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau'**
  String get learnedNew;

  /// No description provided for @learnedUses.
  ///
  /// In fr, this message translates to:
  /// **'Utilisée {count} fois'**
  String learnedUses(String count);

  /// No description provided for @learnedAnswerField.
  ///
  /// In fr, this message translates to:
  /// **'Réponse'**
  String get learnedAnswerField;

  /// No description provided for @learnedFooter.
  ///
  /// In fr, this message translates to:
  /// **'{from} · {date}'**
  String learnedFooter(String from, String date);

  /// No description provided for @learnedSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get learnedSave;

  /// No description provided for @learnedCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get learnedCancel;

  /// No description provided for @learnedEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get learnedEdit;

  /// No description provided for @learnedDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get learnedDelete;

  /// No description provided for @toastLearnedFixed.
  ///
  /// In fr, this message translates to:
  /// **'Réponse corrigée. L’IA utilise la nouvelle version.'**
  String get toastLearnedFixed;

  /// No description provided for @toastLearnedDeleted.
  ///
  /// In fr, this message translates to:
  /// **'Réponse supprimée. L’IA ne l’utilisera plus.'**
  String get toastLearnedDeleted;

  /// No description provided for @humanIntro.
  ///
  /// In fr, this message translates to:
  /// **'L’IA ne promet jamais d’échange ni de remboursement : elle vous transmet la demande.'**
  String get humanIntro;

  /// No description provided for @humanFilterComplaints.
  ///
  /// In fr, this message translates to:
  /// **'Réclamations'**
  String get humanFilterComplaints;

  /// No description provided for @humanFilterExchanges.
  ///
  /// In fr, this message translates to:
  /// **'Échanges'**
  String get humanFilterExchanges;

  /// No description provided for @humanFilterReturns.
  ///
  /// In fr, this message translates to:
  /// **'Retours'**
  String get humanFilterReturns;

  /// No description provided for @humanLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger la file.'**
  String get humanLoadError;

  /// No description provided for @humanEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rien à traiter.'**
  String get humanEmptyTitle;

  /// No description provided for @humanEmptyHint.
  ///
  /// In fr, this message translates to:
  /// **'Aucun échange, retour ou réclamation en attente.'**
  String get humanEmptyHint;

  /// No description provided for @humanAiSaid.
  ///
  /// In fr, this message translates to:
  /// **'L’IA a répondu : « {text} »'**
  String humanAiSaid(String text);

  /// No description provided for @humanSeeOrder.
  ///
  /// In fr, this message translates to:
  /// **'Voir la commande'**
  String get humanSeeOrder;

  /// No description provided for @humanMarkDone.
  ///
  /// In fr, this message translates to:
  /// **'Marquer comme traité'**
  String get humanMarkDone;

  /// No description provided for @toastHumanComplaintDone.
  ///
  /// In fr, this message translates to:
  /// **'Réclamation marquée comme traitée.'**
  String get toastHumanComplaintDone;

  /// No description provided for @toastHumanExchangeDone.
  ///
  /// In fr, this message translates to:
  /// **'Échange marqué comme traité.'**
  String get toastHumanExchangeDone;

  /// No description provided for @toastHumanReturnDone.
  ///
  /// In fr, this message translates to:
  /// **'Retour marqué comme traité.'**
  String get toastHumanReturnDone;

  /// No description provided for @orderPhoneValid.
  ///
  /// In fr, this message translates to:
  /// **'{phone} · Téléphone valide'**
  String orderPhoneValid(String phone);

  /// No description provided for @orderOpenConversation.
  ///
  /// In fr, this message translates to:
  /// **'Conversation'**
  String get orderOpenConversation;

  /// No description provided for @orderAddressSent.
  ///
  /// In fr, this message translates to:
  /// **'Adresse complète transmise au livreur'**
  String get orderAddressSent;

  /// No description provided for @orderAddressLine.
  ///
  /// In fr, this message translates to:
  /// **'{address} · {city}'**
  String orderAddressLine(String address, String city);

  /// No description provided for @orderHistoryFirst.
  ///
  /// In fr, this message translates to:
  /// **'Première commande'**
  String get orderHistoryFirst;

  /// No description provided for @orderHistoryNth.
  ///
  /// In fr, this message translates to:
  /// **'{n}e commande · {delivered, plural, one{{delivered} livrée} other{{delivered} livrées}}'**
  String orderHistoryNth(int n, int delivered);

  /// No description provided for @orderFromAd.
  ///
  /// In fr, this message translates to:
  /// **'Pub « {name} »'**
  String orderFromAd(String name);

  /// No description provided for @orderRecapSection.
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif'**
  String get orderRecapSection;

  /// No description provided for @orderItemVariant.
  ///
  /// In fr, this message translates to:
  /// **'{variant} · × {qty}'**
  String orderItemVariant(String variant, int qty);

  /// No description provided for @orderDeliveryLine.
  ///
  /// In fr, this message translates to:
  /// **'Livraison {city} · {delay}'**
  String orderDeliveryLine(String city, String delay);

  /// No description provided for @orderFeeFree.
  ///
  /// In fr, this message translates to:
  /// **'offerte'**
  String get orderFeeFree;

  /// No description provided for @orderOfferLine.
  ///
  /// In fr, this message translates to:
  /// **'Offre « 2 pièces = livraison gratuite »'**
  String get orderOfferLine;

  /// No description provided for @orderOfferApplied.
  ///
  /// In fr, this message translates to:
  /// **'appliquée'**
  String get orderOfferApplied;

  /// No description provided for @orderTotal.
  ///
  /// In fr, this message translates to:
  /// **'Total à encaisser'**
  String get orderTotal;

  /// No description provided for @orderParcelOpening.
  ///
  /// In fr, this message translates to:
  /// **'Ouverture du colis autorisée avant paiement'**
  String get orderParcelOpening;

  /// No description provided for @orderCourierSection.
  ///
  /// In fr, this message translates to:
  /// **'Livreur'**
  String get orderCourierSection;

  /// No description provided for @orderCourierSub.
  ///
  /// In fr, this message translates to:
  /// **'{contact} · {cities}'**
  String orderCourierSub(String contact, String cities);

  /// No description provided for @orderCostTitle.
  ///
  /// In fr, this message translates to:
  /// **'Coût de cette commande : {cost}'**
  String orderCostTitle(String cost);

  /// No description provided for @orderCostSubAd.
  ///
  /// In fr, this message translates to:
  /// **'IA {ai} · WhatsApp {wa} (fenêtre gratuite de la pub)'**
  String orderCostSubAd(String ai, String wa);

  /// No description provided for @orderCostSub.
  ///
  /// In fr, this message translates to:
  /// **'IA {ai} · WhatsApp {wa}'**
  String orderCostSub(String ai, String wa);

  /// No description provided for @orderHistorySection.
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get orderHistorySection;

  /// No description provided for @orderWhoAi.
  ///
  /// In fr, this message translates to:
  /// **'L’IA'**
  String get orderWhoAi;

  /// No description provided for @orderWhoSeller.
  ///
  /// In fr, this message translates to:
  /// **'Vous'**
  String get orderWhoSeller;

  /// No description provided for @orderWhoCourier.
  ///
  /// In fr, this message translates to:
  /// **'Livreur'**
  String get orderWhoCourier;

  /// No description provided for @orderWhoCustomer.
  ///
  /// In fr, this message translates to:
  /// **'Cliente'**
  String get orderWhoCustomer;

  /// No description provided for @orderEventWhen.
  ///
  /// In fr, this message translates to:
  /// **'{who} · {when}'**
  String orderEventWhen(String who, String when);

  /// No description provided for @orderChangeStatus.
  ///
  /// In fr, this message translates to:
  /// **'Changer le statut'**
  String get orderChangeStatus;

  /// No description provided for @toastCourierAssigned.
  ///
  /// In fr, this message translates to:
  /// **'Livreur assigné : {name}.'**
  String toastCourierAssigned(String name);

  /// No description provided for @couriersSection.
  ///
  /// In fr, this message translates to:
  /// **'Livreurs'**
  String get couriersSection;

  /// No description provided for @couriersAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get couriersAdd;

  /// No description provided for @couriersAvailable.
  ///
  /// In fr, this message translates to:
  /// **'{name} disponible'**
  String couriersAvailable(String name);

  /// No description provided for @couriersLoad.
  ///
  /// In fr, this message translates to:
  /// **'{count} colis en cours'**
  String couriersLoad(int count);

  /// No description provided for @exportSection.
  ///
  /// In fr, this message translates to:
  /// **'Export'**
  String get exportSection;

  /// No description provided for @exportHint.
  ///
  /// In fr, this message translates to:
  /// **'En attendant l’intégration du livreur'**
  String get exportHint;

  /// No description provided for @exportReady.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{commande confirmée prête à partir} other{commandes confirmées prêtes à partir}}'**
  String exportReady(int count);

  /// No description provided for @exportCsv.
  ///
  /// In fr, this message translates to:
  /// **'CSV'**
  String get exportCsv;

  /// No description provided for @exportExcel.
  ///
  /// In fr, this message translates to:
  /// **'Excel'**
  String get exportExcel;

  /// No description provided for @exportColNumber.
  ///
  /// In fr, this message translates to:
  /// **'N°'**
  String get exportColNumber;

  /// No description provided for @exportColCustomer.
  ///
  /// In fr, this message translates to:
  /// **'Cliente'**
  String get exportColCustomer;

  /// No description provided for @exportColCity.
  ///
  /// In fr, this message translates to:
  /// **'Ville'**
  String get exportColCity;

  /// No description provided for @exportColTotal.
  ///
  /// In fr, this message translates to:
  /// **'Total'**
  String get exportColTotal;

  /// No description provided for @exportButton.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Exporter {count} commande ({format})} other{Exporter {count} commandes ({format})}}'**
  String exportButton(int count, String format);

  /// No description provided for @toastExportReady.
  ///
  /// In fr, this message translates to:
  /// **'Fichier prêt : {file} · {count, plural, one{{count} commande} other{{count} commandes}}.'**
  String toastExportReady(String file, int count);

  /// No description provided for @courierSheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un livreur'**
  String get courierSheetTitle;

  /// No description provided for @courierName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du livreur ou de la société'**
  String get courierName;

  /// No description provided for @courierPhone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get courierPhone;

  /// No description provided for @courierCities.
  ///
  /// In fr, this message translates to:
  /// **'Villes desservies'**
  String get courierCities;

  /// No description provided for @courierSave.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter le livreur'**
  String get courierSave;

  /// No description provided for @toastCourierAdded.
  ///
  /// In fr, this message translates to:
  /// **'Livreur ajouté.'**
  String get toastCourierAdded;

  /// No description provided for @sandboxReset.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser'**
  String get sandboxReset;

  /// No description provided for @sandboxBanner.
  ///
  /// In fr, this message translates to:
  /// **'Vous écrivez comme une cliente. Rien n’est envoyé à une vraie cliente.'**
  String get sandboxBanner;

  /// No description provided for @sandboxTabChat.
  ///
  /// In fr, this message translates to:
  /// **'Discussion'**
  String get sandboxTabChat;

  /// No description provided for @sandboxTabLog.
  ///
  /// In fr, this message translates to:
  /// **'Journal de l’IA · {count}'**
  String sandboxTabLog(int count);

  /// No description provided for @sandboxNewChat.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle discussion de test · Agadir'**
  String get sandboxNewChat;

  /// No description provided for @sandboxInputPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Écrire comme une cliente…'**
  String get sandboxInputPlaceholder;

  /// No description provided for @sandboxInputLabel.
  ///
  /// In fr, this message translates to:
  /// **'Message test'**
  String get sandboxInputLabel;

  /// No description provided for @sandboxSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get sandboxSend;

  /// No description provided for @sandboxAiTyping.
  ///
  /// In fr, this message translates to:
  /// **'L’IA écrit'**
  String get sandboxAiTyping;

  /// No description provided for @sandboxLogEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Le journal est vide.'**
  String get sandboxLogEmptyTitle;

  /// No description provided for @sandboxLogEmptyHint.
  ///
  /// In fr, this message translates to:
  /// **'Envoyez un message : vous verrez chaque outil utilisé et chaque contrôle.'**
  String get sandboxLogEmptyHint;

  /// No description provided for @sandboxLogPassed.
  ///
  /// In fr, this message translates to:
  /// **'Réussi'**
  String get sandboxLogPassed;

  /// No description provided for @sandboxLogBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Bloqué'**
  String get sandboxLogBlocked;

  /// No description provided for @sandboxSuggestionPrice.
  ///
  /// In fr, this message translates to:
  /// **'Bch7al l’bague soleil ?'**
  String get sandboxSuggestionPrice;

  /// No description provided for @sandboxSuggestionCity.
  ///
  /// In fr, this message translates to:
  /// **'Wach kat siftou l Agadir ?'**
  String get sandboxSuggestionCity;

  /// No description provided for @sandboxSuggestionGold.
  ///
  /// In fr, this message translates to:
  /// **'Wach hada or massif ?'**
  String get sandboxSuggestionGold;

  /// No description provided for @sandboxSuggestionUnknownCity.
  ///
  /// In fr, this message translates to:
  /// **'Kat siftou l Tiznit ?'**
  String get sandboxSuggestionUnknownCity;

  /// No description provided for @sandboxSuggestionExchange.
  ///
  /// In fr, this message translates to:
  /// **'Bghit nbeddel l’bague'**
  String get sandboxSuggestionExchange;

  /// No description provided for @sandboxSuggestionSunday.
  ///
  /// In fr, this message translates to:
  /// **'Vous livrez le dimanche ?'**
  String get sandboxSuggestionSunday;

  /// No description provided for @sandboxNoteBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Réponse bloquée par le contrôle · question envoyée à la vendeuse'**
  String get sandboxNoteBlocked;

  /// No description provided for @sandboxNoteRouted.
  ///
  /// In fr, this message translates to:
  /// **'Conversation placée dans « À traiter par un humain »'**
  String get sandboxNoteRouted;

  /// No description provided for @sandboxNoteCity.
  ///
  /// In fr, this message translates to:
  /// **'Ville inconnue · question envoyée à la vendeuse'**
  String get sandboxNoteCity;

  /// No description provided for @sandboxNoteUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Question inconnue · envoyée à la vendeuse'**
  String get sandboxNoteUnknown;

  /// No description provided for @sandboxLogQualityRead.
  ///
  /// In fr, this message translates to:
  /// **'Fiche « Informations produits et garanties » lue'**
  String get sandboxLogQualityRead;

  /// No description provided for @sandboxLogDraft.
  ///
  /// In fr, this message translates to:
  /// **'« Ah, hada or massif, ma kaytbeddelch lloun. »'**
  String get sandboxLogDraft;

  /// No description provided for @sandboxLogBlockedPhrase.
  ///
  /// In fr, this message translates to:
  /// **'Bloqué : phrase interdite « or massif ». Rien n’est envoyé.'**
  String get sandboxLogBlockedPhrase;

  /// No description provided for @sandboxLogQuestionCreated.
  ///
  /// In fr, this message translates to:
  /// **'Question créée pour la vendeuse'**
  String get sandboxLogQuestionCreated;

  /// No description provided for @sandboxLogIntentExchange.
  ///
  /// In fr, this message translates to:
  /// **'Échange ou retour'**
  String get sandboxLogIntentExchange;

  /// No description provided for @sandboxLogAddedToHuman.
  ///
  /// In fr, this message translates to:
  /// **'Ajouté à « À traiter par un humain »'**
  String get sandboxLogAddedToHuman;

  /// No description provided for @sandboxLogNoPromise.
  ///
  /// In fr, this message translates to:
  /// **'Réussi · aucune promesse'**
  String get sandboxLogNoPromise;

  /// No description provided for @sandboxLogCityFee.
  ///
  /// In fr, this message translates to:
  /// **'{fee} · {delay}'**
  String sandboxLogCityFee(String fee, String delay);

  /// No description provided for @sandboxLogCityPassed.
  ///
  /// In fr, this message translates to:
  /// **'Réussi · tarif conforme au tableau'**
  String get sandboxLogCityPassed;

  /// No description provided for @sandboxLogCityMissing.
  ///
  /// In fr, this message translates to:
  /// **'Introuvable dans le tableau des villes'**
  String get sandboxLogCityMissing;

  /// No description provided for @sandboxLogNoFeeInvented.
  ///
  /// In fr, this message translates to:
  /// **'Question créée · aucun tarif inventé'**
  String get sandboxLogNoFeeInvented;

  /// No description provided for @sandboxLogProduct.
  ///
  /// In fr, this message translates to:
  /// **'{price} · doré, argenté, or rose · {stock} en stock'**
  String sandboxLogProduct(String price, int stock);

  /// No description provided for @sandboxLogPricePassed.
  ///
  /// In fr, this message translates to:
  /// **'Réussi · prix conforme au catalogue'**
  String get sandboxLogPricePassed;

  /// No description provided for @sandboxLogFound.
  ///
  /// In fr, this message translates to:
  /// **'Trouvé : « {question} »'**
  String sandboxLogFound(String question);

  /// No description provided for @sandboxLogCost.
  ///
  /// In fr, this message translates to:
  /// **'{cost} · {model} · {tokens} jetons'**
  String sandboxLogCost(String cost, String model, int tokens);

  /// No description provided for @sandboxLogCheckBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Bloqué : {detail}. Rien n’est envoyé.'**
  String sandboxLogCheckBlocked(String detail);

  /// No description provided for @sandboxLogCheckRetried.
  ///
  /// In fr, this message translates to:
  /// **'Réécrit une fois, puis accepté'**
  String get sandboxLogCheckRetried;

  /// No description provided for @sandboxNoReply.
  ///
  /// In fr, this message translates to:
  /// **'L’IA n’a pas répondu ({reason}).'**
  String sandboxNoReply(String reason);

  /// No description provided for @sandboxNothing.
  ///
  /// In fr, this message translates to:
  /// **'Aucun résultat'**
  String get sandboxNothing;

  /// No description provided for @sandboxLogNothing.
  ///
  /// In fr, this message translates to:
  /// **'Aucun résultat'**
  String get sandboxLogNothing;

  /// No description provided for @pushBrand.
  ///
  /// In fr, this message translates to:
  /// **'COD AGENT'**
  String get pushBrand;

  /// No description provided for @pushNow.
  ///
  /// In fr, this message translates to:
  /// **'maintenant'**
  String get pushNow;

  /// No description provided for @pushQuestionTitle.
  ///
  /// In fr, this message translates to:
  /// **'L’IA a une question'**
  String get pushQuestionTitle;

  /// No description provided for @pushSandboxBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Bac à sable : réponse bloquée (« or massif »)'**
  String get pushSandboxBlocked;

  /// No description provided for @pushCtaAnswer.
  ///
  /// In fr, this message translates to:
  /// **'Répondre'**
  String get pushCtaAnswer;

  /// No description provided for @pushCtaValidate.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get pushCtaValidate;

  /// No description provided for @pushCtaOpen.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir'**
  String get pushCtaOpen;

  /// No description provided for @toastPushHeld.
  ///
  /// In fr, this message translates to:
  /// **'Horaires calmes : notification gardée pour {time}.'**
  String toastPushHeld(String time);

  /// No description provided for @costsMonth.
  ///
  /// In fr, this message translates to:
  /// **'Ce mois · {month}'**
  String costsMonth(String month);

  /// No description provided for @costsBudget.
  ///
  /// In fr, this message translates to:
  /// **'sur un budget de {budget}'**
  String costsBudget(String budget);

  /// No description provided for @costsOfBudget.
  ///
  /// In fr, this message translates to:
  /// **'{percent} % du budget'**
  String costsOfBudget(String percent);

  /// No description provided for @costsAlertAt.
  ///
  /// In fr, this message translates to:
  /// **'Alerte à {percent} %'**
  String costsAlertAt(String percent);

  /// No description provided for @costsProjectionUnder.
  ///
  /// In fr, this message translates to:
  /// **'Projection fin {month} : environ {amount}, sous le budget.'**
  String costsProjectionUnder(String month, String amount);

  /// No description provided for @costsProjectionOver.
  ///
  /// In fr, this message translates to:
  /// **'Projection fin {month} : environ {amount}, au-dessus du budget.'**
  String costsProjectionOver(String month, String amount);

  /// No description provided for @costsPerOrder.
  ///
  /// In fr, this message translates to:
  /// **'Par commande'**
  String get costsPerOrder;

  /// No description provided for @costsGoal.
  ///
  /// In fr, this message translates to:
  /// **'Objectif : moins de {amount}'**
  String costsGoal(String amount);

  /// No description provided for @costsPerConversation.
  ///
  /// In fr, this message translates to:
  /// **'Par conversation'**
  String get costsPerConversation;

  /// No description provided for @costsConversations.
  ///
  /// In fr, this message translates to:
  /// **'{count} conversations'**
  String costsConversations(String count);

  /// No description provided for @costsLastDays.
  ///
  /// In fr, this message translates to:
  /// **'30 derniers jours'**
  String get costsLastDays;

  /// No description provided for @costsLegendWhatsapp.
  ///
  /// In fr, this message translates to:
  /// **'WhatsApp'**
  String get costsLegendWhatsapp;

  /// No description provided for @costsChartLabel.
  ///
  /// In fr, this message translates to:
  /// **'Coût quotidien sur 30 jours'**
  String get costsChartLabel;

  /// No description provided for @costsBarLabel.
  ///
  /// In fr, this message translates to:
  /// **'{day} : {amount}'**
  String costsBarLabel(String day, String amount);

  /// No description provided for @costsDayDetail.
  ///
  /// In fr, this message translates to:
  /// **'{orders, plural, one{{orders} commande} other{{orders} commandes}} · {conversations, plural, one{{conversations} conversation} other{{conversations} conversations}} · {free} % gratuites'**
  String costsDayDetail(int orders, int conversations, int free);

  /// No description provided for @costsSplitTitle.
  ///
  /// In fr, this message translates to:
  /// **'D’où vient le coût'**
  String get costsSplitTitle;

  /// No description provided for @costsSplitWhatsapp.
  ///
  /// In fr, this message translates to:
  /// **'WhatsApp · messages payants'**
  String get costsSplitWhatsapp;

  /// No description provided for @costsSplitAi.
  ///
  /// In fr, this message translates to:
  /// **'IA · réponses et vocaux'**
  String get costsSplitAi;

  /// No description provided for @costsSplitHosting.
  ///
  /// In fr, this message translates to:
  /// **'Hébergement'**
  String get costsSplitHosting;

  /// No description provided for @costsFreeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Conversations gratuites'**
  String get costsFreeTitle;

  /// No description provided for @costsFreeShare.
  ///
  /// In fr, this message translates to:
  /// **'{percent} % gratuites'**
  String costsFreeShare(int percent);

  /// No description provided for @costsPaidShare.
  ///
  /// In fr, this message translates to:
  /// **'{percent} % payantes'**
  String costsPaidShare(int percent);

  /// No description provided for @costsFreeExplain.
  ///
  /// In fr, this message translates to:
  /// **'Une cliente qui arrive par une pub Click-to-WhatsApp sur mobile ouvre une fenêtre gratuite jusqu’à 7 jours, si l’IA répond dans les 24 h. C’est ce qui garde la facture basse.'**
  String get costsFreeExplain;

  /// No description provided for @costsTipsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Comment dépenser moins'**
  String get costsTipsTitle;

  /// No description provided for @costsTipAds.
  ///
  /// In fr, this message translates to:
  /// **'Répondez aux clientes venues des pubs dans les 24 h : leurs messages sont gratuits jusqu’à 7 jours.'**
  String get costsTipAds;

  /// No description provided for @costsTipBatch.
  ///
  /// In fr, this message translates to:
  /// **'L’IA regroupe les messages envoyés à la suite : une seule réponse, un seul message payé.'**
  String get costsTipBatch;

  /// No description provided for @costsTipConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Une seule confirmation par commande (modèle WhatsApp), plutôt que plusieurs relances.'**
  String get costsTipConfirm;

  /// No description provided for @costsTopTitle.
  ///
  /// In fr, this message translates to:
  /// **'Conversations les plus coûteuses'**
  String get costsTopTitle;

  /// No description provided for @costsOutsideFree.
  ///
  /// In fr, this message translates to:
  /// **'hors fenêtre gratuite'**
  String get costsOutsideFree;

  /// No description provided for @statsPeriod7.
  ///
  /// In fr, this message translates to:
  /// **'7 jours'**
  String get statsPeriod7;

  /// No description provided for @statsPeriod30.
  ///
  /// In fr, this message translates to:
  /// **'30 jours'**
  String get statsPeriod30;

  /// No description provided for @statsKpiFirstReply.
  ///
  /// In fr, this message translates to:
  /// **'1re réponse'**
  String get statsKpiFirstReply;

  /// No description provided for @statsKpiAiAlone.
  ///
  /// In fr, this message translates to:
  /// **'Gérées seule par l’IA'**
  String get statsKpiAiAlone;

  /// No description provided for @statsKpiConversion.
  ///
  /// In fr, this message translates to:
  /// **'Conversion'**
  String get statsKpiConversion;

  /// No description provided for @statsKpiConfirmation.
  ///
  /// In fr, this message translates to:
  /// **'Confirmation'**
  String get statsKpiConfirmation;

  /// No description provided for @statsKpiDelivery.
  ///
  /// In fr, this message translates to:
  /// **'Livraison'**
  String get statsKpiDelivery;

  /// No description provided for @statsKpiReturns.
  ///
  /// In fr, this message translates to:
  /// **'Retours'**
  String get statsKpiReturns;

  /// No description provided for @statsKpiCostPerOrder.
  ///
  /// In fr, this message translates to:
  /// **'Coût par commande'**
  String get statsKpiCostPerOrder;

  /// No description provided for @statsKpiConversations.
  ///
  /// In fr, this message translates to:
  /// **'Conversations'**
  String get statsKpiConversations;

  /// No description provided for @statsGoalBelow.
  ///
  /// In fr, this message translates to:
  /// **'objectif < {amount}'**
  String statsGoalBelow(String amount);

  /// No description provided for @valuePoint.
  ///
  /// In fr, this message translates to:
  /// **'{value} pt'**
  String valuePoint(String value);

  /// No description provided for @statsChartTitle.
  ///
  /// In fr, this message translates to:
  /// **'Conversations et commandes par jour'**
  String get statsChartTitle;

  /// No description provided for @statsLegendConversations.
  ///
  /// In fr, this message translates to:
  /// **'Conversations'**
  String get statsLegendConversations;

  /// No description provided for @statsLegendOrders.
  ///
  /// In fr, this message translates to:
  /// **'Commandes'**
  String get statsLegendOrders;

  /// No description provided for @statsChartLabel.
  ///
  /// In fr, this message translates to:
  /// **'Courbes conversations et commandes'**
  String get statsChartLabel;

  /// No description provided for @statsQualityTitle.
  ///
  /// In fr, this message translates to:
  /// **'Qualité de l’IA cette semaine'**
  String get statsQualityTitle;

  /// No description provided for @statsQualityQuestions.
  ///
  /// In fr, this message translates to:
  /// **'Questions posées à vous'**
  String get statsQualityQuestions;

  /// No description provided for @statsQualityBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Réponses bloquées par le contrôle'**
  String get statsQualityBlocked;

  /// No description provided for @statsQualityLearned.
  ///
  /// In fr, this message translates to:
  /// **'Réponses retenues pour toutes'**
  String get statsQualityLearned;

  /// No description provided for @statsQualityVoice.
  ///
  /// In fr, this message translates to:
  /// **'Vocaux transcrits'**
  String get statsQualityVoice;

  /// No description provided for @notifsLock.
  ///
  /// In fr, this message translates to:
  /// **'Écran verrouillé'**
  String get notifsLock;

  /// No description provided for @notifsQuestionTitle.
  ///
  /// In fr, this message translates to:
  /// **'L’IA a une question'**
  String get notifsQuestionTitle;

  /// No description provided for @notifsQuestionBody.
  ///
  /// In fr, this message translates to:
  /// **'{customer} : « {question} »'**
  String notifsQuestionBody(String customer, String question);

  /// No description provided for @notifsOrderTitle.
  ///
  /// In fr, this message translates to:
  /// **'Commande à valider'**
  String get notifsOrderTitle;

  /// No description provided for @notifsOrderBody.
  ///
  /// In fr, this message translates to:
  /// **'#{id} · {customer} · {amount}'**
  String notifsOrderBody(int id, String customer, String amount);

  /// No description provided for @notifsBudgetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Budget du mois'**
  String get notifsBudgetTitle;

  /// No description provided for @notifsBudgetBody.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez utilisé {percent} % du budget. Alerte prévue à {alert} %.'**
  String notifsBudgetBody(String percent, String alert);

  /// No description provided for @notifsBudgetTime.
  ///
  /// In fr, this message translates to:
  /// **'09:00'**
  String get notifsBudgetTime;

  /// No description provided for @notifsChoose.
  ///
  /// In fr, this message translates to:
  /// **'Choisir les notifications'**
  String get notifsChoose;

  /// No description provided for @notifsEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune notification.'**
  String get notifsEmptyTitle;

  /// No description provided for @notifsEmptyHint.
  ///
  /// In fr, this message translates to:
  /// **'Les questions de l’IA et les commandes à valider apparaîtront ici.'**
  String get notifsEmptyHint;

  /// No description provided for @rulesBlockedNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucune réponse bloquée cette semaine.'**
  String get rulesBlockedNone;

  /// No description provided for @introSkip.
  ///
  /// In fr, this message translates to:
  /// **'Passer'**
  String get introSkip;

  /// No description provided for @introContinue.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get introContinue;

  /// No description provided for @introStart.
  ///
  /// In fr, this message translates to:
  /// **'Commencer'**
  String get introStart;

  /// No description provided for @introKicker1.
  ///
  /// In fr, this message translates to:
  /// **'1 / 3 · L’agent'**
  String get introKicker1;

  /// No description provided for @introKicker2.
  ///
  /// In fr, this message translates to:
  /// **'2 / 3 · Vous'**
  String get introKicker2;

  /// No description provided for @introKicker3.
  ///
  /// In fr, this message translates to:
  /// **'3 / 3 · Les commandes'**
  String get introKicker3;

  /// No description provided for @introTitle1.
  ///
  /// In fr, this message translates to:
  /// **'Votre boutique répond toute seule.'**
  String get introTitle1;

  /// No description provided for @introTitle2.
  ///
  /// In fr, this message translates to:
  /// **'Vous gardez la main.'**
  String get introTitle2;

  /// No description provided for @introTitle3.
  ///
  /// In fr, this message translates to:
  /// **'Vous validez en un geste.'**
  String get introTitle3;

  /// No description provided for @introBody1.
  ///
  /// In fr, this message translates to:
  /// **'L’IA répond à vos clientes sur WhatsApp, 24 h sur 24, en darija, quelle que soit leur langue. Uniquement avec vos prix, vos photos et vos règles.'**
  String get introBody1;

  /// No description provided for @introBody2.
  ///
  /// In fr, this message translates to:
  /// **'Quand l’IA ne sait pas, elle vous pose la question. Vous répondez en quelques secondes, et vous choisissez si elle doit s’en souvenir.'**
  String get introBody2;

  /// No description provided for @introBody3.
  ///
  /// In fr, this message translates to:
  /// **'La cliente confirme, vous validez, le livreur part. Chaque étape et chaque dirham sont visibles.'**
  String get introBody3;

  /// No description provided for @introWhatsapp.
  ///
  /// In fr, this message translates to:
  /// **'WhatsApp'**
  String get introWhatsapp;

  /// No description provided for @introCustomerMessage.
  ///
  /// In fr, this message translates to:
  /// **'Salam, bch7al hadi ?'**
  String get introCustomerMessage;

  /// No description provided for @introAiWho.
  ///
  /// In fr, this message translates to:
  /// **'IA · 8 s plus tard'**
  String get introAiWho;

  /// No description provided for @introAiReply.
  ///
  /// In fr, this message translates to:
  /// **'Eau de rose b 250 DH. Kayna f 50 o 100 ml.'**
  String get introAiReply;

  /// No description provided for @introQuestionTag.
  ///
  /// In fr, this message translates to:
  /// **'Question de l’IA'**
  String get introQuestionTag;

  /// No description provided for @introQuote.
  ///
  /// In fr, this message translates to:
  /// **'« Vous pouvez faire un paquet cadeau ? »'**
  String get introQuote;

  /// No description provided for @introRememberAll.
  ///
  /// In fr, this message translates to:
  /// **'Retenir pour toutes'**
  String get introRememberAll;

  /// No description provided for @introOrderWho.
  ///
  /// In fr, this message translates to:
  /// **'Khadija E. · Agadir'**
  String get introOrderWho;

  /// No description provided for @introOrderTotal.
  ///
  /// In fr, this message translates to:
  /// **'218 DH'**
  String get introOrderTotal;

  /// No description provided for @introOrderDetail.
  ///
  /// In fr, this message translates to:
  /// **'Eau de rose · 50 ml · livraison 19 DH'**
  String get introOrderDetail;

  /// No description provided for @loginTitle.
  ///
  /// In fr, this message translates to:
  /// **'Bon retour'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre boutique répond toute seule, vous gardez la main.'**
  String get loginSubtitle;

  /// No description provided for @loginEmail.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail'**
  String get loginEmail;

  /// No description provided for @loginPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get loginPassword;

  /// No description provided for @loginForgot.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié ?'**
  String get loginForgot;

  /// No description provided for @loginSubmit.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get loginSubmit;

  /// No description provided for @loginPowered.
  ///
  /// In fr, this message translates to:
  /// **'propulsé par COD Agent'**
  String get loginPowered;

  /// No description provided for @apiErrorSession.
  ///
  /// In fr, this message translates to:
  /// **'Votre session a expiré. Reconnectez-vous.'**
  String get apiErrorSession;

  /// No description provided for @apiErrorForbidden.
  ///
  /// In fr, this message translates to:
  /// **'Vous n’avez pas le droit de faire cela.'**
  String get apiErrorForbidden;

  /// No description provided for @apiErrorConflict.
  ///
  /// In fr, this message translates to:
  /// **'Cet élément a changé entre-temps. Il vient d’être rechargé, réessayez.'**
  String get apiErrorConflict;

  /// No description provided for @apiErrorServer.
  ///
  /// In fr, this message translates to:
  /// **'Le serveur ne répond pas correctement. Réessayez dans un instant.'**
  String get apiErrorServer;

  /// No description provided for @apiErrorOffline.
  ///
  /// In fr, this message translates to:
  /// **'Pas de connexion au serveur. Réessayez.'**
  String get apiErrorOffline;

  /// No description provided for @apiErrorRejected.
  ///
  /// In fr, this message translates to:
  /// **'Action refusée par le serveur.'**
  String get apiErrorRejected;

  /// No description provided for @loginErrorCredentials.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail ou mot de passe incorrect.'**
  String get loginErrorCredentials;

  /// No description provided for @loginErrorOffline.
  ///
  /// In fr, this message translates to:
  /// **'Pas de connexion. Vérifiez votre réseau et réessayez.'**
  String get loginErrorOffline;

  /// No description provided for @loginErrorNoShop.
  ///
  /// In fr, this message translates to:
  /// **'Ce compte n’est rattaché à aucune boutique.'**
  String get loginErrorNoShop;

  /// No description provided for @loginErrorOther.
  ///
  /// In fr, this message translates to:
  /// **'Connexion impossible pour le moment. Réessayez dans un instant.'**
  String get loginErrorOther;

  /// No description provided for @loginDone.
  ///
  /// In fr, this message translates to:
  /// **'Connectée. L’IA travaille depuis 3 h sans interruption.'**
  String get loginDone;

  /// No description provided for @lockQuiet.
  ///
  /// In fr, this message translates to:
  /// **'Horaires calmes : COD Agent vous préviendra à {time}'**
  String lockQuiet(String time);

  /// No description provided for @catalogNoCategoryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Commencez par créer une catégorie'**
  String get catalogNoCategoryTitle;

  /// No description provided for @catalogNoCategoryHint.
  ///
  /// In fr, this message translates to:
  /// **'Rangez vos produits par catégorie (ex. Parfums, Électroménager) : l’IA présente d’abord les catégories.'**
  String get catalogNoCategoryHint;

  /// No description provided for @catalogNoCategoryAction.
  ///
  /// In fr, this message translates to:
  /// **'Créer une catégorie'**
  String get catalogNoCategoryAction;

  /// No description provided for @catalogSearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un produit'**
  String get catalogSearch;

  /// No description provided for @catalogNoResult.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit ne correspond.'**
  String get catalogNoResult;

  /// No description provided for @productCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get productCategory;

  /// No description provided for @productOptions.
  ///
  /// In fr, this message translates to:
  /// **'Options'**
  String get productOptions;

  /// No description provided for @productOptionsNone.
  ///
  /// In fr, this message translates to:
  /// **'Pas d’option : une seule variante.'**
  String get productOptionsNone;

  /// No description provided for @productSheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un produit'**
  String get productSheetTitle;

  /// No description provided for @productSheetStep.
  ///
  /// In fr, this message translates to:
  /// **'Étape {step} sur {total}'**
  String productSheetStep(int step, int total);

  /// No description provided for @productSheetNext.
  ///
  /// In fr, this message translates to:
  /// **'Suivant'**
  String get productSheetNext;

  /// No description provided for @productSheetBack.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get productSheetBack;

  /// No description provided for @productSheetCreate.
  ///
  /// In fr, this message translates to:
  /// **'Créer le produit'**
  String get productSheetCreate;

  /// No description provided for @productSheetInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Donnez au moins un nom, une catégorie et un prix.'**
  String get productSheetInvalid;

  /// No description provided for @productSheetOptionsInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Donnez un nom et au moins une valeur à chaque option.'**
  String get productSheetOptionsInvalid;

  /// No description provided for @productCategoryNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle catégorie…'**
  String get productCategoryNew;

  /// No description provided for @productCategoryNewName.
  ///
  /// In fr, this message translates to:
  /// **'Nom de la nouvelle catégorie'**
  String get productCategoryNewName;

  /// No description provided for @productOptionsQuestion.
  ///
  /// In fr, this message translates to:
  /// **'Ce produit a-t-il des déclinaisons ?'**
  String get productOptionsQuestion;

  /// No description provided for @productOptionsChoiceNone.
  ///
  /// In fr, this message translates to:
  /// **'Non, un seul modèle'**
  String get productOptionsChoiceNone;

  /// No description provided for @productOptionsChoiceOne.
  ///
  /// In fr, this message translates to:
  /// **'Oui, 1 option'**
  String get productOptionsChoiceOne;

  /// No description provided for @productOptionsChoiceTwo.
  ///
  /// In fr, this message translates to:
  /// **'Oui, 2 options'**
  String get productOptionsChoiceTwo;

  /// No description provided for @productOptionName.
  ///
  /// In fr, this message translates to:
  /// **'Option {n}'**
  String productOptionName(int n);

  /// No description provided for @productOptionNameHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Couleur, Taille, Contenance'**
  String get productOptionNameHint;

  /// No description provided for @optionSuggestColor.
  ///
  /// In fr, this message translates to:
  /// **'Couleur'**
  String get optionSuggestColor;

  /// No description provided for @optionSuggestSize.
  ///
  /// In fr, this message translates to:
  /// **'Taille'**
  String get optionSuggestSize;

  /// No description provided for @optionSuggestVolume.
  ///
  /// In fr, this message translates to:
  /// **'Contenance'**
  String get optionSuggestVolume;

  /// No description provided for @optionSuggestCapacity.
  ///
  /// In fr, this message translates to:
  /// **'Capacité'**
  String get optionSuggestCapacity;

  /// No description provided for @optionSuggestFinish.
  ///
  /// In fr, this message translates to:
  /// **'Finition'**
  String get optionSuggestFinish;

  /// No description provided for @optionSuggestModel.
  ///
  /// In fr, this message translates to:
  /// **'Modèle'**
  String get optionSuggestModel;

  /// No description provided for @productOptionValues.
  ///
  /// In fr, this message translates to:
  /// **'Valeurs de « {name} »'**
  String productOptionValues(String name);

  /// No description provided for @productOptionValuePlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Noir'**
  String get productOptionValuePlaceholder;

  /// No description provided for @productOptionValueAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get productOptionValueAdd;

  /// No description provided for @productOptionValueRemove.
  ///
  /// In fr, this message translates to:
  /// **'Retirer {value}'**
  String productOptionValueRemove(String value);

  /// No description provided for @productSheetCombos.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune variante} =1{1 variante sera créée} other{{count} variantes seront créées}}'**
  String productSheetCombos(int count);

  /// No description provided for @productSheetStockTitle.
  ///
  /// In fr, this message translates to:
  /// **'Stock de départ de chaque variante'**
  String get productSheetStockTitle;

  /// No description provided for @productSheetStockLabel.
  ///
  /// In fr, this message translates to:
  /// **'Stock de {variant}'**
  String productSheetStockLabel(String variant);

  /// No description provided for @productSheetPhotoLater.
  ///
  /// In fr, this message translates to:
  /// **'La photo réelle de chaque variante se pose sur la fiche du produit.'**
  String get productSheetPhotoLater;

  /// No description provided for @productSheetSingleVariant.
  ///
  /// In fr, this message translates to:
  /// **'Variante unique'**
  String get productSheetSingleVariant;

  /// No description provided for @productAddVariantValue.
  ///
  /// In fr, this message translates to:
  /// **'{option} de la nouvelle variante'**
  String productAddVariantValue(String option);

  /// No description provided for @productAddVariantButton.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter la variante'**
  String get productAddVariantButton;

  /// No description provided for @productAddVariantInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Remplissez chaque option de la variante.'**
  String get productAddVariantInvalid;

  /// No description provided for @categoriesAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get categoriesAdd;

  /// No description provided for @categoriesIntro.
  ///
  /// In fr, this message translates to:
  /// **'L’IA présente d’abord vos catégories, puis les produits de celle qui intéresse la cliente.'**
  String get categoriesIntro;

  /// No description provided for @categoriesEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune catégorie.'**
  String get categoriesEmptyTitle;

  /// No description provided for @categoriesEmptyHint.
  ///
  /// In fr, this message translates to:
  /// **'Créez-en une pour ranger vos produits.'**
  String get categoriesEmptyHint;

  /// No description provided for @categoriesLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les catégories.'**
  String get categoriesLoadError;

  /// No description provided for @categoryProducts.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{aucun produit} =1{1 produit} other{{count} produits}}'**
  String categoryProducts(int count);

  /// No description provided for @categoryInactiveTag.
  ///
  /// In fr, this message translates to:
  /// **'Inactive'**
  String get categoryInactiveTag;

  /// No description provided for @categoryActiveLabel.
  ///
  /// In fr, this message translates to:
  /// **'{name} : active'**
  String categoryActiveLabel(String name);

  /// No description provided for @categoryDragLabel.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer {name}'**
  String categoryDragLabel(String name);

  /// No description provided for @categoryMoveUp.
  ///
  /// In fr, this message translates to:
  /// **'Monter {name}'**
  String categoryMoveUp(String name);

  /// No description provided for @categoryMoveDown.
  ///
  /// In fr, this message translates to:
  /// **'Descendre {name}'**
  String categoryMoveDown(String name);

  /// No description provided for @categoryOpenProducts.
  ///
  /// In fr, this message translates to:
  /// **'Voir les produits de {name}'**
  String categoryOpenProducts(String name);

  /// No description provided for @categorySheetNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle catégorie'**
  String get categorySheetNew;

  /// No description provided for @categorySheetEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la catégorie'**
  String get categorySheetEdit;

  /// No description provided for @categoryName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get categoryName;

  /// No description provided for @categoryNamePlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Parfums femme'**
  String get categoryNamePlaceholder;

  /// No description provided for @categoryDescription.
  ///
  /// In fr, this message translates to:
  /// **'Description (facultative)'**
  String get categoryDescription;

  /// No description provided for @categoryCreate.
  ///
  /// In fr, this message translates to:
  /// **'Créer la catégorie'**
  String get categoryCreate;

  /// No description provided for @categorySave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get categorySave;

  /// No description provided for @categoryDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la catégorie'**
  String get categoryDelete;

  /// No description provided for @categoryInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Donnez un nom à la catégorie.'**
  String get categoryInvalid;

  /// No description provided for @categoryNameTaken.
  ///
  /// In fr, this message translates to:
  /// **'Une catégorie porte déjà ce nom.'**
  String get categoryNameTaken;

  /// No description provided for @saveFailed.
  ///
  /// In fr, this message translates to:
  /// **'L’enregistrement a échoué. Réessayez.'**
  String get saveFailed;

  /// No description provided for @categoryNotEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Déplacez ou désactivez d’abord ses produits.'**
  String get categoryNotEmpty;

  /// No description provided for @toastCategoryCreated.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie « {name} » créée.'**
  String toastCategoryCreated(String name);

  /// No description provided for @toastCategorySaved.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie enregistrée.'**
  String get toastCategorySaved;

  /// No description provided for @toastCategoryDeleted.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie « {name} » supprimée.'**
  String toastCategoryDeleted(String name);

  /// No description provided for @toastCategoryOff.
  ///
  /// In fr, this message translates to:
  /// **'« {name} » est désactivée : l’IA ne vend plus ses produits.'**
  String toastCategoryOff(String name);

  /// No description provided for @toastCategoryOn.
  ///
  /// In fr, this message translates to:
  /// **'« {name} » est active : l’IA présente à nouveau ses produits.'**
  String toastCategoryOn(String name);

  /// No description provided for @categoriesCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 catégorie} =1{1 catégorie} other{{count} catégories}}'**
  String categoriesCount(int count);

  /// No description provided for @productPhotoTag.
  ///
  /// In fr, this message translates to:
  /// **'{variant} · photo réelle'**
  String productPhotoTag(String variant);

  /// No description provided for @navAiConfig.
  ///
  /// In fr, this message translates to:
  /// **'Configuration de l’IA'**
  String get navAiConfig;

  /// No description provided for @aiConfigIntro.
  ///
  /// In fr, this message translates to:
  /// **'Dites à l’IA qui vous êtes et comment vendre. Les règles fixes de la plateforme restent au-dessus de tout ce que vous écrivez.'**
  String get aiConfigIntro;

  /// No description provided for @aiConfigSectionShop.
  ///
  /// In fr, this message translates to:
  /// **'La boutique'**
  String get aiConfigSectionShop;

  /// No description provided for @aiConfigKind.
  ///
  /// In fr, this message translates to:
  /// **'Votre métier'**
  String get aiConfigKind;

  /// No description provided for @aiConfigKindPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Parfums, Électroménager, Vêtements'**
  String get aiConfigKindPlaceholder;

  /// No description provided for @aiConfigProfile.
  ///
  /// In fr, this message translates to:
  /// **'Ce que vend la boutique'**
  String get aiConfigProfile;

  /// No description provided for @aiConfigProfileHint.
  ///
  /// In fr, this message translates to:
  /// **'Qui vous êtes, ce que vous vendez, à qui, vos points forts. L’IA s’en sert pour présenter la boutique.'**
  String get aiConfigProfileHint;

  /// No description provided for @aiConfigSectionInstructions.
  ///
  /// In fr, this message translates to:
  /// **'Instructions de vente'**
  String get aiConfigSectionInstructions;

  /// No description provided for @aiConfigInstructions.
  ///
  /// In fr, this message translates to:
  /// **'Vos instructions à l’IA'**
  String get aiConfigInstructions;

  /// No description provided for @aiConfigInstructionsHint.
  ///
  /// In fr, this message translates to:
  /// **'Votre façon de vendre : style, arguments, ce qu’il faut proposer ou éviter. Si une instruction contredit une règle fixe, la règle fixe gagne.'**
  String get aiConfigInstructionsHint;

  /// No description provided for @aiConfigInstructionsExample.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Sois chaleureuse et brève. Propose un produit complémentaire quand c’est naturel. Ne force jamais la vente.'**
  String get aiConfigInstructionsExample;

  /// No description provided for @aiConfigInstructionsDefault.
  ///
  /// In fr, this message translates to:
  /// **'Sois chaleureuse et brève. Propose un produit complémentaire quand c’est naturel. Ne force jamais la vente.'**
  String get aiConfigInstructionsDefault;

  /// No description provided for @aiConfigInstructionsReset.
  ///
  /// In fr, this message translates to:
  /// **'Revenir au texte par défaut'**
  String get aiConfigInstructionsReset;

  /// No description provided for @aiConfigSectionTone.
  ///
  /// In fr, this message translates to:
  /// **'Ton et emojis'**
  String get aiConfigSectionTone;

  /// No description provided for @aiConfigSectionRules.
  ///
  /// In fr, this message translates to:
  /// **'Règles fixes de la plateforme'**
  String get aiConfigSectionRules;

  /// No description provided for @aiConfigRulesExplain.
  ///
  /// In fr, this message translates to:
  /// **'Ces règles protègent vos prix et vos clientes : elles ne se modifient pas. L’IA les suit avant vos instructions.'**
  String get aiConfigRulesExplain;

  /// No description provided for @aiConfigRulesLabel.
  ///
  /// In fr, this message translates to:
  /// **'Règles fixes de la plateforme, lecture seule'**
  String get aiConfigRulesLabel;

  /// No description provided for @aiConfigRulesError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les règles pour le moment.'**
  String get aiConfigRulesError;

  /// No description provided for @aiConfigRulesLanguage.
  ///
  /// In fr, this message translates to:
  /// **'Ces règles sont écrites en français.'**
  String get aiConfigRulesLanguage;

  /// No description provided for @aiConfigRulesVersion.
  ///
  /// In fr, this message translates to:
  /// **'Version des règles : {version}'**
  String aiConfigRulesVersion(String version);

  /// No description provided for @aiConfigSectionTry.
  ///
  /// In fr, this message translates to:
  /// **'Essayer'**
  String get aiConfigSectionTry;

  /// No description provided for @aiConfigTry.
  ///
  /// In fr, this message translates to:
  /// **'Tester dans le bac à sable'**
  String get aiConfigTry;

  /// No description provided for @aiConfigTrySub.
  ///
  /// In fr, this message translates to:
  /// **'Essayez la nouvelle configuration avant qu’elle serve à de vraies clientes.'**
  String get aiConfigTrySub;

  /// No description provided for @aiConfigSaved.
  ///
  /// In fr, this message translates to:
  /// **'L’IA applique la nouvelle configuration dès le prochain message.'**
  String get aiConfigSaved;

  /// No description provided for @whyStockChecked.
  ///
  /// In fr, this message translates to:
  /// **'Stock vérifié : {item} ({state})'**
  String whyStockChecked(String item, String state);

  /// No description provided for @whyStockIn.
  ///
  /// In fr, this message translates to:
  /// **'{stock} en stock'**
  String whyStockIn(int stock);

  /// No description provided for @whyStockOut.
  ///
  /// In fr, this message translates to:
  /// **'rupture'**
  String get whyStockOut;

  /// No description provided for @whyDeliveryFee.
  ///
  /// In fr, this message translates to:
  /// **'Livraison {city} : {fee} · {delay} (tableau des villes)'**
  String whyDeliveryFee(String city, String fee, String delay);

  /// No description provided for @whyDeliveryUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Ville absente du tableau ou non desservie : question posée à la vendeuse'**
  String get whyDeliveryUnknown;

  /// No description provided for @whyTotal.
  ///
  /// In fr, this message translates to:
  /// **'Total calculé par le serveur : {amount}'**
  String whyTotal(String amount);

  /// No description provided for @whyOffer.
  ///
  /// In fr, this message translates to:
  /// **'Offre appliquée : {offer}'**
  String whyOffer(String offer);

  /// No description provided for @whyVideoSent.
  ///
  /// In fr, this message translates to:
  /// **'Vidéo réelle du produit envoyée'**
  String get whyVideoSent;

  /// No description provided for @whyPhotoSent.
  ///
  /// In fr, this message translates to:
  /// **'Photo réelle de la variante envoyée'**
  String get whyPhotoSent;

  /// No description provided for @whyOrderUpdated.
  ///
  /// In fr, this message translates to:
  /// **'Commande #{number} mise à jour ({state})'**
  String whyOrderUpdated(int number, String state);

  /// No description provided for @whyOrderComplete.
  ///
  /// In fr, this message translates to:
  /// **'complète'**
  String get whyOrderComplete;

  /// No description provided for @whyOrderMissing.
  ///
  /// In fr, this message translates to:
  /// **'il manque : {fields}'**
  String whyOrderMissing(String fields);

  /// No description provided for @whyFieldItems.
  ///
  /// In fr, this message translates to:
  /// **'articles'**
  String get whyFieldItems;

  /// No description provided for @whyFieldName.
  ///
  /// In fr, this message translates to:
  /// **'nom'**
  String get whyFieldName;

  /// No description provided for @whyFieldPhone.
  ///
  /// In fr, this message translates to:
  /// **'téléphone'**
  String get whyFieldPhone;

  /// No description provided for @whyFieldCity.
  ///
  /// In fr, this message translates to:
  /// **'ville'**
  String get whyFieldCity;

  /// No description provided for @whyFieldAddress.
  ///
  /// In fr, this message translates to:
  /// **'adresse'**
  String get whyFieldAddress;

  /// No description provided for @whyPhoneRefused.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de téléphone refusé : non valide'**
  String get whyPhoneRefused;

  /// No description provided for @whyRecapServer.
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif écrit par le serveur'**
  String get whyRecapServer;

  /// No description provided for @whyOrderSubmitted.
  ///
  /// In fr, this message translates to:
  /// **'Commande #{number} envoyée à la vendeuse (À valider)'**
  String whyOrderSubmitted(int number);

  /// No description provided for @whyQuestionAsked.
  ///
  /// In fr, this message translates to:
  /// **'Question posée à la vendeuse'**
  String get whyQuestionAsked;

  /// No description provided for @whyHandedToSeller.
  ///
  /// In fr, this message translates to:
  /// **'Passé à la vendeuse'**
  String get whyHandedToSeller;

  /// No description provided for @whyLearnedUsed.
  ///
  /// In fr, this message translates to:
  /// **'Réponse apprise utilisée : « {question} »'**
  String whyLearnedUsed(String question);

  /// No description provided for @whyAdOrigin.
  ///
  /// In fr, this message translates to:
  /// **'Pub d’origine : {name}'**
  String whyAdOrigin(String name);

  /// No description provided for @whyReplyCorrected.
  ///
  /// In fr, this message translates to:
  /// **'Réponse corrigée après le contrôle avant envoi'**
  String get whyReplyCorrected;

  /// No description provided for @whyAmountsVerified.
  ///
  /// In fr, this message translates to:
  /// **'Montants vérifiés : catalogue et tableau des villes'**
  String get whyAmountsVerified;

  /// No description provided for @whyReplyBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Réponse bloquée par le contrôle : {details}'**
  String whyReplyBlocked(String details);

  /// No description provided for @whySellerRelayed.
  ///
  /// In fr, this message translates to:
  /// **'Réponse de la vendeuse, reformulée en darija'**
  String get whySellerRelayed;

  /// No description provided for @whyNoFeeInvented.
  ///
  /// In fr, this message translates to:
  /// **'Aucun tarif inventé'**
  String get whyNoFeeInvented;

  /// No description provided for @whyNoPromise.
  ///
  /// In fr, this message translates to:
  /// **'Aucune promesse faite'**
  String get whyNoPromise;

  /// No description provided for @whyNoKnownAnswer.
  ///
  /// In fr, this message translates to:
  /// **'Aucune réponse connue pour « {topic} »'**
  String whyNoKnownAnswer(String topic);

  /// No description provided for @whyCatalogAmount.
  ///
  /// In fr, this message translates to:
  /// **'Catalogue · {amount}'**
  String whyCatalogAmount(String amount);

  /// No description provided for @whyCatalogAmountOptions.
  ///
  /// In fr, this message translates to:
  /// **'Catalogue · {amount} · {options}'**
  String whyCatalogAmountOptions(String amount, String options);

  /// No description provided for @whyCatalogStock.
  ///
  /// In fr, this message translates to:
  /// **'Catalogue · {item} : {stock} en stock'**
  String whyCatalogStock(String item, int stock);

  /// No description provided for @whyCatalogCount.
  ///
  /// In fr, this message translates to:
  /// **'Catalogue · {item} : {count}'**
  String whyCatalogCount(String item, int count);

  /// No description provided for @whyCatalogItem.
  ///
  /// In fr, this message translates to:
  /// **'Catalogue · {item}'**
  String whyCatalogItem(String item);

  /// No description provided for @whyCheckPassed.
  ///
  /// In fr, this message translates to:
  /// **'Contrôle réussi'**
  String get whyCheckPassed;

  /// No description provided for @whyCheckPassedBanned.
  ///
  /// In fr, this message translates to:
  /// **'Contrôle réussi · aucune phrase interdite'**
  String get whyCheckPassedBanned;

  /// No description provided for @whyRoutedToHuman.
  ///
  /// In fr, this message translates to:
  /// **'Envoyée à « À traiter par un humain »'**
  String get whyRoutedToHuman;

  /// No description provided for @whyAmountsOk.
  ///
  /// In fr, this message translates to:
  /// **'Montants vérifiés'**
  String get whyAmountsOk;

  /// No description provided for @whyOfferActive.
  ///
  /// In fr, this message translates to:
  /// **'Offre active · {offer}'**
  String whyOfferActive(String offer);

  /// No description provided for @whyOfferNamed.
  ///
  /// In fr, this message translates to:
  /// **'Offre · {offer}'**
  String whyOfferNamed(String offer);

  /// No description provided for @whyNoNegotiation.
  ///
  /// In fr, this message translates to:
  /// **'Pas de négociation'**
  String get whyNoNegotiation;

  /// No description provided for @whyAdRecognized.
  ///
  /// In fr, this message translates to:
  /// **'Pub reconnue · {product}'**
  String whyAdRecognized(String product);

  /// No description provided for @whyQuestionSent.
  ///
  /// In fr, this message translates to:
  /// **'Question envoyée à la vendeuse'**
  String get whyQuestionSent;

  /// No description provided for @whyComplaintDetected.
  ///
  /// In fr, this message translates to:
  /// **'Réclamation détectée'**
  String get whyComplaintDetected;

  /// No description provided for @whyExchangeDetected.
  ///
  /// In fr, this message translates to:
  /// **'Échange détecté'**
  String get whyExchangeDetected;

  /// No description provided for @whyDraftBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Réponse préparée bloquée par le contrôle'**
  String get whyDraftBlocked;

  /// No description provided for @whySourceSheet.
  ///
  /// In fr, this message translates to:
  /// **'Source : fiche « Informations produits et garanties »'**
  String get whySourceSheet;

  /// No description provided for @whyCityMissing.
  ///
  /// In fr, this message translates to:
  /// **'{city} absente du tableau des villes'**
  String whyCityMissing(String city);

  /// No description provided for @whyPhoneValid.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone valide et normalisé'**
  String get whyPhoneValid;

  /// No description provided for @whyVariantPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Variante {variant} · photo réelle disponible'**
  String whyVariantPhoto(String variant);

  /// No description provided for @whyCityKnown.
  ///
  /// In fr, this message translates to:
  /// **'Ville reconnue · {city} · {fee}'**
  String whyCityKnown(String city, String fee);

  /// No description provided for @whyCityRow.
  ///
  /// In fr, this message translates to:
  /// **'Villes · {city} {fee} · {delay}'**
  String whyCityRow(String city, String fee, String delay);

  /// No description provided for @whyCityRowFee.
  ///
  /// In fr, this message translates to:
  /// **'Villes · {city} {fee}'**
  String whyCityRowFee(String city, String fee);

  /// No description provided for @whyVoiceConfident.
  ///
  /// In fr, this message translates to:
  /// **'Vocal transcrit · confiance élevée'**
  String get whyVoiceConfident;

  /// No description provided for @whyVoiceLanguage.
  ///
  /// In fr, this message translates to:
  /// **'Vocal transcrit · {language}'**
  String whyVoiceLanguage(String language);

  /// No description provided for @whyNoLearnedAnswer.
  ///
  /// In fr, this message translates to:
  /// **'Aucune réponse dans ce que l’IA a appris'**
  String get whyNoLearnedAnswer;

  /// No description provided for @whyAmountsChecked.
  ///
  /// In fr, this message translates to:
  /// **'Montants vérifiés par le contrôle'**
  String get whyAmountsChecked;

  /// No description provided for @whySellerReplyShown.
  ///
  /// In fr, this message translates to:
  /// **'Votre réponse : « {text} »'**
  String whySellerReplyShown(String text);

  /// No description provided for @whyAdaptedToLanguage.
  ///
  /// In fr, this message translates to:
  /// **'Reformulée en darija par l’IA'**
  String get whyAdaptedToLanguage;

  /// No description provided for @whyRememberedForAll.
  ///
  /// In fr, this message translates to:
  /// **'Retenue pour toutes les clientes'**
  String get whyRememberedForAll;

  /// No description provided for @whyParticularNotRemembered.
  ///
  /// In fr, this message translates to:
  /// **'Cas particulier : non retenue'**
  String get whyParticularNotRemembered;

  /// No description provided for @whyTemplateApproved.
  ///
  /// In fr, this message translates to:
  /// **'Modèle WhatsApp « confirmation » approuvé par Meta'**
  String get whyTemplateApproved;

  /// No description provided for @whySentAfterValidation.
  ///
  /// In fr, this message translates to:
  /// **'Envoyé juste après votre validation'**
  String get whySentAfterValidation;

  /// No description provided for @whyNoticeConfirmed.
  ///
  /// In fr, this message translates to:
  /// **'Confirmation envoyée juste après votre validation'**
  String get whyNoticeConfirmed;

  /// No description provided for @whyNoticeShipped.
  ///
  /// In fr, this message translates to:
  /// **'Prévenue que sa commande est expédiée'**
  String get whyNoticeShipped;

  /// No description provided for @whyNoticeLanguage.
  ///
  /// In fr, this message translates to:
  /// **'En darija, en lettres arabes'**
  String get whyNoticeLanguage;

  /// No description provided for @whyTemplateNamed.
  ///
  /// In fr, this message translates to:
  /// **'Fenêtre de 24 h fermée : modèle WhatsApp « {name} » approuvé par Meta'**
  String whyTemplateNamed(String name);

  /// No description provided for @whySentAfterAction.
  ///
  /// In fr, this message translates to:
  /// **'Envoyé juste après votre action'**
  String get whySentAfterAction;

  /// No description provided for @cityNameTaken.
  ///
  /// In fr, this message translates to:
  /// **'Cette ville existe déjà.'**
  String get cityNameTaken;

  /// No description provided for @courierPhoneInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Numéro invalide. Exemple : 06 61 99 88 77.'**
  String get courierPhoneInvalid;

  /// No description provided for @offerIncomplete.
  ///
  /// In fr, this message translates to:
  /// **'Cette offre a besoin d’un produit et d’un prix avant d’être activée.'**
  String get offerIncomplete;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
