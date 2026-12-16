import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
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
    Locale('en'),
    Locale('es'),
    Locale('fr')
  ];

  /// No description provided for @appTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mamadera'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navHome;

  /// No description provided for @navHistory.
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get navHistory;

  /// No description provided for @navMenu.
  ///
  /// In fr, this message translates to:
  /// **'Menu'**
  String get navMenu;

  /// No description provided for @routerPageNotFoundTitle.
  ///
  /// In fr, this message translates to:
  /// **'Page introuvable'**
  String get routerPageNotFoundTitle;

  /// No description provided for @routerBackToHome.
  ///
  /// In fr, this message translates to:
  /// **'Retour à l\'accueil'**
  String get routerBackToHome;

  /// No description provided for @routerGenericError.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue.'**
  String get routerGenericError;

  /// No description provided for @homeButtonMiam.
  ///
  /// In fr, this message translates to:
  /// **'Nourriture'**
  String get homeButtonMiam;

  /// No description provided for @homeButtonSante.
  ///
  /// In fr, this message translates to:
  /// **'Santé'**
  String get homeButtonSante;

  /// No description provided for @homeButtonCaca.
  ///
  /// In fr, this message translates to:
  /// **'Couche'**
  String get homeButtonCaca;

  /// No description provided for @homeButtonDodo.
  ///
  /// In fr, this message translates to:
  /// **'Sommeil'**
  String get homeButtonDodo;

  /// No description provided for @homeButtonPoids.
  ///
  /// In fr, this message translates to:
  /// **'Poids'**
  String get homeButtonPoids;

  /// No description provided for @homeButtonTaille.
  ///
  /// In fr, this message translates to:
  /// **'Taille'**
  String get homeButtonTaille;

  /// No description provided for @homeButtonTemperature.
  ///
  /// In fr, this message translates to:
  /// **'Température'**
  String get homeButtonTemperature;

  /// No description provided for @growthValueOutOfRange.
  ///
  /// In fr, this message translates to:
  /// **'Valeur hors plage : entre {min} et {max} {unit}.'**
  String growthValueOutOfRange(Object min, Object max, Object unit);

  /// No description provided for @growthFeedbackSaved.
  ///
  /// In fr, this message translates to:
  /// **'Mesure enregistrée · {value}'**
  String growthFeedbackSaved(Object value);

  /// No description provided for @growthMenuTile.
  ///
  /// In fr, this message translates to:
  /// **'Croissance'**
  String get growthMenuTile;

  /// No description provided for @growthScreenTitle.
  ///
  /// In fr, this message translates to:
  /// **'Croissance'**
  String get growthScreenTitle;

  /// No description provided for @growthSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mesures de croissance'**
  String get growthSectionTitle;

  /// No description provided for @growthEmptyState.
  ///
  /// In fr, this message translates to:
  /// **'Aucune mesure pour l\'instant.'**
  String get growthEmptyState;

  /// No description provided for @growthLatestWeight.
  ///
  /// In fr, this message translates to:
  /// **'Dernier poids'**
  String get growthLatestWeight;

  /// No description provided for @growthLatestHeight.
  ///
  /// In fr, this message translates to:
  /// **'Dernière taille'**
  String get growthLatestHeight;

  /// No description provided for @growthLatestTemperature.
  ///
  /// In fr, this message translates to:
  /// **'Dernière température'**
  String get growthLatestTemperature;

  /// No description provided for @growthSheetTitleWeight.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau poids'**
  String get growthSheetTitleWeight;

  /// No description provided for @growthSheetTitleHeight.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle taille'**
  String get growthSheetTitleHeight;

  /// No description provided for @growthSheetTitleTemperature.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle température'**
  String get growthSheetTitleTemperature;

  /// No description provided for @growthSheetEditTitleWeight.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le poids'**
  String get growthSheetEditTitleWeight;

  /// No description provided for @growthSheetEditTitleHeight.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la taille'**
  String get growthSheetEditTitleHeight;

  /// No description provided for @growthSheetEditTitleTemperature.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la température'**
  String get growthSheetEditTitleTemperature;

  /// No description provided for @growthSheetNoteField.
  ///
  /// In fr, this message translates to:
  /// **'Note (facultatif)'**
  String get growthSheetNoteField;

  /// No description provided for @growthSheetSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get growthSheetSave;

  /// No description provided for @growthMeasurementUpdated.
  ///
  /// In fr, this message translates to:
  /// **'Mesure mise à jour'**
  String get growthMeasurementUpdated;

  /// No description provided for @growthMeasurementDeleted.
  ///
  /// In fr, this message translates to:
  /// **'Mesure supprimée'**
  String get growthMeasurementDeleted;

  /// No description provided for @growthMeasurementUpdateError.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la mise à jour de la mesure : {error}'**
  String growthMeasurementUpdateError(Object error);

  /// No description provided for @growthMeasurementDeleteError.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la suppression de la mesure : {error}'**
  String growthMeasurementDeleteError(Object error);

  /// No description provided for @growthValueUndecryptable.
  ///
  /// In fr, this message translates to:
  /// **'Valeur illisible'**
  String get growthValueUndecryptable;

  /// No description provided for @feedbackFeedingWithQuantity.
  ///
  /// In fr, this message translates to:
  /// **'{subtype} · {quantity}'**
  String feedbackFeedingWithQuantity(Object subtype, Object quantity);

  /// No description provided for @feedbackFeedingWithoutQuantity.
  ///
  /// In fr, this message translates to:
  /// **'{subtype}'**
  String feedbackFeedingWithoutQuantity(Object subtype);

  /// No description provided for @feedbackSleep.
  ///
  /// In fr, this message translates to:
  /// **'Dodo · {duration} min'**
  String feedbackSleep(Object duration);

  /// No description provided for @feedbackPipi.
  ///
  /// In fr, this message translates to:
  /// **'🟡 Pipi{color}'**
  String feedbackPipi(Object color);

  /// No description provided for @feedbackCaca.
  ///
  /// In fr, this message translates to:
  /// **'🟤 Caca{color}'**
  String feedbackCaca(Object color);

  /// No description provided for @feedbackBoth.
  ///
  /// In fr, this message translates to:
  /// **'🟡🟤 Pipi & Caca'**
  String get feedbackBoth;

  /// No description provided for @historyUpdatedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Événement mis à jour avec succès'**
  String get historyUpdatedSuccess;

  /// No description provided for @historyDeletedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Événement supprimé'**
  String get historyDeletedSuccess;

  /// No description provided for @historyUpdateError.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la mise à jour : {error}'**
  String historyUpdateError(Object error);

  /// No description provided for @historyDeleteError.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la suppression : {error}'**
  String historyDeleteError(Object error);

  /// No description provided for @durationPickerTitle.
  ///
  /// In fr, this message translates to:
  /// **'Durée du sommeil'**
  String get durationPickerTitle;

  /// No description provided for @cancelButton.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancelButton;

  /// No description provided for @confirmButton.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer'**
  String get confirmButton;

  /// No description provided for @increment.
  ///
  /// In fr, this message translates to:
  /// **'Incrémenter'**
  String get increment;

  /// No description provided for @decrement.
  ///
  /// In fr, this message translates to:
  /// **'Décrémenter'**
  String get decrement;

  /// No description provided for @saveButton.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get saveButton;

  /// No description provided for @durationFormatHoursMinutes.
  ///
  /// In fr, this message translates to:
  /// **'{hours}h{minutes}'**
  String durationFormatHoursMinutes(Object hours, Object minutes);

  /// No description provided for @durationFormatMinutes.
  ///
  /// In fr, this message translates to:
  /// **'{minutes} min'**
  String durationFormatMinutes(Object minutes);

  /// No description provided for @healthSubtypeDialogTitle.
  ///
  /// In fr, this message translates to:
  /// **'Type de soin'**
  String get healthSubtypeDialogTitle;

  /// No description provided for @healthSubtypeRequiredError.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez sélectionner un type de soin'**
  String get healthSubtypeRequiredError;

  /// No description provided for @healthNettoyageYeux.
  ///
  /// In fr, this message translates to:
  /// **'Nettoyage des yeux'**
  String get healthNettoyageYeux;

  /// No description provided for @healthNettoyageNombril.
  ///
  /// In fr, this message translates to:
  /// **'Nettoyage du nombril'**
  String get healthNettoyageNombril;

  /// No description provided for @healthNettoyageVisage.
  ///
  /// In fr, this message translates to:
  /// **'Nettoyage du visage'**
  String get healthNettoyageVisage;

  /// No description provided for @healthNettoyageNez.
  ///
  /// In fr, this message translates to:
  /// **'Nettoyage du nez'**
  String get healthNettoyageNez;

  /// No description provided for @healthVitamineD.
  ///
  /// In fr, this message translates to:
  /// **'Vitamine D'**
  String get healthVitamineD;

  /// No description provided for @healthVitamineK.
  ///
  /// In fr, this message translates to:
  /// **'Vitamine K'**
  String get healthVitamineK;

  /// No description provided for @reminderVitaminD.
  ///
  /// In fr, this message translates to:
  /// **'Vit. D'**
  String get reminderVitaminD;

  /// No description provided for @reminderVitaminK.
  ///
  /// In fr, this message translates to:
  /// **'Vit. K'**
  String get reminderVitaminK;

  /// No description provided for @reminderEyeCleaning.
  ///
  /// In fr, this message translates to:
  /// **'Yeux'**
  String get reminderEyeCleaning;

  /// No description provided for @reminderFaceCleaning.
  ///
  /// In fr, this message translates to:
  /// **'Visage'**
  String get reminderFaceCleaning;

  /// No description provided for @reminderNotificationTitle.
  ///
  /// In fr, this message translates to:
  /// **'{care}'**
  String reminderNotificationTitle(Object care);

  /// No description provided for @reminderNotificationBody.
  ///
  /// In fr, this message translates to:
  /// **'{baby} : c\'est l\'heure de {care}.'**
  String reminderNotificationBody(Object baby, Object care);

  /// No description provided for @reminderNotificationBodyNoProfile.
  ///
  /// In fr, this message translates to:
  /// **'C\'est l\'heure de {care}.'**
  String reminderNotificationBodyNoProfile(Object care);

  /// No description provided for @reminderSettingsTile.
  ///
  /// In fr, this message translates to:
  /// **'Choisir les rappels affichés'**
  String get reminderSettingsTile;

  /// No description provided for @reminderSettingsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rappels'**
  String get reminderSettingsTitle;

  /// No description provided for @reminderSettingsError.
  ///
  /// In fr, this message translates to:
  /// **'Échec du chargement des rappels'**
  String get reminderSettingsError;

  /// No description provided for @reminderSettingsDescription.
  ///
  /// In fr, this message translates to:
  /// **'Bandeaux affichés sur l\'accueil tant que le soin n\'a pas été saisi, et — si vous les activez — notifications système. Tout reste sur cet appareil.'**
  String get reminderSettingsDescription;

  /// No description provided for @reminderNotificationsSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Notifications système'**
  String get reminderNotificationsSectionTitle;

  /// No description provided for @reminderNotificationsOptIn.
  ///
  /// In fr, this message translates to:
  /// **'Me notifier quand un rappel est dû'**
  String get reminderNotificationsOptIn;

  /// No description provided for @reminderNotificationsTimeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Heure de notification'**
  String get reminderNotificationsTimeLabel;

  /// No description provided for @reminderHourOwn.
  ///
  /// In fr, this message translates to:
  /// **'À {time}'**
  String reminderHourOwn(Object time);

  /// No description provided for @reminderHourInherited.
  ///
  /// In fr, this message translates to:
  /// **'À {time} (par défaut)'**
  String reminderHourInherited(Object time);

  /// No description provided for @reminderHourPickerTitle.
  ///
  /// In fr, this message translates to:
  /// **'Heure de notification de ce rappel'**
  String get reminderHourPickerTitle;

  /// No description provided for @reminderHourUseDefault.
  ///
  /// In fr, this message translates to:
  /// **'Utiliser l\'heure par défaut'**
  String get reminderHourUseDefault;

  /// No description provided for @reminderHourSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Heure de notification'**
  String get reminderHourSectionTitle;

  /// No description provided for @reminderNotificationsPermissionDenied.
  ///
  /// In fr, this message translates to:
  /// **'Les notifications sont désactivées dans les réglages du système. Activez-les là-bas pour recevoir les notifications de rappel.'**
  String get reminderNotificationsPermissionDenied;

  /// No description provided for @reminderFrequencyDaily.
  ///
  /// In fr, this message translates to:
  /// **'Tous les jours'**
  String get reminderFrequencyDaily;

  /// No description provided for @reminderFrequencyWeekly.
  ///
  /// In fr, this message translates to:
  /// **'Chaque semaine'**
  String get reminderFrequencyWeekly;

  /// No description provided for @reminderFrequencyMonthly.
  ///
  /// In fr, this message translates to:
  /// **'Le {day} de chaque mois'**
  String reminderFrequencyMonthly(Object day);

  /// No description provided for @reminderFrequencyEveryNDays.
  ///
  /// In fr, this message translates to:
  /// **'Tous les {days} jours'**
  String reminderFrequencyEveryNDays(Object days);

  /// No description provided for @reminderFrequencyOneTime.
  ///
  /// In fr, this message translates to:
  /// **'Une seule fois, le {date}'**
  String reminderFrequencyOneTime(Object date);

  /// No description provided for @reminderFrequencyOneTimeNow.
  ///
  /// In fr, this message translates to:
  /// **'Une seule fois, dès que possible'**
  String get reminderFrequencyOneTimeNow;

  /// No description provided for @reminderSettingsRemovedSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimés'**
  String get reminderSettingsRemovedSectionTitle;

  /// No description provided for @reminderSettingsRemovedDescription.
  ///
  /// In fr, this message translates to:
  /// **'Un rappel supprimé quitte l\'accueil, cette liste et les notifications. Une touche suffit pour le faire revenir avec tous ses réglages.'**
  String get reminderSettingsRemovedDescription;

  /// No description provided for @reminderActionRestore.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer'**
  String get reminderActionRestore;

  /// No description provided for @reminderActionRemove.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get reminderActionRemove;

  /// No description provided for @reminderPresetEditTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le rappel'**
  String get reminderPresetEditTitle;

  /// No description provided for @reminderEndSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fin'**
  String get reminderEndSectionTitle;

  /// No description provided for @reminderEndNone.
  ///
  /// In fr, this message translates to:
  /// **'Sans fin'**
  String get reminderEndNone;

  /// No description provided for @reminderEndOnDate.
  ///
  /// In fr, this message translates to:
  /// **'À une date'**
  String get reminderEndOnDate;

  /// No description provided for @reminderEndAtAge.
  ///
  /// In fr, this message translates to:
  /// **'À un âge'**
  String get reminderEndAtAge;

  /// No description provided for @reminderEndAgeValue.
  ///
  /// In fr, this message translates to:
  /// **'{months} mois'**
  String reminderEndAgeValue(Object months);

  /// No description provided for @reminderEndYearsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Années'**
  String get reminderEndYearsLabel;

  /// No description provided for @reminderEndMonthsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Mois'**
  String get reminderEndMonthsLabel;

  /// No description provided for @reminderEndUntilDate.
  ///
  /// In fr, this message translates to:
  /// **'Jusqu\'au {date}'**
  String reminderEndUntilDate(Object date);

  /// No description provided for @reminderEndAgeResolved.
  ///
  /// In fr, this message translates to:
  /// **'Jusqu\'à {months} mois — {date}'**
  String reminderEndAgeResolved(Object months, Object date);

  /// No description provided for @reminderEndNeedsBirthdate.
  ///
  /// In fr, this message translates to:
  /// **'La date de naissance est nécessaire pour terminer un rappel à un âge.'**
  String get reminderEndNeedsBirthdate;

  /// No description provided for @reminderEndAlreadyPast.
  ///
  /// In fr, this message translates to:
  /// **'Ce jour est déjà passé : le rappel s\'arrête tout de suite.'**
  String get reminderEndAlreadyPast;

  /// No description provided for @reminderFrequencyOnceChoice.
  ///
  /// In fr, this message translates to:
  /// **'Une fois'**
  String get reminderFrequencyOnceChoice;

  /// No description provided for @reminderFrequencyReset.
  ///
  /// In fr, this message translates to:
  /// **'Revenir au rythme par défaut'**
  String get reminderFrequencyReset;

  /// No description provided for @reminderLabelReset.
  ///
  /// In fr, this message translates to:
  /// **'Revenir au nom par défaut'**
  String get reminderLabelReset;

  /// No description provided for @reminderOneTimeNeedsDate.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez le jour où cela doit arriver.'**
  String get reminderOneTimeNeedsDate;

  /// No description provided for @reminderCustomSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rappels personnalisés'**
  String get reminderCustomSectionTitle;

  /// No description provided for @reminderCustomSectionDescription.
  ///
  /// In fr, this message translates to:
  /// **'Un rappel s\'efface de l\'accueil dès que vous enregistrez le soin associé.'**
  String get reminderCustomSectionDescription;

  /// No description provided for @reminderCustomAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un rappel'**
  String get reminderCustomAdd;

  /// No description provided for @reminderCustomEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun rappel personnalisé pour l\'instant.'**
  String get reminderCustomEmpty;

  /// No description provided for @reminderCustomSheetAdd.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau rappel'**
  String get reminderCustomSheetAdd;

  /// No description provided for @reminderCustomSheetEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le rappel'**
  String get reminderCustomSheetEdit;

  /// No description provided for @reminderCustomLabelField.
  ///
  /// In fr, this message translates to:
  /// **'Nom du rappel'**
  String get reminderCustomLabelField;

  /// No description provided for @reminderCustomLabelRequired.
  ///
  /// In fr, this message translates to:
  /// **'Donnez un nom au rappel'**
  String get reminderCustomLabelRequired;

  /// No description provided for @reminderCustomCareField.
  ///
  /// In fr, this message translates to:
  /// **'Soin associé'**
  String get reminderCustomCareField;

  /// No description provided for @reminderCustomCareNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucun soin'**
  String get reminderCustomCareNone;

  /// No description provided for @reminderCustomCareNoneHint.
  ///
  /// In fr, this message translates to:
  /// **'S\'efface quand vous le marquez fait.'**
  String get reminderCustomCareNoneHint;

  /// No description provided for @reminderCustomFrequencyField.
  ///
  /// In fr, this message translates to:
  /// **'Fréquence'**
  String get reminderCustomFrequencyField;

  /// No description provided for @reminderCustomIntervalField.
  ///
  /// In fr, this message translates to:
  /// **'Intervalle en jours'**
  String get reminderCustomIntervalField;

  /// No description provided for @reminderCustomIntervalRequired.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez un nombre de jours, de 1 à 365'**
  String get reminderCustomIntervalRequired;

  /// No description provided for @reminderFrequencyMonthlyBirth.
  ///
  /// In fr, this message translates to:
  /// **'Le jour de naissance, chaque mois'**
  String get reminderFrequencyMonthlyBirth;

  /// No description provided for @reminderCustomDeleteConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce rappel ?'**
  String get reminderCustomDeleteConfirm;

  /// No description provided for @reminderCustomDeleteWarning.
  ///
  /// In fr, this message translates to:
  /// **'Le rappel disparaît de l\'accueil. Les événements déjà enregistrés sont conservés.'**
  String get reminderCustomDeleteWarning;

  /// No description provided for @reminderCustomSaveError.
  ///
  /// In fr, this message translates to:
  /// **'Le rappel n\'a pas pu être enregistré. Réessayez.'**
  String get reminderCustomSaveError;

  /// No description provided for @reminderCustomAdded.
  ///
  /// In fr, this message translates to:
  /// **'Rappel ajouté'**
  String get reminderCustomAdded;

  /// No description provided for @reminderCustomUpdated.
  ///
  /// In fr, this message translates to:
  /// **'Rappel mis à jour'**
  String get reminderCustomUpdated;

  /// No description provided for @reminderCustomDeleteError.
  ///
  /// In fr, this message translates to:
  /// **'Le rappel n\'a pas pu être supprimé. Réessayez.'**
  String get reminderCustomDeleteError;

  /// No description provided for @reminderListTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rappels à faire'**
  String get reminderListTitle;

  /// No description provided for @reminderListTitleFor.
  ///
  /// In fr, this message translates to:
  /// **'Rappels de {name} à faire'**
  String reminderListTitleFor(Object name);

  /// No description provided for @reminderListEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Rien à faire pour l\'instant.'**
  String get reminderListEmpty;

  /// No description provided for @reminderMarkDone.
  ///
  /// In fr, this message translates to:
  /// **'Marquer comme fait'**
  String get reminderMarkDone;

  /// No description provided for @reminderDismiss.
  ///
  /// In fr, this message translates to:
  /// **'Ignorer ce rappel'**
  String get reminderDismiss;

  /// No description provided for @reminderLastDone.
  ///
  /// In fr, this message translates to:
  /// **'Dernière fois: {date}'**
  String reminderLastDone(Object date);

  /// No description provided for @reminderNeverDone.
  ///
  /// In fr, this message translates to:
  /// **'Jamais fait'**
  String get reminderNeverDone;

  /// No description provided for @yesterday.
  ///
  /// In fr, this message translates to:
  /// **'Hier'**
  String get yesterday;

  /// No description provided for @daysAgo.
  ///
  /// In fr, this message translates to:
  /// **' jours'**
  String get daysAgo;

  /// No description provided for @lastTracked.
  ///
  /// In fr, this message translates to:
  /// **'Dernière activité: '**
  String get lastTracked;

  /// No description provided for @wasteDialogTitle.
  ///
  /// In fr, this message translates to:
  /// **'Type de selle'**
  String get wasteDialogTitle;

  /// No description provided for @pipiColorSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Couleur du pipi'**
  String get pipiColorSectionTitle;

  /// No description provided for @cacaColorSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Couleur du caca'**
  String get cacaColorSectionTitle;

  /// No description provided for @wasteTypePipi.
  ///
  /// In fr, this message translates to:
  /// **'🟡 Pipi'**
  String get wasteTypePipi;

  /// No description provided for @wasteTypeCaca.
  ///
  /// In fr, this message translates to:
  /// **'🟤 Caca'**
  String get wasteTypeCaca;

  /// No description provided for @wasteTypeLesDeux.
  ///
  /// In fr, this message translates to:
  /// **'🟡🟤 Les deux'**
  String get wasteTypeLesDeux;

  /// No description provided for @pipiColorIncolore.
  ///
  /// In fr, this message translates to:
  /// **'Incolore'**
  String get pipiColorIncolore;

  /// No description provided for @pipiColorJauneClair.
  ///
  /// In fr, this message translates to:
  /// **'Jaune clair'**
  String get pipiColorJauneClair;

  /// No description provided for @pipiColorJauneFonce.
  ///
  /// In fr, this message translates to:
  /// **'Jaune foncé'**
  String get pipiColorJauneFonce;

  /// No description provided for @pipiColorRoseUrates.
  ///
  /// In fr, this message translates to:
  /// **'Rose/Orange (urates)'**
  String get pipiColorRoseUrates;

  /// No description provided for @cacaColorMeconium.
  ///
  /// In fr, this message translates to:
  /// **'Mécônium'**
  String get cacaColorMeconium;

  /// No description provided for @cacaColorVertOlive.
  ///
  /// In fr, this message translates to:
  /// **'Vert olive'**
  String get cacaColorVertOlive;

  /// No description provided for @cacaColorJauneMoutarde.
  ///
  /// In fr, this message translates to:
  /// **'Jaune moutarde'**
  String get cacaColorJauneMoutarde;

  /// No description provided for @cacaColorJauneClair.
  ///
  /// In fr, this message translates to:
  /// **'Jaune clair'**
  String get cacaColorJauneClair;

  /// No description provided for @stoolTextureSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Texture du caca'**
  String get stoolTextureSectionTitle;

  /// No description provided for @stoolTextureAqueuse.
  ///
  /// In fr, this message translates to:
  /// **'Aqueuse'**
  String get stoolTextureAqueuse;

  /// No description provided for @stoolTextureGrumeleuse.
  ///
  /// In fr, this message translates to:
  /// **'Grumeleuse'**
  String get stoolTextureGrumeleuse;

  /// No description provided for @stoolTexturePateuse.
  ///
  /// In fr, this message translates to:
  /// **'Pâteuse'**
  String get stoolTexturePateuse;

  /// No description provided for @stoolTextureMoulee.
  ///
  /// In fr, this message translates to:
  /// **'Moulée'**
  String get stoolTextureMoulee;

  /// No description provided for @stoolTextureDure.
  ///
  /// In fr, this message translates to:
  /// **'Dure'**
  String get stoolTextureDure;

  /// No description provided for @historyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get historyTitle;

  /// No description provided for @filterAll.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get filterAll;

  /// No description provided for @filterMiam.
  ///
  /// In fr, this message translates to:
  /// **'Nourriture'**
  String get filterMiam;

  /// No description provided for @filterDodo.
  ///
  /// In fr, this message translates to:
  /// **'Sommeil'**
  String get filterDodo;

  /// No description provided for @filterCaca.
  ///
  /// In fr, this message translates to:
  /// **'Couche'**
  String get filterCaca;

  /// No description provided for @filterSante.
  ///
  /// In fr, this message translates to:
  /// **'Santé'**
  String get filterSante;

  /// No description provided for @filterMeasurements.
  ///
  /// In fr, this message translates to:
  /// **'Mesures'**
  String get filterMeasurements;

  /// No description provided for @noEvents.
  ///
  /// In fr, this message translates to:
  /// **'Aucun événement'**
  String get noEvents;

  /// No description provided for @errorMessage.
  ///
  /// In fr, this message translates to:
  /// **'Erreur: {error}'**
  String errorMessage(Object error);

  /// No description provided for @typeLabelMiam.
  ///
  /// In fr, this message translates to:
  /// **'Nourriture'**
  String get typeLabelMiam;

  /// No description provided for @typeLabelSommeil.
  ///
  /// In fr, this message translates to:
  /// **'Sommeil'**
  String get typeLabelSommeil;

  /// No description provided for @typeLabelPipi.
  ///
  /// In fr, this message translates to:
  /// **'Pipi'**
  String get typeLabelPipi;

  /// No description provided for @typeLabelCaca.
  ///
  /// In fr, this message translates to:
  /// **'Caca'**
  String get typeLabelCaca;

  /// No description provided for @typeLabelPipiEtCaca.
  ///
  /// In fr, this message translates to:
  /// **'Pipi & Caca'**
  String get typeLabelPipiEtCaca;

  /// No description provided for @durationPrefix.
  ///
  /// In fr, this message translates to:
  /// **'Durée: {minutes} min'**
  String durationPrefix(Object minutes);

  /// No description provided for @quantityPrefix.
  ///
  /// In fr, this message translates to:
  /// **'Quantité : {quantity} {unit}'**
  String quantityPrefix(Object quantity, Object unit);

  /// No description provided for @editQuantitySectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Quantité'**
  String get editQuantitySectionTitle;

  /// No description provided for @quantityPickerTitle.
  ///
  /// In fr, this message translates to:
  /// **'Quantité'**
  String get quantityPickerTitle;

  /// No description provided for @feedingQuantityLabel.
  ///
  /// In fr, this message translates to:
  /// **'Quantité'**
  String get feedingQuantityLabel;

  /// No description provided for @feedingQuantityHint.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner la quantité'**
  String get feedingQuantityHint;

  /// No description provided for @feedingDialogTitle.
  ///
  /// In fr, this message translates to:
  /// **'Suivre l\'Alimentation'**
  String get feedingDialogTitle;

  /// No description provided for @feedingSubtypeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Type d\'Alimentation'**
  String get feedingSubtypeLabel;

  /// No description provided for @feedingSubtypeNatural.
  ///
  /// In fr, this message translates to:
  /// **'Lait Maternel'**
  String get feedingSubtypeNatural;

  /// No description provided for @feedingSubtypeArtificial.
  ///
  /// In fr, this message translates to:
  /// **'Lait Artificiel'**
  String get feedingSubtypeArtificial;

  /// No description provided for @feedingSolid.
  ///
  /// In fr, this message translates to:
  /// **'Solide'**
  String get feedingSolid;

  /// No description provided for @feedingValueOutOfRange.
  ///
  /// In fr, this message translates to:
  /// **'Valeur hors plage : entre {min} et {max} {unit}.'**
  String feedingValueOutOfRange(Object min, Object max, Object unit);

  /// No description provided for @feedingUnitLabel.
  ///
  /// In fr, this message translates to:
  /// **'Unité'**
  String get feedingUnitLabel;

  /// No description provided for @feedingUnitMl.
  ///
  /// In fr, this message translates to:
  /// **'Millilitres'**
  String get feedingUnitMl;

  /// No description provided for @feedingUnitMin.
  ///
  /// In fr, this message translates to:
  /// **'Minutes'**
  String get feedingUnitMin;

  /// No description provided for @feedingUnitReset.
  ///
  /// In fr, this message translates to:
  /// **'Unité modifiée : la quantité a été remise à 0.'**
  String get feedingUnitReset;

  /// No description provided for @editDialogTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l\'événement'**
  String get editDialogTitle;

  /// No description provided for @eventDateSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Date et heure'**
  String get eventDateSectionTitle;

  /// No description provided for @editDurationSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Durée'**
  String get editDurationSectionTitle;

  /// No description provided for @editTypeSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Type'**
  String get editTypeSectionTitle;

  /// No description provided for @editPipiColorSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Couleur du pipi'**
  String get editPipiColorSectionTitle;

  /// No description provided for @editCacaColorSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Couleur du caca'**
  String get editCacaColorSectionTitle;

  /// No description provided for @editNotesLabel.
  ///
  /// In fr, this message translates to:
  /// **'Notes'**
  String get editNotesLabel;

  /// No description provided for @editNotesHint.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une note...'**
  String get editNotesHint;

  /// No description provided for @minutesHintText.
  ///
  /// In fr, this message translates to:
  /// **'Minutes'**
  String get minutesHintText;

  /// No description provided for @minuteSuffix.
  ///
  /// In fr, this message translates to:
  /// **'min'**
  String get minuteSuffix;

  /// No description provided for @gramSuffix.
  ///
  /// In fr, this message translates to:
  /// **'g'**
  String get gramSuffix;

  /// No description provided for @millilitreSuffix.
  ///
  /// In fr, this message translates to:
  /// **'ml'**
  String get millilitreSuffix;

  /// No description provided for @deleteDialogTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer l\'événement'**
  String get deleteDialogTitle;

  /// No description provided for @deleteDialogContent.
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous vraiment supprimer cet événement ? Cette action est irréversible.'**
  String get deleteDialogContent;

  /// No description provided for @deleteButton.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get deleteButton;

  /// No description provided for @menuTitle.
  ///
  /// In fr, this message translates to:
  /// **'Menu'**
  String get menuTitle;

  /// No description provided for @settingsBodyText.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get settingsBodyText;

  /// No description provided for @languageSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get languageSectionTitle;

  /// No description provided for @languageEnglish.
  ///
  /// In fr, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageFrench.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get languageFrench;

  /// No description provided for @languageSpanish.
  ///
  /// In fr, this message translates to:
  /// **'Español'**
  String get languageSpanish;

  /// No description provided for @themeSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Thème'**
  String get themeSectionTitle;

  /// No description provided for @themeSystem.
  ///
  /// In fr, this message translates to:
  /// **'Système'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In fr, this message translates to:
  /// **'Clair'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get themeDark;

  /// No description provided for @languageChanged.
  ///
  /// In fr, this message translates to:
  /// **'Langue changée'**
  String get languageChanged;

  /// No description provided for @themeChanged.
  ///
  /// In fr, this message translates to:
  /// **'Thème mis à jour'**
  String get themeChanged;

  /// No description provided for @dangerZoneTitle.
  ///
  /// In fr, this message translates to:
  /// **'Zone de danger'**
  String get dangerZoneTitle;

  /// No description provided for @resetDatabaseButton.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser la base de données'**
  String get resetDatabaseButton;

  /// No description provided for @resetDatabaseConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser la base de données ?'**
  String get resetDatabaseConfirm;

  /// No description provided for @resetDatabaseWarningDetail.
  ///
  /// In fr, this message translates to:
  /// **'Cette action supprimera définitivement tous les profils bébé, événements trackés et paramètres de rappels. Seules vos préférences de langue et thème seront conservées.'**
  String get resetDatabaseWarningDetail;

  /// No description provided for @resetDatabaseSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Base de données réinitialisée. Une nouvelle base a été créée.'**
  String get resetDatabaseSuccess;

  /// No description provided for @resetDatabaseError.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la réinitialisation : {error}'**
  String resetDatabaseError(Object error);

  /// No description provided for @cancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// No description provided for @closeButton.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get closeButton;

  /// No description provided for @exportDataTitle.
  ///
  /// In fr, this message translates to:
  /// **'Exporter mes données'**
  String get exportDataTitle;

  /// No description provided for @exportDataDescription.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde JSON de toutes vos données'**
  String get exportDataDescription;

  /// No description provided for @exportDataConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Exporter'**
  String get exportDataConfirm;

  /// No description provided for @exportDataWarning.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier contiendra toutes vos données, y compris les notes de santé en texte lisible. Vous choisissez où l\'enregistrer : rien n\'est envoyé automatiquement.'**
  String get exportDataWarning;

  /// No description provided for @exportDataSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Export terminé'**
  String get exportDataSuccess;

  /// No description provided for @exportDataError.
  ///
  /// In fr, this message translates to:
  /// **'L\'export a échoué'**
  String get exportDataError;

  /// No description provided for @exportDataEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune donnée à exporter'**
  String get exportDataEmpty;

  /// No description provided for @importDataTitle.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer depuis une sauvegarde'**
  String get importDataTitle;

  /// No description provided for @importDataDescription.
  ///
  /// In fr, this message translates to:
  /// **'Restaurez toutes vos données depuis un fichier JSON que vous avez exporté'**
  String get importDataDescription;

  /// No description provided for @importDataConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un fichier…'**
  String get importDataConfirm;

  /// No description provided for @importDataWarning.
  ///
  /// In fr, this message translates to:
  /// **'Cette action supprimera définitivement toutes les données actuellement sur cet appareil et les remplacera par le contenu du fichier. Choisissez le fichier que vous avez exporté.'**
  String get importDataWarning;

  /// No description provided for @importDataSummary.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier contient {profiles} profil(s) bébé, {events} événement(s) et {reminders} rappel(s) personnalisé(s). Restaurer effacera toutes les données actuelles de cet appareil.'**
  String importDataSummary(int profiles, int events, int reminders);

  /// No description provided for @importDataNoProfile.
  ///
  /// In fr, this message translates to:
  /// **'Attention : ce fichier ne contient aucun profil bébé. Les événements seront restaurés mais rattachés à aucun bébé, et il faudra créer un profil pour les voir.'**
  String get importDataNoProfile;

  /// No description provided for @importDataProceed.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer'**
  String get importDataProceed;

  /// No description provided for @importDataSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Restauration terminée : {profiles} profil(s) et {events} événement(s)'**
  String importDataSuccess(int profiles, int events);

  /// No description provided for @importDataErrorInvalidFile.
  ///
  /// In fr, this message translates to:
  /// **'Fichier non reconnu : ce n\'est pas une sauvegarde Mamadera valide.'**
  String get importDataErrorInvalidFile;

  /// No description provided for @importDataErrorNotMamadera.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n\'a pas été créé par Mamadera.'**
  String get importDataErrorNotMamadera;

  /// No description provided for @importDataErrorNewerVersion.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier a été créé par une version plus récente de l\'application. Mettez à jour Mamadera avant de le restaurer.'**
  String get importDataErrorNewerVersion;

  /// No description provided for @importDataErrorNewerSchema.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier contient des données plus récentes que cette version de l\'application. Mettez à jour Mamadera avant de le restaurer.'**
  String get importDataErrorNewerSchema;

  /// No description provided for @importDataErrorEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier ne contient aucune donnée à restaurer.'**
  String get importDataErrorEmpty;

  /// No description provided for @importDataErrorUnreadable.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de lire le fichier choisi.'**
  String get importDataErrorUnreadable;

  /// No description provided for @importDataErrorFailed.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la restauration. Vos données actuelles sont intactes.'**
  String get importDataErrorFailed;

  /// No description provided for @importModeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Que faire avec ce fichier ?'**
  String get importModeTitle;

  /// No description provided for @importModeMerge.
  ///
  /// In fr, this message translates to:
  /// **'Fusionner avec les données de ce téléphone'**
  String get importModeMerge;

  /// No description provided for @importModeRestore.
  ///
  /// In fr, this message translates to:
  /// **'Remplacer les données de ce téléphone'**
  String get importModeRestore;

  /// No description provided for @importModeMergeHelp.
  ///
  /// In fr, this message translates to:
  /// **'Les deux historiques se rejoignent : sur chaque ligne, la plus récente gagne, une suppression se propage, et aucun bébé du fichier ne devient actif ici.'**
  String get importModeMergeHelp;

  /// No description provided for @importModeRestoreHelp.
  ///
  /// In fr, this message translates to:
  /// **'Les données actuelles de ce téléphone sont effacées d\'abord. Le fichier devient la seule source de données.'**
  String get importModeRestoreHelp;

  /// No description provided for @importMappingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Qui est qui ?'**
  String get importMappingTitle;

  /// No description provided for @importMappingQuestion.
  ///
  /// In fr, this message translates to:
  /// **'{babyName} (du fichier) — c\'est qui ici ?'**
  String importMappingQuestion(String babyName);

  /// No description provided for @importMappingActiveTag.
  ///
  /// In fr, this message translates to:
  /// **'· actif'**
  String get importMappingActiveTag;

  /// No description provided for @importMappingNewBaby.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau bébé'**
  String get importMappingNewBaby;

  /// No description provided for @importMappingApply.
  ///
  /// In fr, this message translates to:
  /// **'Lancer la fusion'**
  String get importMappingApply;

  /// No description provided for @importMergeResultTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fusion terminée'**
  String get importMergeResultTitle;

  /// No description provided for @importMergeResult.
  ///
  /// In fr, this message translates to:
  /// **'{rows} ligne(s) écrite(s), {profiles} profil(s) du fichier.'**
  String importMergeResult(int rows, int profiles);

  /// No description provided for @importMergeLegacyNote.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier est antérieur à la synchronisation : ses lignes n\'ont pas d\'identité commune. Envoyez-lui un export de ce téléphone, une fois, pour que les deux téléphones se reconnaissent la prochaine fois.'**
  String get importMergeLegacyNote;

  /// No description provided for @babyProfilesSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Bébés'**
  String get babyProfilesSectionTitle;

  /// No description provided for @babyProfilesEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun profil bébé'**
  String get babyProfilesEmpty;

  /// No description provided for @babyProfilesError.
  ///
  /// In fr, this message translates to:
  /// **'Échec du chargement des profils'**
  String get babyProfilesError;

  /// No description provided for @addBaby.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un bébé'**
  String get addBaby;

  /// No description provided for @editProfile.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le profil'**
  String get editProfile;

  /// No description provided for @babyName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du bébé'**
  String get babyName;

  /// No description provided for @birthDate.
  ///
  /// In fr, this message translates to:
  /// **'Date de naissance'**
  String get birthDate;

  /// No description provided for @update.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get update;

  /// No description provided for @activate.
  ///
  /// In fr, this message translates to:
  /// **'Activer'**
  String get activate;

  /// No description provided for @edit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get edit;

  /// No description provided for @babyAddedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Profil bébé ajouté avec succès'**
  String get babyAddedSuccess;

  /// No description provided for @babyAddError.
  ///
  /// In fr, this message translates to:
  /// **'Échec de l\'ajout du profil bébé'**
  String get babyAddError;

  /// No description provided for @babyUpdatedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Profil bébé modifié avec succès'**
  String get babyUpdatedSuccess;

  /// No description provided for @babyUpdateError.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la modification du profil bébé'**
  String get babyUpdateError;

  /// No description provided for @babyDeletedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Profil bébé supprimé'**
  String get babyDeletedSuccess;

  /// No description provided for @babyDeleteError.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la suppression du profil bébé'**
  String get babyDeleteError;

  /// No description provided for @babyAddedWithName.
  ///
  /// In fr, this message translates to:
  /// **'\'{name}\' ajouté'**
  String babyAddedWithName(Object name);

  /// No description provided for @babyUpdatedWithName.
  ///
  /// In fr, this message translates to:
  /// **'\'{name}\' modifié'**
  String babyUpdatedWithName(Object name);

  /// No description provided for @babyDeletedWithName.
  ///
  /// In fr, this message translates to:
  /// **'\'{name}\' supprimé'**
  String babyDeletedWithName(Object name);

  /// No description provided for @deleteBabyConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le profil bébé ?'**
  String get deleteBabyConfirm;

  /// No description provided for @deleteBabyWarning.
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous vraiment supprimer \'{formatName}\' ?'**
  String deleteBabyWarning(Object formatName);

  /// No description provided for @deleteBabyDataWarning.
  ///
  /// In fr, this message translates to:
  /// **'Tous les événements trackés pour ce bébé seront également supprimés.'**
  String get deleteBabyDataWarning;

  /// No description provided for @delete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get delete;

  /// No description provided for @dayOld.
  ///
  /// In fr, this message translates to:
  /// **'jour'**
  String get dayOld;

  /// No description provided for @daysOld.
  ///
  /// In fr, this message translates to:
  /// **'jours'**
  String get daysOld;

  /// No description provided for @monthOld.
  ///
  /// In fr, this message translates to:
  /// **'mois'**
  String get monthOld;

  /// No description provided for @monthsOld.
  ///
  /// In fr, this message translates to:
  /// **'mois'**
  String get monthsOld;

  /// No description provided for @yearOld.
  ///
  /// In fr, this message translates to:
  /// **'an'**
  String get yearOld;

  /// No description provided for @yearsOld.
  ///
  /// In fr, this message translates to:
  /// **'ans'**
  String get yearsOld;

  /// No description provided for @onboardingWelcome.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue sur Mamadera !'**
  String get onboardingWelcome;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Créez le premier profil bébé pour commencer.'**
  String get onboardingSubtitle;

  /// No description provided for @onboardingNameHint.
  ///
  /// In fr, this message translates to:
  /// **'Nom du bébé'**
  String get onboardingNameHint;

  /// No description provided for @onboardingSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Profil bébé créé !'**
  String get onboardingSuccess;

  /// No description provided for @onboardingError.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la création du profil bébé'**
  String get onboardingError;

  /// No description provided for @babyNameAlreadyExists.
  ///
  /// In fr, this message translates to:
  /// **'Un bébé nommé « {name} » existe déjà.'**
  String babyNameAlreadyExists(Object name);

  /// No description provided for @termsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Conditions Générales'**
  String get termsTitle;

  /// No description provided for @termsAcceptButton.
  ///
  /// In fr, this message translates to:
  /// **'J\'accepte'**
  String get termsAcceptButton;

  /// No description provided for @termsLoadingError.
  ///
  /// In fr, this message translates to:
  /// **'Échec du chargement des conditions. Veuillez réessayer.'**
  String get termsLoadingError;

  /// No description provided for @patchNotesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelles Fonctionnalités'**
  String get patchNotesTitle;

  /// No description provided for @patchNotesUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Aucune note de version disponible'**
  String get patchNotesUnavailable;

  /// No description provided for @patchNotesClose.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get patchNotesClose;

  /// No description provided for @patchNotesDontShowAgain.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus afficher'**
  String get patchNotesDontShowAgain;

  /// No description provided for @patchNotesWhatChanged.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui a changé'**
  String get patchNotesWhatChanged;

  /// No description provided for @patchNotesReleaseDate.
  ///
  /// In fr, this message translates to:
  /// **'Date de publication'**
  String get patchNotesReleaseDate;

  /// No description provided for @patchNotesSkipCreateLater.
  ///
  /// In fr, this message translates to:
  /// **'Plutard - Créer un profil bébé'**
  String get patchNotesSkipCreateLater;

  /// No description provided for @supportSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Support'**
  String get supportSectionTitle;

  /// No description provided for @feedbackButtonTitle.
  ///
  /// In fr, this message translates to:
  /// **'Signaler un bug ou proposer une idée'**
  String get feedbackButtonTitle;

  /// No description provided for @feedbackTitle.
  ///
  /// In fr, this message translates to:
  /// **'Feedback'**
  String get feedbackTitle;

  /// No description provided for @feedbackTypeBug.
  ///
  /// In fr, this message translates to:
  /// **'Bug'**
  String get feedbackTypeBug;

  /// No description provided for @feedbackTypeError.
  ///
  /// In fr, this message translates to:
  /// **'Idée'**
  String get feedbackTypeError;

  /// No description provided for @feedbackTypeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Type'**
  String get feedbackTypeLabel;

  /// No description provided for @feedbackTitleLabel.
  ///
  /// In fr, this message translates to:
  /// **'Titre'**
  String get feedbackTitleLabel;

  /// No description provided for @feedbackTitleHint.
  ///
  /// In fr, this message translates to:
  /// **'Résumé court du problème ou de l\'idée'**
  String get feedbackTitleHint;

  /// No description provided for @feedbackDescriptionLabel.
  ///
  /// In fr, this message translates to:
  /// **'Description'**
  String get feedbackDescriptionLabel;

  /// No description provided for @feedbackDescriptionHint.
  ///
  /// In fr, this message translates to:
  /// **'Décrivez le bug ou votre suggestion en détail…'**
  String get feedbackDescriptionHint;

  /// No description provided for @feedbackSubmitGitHub.
  ///
  /// In fr, this message translates to:
  /// **'Soumettre via GitHub'**
  String get feedbackSubmitGitHub;

  /// No description provided for @feedbackSubmitEmail.
  ///
  /// In fr, this message translates to:
  /// **'Soumettre par email'**
  String get feedbackSubmitEmail;

  /// No description provided for @feedbackValidationTitle.
  ///
  /// In fr, this message translates to:
  /// **'Le titre est requis'**
  String get feedbackValidationTitle;

  /// No description provided for @feedbackValidationDescription.
  ///
  /// In fr, this message translates to:
  /// **'La description est requise'**
  String get feedbackValidationDescription;

  /// No description provided for @feedbackLaunchError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'ouvrir l\'application cible.'**
  String get feedbackLaunchError;

  /// No description provided for @feedbackGitHubHint.
  ///
  /// In fr, this message translates to:
  /// **'Nécessite un compte GitHub. Si vous n\'êtes pas connecté, on vous le demandera.'**
  String get feedbackGitHubHint;

  /// No description provided for @aboutSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get aboutSectionTitle;

  /// No description provided for @aboutButtonTitle.
  ///
  /// In fr, this message translates to:
  /// **'Informations et crédits'**
  String get aboutButtonTitle;

  /// No description provided for @aboutTitle.
  ///
  /// In fr, this message translates to:
  /// **'À propos de Mamadera'**
  String get aboutTitle;

  /// No description provided for @aboutVersionLabel.
  ///
  /// In fr, this message translates to:
  /// **'Version'**
  String get aboutVersionLabel;

  /// No description provided for @aboutDescription.
  ///
  /// In fr, this message translates to:
  /// **'Application de suivi nouveau-née respectueuse de votre vie privée — sans télémétrie, sans cloud, vos données restent sur votre appareil.'**
  String get aboutDescription;

  /// No description provided for @aboutAttributionsSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Crédits et attributions'**
  String get aboutAttributionsSectionTitle;

  /// No description provided for @aboutFlaticonCredit.
  ///
  /// In fr, this message translates to:
  /// **'Icône splash fournie par Flaticon (Magnific)'**
  String get aboutFlaticonCredit;

  /// No description provided for @aboutLicenseLabel.
  ///
  /// In fr, this message translates to:
  /// **'Licence MIT — Code open source disponible sur GitHub'**
  String get aboutLicenseLabel;

  /// No description provided for @close.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get close;

  /// No description provided for @menuTileSync.
  ///
  /// In fr, this message translates to:
  /// **'Synchroniser les appareils'**
  String get menuTileSync;

  /// No description provided for @menuTileSyncHelp.
  ///
  /// In fr, this message translates to:
  /// **'Relier un téléphone de votre réseau Wi-Fi'**
  String get menuTileSyncHelp;

  /// No description provided for @syncScreenTitle.
  ///
  /// In fr, this message translates to:
  /// **'Synchroniser les appareils'**
  String get syncScreenTitle;

  /// No description provided for @syncStorageUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Les appareils appairés n\'ont pas pu être lus dans l\'espace sécurisé de ce téléphone. Rien n\'a été partagé.'**
  String get syncStorageUnavailable;

  /// No description provided for @syncConsentTitle.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation par réseau local'**
  String get syncConsentTitle;

  /// No description provided for @syncConsentLead.
  ///
  /// In fr, this message translates to:
  /// **'Cette fonction relie un autre téléphone à celui-ci, sur votre propre Wi-Fi, pour que vous partagiez les données d\'un même bébé sans rien téléverser.'**
  String get syncConsentLead;

  /// No description provided for @syncConsentPointNetwork.
  ///
  /// In fr, this message translates to:
  /// **'Seuls les téléphones d\'un même réseau local — votre Wi-Fi domestique — peuvent se voir. Rien ne passe par un serveur, puisqu\'il n\'y a pas de serveur.'**
  String get syncConsentPointNetwork;

  /// No description provided for @syncConsentPointEncrypted.
  ///
  /// In fr, this message translates to:
  /// **'Tout ce qui est envoyé est chiffré avec une clé créée pendant l\'appairage, et cette clé ne quitte jamais les deux téléphones.'**
  String get syncConsentPointEncrypted;

  /// No description provided for @syncConsentPointManual.
  ///
  /// In fr, this message translates to:
  /// **'Rien ne se fait tout seul. Aucun téléphone n\'écoute, ne se signale ni n\'envoie tant que vous n\'avez pas appuyé sur un bouton de cet écran.'**
  String get syncConsentPointManual;

  /// No description provided for @syncConsentPointCode.
  ///
  /// In fr, this message translates to:
  /// **'Pendant l\'appairage, les deux téléphones affichent un code à six chiffres. Ne continuez que s\'ils sont identiques : c\'est ce qui empêche le téléphone d\'un tiers de se glisser entre vous.'**
  String get syncConsentPointCode;

  /// No description provided for @syncConsentPointReview.
  ///
  /// In fr, this message translates to:
  /// **'Une synchronisation ne réécrit jamais vos données toute seule. Ce que l\'autre téléphone a envoyé vous est d\'abord montré, et vous choisissez ce que vous fusionnez.'**
  String get syncConsentPointReview;

  /// No description provided for @syncConsentPointOff.
  ///
  /// In fr, this message translates to:
  /// **'Désactiver oublie aussitôt tous les appareils appairés. La clé détenue par l\'autre téléphone cesse de fonctionner.'**
  String get syncConsentPointOff;

  /// No description provided for @syncConsentEnable.
  ///
  /// In fr, this message translates to:
  /// **'Activer la synchronisation d\'appareils'**
  String get syncConsentEnable;

  /// No description provided for @syncEnabledToast.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation d\'appareils activée'**
  String get syncEnabledToast;

  /// No description provided for @syncThisDeviceTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ce téléphone'**
  String get syncThisDeviceTitle;

  /// No description provided for @syncThisDeviceDescription.
  ///
  /// In fr, this message translates to:
  /// **'Le nom que l\'autre téléphone voit pendant l\'appairage. Donnez des noms différents aux deux téléphones.'**
  String get syncThisDeviceDescription;

  /// No description provided for @syncThisDeviceHelp.
  ///
  /// In fr, this message translates to:
  /// **'Identifiant d\'appareil {id}'**
  String syncThisDeviceHelp(String id);

  /// No description provided for @syncRenameAction.
  ///
  /// In fr, this message translates to:
  /// **'Renommer'**
  String get syncRenameAction;

  /// No description provided for @syncRenameTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nommer ce téléphone'**
  String get syncRenameTitle;

  /// No description provided for @syncRenameHint.
  ///
  /// In fr, this message translates to:
  /// **'p. ex. Téléphone de papa'**
  String get syncRenameHint;

  /// No description provided for @syncRenameConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get syncRenameConfirm;

  /// No description provided for @syncPairedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Appareils appairés'**
  String get syncPairedTitle;

  /// No description provided for @syncPairedDescription.
  ///
  /// In fr, this message translates to:
  /// **'Chacun de ces appareils détient une clé que ces deux téléphones seuls possèdent.'**
  String get syncPairedDescription;

  /// No description provided for @syncPairedEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun appareil appairé pour l\'instant.'**
  String get syncPairedEmpty;

  /// No description provided for @syncPeerNeverSynced.
  ///
  /// In fr, this message translates to:
  /// **'Appairé, jamais synchronisé'**
  String get syncPeerNeverSynced;

  /// No description provided for @syncPeerLastSynced.
  ///
  /// In fr, this message translates to:
  /// **'Dernière synchronisation {time}'**
  String syncPeerLastSynced(String time);

  /// No description provided for @syncTimestamp.
  ///
  /// In fr, this message translates to:
  /// **'{date} à {time}'**
  String syncTimestamp(String date, String time);

  /// No description provided for @syncPeerSync.
  ///
  /// In fr, this message translates to:
  /// **'Synchroniser'**
  String get syncPeerSync;

  /// No description provided for @syncAutoTitle.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation automatique'**
  String get syncAutoTitle;

  /// No description provided for @syncAutoSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Échange automatique des données tant que les deux téléphones sont en usage, sur le même réseau Wi-Fi. Jamais en arrière-plan ; chaque fusion attend toujours votre confirmation.'**
  String get syncAutoSubtitle;

  /// No description provided for @syncPeerRevoke.
  ///
  /// In fr, this message translates to:
  /// **'Oublier cet appareil'**
  String get syncPeerRevoke;

  /// No description provided for @syncPeerRevokeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Oublier {label} ?'**
  String syncPeerRevokeTitle(String label);

  /// No description provided for @syncPeerRevokeBody.
  ///
  /// In fr, this message translates to:
  /// **'Les deux téléphones ne pourront plus se synchroniser. Rien n\'est effacé ici ni là-bas — seulement la clé qui vous permettait de communiquer.'**
  String get syncPeerRevokeBody;

  /// No description provided for @syncPeerRevokeConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Oublier'**
  String get syncPeerRevokeConfirm;

  /// No description provided for @syncPeerRevokeDone.
  ///
  /// In fr, this message translates to:
  /// **'Appareil oublié'**
  String get syncPeerRevokeDone;

  /// No description provided for @syncPeerUnreachable.
  ///
  /// In fr, this message translates to:
  /// **'L\'autre appareil ne répond pas — appairez-le à nouveau ou supprimez-le.'**
  String get syncPeerUnreachable;

  /// No description provided for @syncPairNewTitle.
  ///
  /// In fr, this message translates to:
  /// **'Appairer un nouvel appareil'**
  String get syncPairNewTitle;

  /// No description provided for @syncPairNewDescription.
  ///
  /// In fr, this message translates to:
  /// **'Les deux téléphones doivent être sur cet écran, sur le même Wi-Fi.'**
  String get syncPairNewDescription;

  /// No description provided for @syncPairInstruction.
  ///
  /// In fr, this message translates to:
  /// **'Sur l\'autre téléphone, choisissez l\'inverse de ce que vous choisissez ici : l\'un attend, l\'autre cherche.'**
  String get syncPairInstruction;

  /// No description provided for @syncPairWait.
  ///
  /// In fr, this message translates to:
  /// **'Attendre l\'autre téléphone'**
  String get syncPairWait;

  /// No description provided for @syncPairSearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher sur le réseau'**
  String get syncPairSearch;

  /// No description provided for @syncPairRescan.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher à nouveau'**
  String get syncPairRescan;

  /// No description provided for @syncPairWithThisDevice.
  ///
  /// In fr, this message translates to:
  /// **'Appairer'**
  String get syncPairWithThisDevice;

  /// No description provided for @syncScanButton.
  ///
  /// In fr, this message translates to:
  /// **'Scanner le code de l\'autre téléphone'**
  String get syncScanButton;

  /// No description provided for @syncScanConsentTitle.
  ///
  /// In fr, this message translates to:
  /// **'Accès caméra pour scanner le code'**
  String get syncScanConsentTitle;

  /// No description provided for @syncScanConsentBody.
  ///
  /// In fr, this message translates to:
  /// **'Mamadera ouvre votre caméra une fois, pour lire le code de l\'autre téléphone. La photo reste sur ce téléphone : elle est décodée ici, et n\'est jamais enregistrée ni envoyée.'**
  String get syncScanConsentBody;

  /// No description provided for @syncScanConsentContinue.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir la caméra'**
  String get syncScanConsentContinue;

  /// No description provided for @syncScanCameraDenied.
  ///
  /// In fr, this message translates to:
  /// **'Mamadera n\'a pas pu ouvrir la caméra. Vérifiez l\'accès caméra de Mamadera dans les réglages de votre téléphone, puis scannez à nouveau.'**
  String get syncScanCameraDenied;

  /// No description provided for @syncScanNotMamadera.
  ///
  /// In fr, this message translates to:
  /// **'Ce n\'est pas un code Mamadera.'**
  String get syncScanNotMamadera;

  /// No description provided for @syncScanRescan.
  ///
  /// In fr, this message translates to:
  /// **'Repasser le code'**
  String get syncScanRescan;

  /// No description provided for @syncScanCompareAddress.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez cette adresse avec celle affichée sur l\'écran de l\'autre téléphone avant de continuer — c\'est ainsi que vous savez que vous atteignez le bon appareil.'**
  String get syncScanCompareAddress;

  /// No description provided for @syncScanConnect.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter à cet appareil'**
  String get syncScanConnect;

  /// No description provided for @syncQrNoAddress.
  ///
  /// In fr, this message translates to:
  /// **'Ce téléphone n\'a pas d\'adresse de réseau local à mettre dans le code. Connectez-le à un réseau et relancez l\'appairage.'**
  String get syncQrNoAddress;

  /// No description provided for @syncQrPickAddress.
  ///
  /// In fr, this message translates to:
  /// **'Ce téléphone a plusieurs adresses locales. Choisissez celle à laquelle l\'autre téléphone est :'**
  String get syncQrPickAddress;

  /// No description provided for @syncPeerAddress.
  ///
  /// In fr, this message translates to:
  /// **'{host}, port {port}'**
  String syncPeerAddress(String host, int port);

  /// No description provided for @syncNoPeersFound.
  ///
  /// In fr, this message translates to:
  /// **'Aucun Mamadera trouvé sur ce réseau. Ouvrez cet écran sur les deux téléphones et vérifiez qu\'ils sont sur le même Wi-Fi.'**
  String get syncNoPeersFound;

  /// No description provided for @syncUnknownDevice.
  ///
  /// In fr, this message translates to:
  /// **'l\'autre téléphone'**
  String get syncUnknownDevice;

  /// No description provided for @syncCodeQuestion.
  ///
  /// In fr, this message translates to:
  /// **'Sur {peer}, le code est-il le même ?'**
  String syncCodeQuestion(String peer);

  /// No description provided for @syncCodeHelp.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez sur l\'écran de l\'autre téléphone. Si les codes diffèrent, annulez des deux côtés — ne continuez pas.'**
  String get syncCodeHelp;

  /// No description provided for @syncCodeMatch.
  ///
  /// In fr, this message translates to:
  /// **'Les codes sont identiques'**
  String get syncCodeMatch;

  /// No description provided for @syncCodeNoMatch.
  ///
  /// In fr, this message translates to:
  /// **'Ils sont différents'**
  String get syncCodeNoMatch;

  /// No description provided for @syncConnecting.
  ///
  /// In fr, this message translates to:
  /// **'Connexion…'**
  String get syncConnecting;

  /// No description provided for @syncWaitingForPeer.
  ///
  /// In fr, this message translates to:
  /// **'En attente de l\'autre téléphone…'**
  String get syncWaitingForPeer;

  /// No description provided for @syncExchanging.
  ///
  /// In fr, this message translates to:
  /// **'Échange en cours…'**
  String get syncExchanging;

  /// No description provided for @syncSendingBytes.
  ///
  /// In fr, this message translates to:
  /// **'Envoi de {size}…'**
  String syncSendingBytes(String size);

  /// No description provided for @syncReceivingBytes.
  ///
  /// In fr, this message translates to:
  /// **'Réception de {size}…'**
  String syncReceivingBytes(String size);

  /// No description provided for @syncPeerReady.
  ///
  /// In fr, this message translates to:
  /// **'L\'autre téléphone a envoyé ses données'**
  String get syncPeerReady;

  /// No description provided for @syncPeerReadyHelp.
  ///
  /// In fr, this message translates to:
  /// **'Rien n\'a encore changé sur ce téléphone. Examinez ce qui a été envoyé, puis décidez de la fusion.'**
  String get syncPeerReadyHelp;

  /// No description provided for @syncReviewButton.
  ///
  /// In fr, this message translates to:
  /// **'Examiner et fusionner'**
  String get syncReviewButton;

  /// No description provided for @syncDiscardButton.
  ///
  /// In fr, this message translates to:
  /// **'Ignorer cet envoi'**
  String get syncDiscardButton;

  /// No description provided for @syncDonePaired.
  ///
  /// In fr, this message translates to:
  /// **'Appairé. Vous pouvez synchroniser.'**
  String get syncDonePaired;

  /// No description provided for @syncDoneNothingNew.
  ///
  /// In fr, this message translates to:
  /// **'Rien de nouveau à fusionner.'**
  String get syncDoneNothingNew;

  /// No description provided for @syncDoneMerged.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation terminée.'**
  String get syncDoneMerged;

  /// No description provided for @syncTurnOffAction.
  ///
  /// In fr, this message translates to:
  /// **'Désactiver et oublier les appareils appairés'**
  String get syncTurnOffAction;

  /// No description provided for @syncTurnOffTitle.
  ///
  /// In fr, this message translates to:
  /// **'Désactiver la synchronisation d\'appareils ?'**
  String get syncTurnOffTitle;

  /// No description provided for @syncTurnOffBody.
  ///
  /// In fr, this message translates to:
  /// **'Tous les appareils appairés sont oubliés et ce téléphone cesse d\'en attendre. Les fichiers de sauvegarde exportés continuent de fonctionner.'**
  String get syncTurnOffBody;

  /// No description provided for @syncTurnOffConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Désactiver'**
  String get syncTurnOffConfirm;

  /// No description provided for @syncTurnOffDone.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation d\'appareils désactivée'**
  String get syncTurnOffDone;

  /// No description provided for @syncFailedCodeDeclined.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez annulé l\'appairage sur ce téléphone.'**
  String get syncFailedCodeDeclined;

  /// No description provided for @syncFailedPeerRejected.
  ///
  /// In fr, this message translates to:
  /// **'L\'autre téléphone a refusé l\'appairage.'**
  String get syncFailedPeerRejected;

  /// No description provided for @syncFailedAuthentication.
  ///
  /// In fr, this message translates to:
  /// **'L\'appairage n\'a pas été confirmé. Rien n\'a été partagé.'**
  String get syncFailedAuthentication;

  /// No description provided for @syncAuthRemoveAction.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cet appairage'**
  String get syncAuthRemoveAction;

  /// No description provided for @syncAuthRevokedHint.
  ///
  /// In fr, this message translates to:
  /// **'L\'autre appareil ne reconnaît plus cet appairage. Supprimez-le ici, ou appairez-le à nouveau.'**
  String get syncAuthRevokedHint;

  /// No description provided for @syncFailedReplay.
  ///
  /// In fr, this message translates to:
  /// **'Cette session s\'est arrêtée : un message est arrivé deux fois. Recommencez.'**
  String get syncFailedReplay;

  /// No description provided for @syncFailedExpired.
  ///
  /// In fr, this message translates to:
  /// **'La fenêtre d\'appairage s\'est refermée. Recommencez sur les deux téléphones.'**
  String get syncFailedExpired;

  /// No description provided for @syncFailedVersion.
  ///
  /// In fr, this message translates to:
  /// **'L\'autre téléphone ne parle pas la même version de synchronisation. Mettez les deux applications à jour.'**
  String get syncFailedVersion;

  /// No description provided for @syncFailedTooLarge.
  ///
  /// In fr, this message translates to:
  /// **'Trop de données à envoyer d\'un coup. Utilisez un fichier de sauvegarde.'**
  String get syncFailedTooLarge;

  /// No description provided for @syncFailedMalformed.
  ///
  /// In fr, this message translates to:
  /// **'Un message est arrivé sous une forme que cette version ne comprend pas.'**
  String get syncFailedMalformed;

  /// No description provided for @syncFailedInterrupted.
  ///
  /// In fr, this message translates to:
  /// **'La connexion a été coupée pendant le transfert. Rien n\'a été modifié.'**
  String get syncFailedInterrupted;

  /// No description provided for @syncFailedTransport.
  ///
  /// In fr, this message translates to:
  /// **'Le réseau a refusé la connexion. Vérifiez que les deux téléphones sont sur le même Wi-Fi.'**
  String get syncFailedTransport;

  /// No description provided for @syncFailedCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Annulé.'**
  String get syncFailedCancelled;

  /// No description provided for @syncFailedRateLimited.
  ///
  /// In fr, this message translates to:
  /// **'Trop de tentatives d\'appairage. Attendez une minute, puis recommencez sur les deux téléphones.'**
  String get syncFailedRateLimited;

  /// No description provided for @syncFailedEndpointRefused.
  ///
  /// In fr, this message translates to:
  /// **'Ce code n\'est pas sur le même réseau Wi-Fi — repassez le code de l\'autre téléphone.'**
  String get syncFailedEndpointRefused;

  /// No description provided for @syncFailedWindowNonceExpired.
  ///
  /// In fr, this message translates to:
  /// **'Ce code a expiré — repassez le code de l\'autre téléphone.'**
  String get syncFailedWindowNonceExpired;

  /// No description provided for @syncCodeUnverifiedName.
  ///
  /// In fr, this message translates to:
  /// **'Le nom « {name} » a été choisi par cet appareil lui-même — le code, et non le nom, l\'identifie.'**
  String syncCodeUnverifiedName(String name);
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
      <String>['en', 'es', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
