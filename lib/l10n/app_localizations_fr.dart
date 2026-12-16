// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Mamadera';

  @override
  String get navHome => 'Accueil';

  @override
  String get navHistory => 'Historique';

  @override
  String get navMenu => 'Menu';

  @override
  String get routerPageNotFoundTitle => 'Page introuvable';

  @override
  String get routerBackToHome => 'Retour à l\'accueil';

  @override
  String get routerGenericError => 'Une erreur est survenue.';

  @override
  String get homeButtonMiam => 'Nourriture';

  @override
  String get homeButtonSante => 'Santé';

  @override
  String get homeButtonCaca => 'Couche';

  @override
  String get homeButtonDodo => 'Sommeil';

  @override
  String get homeButtonPoids => 'Poids';

  @override
  String get homeButtonTaille => 'Taille';

  @override
  String get homeButtonTemperature => 'Température';

  @override
  String growthValueOutOfRange(Object min, Object max, Object unit) {
    return 'Valeur hors plage : entre $min et $max $unit.';
  }

  @override
  String growthFeedbackSaved(Object value) {
    return 'Mesure enregistrée · $value';
  }

  @override
  String get growthMenuTile => 'Croissance';

  @override
  String get growthScreenTitle => 'Croissance';

  @override
  String get growthSectionTitle => 'Mesures de croissance';

  @override
  String get growthEmptyState => 'Aucune mesure pour l\'instant.';

  @override
  String get growthLatestWeight => 'Dernier poids';

  @override
  String get growthLatestHeight => 'Dernière taille';

  @override
  String get growthLatestTemperature => 'Dernière température';

  @override
  String get growthSheetTitleWeight => 'Nouveau poids';

  @override
  String get growthSheetTitleHeight => 'Nouvelle taille';

  @override
  String get growthSheetTitleTemperature => 'Nouvelle température';

  @override
  String get growthSheetEditTitleWeight => 'Modifier le poids';

  @override
  String get growthSheetEditTitleHeight => 'Modifier la taille';

  @override
  String get growthSheetEditTitleTemperature => 'Modifier la température';

  @override
  String get growthSheetNoteField => 'Note (facultatif)';

  @override
  String get growthSheetSave => 'Enregistrer';

  @override
  String get growthMeasurementUpdated => 'Mesure mise à jour';

  @override
  String get growthMeasurementDeleted => 'Mesure supprimée';

  @override
  String growthMeasurementUpdateError(Object error) {
    return 'Échec de la mise à jour de la mesure : $error';
  }

  @override
  String growthMeasurementDeleteError(Object error) {
    return 'Échec de la suppression de la mesure : $error';
  }

  @override
  String get growthValueUndecryptable => 'Valeur illisible';

  @override
  String feedbackFeedingWithQuantity(Object subtype, Object quantity) {
    return '$subtype · $quantity';
  }

  @override
  String feedbackFeedingWithoutQuantity(Object subtype) {
    return '$subtype';
  }

  @override
  String feedbackSleep(Object duration) {
    return 'Dodo · $duration min';
  }

  @override
  String feedbackPipi(Object color) {
    return '🟡 Pipi$color';
  }

  @override
  String feedbackCaca(Object color) {
    return '🟤 Caca$color';
  }

  @override
  String get feedbackBoth => '🟡🟤 Pipi & Caca';

  @override
  String get historyUpdatedSuccess => 'Événement mis à jour avec succès';

  @override
  String get historyDeletedSuccess => 'Événement supprimé';

  @override
  String historyUpdateError(Object error) {
    return 'Échec de la mise à jour : $error';
  }

  @override
  String historyDeleteError(Object error) {
    return 'Échec de la suppression : $error';
  }

  @override
  String get durationPickerTitle => 'Durée du sommeil';

  @override
  String get cancelButton => 'Annuler';

  @override
  String get confirmButton => 'Confirmer';

  @override
  String get increment => 'Incrémenter';

  @override
  String get decrement => 'Décrémenter';

  @override
  String get saveButton => 'Enregistrer';

  @override
  String durationFormatHoursMinutes(Object hours, Object minutes) {
    return '${hours}h$minutes';
  }

  @override
  String durationFormatMinutes(Object minutes) {
    return '$minutes min';
  }

  @override
  String get healthSubtypeDialogTitle => 'Type de soin';

  @override
  String get healthSubtypeRequiredError =>
      'Veuillez sélectionner un type de soin';

  @override
  String get healthNettoyageYeux => 'Nettoyage des yeux';

  @override
  String get healthNettoyageNombril => 'Nettoyage du nombril';

  @override
  String get healthNettoyageVisage => 'Nettoyage du visage';

  @override
  String get healthNettoyageNez => 'Nettoyage du nez';

  @override
  String get healthVitamineD => 'Vitamine D';

  @override
  String get healthVitamineK => 'Vitamine K';

  @override
  String get reminderVitaminD => 'Vit. D';

  @override
  String get reminderVitaminK => 'Vit. K';

  @override
  String get reminderEyeCleaning => 'Yeux';

  @override
  String get reminderFaceCleaning => 'Visage';

  @override
  String reminderNotificationTitle(Object care) {
    return '$care';
  }

  @override
  String reminderNotificationBody(Object baby, Object care) {
    return '$baby : c\'est l\'heure de $care.';
  }

  @override
  String reminderNotificationBodyNoProfile(Object care) {
    return 'C\'est l\'heure de $care.';
  }

  @override
  String get reminderSettingsTile => 'Choisir les rappels affichés';

  @override
  String get reminderSettingsTitle => 'Rappels';

  @override
  String get reminderSettingsError => 'Échec du chargement des rappels';

  @override
  String get reminderSettingsDescription =>
      'Bandeaux affichés sur l\'accueil tant que le soin n\'a pas été saisi, et — si vous les activez — notifications système. Tout reste sur cet appareil.';

  @override
  String get reminderNotificationsSectionTitle => 'Notifications système';

  @override
  String get reminderNotificationsOptIn => 'Me notifier quand un rappel est dû';

  @override
  String get reminderNotificationsTimeLabel => 'Heure de notification';

  @override
  String reminderHourOwn(Object time) {
    return 'À $time';
  }

  @override
  String reminderHourInherited(Object time) {
    return 'À $time (par défaut)';
  }

  @override
  String get reminderHourPickerTitle => 'Heure de notification de ce rappel';

  @override
  String get reminderHourUseDefault => 'Utiliser l\'heure par défaut';

  @override
  String get reminderHourSectionTitle => 'Heure de notification';

  @override
  String get reminderNotificationsPermissionDenied =>
      'Les notifications sont désactivées dans les réglages du système. Activez-les là-bas pour recevoir les notifications de rappel.';

  @override
  String get reminderFrequencyDaily => 'Tous les jours';

  @override
  String get reminderFrequencyWeekly => 'Chaque semaine';

  @override
  String reminderFrequencyMonthly(Object day) {
    return 'Le $day de chaque mois';
  }

  @override
  String reminderFrequencyEveryNDays(Object days) {
    return 'Tous les $days jours';
  }

  @override
  String reminderFrequencyOneTime(Object date) {
    return 'Une seule fois, le $date';
  }

  @override
  String get reminderFrequencyOneTimeNow => 'Une seule fois, dès que possible';

  @override
  String get reminderSettingsRemovedSectionTitle => 'Supprimés';

  @override
  String get reminderSettingsRemovedDescription =>
      'Un rappel supprimé quitte l\'accueil, cette liste et les notifications. Une touche suffit pour le faire revenir avec tous ses réglages.';

  @override
  String get reminderActionRestore => 'Restaurer';

  @override
  String get reminderActionRemove => 'Supprimer';

  @override
  String get reminderPresetEditTitle => 'Modifier le rappel';

  @override
  String get reminderEndSectionTitle => 'Fin';

  @override
  String get reminderEndNone => 'Sans fin';

  @override
  String get reminderEndOnDate => 'À une date';

  @override
  String get reminderEndAtAge => 'À un âge';

  @override
  String reminderEndAgeValue(Object months) {
    return '$months mois';
  }

  @override
  String get reminderEndYearsLabel => 'Années';

  @override
  String get reminderEndMonthsLabel => 'Mois';

  @override
  String reminderEndUntilDate(Object date) {
    return 'Jusqu\'au $date';
  }

  @override
  String reminderEndAgeResolved(Object months, Object date) {
    return 'Jusqu\'à $months mois — $date';
  }

  @override
  String get reminderEndNeedsBirthdate =>
      'La date de naissance est nécessaire pour terminer un rappel à un âge.';

  @override
  String get reminderEndAlreadyPast =>
      'Ce jour est déjà passé : le rappel s\'arrête tout de suite.';

  @override
  String get reminderFrequencyOnceChoice => 'Une fois';

  @override
  String get reminderFrequencyReset => 'Revenir au rythme par défaut';

  @override
  String get reminderLabelReset => 'Revenir au nom par défaut';

  @override
  String get reminderOneTimeNeedsDate =>
      'Choisissez le jour où cela doit arriver.';

  @override
  String get reminderCustomSectionTitle => 'Rappels personnalisés';

  @override
  String get reminderCustomSectionDescription =>
      'Un rappel s\'efface de l\'accueil dès que vous enregistrez le soin associé.';

  @override
  String get reminderCustomAdd => 'Ajouter un rappel';

  @override
  String get reminderCustomEmpty =>
      'Aucun rappel personnalisé pour l\'instant.';

  @override
  String get reminderCustomSheetAdd => 'Nouveau rappel';

  @override
  String get reminderCustomSheetEdit => 'Modifier le rappel';

  @override
  String get reminderCustomLabelField => 'Nom du rappel';

  @override
  String get reminderCustomLabelRequired => 'Donnez un nom au rappel';

  @override
  String get reminderCustomCareField => 'Soin associé';

  @override
  String get reminderCustomCareNone => 'Aucun soin';

  @override
  String get reminderCustomCareNoneHint =>
      'S\'efface quand vous le marquez fait.';

  @override
  String get reminderCustomFrequencyField => 'Fréquence';

  @override
  String get reminderCustomIntervalField => 'Intervalle en jours';

  @override
  String get reminderCustomIntervalRequired =>
      'Indiquez un nombre de jours, de 1 à 365';

  @override
  String get reminderFrequencyMonthlyBirth =>
      'Le jour de naissance, chaque mois';

  @override
  String get reminderCustomDeleteConfirm => 'Supprimer ce rappel ?';

  @override
  String get reminderCustomDeleteWarning =>
      'Le rappel disparaît de l\'accueil. Les événements déjà enregistrés sont conservés.';

  @override
  String get reminderCustomSaveError =>
      'Le rappel n\'a pas pu être enregistré. Réessayez.';

  @override
  String get reminderCustomAdded => 'Rappel ajouté';

  @override
  String get reminderCustomUpdated => 'Rappel mis à jour';

  @override
  String get reminderCustomDeleteError =>
      'Le rappel n\'a pas pu être supprimé. Réessayez.';

  @override
  String get reminderListTitle => 'Rappels à faire';

  @override
  String reminderListTitleFor(Object name) {
    return 'Rappels de $name à faire';
  }

  @override
  String get reminderListEmpty => 'Rien à faire pour l\'instant.';

  @override
  String get reminderMarkDone => 'Marquer comme fait';

  @override
  String get reminderDismiss => 'Ignorer ce rappel';

  @override
  String reminderLastDone(Object date) {
    return 'Dernière fois: $date';
  }

  @override
  String get reminderNeverDone => 'Jamais fait';

  @override
  String get yesterday => 'Hier';

  @override
  String get daysAgo => ' jours';

  @override
  String get lastTracked => 'Dernière activité: ';

  @override
  String get wasteDialogTitle => 'Type de selle';

  @override
  String get pipiColorSectionTitle => 'Couleur du pipi';

  @override
  String get cacaColorSectionTitle => 'Couleur du caca';

  @override
  String get wasteTypePipi => '🟡 Pipi';

  @override
  String get wasteTypeCaca => '🟤 Caca';

  @override
  String get wasteTypeLesDeux => '🟡🟤 Les deux';

  @override
  String get pipiColorIncolore => 'Incolore';

  @override
  String get pipiColorJauneClair => 'Jaune clair';

  @override
  String get pipiColorJauneFonce => 'Jaune foncé';

  @override
  String get pipiColorRoseUrates => 'Rose/Orange (urates)';

  @override
  String get cacaColorMeconium => 'Mécônium';

  @override
  String get cacaColorVertOlive => 'Vert olive';

  @override
  String get cacaColorJauneMoutarde => 'Jaune moutarde';

  @override
  String get cacaColorJauneClair => 'Jaune clair';

  @override
  String get stoolTextureSectionTitle => 'Texture du caca';

  @override
  String get stoolTextureAqueuse => 'Aqueuse';

  @override
  String get stoolTextureGrumeleuse => 'Grumeleuse';

  @override
  String get stoolTexturePateuse => 'Pâteuse';

  @override
  String get stoolTextureMoulee => 'Moulée';

  @override
  String get stoolTextureDure => 'Dure';

  @override
  String get historyTitle => 'Historique';

  @override
  String get filterAll => 'Tous';

  @override
  String get filterMiam => 'Nourriture';

  @override
  String get filterDodo => 'Sommeil';

  @override
  String get filterCaca => 'Couche';

  @override
  String get filterSante => 'Santé';

  @override
  String get filterMeasurements => 'Mesures';

  @override
  String get noEvents => 'Aucun événement';

  @override
  String errorMessage(Object error) {
    return 'Erreur: $error';
  }

  @override
  String get typeLabelMiam => 'Nourriture';

  @override
  String get typeLabelSommeil => 'Sommeil';

  @override
  String get typeLabelPipi => 'Pipi';

  @override
  String get typeLabelCaca => 'Caca';

  @override
  String get typeLabelPipiEtCaca => 'Pipi & Caca';

  @override
  String durationPrefix(Object minutes) {
    return 'Durée: $minutes min';
  }

  @override
  String quantityPrefix(Object quantity, Object unit) {
    return 'Quantité : $quantity $unit';
  }

  @override
  String get editQuantitySectionTitle => 'Quantité';

  @override
  String get quantityPickerTitle => 'Quantité';

  @override
  String get feedingQuantityLabel => 'Quantité';

  @override
  String get feedingQuantityHint => 'Sélectionner la quantité';

  @override
  String get feedingDialogTitle => 'Suivre l\'Alimentation';

  @override
  String get feedingSubtypeLabel => 'Type d\'Alimentation';

  @override
  String get feedingSubtypeNatural => 'Lait Maternel';

  @override
  String get feedingSubtypeArtificial => 'Lait Artificiel';

  @override
  String get feedingSolid => 'Solide';

  @override
  String feedingValueOutOfRange(Object min, Object max, Object unit) {
    return 'Valeur hors plage : entre $min et $max $unit.';
  }

  @override
  String get feedingUnitLabel => 'Unité';

  @override
  String get feedingUnitMl => 'Millilitres';

  @override
  String get feedingUnitMin => 'Minutes';

  @override
  String get feedingUnitReset =>
      'Unité modifiée : la quantité a été remise à 0.';

  @override
  String get editDialogTitle => 'Modifier l\'événement';

  @override
  String get eventDateSectionTitle => 'Date et heure';

  @override
  String get editDurationSectionTitle => 'Durée';

  @override
  String get editTypeSectionTitle => 'Type';

  @override
  String get editPipiColorSectionTitle => 'Couleur du pipi';

  @override
  String get editCacaColorSectionTitle => 'Couleur du caca';

  @override
  String get editNotesLabel => 'Notes';

  @override
  String get editNotesHint => 'Ajouter une note...';

  @override
  String get minutesHintText => 'Minutes';

  @override
  String get minuteSuffix => 'min';

  @override
  String get gramSuffix => 'g';

  @override
  String get millilitreSuffix => 'ml';

  @override
  String get deleteDialogTitle => 'Supprimer l\'événement';

  @override
  String get deleteDialogContent =>
      'Voulez-vous vraiment supprimer cet événement ? Cette action est irréversible.';

  @override
  String get deleteButton => 'Supprimer';

  @override
  String get menuTitle => 'Menu';

  @override
  String get settingsBodyText => 'Paramètres';

  @override
  String get languageSectionTitle => 'Langue';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageSpanish => 'Español';

  @override
  String get themeSectionTitle => 'Thème';

  @override
  String get themeSystem => 'Système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get languageChanged => 'Langue changée';

  @override
  String get themeChanged => 'Thème mis à jour';

  @override
  String get dangerZoneTitle => 'Zone de danger';

  @override
  String get resetDatabaseButton => 'Réinitialiser la base de données';

  @override
  String get resetDatabaseConfirm => 'Réinitialiser la base de données ?';

  @override
  String get resetDatabaseWarningDetail =>
      'Cette action supprimera définitivement tous les profils bébé, événements trackés et paramètres de rappels. Seules vos préférences de langue et thème seront conservées.';

  @override
  String get resetDatabaseSuccess =>
      'Base de données réinitialisée. Une nouvelle base a été créée.';

  @override
  String resetDatabaseError(Object error) {
    return 'Échec de la réinitialisation : $error';
  }

  @override
  String get cancel => 'Annuler';

  @override
  String get closeButton => 'Fermer';

  @override
  String get exportDataTitle => 'Exporter mes données';

  @override
  String get exportDataDescription => 'Sauvegarde JSON de toutes vos données';

  @override
  String get exportDataConfirm => 'Exporter';

  @override
  String get exportDataWarning =>
      'Ce fichier contiendra toutes vos données, y compris les notes de santé en texte lisible. Vous choisissez où l\'enregistrer : rien n\'est envoyé automatiquement.';

  @override
  String get exportDataSuccess => 'Export terminé';

  @override
  String get exportDataError => 'L\'export a échoué';

  @override
  String get exportDataEmpty => 'Aucune donnée à exporter';

  @override
  String get importDataTitle => 'Restaurer depuis une sauvegarde';

  @override
  String get importDataDescription =>
      'Restaurez toutes vos données depuis un fichier JSON que vous avez exporté';

  @override
  String get importDataConfirm => 'Choisir un fichier…';

  @override
  String get importDataWarning =>
      'Cette action supprimera définitivement toutes les données actuellement sur cet appareil et les remplacera par le contenu du fichier. Choisissez le fichier que vous avez exporté.';

  @override
  String importDataSummary(int profiles, int events, int reminders) {
    return 'Ce fichier contient $profiles profil(s) bébé, $events événement(s) et $reminders rappel(s) personnalisé(s). Restaurer effacera toutes les données actuelles de cet appareil.';
  }

  @override
  String get importDataNoProfile =>
      'Attention : ce fichier ne contient aucun profil bébé. Les événements seront restaurés mais rattachés à aucun bébé, et il faudra créer un profil pour les voir.';

  @override
  String get importDataProceed => 'Restaurer';

  @override
  String importDataSuccess(int profiles, int events) {
    return 'Restauration terminée : $profiles profil(s) et $events événement(s)';
  }

  @override
  String get importDataErrorInvalidFile =>
      'Fichier non reconnu : ce n\'est pas une sauvegarde Mamadera valide.';

  @override
  String get importDataErrorNotMamadera =>
      'Ce fichier n\'a pas été créé par Mamadera.';

  @override
  String get importDataErrorNewerVersion =>
      'Ce fichier a été créé par une version plus récente de l\'application. Mettez à jour Mamadera avant de le restaurer.';

  @override
  String get importDataErrorNewerSchema =>
      'Ce fichier contient des données plus récentes que cette version de l\'application. Mettez à jour Mamadera avant de le restaurer.';

  @override
  String get importDataErrorEmpty =>
      'Ce fichier ne contient aucune donnée à restaurer.';

  @override
  String get importDataErrorUnreadable =>
      'Impossible de lire le fichier choisi.';

  @override
  String get importDataErrorFailed =>
      'Échec de la restauration. Vos données actuelles sont intactes.';

  @override
  String get importModeTitle => 'Que faire avec ce fichier ?';

  @override
  String get importModeMerge => 'Fusionner avec les données de ce téléphone';

  @override
  String get importModeRestore => 'Remplacer les données de ce téléphone';

  @override
  String get importModeMergeHelp =>
      'Les deux historiques se rejoignent : sur chaque ligne, la plus récente gagne, une suppression se propage, et aucun bébé du fichier ne devient actif ici.';

  @override
  String get importModeRestoreHelp =>
      'Les données actuelles de ce téléphone sont effacées d\'abord. Le fichier devient la seule source de données.';

  @override
  String get importMappingTitle => 'Qui est qui ?';

  @override
  String importMappingQuestion(String babyName) {
    return '$babyName (du fichier) — c\'est qui ici ?';
  }

  @override
  String get importMappingActiveTag => '· actif';

  @override
  String get importMappingNewBaby => 'Nouveau bébé';

  @override
  String get importMappingApply => 'Lancer la fusion';

  @override
  String get importMergeResultTitle => 'Fusion terminée';

  @override
  String importMergeResult(int rows, int profiles) {
    return '$rows ligne(s) écrite(s), $profiles profil(s) du fichier.';
  }

  @override
  String get importMergeLegacyNote =>
      'Ce fichier est antérieur à la synchronisation : ses lignes n\'ont pas d\'identité commune. Envoyez-lui un export de ce téléphone, une fois, pour que les deux téléphones se reconnaissent la prochaine fois.';

  @override
  String get babyProfilesSectionTitle => 'Bébés';

  @override
  String get babyProfilesEmpty => 'Aucun profil bébé';

  @override
  String get babyProfilesError => 'Échec du chargement des profils';

  @override
  String get addBaby => 'Ajouter un bébé';

  @override
  String get editProfile => 'Modifier le profil';

  @override
  String get babyName => 'Nom du bébé';

  @override
  String get birthDate => 'Date de naissance';

  @override
  String get update => 'Modifier';

  @override
  String get activate => 'Activer';

  @override
  String get edit => 'Modifier';

  @override
  String get babyAddedSuccess => 'Profil bébé ajouté avec succès';

  @override
  String get babyAddError => 'Échec de l\'ajout du profil bébé';

  @override
  String get babyUpdatedSuccess => 'Profil bébé modifié avec succès';

  @override
  String get babyUpdateError => 'Échec de la modification du profil bébé';

  @override
  String get babyDeletedSuccess => 'Profil bébé supprimé';

  @override
  String get babyDeleteError => 'Échec de la suppression du profil bébé';

  @override
  String babyAddedWithName(Object name) {
    return '\'$name\' ajouté';
  }

  @override
  String babyUpdatedWithName(Object name) {
    return '\'$name\' modifié';
  }

  @override
  String babyDeletedWithName(Object name) {
    return '\'$name\' supprimé';
  }

  @override
  String get deleteBabyConfirm => 'Supprimer le profil bébé ?';

  @override
  String deleteBabyWarning(Object formatName) {
    return 'Voulez-vous vraiment supprimer \'$formatName\' ?';
  }

  @override
  String get deleteBabyDataWarning =>
      'Tous les événements trackés pour ce bébé seront également supprimés.';

  @override
  String get delete => 'Supprimer';

  @override
  String get dayOld => 'jour';

  @override
  String get daysOld => 'jours';

  @override
  String get monthOld => 'mois';

  @override
  String get monthsOld => 'mois';

  @override
  String get yearOld => 'an';

  @override
  String get yearsOld => 'ans';

  @override
  String get onboardingWelcome => 'Bienvenue sur Mamadera !';

  @override
  String get onboardingSubtitle =>
      'Créez le premier profil bébé pour commencer.';

  @override
  String get onboardingNameHint => 'Nom du bébé';

  @override
  String get onboardingSuccess => 'Profil bébé créé !';

  @override
  String get onboardingError => 'Échec de la création du profil bébé';

  @override
  String babyNameAlreadyExists(Object name) {
    return 'Un bébé nommé « $name » existe déjà.';
  }

  @override
  String get termsTitle => 'Conditions Générales';

  @override
  String get termsAcceptButton => 'J\'accepte';

  @override
  String get termsLoadingError =>
      'Échec du chargement des conditions. Veuillez réessayer.';

  @override
  String get patchNotesTitle => 'Nouvelles Fonctionnalités';

  @override
  String get patchNotesUnavailable => 'Aucune note de version disponible';

  @override
  String get patchNotesClose => 'Fermer';

  @override
  String get patchNotesDontShowAgain => 'Ne plus afficher';

  @override
  String get patchNotesWhatChanged => 'Ce qui a changé';

  @override
  String get patchNotesReleaseDate => 'Date de publication';

  @override
  String get patchNotesSkipCreateLater => 'Plutard - Créer un profil bébé';

  @override
  String get supportSectionTitle => 'Support';

  @override
  String get feedbackButtonTitle => 'Signaler un bug ou proposer une idée';

  @override
  String get feedbackTitle => 'Feedback';

  @override
  String get feedbackTypeBug => 'Bug';

  @override
  String get feedbackTypeError => 'Idée';

  @override
  String get feedbackTypeLabel => 'Type';

  @override
  String get feedbackTitleLabel => 'Titre';

  @override
  String get feedbackTitleHint => 'Résumé court du problème ou de l\'idée';

  @override
  String get feedbackDescriptionLabel => 'Description';

  @override
  String get feedbackDescriptionHint =>
      'Décrivez le bug ou votre suggestion en détail…';

  @override
  String get feedbackSubmitGitHub => 'Soumettre via GitHub';

  @override
  String get feedbackSubmitEmail => 'Soumettre par email';

  @override
  String get feedbackValidationTitle => 'Le titre est requis';

  @override
  String get feedbackValidationDescription => 'La description est requise';

  @override
  String get feedbackLaunchError =>
      'Impossible d\'ouvrir l\'application cible.';

  @override
  String get feedbackGitHubHint =>
      'Nécessite un compte GitHub. Si vous n\'êtes pas connecté, on vous le demandera.';

  @override
  String get aboutSectionTitle => 'À propos';

  @override
  String get aboutButtonTitle => 'Informations et crédits';

  @override
  String get aboutTitle => 'À propos de Mamadera';

  @override
  String get aboutVersionLabel => 'Version';

  @override
  String get aboutDescription =>
      'Application de suivi nouveau-née respectueuse de votre vie privée — sans télémétrie, sans cloud, vos données restent sur votre appareil.';

  @override
  String get aboutAttributionsSectionTitle => 'Crédits et attributions';

  @override
  String get aboutFlaticonCredit =>
      'Icône splash fournie par Flaticon (Magnific)';

  @override
  String get aboutLicenseLabel =>
      'Licence MIT — Code open source disponible sur GitHub';

  @override
  String get close => 'Fermer';

  @override
  String get menuTileSync => 'Synchroniser les appareils';

  @override
  String get menuTileSyncHelp => 'Relier un téléphone de votre réseau Wi-Fi';

  @override
  String get syncScreenTitle => 'Synchroniser les appareils';

  @override
  String get syncStorageUnavailable =>
      'Les appareils appairés n\'ont pas pu être lus dans l\'espace sécurisé de ce téléphone. Rien n\'a été partagé.';

  @override
  String get syncConsentTitle => 'Synchronisation par réseau local';

  @override
  String get syncConsentLead =>
      'Cette fonction relie un autre téléphone à celui-ci, sur votre propre Wi-Fi, pour que vous partagiez les données d\'un même bébé sans rien téléverser.';

  @override
  String get syncConsentPointNetwork =>
      'Seuls les téléphones d\'un même réseau local — votre Wi-Fi domestique — peuvent se voir. Rien ne passe par un serveur, puisqu\'il n\'y a pas de serveur.';

  @override
  String get syncConsentPointEncrypted =>
      'Tout ce qui est envoyé est chiffré avec une clé créée pendant l\'appairage, et cette clé ne quitte jamais les deux téléphones.';

  @override
  String get syncConsentPointManual =>
      'Rien ne se fait tout seul. Aucun téléphone n\'écoute, ne se signale ni n\'envoie tant que vous n\'avez pas appuyé sur un bouton de cet écran.';

  @override
  String get syncConsentPointCode =>
      'Pendant l\'appairage, les deux téléphones affichent un code à six chiffres. Ne continuez que s\'ils sont identiques : c\'est ce qui empêche le téléphone d\'un tiers de se glisser entre vous.';

  @override
  String get syncConsentPointReview =>
      'Une synchronisation ne réécrit jamais vos données toute seule. Ce que l\'autre téléphone a envoyé vous est d\'abord montré, et vous choisissez ce que vous fusionnez.';

  @override
  String get syncConsentPointOff =>
      'Désactiver oublie aussitôt tous les appareils appairés. La clé détenue par l\'autre téléphone cesse de fonctionner.';

  @override
  String get syncConsentEnable => 'Activer la synchronisation d\'appareils';

  @override
  String get syncEnabledToast => 'Synchronisation d\'appareils activée';

  @override
  String get syncThisDeviceTitle => 'Ce téléphone';

  @override
  String get syncThisDeviceDescription =>
      'Le nom que l\'autre téléphone voit pendant l\'appairage. Donnez des noms différents aux deux téléphones.';

  @override
  String syncThisDeviceHelp(String id) {
    return 'Identifiant d\'appareil $id';
  }

  @override
  String get syncRenameAction => 'Renommer';

  @override
  String get syncRenameTitle => 'Nommer ce téléphone';

  @override
  String get syncRenameHint => 'p. ex. Téléphone de papa';

  @override
  String get syncRenameConfirm => 'Enregistrer';

  @override
  String get syncPairedTitle => 'Appareils appairés';

  @override
  String get syncPairedDescription =>
      'Chacun de ces appareils détient une clé que ces deux téléphones seuls possèdent.';

  @override
  String get syncPairedEmpty => 'Aucun appareil appairé pour l\'instant.';

  @override
  String get syncPeerNeverSynced => 'Appairé, jamais synchronisé';

  @override
  String syncPeerLastSynced(String time) {
    return 'Dernière synchronisation $time';
  }

  @override
  String syncTimestamp(String date, String time) {
    return '$date à $time';
  }

  @override
  String get syncPeerSync => 'Synchroniser';

  @override
  String get syncAutoTitle => 'Synchronisation automatique';

  @override
  String get syncAutoSubtitle =>
      'Échange automatique des données tant que les deux téléphones sont en usage, sur le même réseau Wi-Fi. Jamais en arrière-plan ; chaque fusion attend toujours votre confirmation.';

  @override
  String get syncPeerRevoke => 'Oublier cet appareil';

  @override
  String syncPeerRevokeTitle(String label) {
    return 'Oublier $label ?';
  }

  @override
  String get syncPeerRevokeBody =>
      'Les deux téléphones ne pourront plus se synchroniser. Rien n\'est effacé ici ni là-bas — seulement la clé qui vous permettait de communiquer.';

  @override
  String get syncPeerRevokeConfirm => 'Oublier';

  @override
  String get syncPeerRevokeDone => 'Appareil oublié';

  @override
  String get syncPeerUnreachable =>
      'L\'autre appareil ne répond pas — appairez-le à nouveau ou supprimez-le.';

  @override
  String get syncPairNewTitle => 'Appairer un nouvel appareil';

  @override
  String get syncPairNewDescription =>
      'Les deux téléphones doivent être sur cet écran, sur le même Wi-Fi.';

  @override
  String get syncPairInstruction =>
      'Sur l\'autre téléphone, choisissez l\'inverse de ce que vous choisissez ici : l\'un attend, l\'autre cherche.';

  @override
  String get syncPairWait => 'Attendre l\'autre téléphone';

  @override
  String get syncPairSearch => 'Rechercher sur le réseau';

  @override
  String get syncPairRescan => 'Rechercher à nouveau';

  @override
  String get syncPairWithThisDevice => 'Appairer';

  @override
  String get syncScanButton => 'Scanner le code de l\'autre téléphone';

  @override
  String get syncScanConsentTitle => 'Accès caméra pour scanner le code';

  @override
  String get syncScanConsentBody =>
      'Mamadera ouvre votre caméra une fois, pour lire le code de l\'autre téléphone. La photo reste sur ce téléphone : elle est décodée ici, et n\'est jamais enregistrée ni envoyée.';

  @override
  String get syncScanConsentContinue => 'Ouvrir la caméra';

  @override
  String get syncScanCameraDenied =>
      'Mamadera n\'a pas pu ouvrir la caméra. Vérifiez l\'accès caméra de Mamadera dans les réglages de votre téléphone, puis scannez à nouveau.';

  @override
  String get syncScanNotMamadera => 'Ce n\'est pas un code Mamadera.';

  @override
  String get syncScanRescan => 'Repasser le code';

  @override
  String get syncScanCompareAddress =>
      'Vérifiez cette adresse avec celle affichée sur l\'écran de l\'autre téléphone avant de continuer — c\'est ainsi que vous savez que vous atteignez le bon appareil.';

  @override
  String get syncScanConnect => 'Se connecter à cet appareil';

  @override
  String get syncQrNoAddress =>
      'Ce téléphone n\'a pas d\'adresse de réseau local à mettre dans le code. Connectez-le à un réseau et relancez l\'appairage.';

  @override
  String get syncQrPickAddress =>
      'Ce téléphone a plusieurs adresses locales. Choisissez celle à laquelle l\'autre téléphone est :';

  @override
  String syncPeerAddress(String host, int port) {
    return '$host, port $port';
  }

  @override
  String get syncNoPeersFound =>
      'Aucun Mamadera trouvé sur ce réseau. Ouvrez cet écran sur les deux téléphones et vérifiez qu\'ils sont sur le même Wi-Fi.';

  @override
  String get syncUnknownDevice => 'l\'autre téléphone';

  @override
  String syncCodeQuestion(String peer) {
    return 'Sur $peer, le code est-il le même ?';
  }

  @override
  String get syncCodeHelp =>
      'Vérifiez sur l\'écran de l\'autre téléphone. Si les codes diffèrent, annulez des deux côtés — ne continuez pas.';

  @override
  String get syncCodeMatch => 'Les codes sont identiques';

  @override
  String get syncCodeNoMatch => 'Ils sont différents';

  @override
  String get syncConnecting => 'Connexion…';

  @override
  String get syncWaitingForPeer => 'En attente de l\'autre téléphone…';

  @override
  String get syncExchanging => 'Échange en cours…';

  @override
  String syncSendingBytes(String size) {
    return 'Envoi de $size…';
  }

  @override
  String syncReceivingBytes(String size) {
    return 'Réception de $size…';
  }

  @override
  String get syncPeerReady => 'L\'autre téléphone a envoyé ses données';

  @override
  String get syncPeerReadyHelp =>
      'Rien n\'a encore changé sur ce téléphone. Examinez ce qui a été envoyé, puis décidez de la fusion.';

  @override
  String get syncReviewButton => 'Examiner et fusionner';

  @override
  String get syncDiscardButton => 'Ignorer cet envoi';

  @override
  String get syncDonePaired => 'Appairé. Vous pouvez synchroniser.';

  @override
  String get syncDoneNothingNew => 'Rien de nouveau à fusionner.';

  @override
  String get syncDoneMerged => 'Synchronisation terminée.';

  @override
  String get syncTurnOffAction =>
      'Désactiver et oublier les appareils appairés';

  @override
  String get syncTurnOffTitle => 'Désactiver la synchronisation d\'appareils ?';

  @override
  String get syncTurnOffBody =>
      'Tous les appareils appairés sont oubliés et ce téléphone cesse d\'en attendre. Les fichiers de sauvegarde exportés continuent de fonctionner.';

  @override
  String get syncTurnOffConfirm => 'Désactiver';

  @override
  String get syncTurnOffDone => 'Synchronisation d\'appareils désactivée';

  @override
  String get syncFailedCodeDeclined =>
      'Vous avez annulé l\'appairage sur ce téléphone.';

  @override
  String get syncFailedPeerRejected =>
      'L\'autre téléphone a refusé l\'appairage.';

  @override
  String get syncFailedAuthentication =>
      'L\'appairage n\'a pas été confirmé. Rien n\'a été partagé.';

  @override
  String get syncAuthRemoveAction => 'Supprimer cet appairage';

  @override
  String get syncAuthRevokedHint =>
      'L\'autre appareil ne reconnaît plus cet appairage. Supprimez-le ici, ou appairez-le à nouveau.';

  @override
  String get syncFailedReplay =>
      'Cette session s\'est arrêtée : un message est arrivé deux fois. Recommencez.';

  @override
  String get syncFailedExpired =>
      'La fenêtre d\'appairage s\'est refermée. Recommencez sur les deux téléphones.';

  @override
  String get syncFailedVersion =>
      'L\'autre téléphone ne parle pas la même version de synchronisation. Mettez les deux applications à jour.';

  @override
  String get syncFailedTooLarge =>
      'Trop de données à envoyer d\'un coup. Utilisez un fichier de sauvegarde.';

  @override
  String get syncFailedMalformed =>
      'Un message est arrivé sous une forme que cette version ne comprend pas.';

  @override
  String get syncFailedInterrupted =>
      'La connexion a été coupée pendant le transfert. Rien n\'a été modifié.';

  @override
  String get syncFailedTransport =>
      'Le réseau a refusé la connexion. Vérifiez que les deux téléphones sont sur le même Wi-Fi.';

  @override
  String get syncFailedCancelled => 'Annulé.';

  @override
  String get syncFailedRateLimited =>
      'Trop de tentatives d\'appairage. Attendez une minute, puis recommencez sur les deux téléphones.';

  @override
  String get syncFailedEndpointRefused =>
      'Ce code n\'est pas sur le même réseau Wi-Fi — repassez le code de l\'autre téléphone.';

  @override
  String get syncFailedWindowNonceExpired =>
      'Ce code a expiré — repassez le code de l\'autre téléphone.';

  @override
  String syncCodeUnverifiedName(String name) {
    return 'Le nom « $name » a été choisi par cet appareil lui-même — le code, et non le nom, l\'identifie.';
  }
}
