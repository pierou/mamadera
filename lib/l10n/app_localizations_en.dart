// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Mamadera';

  @override
  String get navHome => 'Home';

  @override
  String get navHistory => 'History';

  @override
  String get navMenu => 'Menu';

  @override
  String get routerPageNotFoundTitle => 'Page not found';

  @override
  String get routerBackToHome => 'Back to home';

  @override
  String get routerGenericError => 'An unexpected error occurred.';

  @override
  String get homeButtonMiam => 'Feeding';

  @override
  String get homeButtonSante => 'Health';

  @override
  String get homeButtonCaca => 'Diaper';

  @override
  String get homeButtonDodo => 'Sleep';

  @override
  String get homeButtonPoids => 'Weight';

  @override
  String get homeButtonTaille => 'Height';

  @override
  String get homeButtonTemperature => 'Temperature';

  @override
  String growthValueOutOfRange(Object min, Object max, Object unit) {
    return 'Out of range: between $min and $max $unit.';
  }

  @override
  String growthFeedbackSaved(Object value) {
    return 'Measurement saved · $value';
  }

  @override
  String get growthMenuTile => 'Growth';

  @override
  String get growthScreenTitle => 'Growth';

  @override
  String get growthSectionTitle => 'Growth measurements';

  @override
  String get growthEmptyState => 'No measurements yet.';

  @override
  String get growthLatestWeight => 'Latest weight';

  @override
  String get growthLatestHeight => 'Latest height';

  @override
  String get growthLatestTemperature => 'Latest temperature';

  @override
  String get growthSheetTitleWeight => 'New weight';

  @override
  String get growthSheetTitleHeight => 'New height';

  @override
  String get growthSheetTitleTemperature => 'New temperature';

  @override
  String get growthSheetEditTitleWeight => 'Edit weight';

  @override
  String get growthSheetEditTitleHeight => 'Edit height';

  @override
  String get growthSheetEditTitleTemperature => 'Edit temperature';

  @override
  String get growthSheetNoteField => 'Note (optional)';

  @override
  String get growthSheetSave => 'Save';

  @override
  String get growthMeasurementUpdated => 'Measurement updated';

  @override
  String get growthMeasurementDeleted => 'Measurement deleted';

  @override
  String growthMeasurementUpdateError(Object error) {
    return 'Failed to update the measurement: $error';
  }

  @override
  String growthMeasurementDeleteError(Object error) {
    return 'Failed to delete the measurement: $error';
  }

  @override
  String get growthValueUndecryptable => 'Value unreadable';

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
    return 'Sleep · $duration min';
  }

  @override
  String feedbackPipi(Object color) {
    return '🟡 Pee$color';
  }

  @override
  String feedbackCaca(Object color) {
    return '🟤 Poop$color';
  }

  @override
  String get feedbackBoth => '🟡🟤 Pee & Poop';

  @override
  String get historyUpdatedSuccess => 'Event updated successfully';

  @override
  String get historyDeletedSuccess => 'Event deleted';

  @override
  String historyUpdateError(Object error) {
    return 'Failed to update event: $error';
  }

  @override
  String historyDeleteError(Object error) {
    return 'Failed to delete event: $error';
  }

  @override
  String get durationPickerTitle => 'Sleep Duration';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get confirmButton => 'Confirm';

  @override
  String get increment => 'Increase';

  @override
  String get decrement => 'Decrease';

  @override
  String get saveButton => 'Save';

  @override
  String durationFormatHoursMinutes(Object hours, Object minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String durationFormatMinutes(Object minutes) {
    return '$minutes min';
  }

  @override
  String get healthSubtypeDialogTitle => 'Care Type';

  @override
  String get healthSubtypeRequiredError => 'Please select a care type';

  @override
  String get healthNettoyageYeux => 'Eye Cleaning';

  @override
  String get healthNettoyageNombril => 'Navel Care';

  @override
  String get healthNettoyageVisage => 'Face Cleaning';

  @override
  String get healthNettoyageNez => 'Nose Cleaning';

  @override
  String get healthVitamineD => 'Vitamin D';

  @override
  String get healthVitamineK => 'Vitamin K';

  @override
  String get reminderVitaminD => 'Vit. D';

  @override
  String get reminderVitaminK => 'Vit. K';

  @override
  String get reminderEyeCleaning => 'Eyes';

  @override
  String get reminderFaceCleaning => 'Face';

  @override
  String reminderNotificationTitle(Object care) {
    return '$care';
  }

  @override
  String reminderNotificationBody(Object baby, Object care) {
    return '$baby: time for $care.';
  }

  @override
  String reminderNotificationBodyNoProfile(Object care) {
    return 'Time for $care.';
  }

  @override
  String get reminderSettingsTile => 'Choose which reminders to show';

  @override
  String get reminderSettingsTitle => 'Reminders';

  @override
  String get reminderSettingsError => 'Failed to load reminders';

  @override
  String get reminderSettingsDescription =>
      'Banners shown on the home screen until the care has been logged, and — if you turn them on — system notifications. Everything stays on this device.';

  @override
  String get reminderNotificationsSectionTitle => 'System notifications';

  @override
  String get reminderNotificationsOptIn => 'Notify me when a reminder is due';

  @override
  String get reminderNotificationsTimeLabel => 'Notification time';

  @override
  String reminderHourOwn(Object time) {
    return 'At $time';
  }

  @override
  String reminderHourInherited(Object time) {
    return 'At $time (default)';
  }

  @override
  String get reminderHourPickerTitle => 'Notification time for this reminder';

  @override
  String get reminderHourUseDefault => 'Use the default time';

  @override
  String get reminderHourSectionTitle => 'Notification time';

  @override
  String get reminderNotificationsPermissionDenied =>
      'Notifications are currently disabled in the system settings. Turn them on there to receive reminder notifications.';

  @override
  String get reminderFrequencyDaily => 'Every day';

  @override
  String get reminderFrequencyWeekly => 'Every week';

  @override
  String reminderFrequencyMonthly(Object day) {
    return 'On day $day of each month';
  }

  @override
  String reminderFrequencyEveryNDays(Object days) {
    return 'Every $days days';
  }

  @override
  String reminderFrequencyOneTime(Object date) {
    return 'Once, on $date';
  }

  @override
  String get reminderFrequencyOneTimeNow => 'Once, right away';

  @override
  String get reminderSettingsRemovedSectionTitle => 'Removed';

  @override
  String get reminderSettingsRemovedDescription =>
      'A removed reminder leaves Home, this list and the notifications. One tap brings it back with everything you had set.';

  @override
  String get reminderActionRestore => 'Restore';

  @override
  String get reminderActionRemove => 'Remove';

  @override
  String get reminderPresetEditTitle => 'Edit reminder';

  @override
  String get reminderEndSectionTitle => 'End';

  @override
  String get reminderEndNone => 'No end';

  @override
  String get reminderEndOnDate => 'On a date';

  @override
  String get reminderEndAtAge => 'At an age';

  @override
  String reminderEndAgeValue(Object months) {
    return '$months months';
  }

  @override
  String get reminderEndYearsLabel => 'Years';

  @override
  String get reminderEndMonthsLabel => 'Months';

  @override
  String reminderEndUntilDate(Object date) {
    return 'Until $date';
  }

  @override
  String reminderEndAgeResolved(Object months, Object date) {
    return 'Until $months months — $date';
  }

  @override
  String get reminderEndNeedsBirthdate =>
      'A birth date is needed to end a reminder at an age.';

  @override
  String get reminderEndAlreadyPast =>
      'That day has already passed: the reminder stops right away.';

  @override
  String get reminderFrequencyOnceChoice => 'Once';

  @override
  String get reminderFrequencyReset => 'Back to the default rhythm';

  @override
  String get reminderLabelReset => 'Back to the default name';

  @override
  String get reminderOneTimeNeedsDate => 'Choose the day it happens on.';

  @override
  String get reminderCustomSectionTitle => 'Custom reminders';

  @override
  String get reminderCustomSectionDescription =>
      'A reminder leaves Home as soon as you log the linked care.';

  @override
  String get reminderCustomAdd => 'Add a reminder';

  @override
  String get reminderCustomEmpty => 'No custom reminders yet.';

  @override
  String get reminderCustomSheetAdd => 'New reminder';

  @override
  String get reminderCustomSheetEdit => 'Edit reminder';

  @override
  String get reminderCustomLabelField => 'Reminder name';

  @override
  String get reminderCustomLabelRequired => 'Give the reminder a name';

  @override
  String get reminderCustomCareField => 'Linked care';

  @override
  String get reminderCustomCareNone => 'No care';

  @override
  String get reminderCustomCareNoneHint => 'Clears once you mark it done.';

  @override
  String get reminderCustomFrequencyField => 'Frequency';

  @override
  String get reminderCustomIntervalField => 'Interval in days';

  @override
  String get reminderCustomIntervalRequired =>
      'Enter a number of days, from 1 to 365';

  @override
  String get reminderFrequencyMonthlyBirth => 'On the birth day, every month';

  @override
  String get reminderCustomDeleteConfirm => 'Delete this reminder?';

  @override
  String get reminderCustomDeleteWarning =>
      'The reminder leaves Home. Events you already logged are kept.';

  @override
  String get reminderCustomSaveError =>
      'Could not save the reminder. Please try again.';

  @override
  String get reminderCustomAdded => 'Reminder added';

  @override
  String get reminderCustomUpdated => 'Reminder updated';

  @override
  String get reminderCustomDeleteError =>
      'Could not delete the reminder. Please try again.';

  @override
  String get reminderListTitle => 'Reminders to do';

  @override
  String reminderListTitleFor(Object name) {
    return '$name\'s reminders';
  }

  @override
  String get reminderListEmpty => 'Nothing to do for now.';

  @override
  String get reminderMarkDone => 'Mark as done';

  @override
  String get reminderDismiss => 'Dismiss reminder';

  @override
  String reminderLastDone(Object date) {
    return 'Last done: $date';
  }

  @override
  String get reminderNeverDone => 'Never done';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get daysAgo => ' days ago';

  @override
  String get lastTracked => 'Last tracked: ';

  @override
  String get wasteDialogTitle => 'Diaper Type';

  @override
  String get pipiColorSectionTitle => 'Urine Color';

  @override
  String get cacaColorSectionTitle => 'Stool Color';

  @override
  String get wasteTypePipi => '🟡 Pee';

  @override
  String get wasteTypeCaca => '🟤 Poop';

  @override
  String get wasteTypeLesDeux => '🟡🟤 Both';

  @override
  String get pipiColorIncolore => 'Clear';

  @override
  String get pipiColorJauneClair => 'Light Yellow';

  @override
  String get pipiColorJauneFonce => 'Dark Yellow';

  @override
  String get pipiColorRoseUrates => 'Pink/Orange (urates)';

  @override
  String get cacaColorMeconium => 'Meconium';

  @override
  String get cacaColorVertOlive => 'Olive Green';

  @override
  String get cacaColorJauneMoutarde => 'Mustard Yellow';

  @override
  String get cacaColorJauneClair => 'Light Yellow';

  @override
  String get stoolTextureSectionTitle => 'Stool Texture';

  @override
  String get stoolTextureAqueuse => 'Watery';

  @override
  String get stoolTextureGrumeleuse => 'Seedy';

  @override
  String get stoolTexturePateuse => 'Pasty';

  @override
  String get stoolTextureMoulee => 'Formed';

  @override
  String get stoolTextureDure => 'Hard';

  @override
  String get historyTitle => 'History';

  @override
  String get filterAll => 'All';

  @override
  String get filterMiam => 'Feeding';

  @override
  String get filterDodo => 'Sleep';

  @override
  String get filterCaca => 'Diaper';

  @override
  String get filterSante => 'Health';

  @override
  String get filterMeasurements => 'Measurements';

  @override
  String get noEvents => 'No events';

  @override
  String errorMessage(Object error) {
    return 'Error: $error';
  }

  @override
  String get typeLabelMiam => 'Feeding';

  @override
  String get typeLabelSommeil => 'Sleep';

  @override
  String get typeLabelPipi => 'Pee';

  @override
  String get typeLabelCaca => 'Poop';

  @override
  String get typeLabelPipiEtCaca => 'Pee & Poop';

  @override
  String durationPrefix(Object minutes) {
    return 'Duration: $minutes min';
  }

  @override
  String quantityPrefix(Object quantity, Object unit) {
    return 'Quantity: $quantity $unit';
  }

  @override
  String get editQuantitySectionTitle => 'Quantity';

  @override
  String get quantityPickerTitle => 'Quantity';

  @override
  String get feedingQuantityLabel => 'Quantity';

  @override
  String get feedingQuantityHint => 'Select quantity';

  @override
  String get feedingDialogTitle => 'Track Feeding';

  @override
  String get feedingSubtypeLabel => 'Feeding Type';

  @override
  String get feedingSubtypeNatural => 'Breast milk';

  @override
  String get feedingSubtypeArtificial => 'Formula';

  @override
  String get feedingSolid => 'Solid';

  @override
  String feedingValueOutOfRange(Object min, Object max, Object unit) {
    return 'Out of range: between $min and $max $unit.';
  }

  @override
  String get feedingUnitLabel => 'Unit';

  @override
  String get feedingUnitMl => 'Millilitres';

  @override
  String get feedingUnitMin => 'Minutes';

  @override
  String get feedingUnitReset =>
      'Unit changed: the amount has been reset to 0.';

  @override
  String get editDialogTitle => 'Edit Event';

  @override
  String get eventDateSectionTitle => 'Date and Time';

  @override
  String get editDurationSectionTitle => 'Duration';

  @override
  String get editTypeSectionTitle => 'Type';

  @override
  String get editPipiColorSectionTitle => 'Urine Color';

  @override
  String get editCacaColorSectionTitle => 'Stool Color';

  @override
  String get editNotesLabel => 'Notes';

  @override
  String get editNotesHint => 'Add a note...';

  @override
  String get minutesHintText => 'Minutes';

  @override
  String get minuteSuffix => 'min';

  @override
  String get gramSuffix => 'g';

  @override
  String get millilitreSuffix => 'ml';

  @override
  String get deleteDialogTitle => 'Delete Event';

  @override
  String get deleteDialogContent =>
      'Are you sure you want to delete this event? This action cannot be undone.';

  @override
  String get deleteButton => 'Delete';

  @override
  String get menuTitle => 'Menu';

  @override
  String get settingsBodyText => 'Settings';

  @override
  String get languageSectionTitle => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageSpanish => 'Español';

  @override
  String get themeSectionTitle => 'Theme';

  @override
  String get themeSystem => 'Follow system';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get languageChanged => 'Language changed';

  @override
  String get themeChanged => 'Theme updated';

  @override
  String get dangerZoneTitle => 'Danger Zone';

  @override
  String get resetDatabaseButton => 'Reset Database';

  @override
  String get resetDatabaseConfirm => 'Reset Database?';

  @override
  String get resetDatabaseWarningDetail =>
      'This will permanently delete all baby profiles, tracking events, and reminder settings. Only your language and theme settings will be kept.';

  @override
  String get resetDatabaseSuccess =>
      'Database reset. A fresh database has been created.';

  @override
  String resetDatabaseError(Object error) {
    return 'Failed to reset: $error';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get closeButton => 'Close';

  @override
  String get exportDataTitle => 'Export my data';

  @override
  String get exportDataDescription => 'JSON backup of all your data';

  @override
  String get exportDataConfirm => 'Export';

  @override
  String get exportDataWarning =>
      'This file will contain all of your data, including health notes as readable text. You choose where to save it: nothing is sent automatically.';

  @override
  String get exportDataSuccess => 'Export complete';

  @override
  String get exportDataError => 'Export failed';

  @override
  String get exportDataEmpty => 'No data to export';

  @override
  String get importDataTitle => 'Restore from a backup';

  @override
  String get importDataDescription =>
      'Restore all your data from a JSON file you exported';

  @override
  String get importDataConfirm => 'Choose a file…';

  @override
  String get importDataWarning =>
      'This will permanently delete all data currently on this device and replace it with the file\'s contents. Choose the file you exported.';

  @override
  String importDataSummary(int profiles, int events, int reminders) {
    return 'This file contains $profiles baby profile(s), $events event(s) and $reminders custom reminder(s). Restoring will erase all data currently on this device.';
  }

  @override
  String get importDataNoProfile =>
      'Warning: this file contains no baby profile. The events will be restored but attached to no baby, and you will need to create a profile to see them.';

  @override
  String get importDataProceed => 'Restore';

  @override
  String importDataSuccess(int profiles, int events) {
    return 'Restore finished: $profiles profile(s) and $events event(s)';
  }

  @override
  String get importDataErrorInvalidFile =>
      'Unrecognised file: this is not a valid Mamadera backup.';

  @override
  String get importDataErrorNotMamadera =>
      'This file was not created by Mamadera.';

  @override
  String get importDataErrorNewerVersion =>
      'This file was created by a newer version of the app. Update Mamadera before restoring it.';

  @override
  String get importDataErrorNewerSchema =>
      'This file contains data newer than this version of the app. Update Mamadera before restoring it.';

  @override
  String get importDataErrorEmpty => 'This file contains no data to restore.';

  @override
  String get importDataErrorUnreadable => 'The chosen file could not be read.';

  @override
  String get importDataErrorFailed =>
      'Restore failed. Your current data is unchanged.';

  @override
  String get importModeTitle => 'What should this file do?';

  @override
  String get importModeMerge => 'Merge with this phone\'s data';

  @override
  String get importModeRestore => 'Replace this phone\'s data';

  @override
  String get importModeMergeHelp =>
      'The two histories join: on every row, the newest one wins, a deletion travels, and no baby from the file becomes active here.';

  @override
  String get importModeRestoreHelp =>
      'This phone\'s current data is erased first. The file becomes the only source of data.';

  @override
  String get importMappingTitle => 'Who is who?';

  @override
  String importMappingQuestion(String babyName) {
    return '$babyName (from the file) — who are they here?';
  }

  @override
  String get importMappingActiveTag => '· current';

  @override
  String get importMappingNewBaby => 'New baby';

  @override
  String get importMappingApply => 'Start the merge';

  @override
  String get importMergeResultTitle => 'Merge finished';

  @override
  String importMergeResult(int rows, int profiles) {
    return '$rows row(s) written, $profiles profile(s) from the file.';
  }

  @override
  String get importMergeLegacyNote =>
      'This file predates synchronization: its rows carry no shared identity. Send it one export of this phone, once, so the two phones recognize each other next time.';

  @override
  String get babyProfilesSectionTitle => 'Babies';

  @override
  String get babyProfilesEmpty => 'No baby profiles yet';

  @override
  String get babyProfilesError => 'Failed to load baby profiles';

  @override
  String get addBaby => 'Add Baby';

  @override
  String get editProfile => 'Edit Profile';

  @override
  String get babyName => 'Baby Name';

  @override
  String get birthDate => 'Birth Date';

  @override
  String get update => 'Update';

  @override
  String get activate => 'Activate';

  @override
  String get edit => 'Edit';

  @override
  String get babyAddedSuccess => 'Baby profile added successfully';

  @override
  String get babyAddError => 'Failed to add baby profile';

  @override
  String get babyUpdatedSuccess => 'Baby profile updated successfully';

  @override
  String get babyUpdateError => 'Failed to update baby profile';

  @override
  String get babyDeletedSuccess => 'Baby profile deleted';

  @override
  String get babyDeleteError => 'Failed to delete baby profile';

  @override
  String babyAddedWithName(Object name) {
    return '\'$name\' added';
  }

  @override
  String babyUpdatedWithName(Object name) {
    return '\'$name\' updated';
  }

  @override
  String babyDeletedWithName(Object name) {
    return '\'$name\' deleted';
  }

  @override
  String get deleteBabyConfirm => 'Delete Baby Profile?';

  @override
  String deleteBabyWarning(Object formatName) {
    return 'Are you sure you want to delete \'$formatName\'?';
  }

  @override
  String get deleteBabyDataWarning =>
      'All tracking events for this baby will also be deleted.';

  @override
  String get delete => 'Delete';

  @override
  String get dayOld => 'day old';

  @override
  String get daysOld => 'days old';

  @override
  String get monthOld => 'month old';

  @override
  String get monthsOld => 'months old';

  @override
  String get yearOld => 'year old';

  @override
  String get yearsOld => 'years old';

  @override
  String get onboardingWelcome => 'Welcome to Mamadera!';

  @override
  String get onboardingSubtitle =>
      'Create your first baby profile to get started.';

  @override
  String get onboardingNameHint => 'Baby\'s name';

  @override
  String get onboardingSuccess => 'Baby profile created!';

  @override
  String get onboardingError => 'Failed to create baby profile';

  @override
  String babyNameAlreadyExists(Object name) {
    return 'A baby with the name \'$name\' already exists.';
  }

  @override
  String get termsTitle => 'Terms & Conditions';

  @override
  String get termsAcceptButton => 'I Accept';

  @override
  String get termsLoadingError => 'Failed to load terms. Please try again.';

  @override
  String get patchNotesTitle => 'What\'s New';

  @override
  String get patchNotesUnavailable => 'No patch notes available';

  @override
  String get patchNotesClose => 'Close';

  @override
  String get patchNotesDontShowAgain => 'Don\'t show again';

  @override
  String get patchNotesWhatChanged => 'What\'s Changed';

  @override
  String get patchNotesReleaseDate => 'Release Date';

  @override
  String get patchNotesSkipCreateLater => 'Skip & Create Baby Later';

  @override
  String get supportSectionTitle => 'Support';

  @override
  String get feedbackButtonTitle => 'Report a bug or share an idea';

  @override
  String get feedbackTitle => 'Feedback';

  @override
  String get feedbackTypeBug => 'Bug';

  @override
  String get feedbackTypeError => 'Idea';

  @override
  String get feedbackTypeLabel => 'Type';

  @override
  String get feedbackTitleLabel => 'Title';

  @override
  String get feedbackTitleHint => 'Short summary of the issue or idea';

  @override
  String get feedbackDescriptionLabel => 'Description';

  @override
  String get feedbackDescriptionHint =>
      'Describe the bug or your suggestion in detail…';

  @override
  String get feedbackSubmitGitHub => 'Submit via GitHub';

  @override
  String get feedbackSubmitEmail => 'Submit via Email';

  @override
  String get feedbackValidationTitle => 'Title is required';

  @override
  String get feedbackValidationDescription => 'Description is required';

  @override
  String get feedbackLaunchError => 'Could not open the target app.';

  @override
  String get feedbackGitHubHint =>
      'Requires a GitHub account. If you\'re not logged in, you\'ll be prompted.';

  @override
  String get aboutSectionTitle => 'About';

  @override
  String get aboutButtonTitle => 'Info & credits';

  @override
  String get aboutTitle => 'About Mamadera';

  @override
  String get aboutVersionLabel => 'Version';

  @override
  String get aboutDescription =>
      'Privacy-first newborn tracking app — no telemetry, no cloud, your data stays on your device.';

  @override
  String get aboutAttributionsSectionTitle => 'Credits & attributions';

  @override
  String get aboutFlaticonCredit =>
      'Splash icon provided by Flaticon (Magnific)';

  @override
  String get aboutLicenseLabel =>
      'MIT License — Open source code available on GitHub';

  @override
  String get close => 'Close';

  @override
  String get menuTileSync => 'Sync devices';

  @override
  String get menuTileSyncHelp => 'Pair a phone on your Wi-Fi';

  @override
  String get syncScreenTitle => 'Sync devices';

  @override
  String get syncStorageUnavailable =>
      'The paired devices could not be read from this phone\'s secure storage. Nothing has been shared.';

  @override
  String get syncConsentTitle => 'Sync over the local network';

  @override
  String get syncConsentLead =>
      'This links one other phone to this one, on your own Wi-Fi, so the two of you can share one baby\'s records without uploading anything.';

  @override
  String get syncConsentPointNetwork =>
      'Only phones on the same local network — your home Wi-Fi — can see each other. Nothing passes through a server, because there is no server.';

  @override
  String get syncConsentPointEncrypted =>
      'Everything sent is encrypted with a key created while you pair, and that key never leaves the two phones.';

  @override
  String get syncConsentPointManual =>
      'Nothing happens on its own. No phone listens, advertises or sends until you tap a button on this screen.';

  @override
  String get syncConsentPointCode =>
      'While pairing, both phones show a six-digit code. Continue only if the two codes are identical — that is what stops a stranger\'s phone from slipping in between you.';

  @override
  String get syncConsentPointReview =>
      'A sync never rewrites your data on its own. What the other phone sent is shown to you first, and you choose what to merge.';

  @override
  String get syncConsentPointOff =>
      'Turning this off forgets every paired device at once. The key held by the other phone stops working.';

  @override
  String get syncConsentEnable => 'Turn on device sync';

  @override
  String get syncEnabledToast => 'Device sync is on';

  @override
  String get syncThisDeviceTitle => 'This phone';

  @override
  String get syncThisDeviceDescription =>
      'The name the other phone sees while pairing. Give the two phones different names.';

  @override
  String syncThisDeviceHelp(String id) {
    return 'Device ID $id';
  }

  @override
  String get syncRenameAction => 'Rename';

  @override
  String get syncRenameTitle => 'Name this phone';

  @override
  String get syncRenameHint => 'e.g. Dad\'s phone';

  @override
  String get syncRenameConfirm => 'Save';

  @override
  String get syncPairedTitle => 'Paired devices';

  @override
  String get syncPairedDescription =>
      'Each device here holds a key that only these two phones have.';

  @override
  String get syncPairedEmpty => 'No device paired yet.';

  @override
  String get syncPeerNeverSynced => 'Paired, never synced';

  @override
  String syncPeerLastSynced(String time) {
    return 'Last synced $time';
  }

  @override
  String syncTimestamp(String date, String time) {
    return '$date at $time';
  }

  @override
  String get syncPeerSync => 'Sync';

  @override
  String get syncAutoTitle => 'Automatic sync';

  @override
  String get syncAutoSubtitle =>
      'Exchange data automatically while both phones are in use, on the same Wi-Fi. Never in the background — every merge still waits for your confirmation.';

  @override
  String get syncPeerRevoke => 'Forget this device';

  @override
  String syncPeerRevokeTitle(String label) {
    return 'Forget $label?';
  }

  @override
  String get syncPeerRevokeBody =>
      'The two phones will no longer be able to sync. Nothing is deleted here or there — only the key that let you talk.';

  @override
  String get syncPeerRevokeConfirm => 'Forget';

  @override
  String get syncPeerRevokeDone => 'Device forgotten';

  @override
  String get syncPeerUnreachable =>
      'The other device isn\'t answering — pair it again or remove it.';

  @override
  String get syncPairNewTitle => 'Pair a new device';

  @override
  String get syncPairNewDescription =>
      'Both phones need Mamadera open on this screen, on the same Wi-Fi.';

  @override
  String get syncPairInstruction =>
      'On the other phone, choose the opposite of what you choose here: one phone waits, the other searches.';

  @override
  String get syncPairWait => 'Wait for the other phone';

  @override
  String get syncPairSearch => 'Search the network';

  @override
  String get syncPairRescan => 'Search again';

  @override
  String get syncPairWithThisDevice => 'Pair';

  @override
  String get syncScanButton => 'Scan the code on the other phone';

  @override
  String get syncScanConsentTitle => 'Camera access to scan the code';

  @override
  String get syncScanConsentBody =>
      'Mamadera opens your camera once, to read the code on the other phone. The picture stays on this phone: it is decoded here, and is never saved or sent anywhere.';

  @override
  String get syncScanConsentContinue => 'Open the camera';

  @override
  String get syncScanCameraDenied =>
      'Mamadera could not open the camera. Check camera access for Mamadera in your phone\'s settings, then scan again.';

  @override
  String get syncScanNotMamadera => 'That is not a Mamadera code.';

  @override
  String get syncScanRescan => 'Scan again';

  @override
  String get syncScanCompareAddress =>
      'Check this address against the one shown on the other phone\'s screen before you continue — that is how you know you are reaching the right device.';

  @override
  String get syncScanConnect => 'Connect to this device';

  @override
  String get syncQrNoAddress =>
      'This phone has no local network address to put in the code. Connect it to a network and start the pairing again.';

  @override
  String get syncQrPickAddress =>
      'This phone has more than one local address. Pick the one the other phone is on:';

  @override
  String syncPeerAddress(String host, int port) {
    return '$host, port $port';
  }

  @override
  String get syncNoPeersFound =>
      'No Mamadera found on this network. Open this screen on both phones, and check they are on the same Wi-Fi.';

  @override
  String get syncUnknownDevice => 'the other phone';

  @override
  String syncCodeQuestion(String peer) {
    return 'Does $peer show the same code?';
  }

  @override
  String get syncCodeHelp =>
      'Check it on the other phone\'s screen. If the codes differ, cancel on both — do not continue.';

  @override
  String get syncCodeMatch => 'The codes are the same';

  @override
  String get syncCodeNoMatch => 'They are different';

  @override
  String get syncConnecting => 'Connecting…';

  @override
  String get syncWaitingForPeer => 'Waiting for the other phone…';

  @override
  String get syncExchanging => 'Exchanging…';

  @override
  String syncSendingBytes(String size) {
    return 'Sending $size…';
  }

  @override
  String syncReceivingBytes(String size) {
    return 'Receiving $size…';
  }

  @override
  String get syncPeerReady => 'The other phone sent its records';

  @override
  String get syncPeerReadyHelp =>
      'Nothing has changed on this phone yet. Look over what was sent, then choose to merge it.';

  @override
  String get syncReviewButton => 'Review and merge';

  @override
  String get syncDiscardButton => 'Discard what was sent';

  @override
  String get syncDonePaired => 'Paired. You can sync now.';

  @override
  String get syncDoneNothingNew => 'Nothing new to merge.';

  @override
  String get syncDoneMerged => 'Sync finished.';

  @override
  String get syncTurnOffAction => 'Turn off sync and forget paired devices';

  @override
  String get syncTurnOffTitle => 'Turn off device sync?';

  @override
  String get syncTurnOffBody =>
      'Every paired device is forgotten and this phone stops waiting for one. Exported backup files keep working.';

  @override
  String get syncTurnOffConfirm => 'Turn off';

  @override
  String get syncTurnOffDone => 'Device sync is off';

  @override
  String get syncFailedCodeDeclined =>
      'You cancelled the pairing on this phone.';

  @override
  String get syncFailedPeerRejected => 'The other phone refused the pairing.';

  @override
  String get syncFailedAuthentication =>
      'The pairing was not confirmed. Nothing was shared.';

  @override
  String get syncAuthRemoveAction => 'Remove this pairing';

  @override
  String get syncAuthRevokedHint =>
      'The other device no longer recognizes this pairing. Remove it here, or pair it again.';

  @override
  String get syncFailedReplay =>
      'This session stopped because a message arrived twice. Start again.';

  @override
  String get syncFailedExpired =>
      'The pairing window closed. Start again on both phones.';

  @override
  String get syncFailedVersion =>
      'The other phone speaks a different sync version. Update both apps.';

  @override
  String get syncFailedTooLarge =>
      'Too much data to send at once. Use a backup file instead.';

  @override
  String get syncFailedMalformed =>
      'A message arrived in a form this version does not understand.';

  @override
  String get syncFailedInterrupted =>
      'The connection dropped during the transfer. Nothing was changed.';

  @override
  String get syncFailedTransport =>
      'The network refused the connection. Check both phones are on the same Wi-Fi.';

  @override
  String get syncFailedCancelled => 'Cancelled.';

  @override
  String get syncFailedRateLimited =>
      'Too many pairing attempts. Wait a minute, then start again on both phones.';

  @override
  String get syncFailedEndpointRefused =>
      'Not on the same Wi-Fi network — re-scan the code on the other phone.';

  @override
  String get syncFailedWindowNonceExpired =>
      'That code has expired — re-scan the code on the other phone.';

  @override
  String syncCodeUnverifiedName(String name) {
    return 'The name «$name» was chosen by that device itself — the code, not the name, is what identifies it.';
  }
}
