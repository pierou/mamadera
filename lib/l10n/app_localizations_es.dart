// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Mamadera';

  @override
  String get navHome => 'Inicio';

  @override
  String get navHistory => 'Historial';

  @override
  String get navMenu => 'Menú';

  @override
  String get routerPageNotFoundTitle => 'Página no encontrada';

  @override
  String get routerBackToHome => 'Volver al inicio';

  @override
  String get routerGenericError => 'Se ha producido un error inesperado.';

  @override
  String get homeButtonMiam => 'Alimento';

  @override
  String get homeButtonSante => 'Salud';

  @override
  String get homeButtonCaca => 'Pañal';

  @override
  String get homeButtonDodo => 'Sueño';

  @override
  String get homeButtonPoids => 'Peso';

  @override
  String get homeButtonTaille => 'Altura';

  @override
  String get homeButtonTemperature => 'Temperatura';

  @override
  String growthValueOutOfRange(Object min, Object max, Object unit) {
    return 'Fuera de rango: entre $min y $max $unit.';
  }

  @override
  String growthFeedbackSaved(Object value) {
    return 'Medida guardada · $value';
  }

  @override
  String get growthMenuTile => 'Crecimiento';

  @override
  String get growthScreenTitle => 'Crecimiento';

  @override
  String get growthSectionTitle => 'Medidas de crecimiento';

  @override
  String get growthEmptyState => 'Aún no hay medidas.';

  @override
  String get growthLatestWeight => 'Último peso';

  @override
  String get growthLatestHeight => 'Última altura';

  @override
  String get growthLatestTemperature => 'Última temperatura';

  @override
  String get growthSheetTitleWeight => 'Nuevo peso';

  @override
  String get growthSheetTitleHeight => 'Nueva altura';

  @override
  String get growthSheetTitleTemperature => 'Nueva temperatura';

  @override
  String get growthSheetEditTitleWeight => 'Editar el peso';

  @override
  String get growthSheetEditTitleHeight => 'Editar la altura';

  @override
  String get growthSheetEditTitleTemperature => 'Editar la temperatura';

  @override
  String get growthSheetNoteField => 'Nota (opcional)';

  @override
  String get growthSheetSave => 'Guardar';

  @override
  String get growthMeasurementUpdated => 'Medición actualizada';

  @override
  String get growthMeasurementDeleted => 'Medición eliminada';

  @override
  String growthMeasurementUpdateError(Object error) {
    return 'No se pudo actualizar la medición: $error';
  }

  @override
  String growthMeasurementDeleteError(Object error) {
    return 'No se pudo eliminar la medición: $error';
  }

  @override
  String get growthValueUndecryptable => 'Valor ilegible';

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
    return 'Sueño · $duration min';
  }

  @override
  String feedbackPipi(Object color) {
    return '🟡 Orina$color';
  }

  @override
  String feedbackCaca(Object color) {
    return '🟤 Caca$color';
  }

  @override
  String get feedbackBoth => '🟡🟤 Orina y Caca';

  @override
  String get historyUpdatedSuccess => 'Evento actualizado correctamente';

  @override
  String get historyDeletedSuccess => 'Evento eliminado';

  @override
  String historyUpdateError(Object error) {
    return 'No se pudo actualizar: $error';
  }

  @override
  String historyDeleteError(Object error) {
    return 'No se pudo eliminar: $error';
  }

  @override
  String get durationPickerTitle => 'Duración del sueño';

  @override
  String get cancelButton => 'Cancelar';

  @override
  String get confirmButton => 'Confirmar';

  @override
  String get increment => 'Aumentar';

  @override
  String get decrement => 'Disminuir';

  @override
  String get saveButton => 'Guardar';

  @override
  String durationFormatHoursMinutes(Object hours, Object minutes) {
    return '${hours}h$minutes';
  }

  @override
  String durationFormatMinutes(Object minutes) {
    return '$minutes min';
  }

  @override
  String get healthSubtypeDialogTitle => 'Tipo de cuidado';

  @override
  String get healthSubtypeRequiredError => 'Selecciona un tipo de cuidado';

  @override
  String get healthNettoyageYeux => 'Limpieza de ojos';

  @override
  String get healthNettoyageNombril => 'Limpieza del ombligo';

  @override
  String get healthNettoyageVisage => 'Limpieza del rostro';

  @override
  String get healthNettoyageNez => 'Limpieza de nariz';

  @override
  String get healthVitamineD => 'Vitamina D';

  @override
  String get healthVitamineK => 'Vitamina K';

  @override
  String get reminderVitaminD => 'Vit. D';

  @override
  String get reminderVitaminK => 'Vit. K';

  @override
  String get reminderEyeCleaning => 'Ojos';

  @override
  String get reminderFaceCleaning => 'Rostro';

  @override
  String reminderNotificationTitle(Object care) {
    return '$care';
  }

  @override
  String reminderNotificationBody(Object baby, Object care) {
    return '$baby: hora de $care.';
  }

  @override
  String reminderNotificationBodyNoProfile(Object care) {
    return 'Hora de $care.';
  }

  @override
  String get reminderSettingsTile => 'Elige qué recordatorios se muestran';

  @override
  String get reminderSettingsTitle => 'Recordatorios';

  @override
  String get reminderSettingsError => 'No se pudieron cargar los recordatorios';

  @override
  String get reminderSettingsDescription =>
      'Avisos en la pantalla de inicio hasta que registres el cuidado y, si los activas, notificaciones del sistema. Todo se queda en este dispositivo.';

  @override
  String get reminderNotificationsSectionTitle => 'Notificaciones del sistema';

  @override
  String get reminderNotificationsOptIn =>
      'Avisarme cuando un recordatorio esté pendiente';

  @override
  String get reminderNotificationsTimeLabel => 'Hora de la notificación';

  @override
  String reminderHourOwn(Object time) {
    return 'A las $time';
  }

  @override
  String reminderHourInherited(Object time) {
    return 'A las $time (predeterminada)';
  }

  @override
  String get reminderHourPickerTitle =>
      'Hora de notificación de este recordatorio';

  @override
  String get reminderHourUseDefault => 'Usar la hora predeterminada';

  @override
  String get reminderHourSectionTitle => 'Hora de notificación';

  @override
  String get reminderNotificationsPermissionDenied =>
      'Las notificaciones están desactivadas en la configuración del sistema. Actívalas allí para recibir las notificaciones de recordatorio.';

  @override
  String get reminderFrequencyDaily => 'Todos los días';

  @override
  String get reminderFrequencyWeekly => 'Cada semana';

  @override
  String reminderFrequencyMonthly(Object day) {
    return 'El día $day de cada mes';
  }

  @override
  String reminderFrequencyEveryNDays(Object days) {
    return 'Cada $days días';
  }

  @override
  String reminderFrequencyOneTime(Object date) {
    return 'Una sola vez, el $date';
  }

  @override
  String get reminderFrequencyOneTimeNow => 'Una sola vez, lo antes posible';

  @override
  String get reminderSettingsRemovedSectionTitle => 'Eliminados';

  @override
  String get reminderSettingsRemovedDescription =>
      'Un recordatorio eliminado sale de la pantalla de inicio, de esta lista y de las notificaciones. Un toque lo devuelve con todos sus ajustes.';

  @override
  String get reminderActionRestore => 'Restaurar';

  @override
  String get reminderActionRemove => 'Eliminar';

  @override
  String get reminderPresetEditTitle => 'Editar recordatorio';

  @override
  String get reminderEndSectionTitle => 'Fin';

  @override
  String get reminderEndNone => 'Sin fin';

  @override
  String get reminderEndOnDate => 'En una fecha';

  @override
  String get reminderEndAtAge => 'A una edad';

  @override
  String reminderEndAgeValue(Object months) {
    return '$months meses';
  }

  @override
  String get reminderEndYearsLabel => 'Años';

  @override
  String get reminderEndMonthsLabel => 'Meses';

  @override
  String reminderEndUntilDate(Object date) {
    return 'Hasta el $date';
  }

  @override
  String reminderEndAgeResolved(Object months, Object date) {
    return 'Hasta $months meses — $date';
  }

  @override
  String get reminderEndNeedsBirthdate =>
      'Se necesita la fecha de nacimiento para finalizar un recordatorio a una edad.';

  @override
  String get reminderEndAlreadyPast =>
      'Ese día ya pasó: el recordatorio se detiene de inmediato.';

  @override
  String get reminderFrequencyOnceChoice => 'Una vez';

  @override
  String get reminderFrequencyReset => 'Volver al ritmo predeterminado';

  @override
  String get reminderLabelReset => 'Volver al nombre predeterminado';

  @override
  String get reminderOneTimeNeedsDate => 'Elige el día en que debe ocurrir.';

  @override
  String get reminderCustomSectionTitle => 'Recordatorios personalizados';

  @override
  String get reminderCustomSectionDescription =>
      'Un recordatorio desaparece del inicio en cuanto registras el cuidado asociado.';

  @override
  String get reminderCustomAdd => 'Añadir recordatorio';

  @override
  String get reminderCustomEmpty => 'Aún no hay recordatorios personalizados.';

  @override
  String get reminderCustomSheetAdd => 'Nuevo recordatorio';

  @override
  String get reminderCustomSheetEdit => 'Editar recordatorio';

  @override
  String get reminderCustomLabelField => 'Nombre del recordatorio';

  @override
  String get reminderCustomLabelRequired => 'Dale un nombre al recordatorio';

  @override
  String get reminderCustomCareField => 'Cuidado asociado';

  @override
  String get reminderCustomCareNone => 'Ningún cuidado';

  @override
  String get reminderCustomCareNoneHint => 'Desaparece cuando lo marcas hecho.';

  @override
  String get reminderCustomFrequencyField => 'Frecuencia';

  @override
  String get reminderCustomIntervalField => 'Intervalo en días';

  @override
  String get reminderCustomIntervalRequired =>
      'Indica un número de días, de 1 a 365';

  @override
  String get reminderFrequencyMonthlyBirth => 'El día de nacimiento, cada mes';

  @override
  String get reminderCustomDeleteConfirm => '¿Eliminar este recordatorio?';

  @override
  String get reminderCustomDeleteWarning =>
      'El recordatorio desaparece del inicio. Los eventos ya registrados se conservan.';

  @override
  String get reminderCustomSaveError =>
      'No se pudo guardar el recordatorio. Inténtalo de nuevo.';

  @override
  String get reminderCustomAdded => 'Recordatorio añadido';

  @override
  String get reminderCustomUpdated => 'Recordatorio actualizado';

  @override
  String get reminderCustomDeleteError =>
      'No se pudo eliminar el recordatorio. Inténtalo de nuevo.';

  @override
  String get reminderListTitle => 'Recordatorios por hacer';

  @override
  String reminderListTitleFor(Object name) {
    return 'Recordatorios de $name';
  }

  @override
  String get reminderListEmpty => 'Nada que hacer por ahora.';

  @override
  String get reminderMarkDone => 'Marcar como hecho';

  @override
  String get reminderDismiss => 'Ignorar recordatorio';

  @override
  String reminderLastDone(Object date) {
    return 'Última vez: $date';
  }

  @override
  String get reminderNeverDone => 'Nunca hecho';

  @override
  String get yesterday => 'Ayer';

  @override
  String get daysAgo => ' días';

  @override
  String get lastTracked => 'Última actividad: ';

  @override
  String get wasteDialogTitle => 'Tipo de pañal';

  @override
  String get pipiColorSectionTitle => 'Color de la orina';

  @override
  String get cacaColorSectionTitle => 'Color de la caca';

  @override
  String get wasteTypePipi => '🟡 Orina';

  @override
  String get wasteTypeCaca => '🟤 Caca';

  @override
  String get wasteTypeLesDeux => '🟡🟤 Ambos';

  @override
  String get pipiColorIncolore => 'Transparente';

  @override
  String get pipiColorJauneClair => 'Amarillo claro';

  @override
  String get pipiColorJauneFonce => 'Amarillo oscuro';

  @override
  String get pipiColorRoseUrates => 'Rosado/Naranja (uratos)';

  @override
  String get cacaColorMeconium => 'Meconio';

  @override
  String get cacaColorVertOlive => 'Verde oliva';

  @override
  String get cacaColorJauneMoutarde => 'Amarillo mostaza';

  @override
  String get cacaColorJauneClair => 'Amarillo claro';

  @override
  String get stoolTextureSectionTitle => 'Textura de la caca';

  @override
  String get stoolTextureAqueuse => 'Acuosa';

  @override
  String get stoolTextureGrumeleuse => 'Grumosa';

  @override
  String get stoolTexturePateuse => 'Pastosa';

  @override
  String get stoolTextureMoulee => 'Moldeada';

  @override
  String get stoolTextureDure => 'Dura';

  @override
  String get historyTitle => 'Historial';

  @override
  String get filterAll => 'Todos';

  @override
  String get filterMiam => 'Alimento';

  @override
  String get filterDodo => 'Sueño';

  @override
  String get filterCaca => 'Pañal';

  @override
  String get filterSante => 'Salud';

  @override
  String get filterMeasurements => 'Medidas';

  @override
  String get noEvents => 'Sin eventos';

  @override
  String errorMessage(Object error) {
    return 'Error: $error';
  }

  @override
  String get typeLabelMiam => 'Alimento';

  @override
  String get typeLabelSommeil => 'Sueño';

  @override
  String get typeLabelPipi => 'Orina';

  @override
  String get typeLabelCaca => 'Caca';

  @override
  String get typeLabelPipiEtCaca => 'Orina y Caca';

  @override
  String durationPrefix(Object minutes) {
    return 'Duración: $minutes min';
  }

  @override
  String quantityPrefix(Object quantity, Object unit) {
    return 'Cantidad: $quantity $unit';
  }

  @override
  String get editQuantitySectionTitle => 'Cantidad';

  @override
  String get quantityPickerTitle => 'Cantidad';

  @override
  String get feedingQuantityLabel => 'Cantidad';

  @override
  String get feedingQuantityHint => 'Seleccionar la cantidad';

  @override
  String get feedingDialogTitle => 'Registrar Alimentación';

  @override
  String get feedingSubtypeLabel => 'Tipo de Alimentación';

  @override
  String get feedingSubtypeNatural => 'Leche Materna';

  @override
  String get feedingSubtypeArtificial => 'Fórmula Infantil';

  @override
  String get feedingSolid => 'Sólido';

  @override
  String feedingValueOutOfRange(Object min, Object max, Object unit) {
    return 'Fuera de rango: entre $min y $max $unit.';
  }

  @override
  String get feedingUnitLabel => 'Unidad';

  @override
  String get feedingUnitMl => 'Mililitros';

  @override
  String get feedingUnitMin => 'Minutos';

  @override
  String get feedingUnitReset =>
      'Unidad cambiada: la cantidad se ha restablecido a 0.';

  @override
  String get editDialogTitle => 'Editar evento';

  @override
  String get eventDateSectionTitle => 'Fecha y hora';

  @override
  String get editDurationSectionTitle => 'Duración';

  @override
  String get editTypeSectionTitle => 'Tipo';

  @override
  String get editPipiColorSectionTitle => 'Color de la orina';

  @override
  String get editCacaColorSectionTitle => 'Color de la caca';

  @override
  String get editNotesLabel => 'Notas';

  @override
  String get editNotesHint => 'Añadir una nota...';

  @override
  String get minutesHintText => 'Minutos';

  @override
  String get minuteSuffix => 'min';

  @override
  String get gramSuffix => 'g';

  @override
  String get millilitreSuffix => 'ml';

  @override
  String get deleteDialogTitle => 'Eliminar evento';

  @override
  String get deleteDialogContent =>
      '¿Estás seguro de que quieres eliminar este evento? Esta acción no se puede deshacer.';

  @override
  String get deleteButton => 'Eliminar';

  @override
  String get menuTitle => 'Menú';

  @override
  String get settingsBodyText => 'Ajustes';

  @override
  String get languageSectionTitle => 'Idioma';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageSpanish => 'Español';

  @override
  String get themeSectionTitle => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get languageChanged => 'Idioma cambiado';

  @override
  String get themeChanged => 'Tema actualizado';

  @override
  String get dangerZoneTitle => 'Zona de peligro';

  @override
  String get resetDatabaseButton => 'Restablecer la base de datos';

  @override
  String get resetDatabaseConfirm => '¿Restablecer la base de datos?';

  @override
  String get resetDatabaseWarningDetail =>
      'Esta acción eliminará permanentemente todos los perfiles de bebé, eventos registrados y configuraciones de recordatorios. Solo se conservarán tus preferencias de idioma y tema.';

  @override
  String get resetDatabaseSuccess =>
      'Base de datos restablecida. Se ha creado una nueva base.';

  @override
  String resetDatabaseError(Object error) {
    return 'No se pudo restablecer: $error';
  }

  @override
  String get cancel => 'Cancelar';

  @override
  String get closeButton => 'Cerrar';

  @override
  String get exportDataTitle => 'Exportar mis datos';

  @override
  String get exportDataDescription =>
      'Copia de seguridad JSON de todos tus datos';

  @override
  String get exportDataConfirm => 'Exportar';

  @override
  String get exportDataWarning =>
      'Este archivo contendrá todos tus datos, incluidas las notas de salud en texto legible. Tú eliges dónde guardarlo: no se envía nada automáticamente.';

  @override
  String get exportDataSuccess => 'Exportación completada';

  @override
  String get exportDataError => 'La exportación falló';

  @override
  String get exportDataEmpty => 'No hay datos para exportar';

  @override
  String get importDataTitle => 'Restaurar desde una copia de seguridad';

  @override
  String get importDataDescription =>
      'Restaura todos tus datos desde un archivo JSON que hayas exportado';

  @override
  String get importDataConfirm => 'Elegir un archivo…';

  @override
  String get importDataWarning =>
      'Esta acción eliminará definitivamente todos los datos que haya actualmente en este dispositivo y los reemplazará por el contenido del archivo. Elige el archivo que exportaste.';

  @override
  String importDataSummary(int profiles, int events, int reminders) {
    return 'Este archivo contiene $profiles perfil(es) de bebé, $events evento(s) y $reminders recordatorio(s) personalizado(s). Restaurar borrará todos los datos actuales de este dispositivo.';
  }

  @override
  String get importDataNoProfile =>
      'Atención: este archivo no contiene ningún perfil de bebé. Los eventos se restaurarán pero no estarán vinculados a ningún bebé, y tendrás que crear un perfil para verlos.';

  @override
  String get importDataProceed => 'Restaurar';

  @override
  String importDataSuccess(int profiles, int events) {
    return 'Restauración terminada: $profiles perfil(es) y $events evento(s)';
  }

  @override
  String get importDataErrorInvalidFile =>
      'Archivo no reconocido: no es una copia de seguridad de Mamadera válida.';

  @override
  String get importDataErrorNotMamadera =>
      'Este archivo no fue creado por Mamadera.';

  @override
  String get importDataErrorNewerVersion =>
      'Este archivo fue creado por una versión más reciente de la aplicación. Actualiza Mamadera antes de restaurarlo.';

  @override
  String get importDataErrorNewerSchema =>
      'Este archivo contiene datos más recientes que esta versión de la aplicación. Actualiza Mamadera antes de restaurarlo.';

  @override
  String get importDataErrorEmpty =>
      'Este archivo no contiene datos para restaurar.';

  @override
  String get importDataErrorUnreadable =>
      'No se puede leer el archivo elegido.';

  @override
  String get importDataErrorFailed =>
      'Error al restaurar. Tus datos actuales están intactos.';

  @override
  String get importModeTitle => '¿Qué hago con este archivo?';

  @override
  String get importModeMerge => 'Fusionar con los datos de este teléfono';

  @override
  String get importModeRestore => 'Reemplazar los datos de este teléfono';

  @override
  String get importModeMergeHelp =>
      'Los dos historiales se unen: en cada línea gana la más reciente, una eliminación viaja y ningún bebé del archivo se activa aquí.';

  @override
  String get importModeRestoreHelp =>
      'Los datos actuales de este teléfono se borran primero. El archivo se convierte en la única fuente de datos.';

  @override
  String get importMappingTitle => '¿Quién es quién?';

  @override
  String importMappingQuestion(String babyName) {
    return '$babyName (del archivo) — ¿quién es aquí?';
  }

  @override
  String get importMappingActiveTag => '· actual';

  @override
  String get importMappingNewBaby => 'Bebé nuevo';

  @override
  String get importMappingApply => 'Iniciar la fusión';

  @override
  String get importMergeResultTitle => 'Fusión terminada';

  @override
  String importMergeResult(int rows, int profiles) {
    return '$rows línea(s) escrita(s), $profiles perfil(s) del archivo.';
  }

  @override
  String get importMergeLegacyNote =>
      'Este archivo es anterior a la sincronización: sus líneas no tienen identidad común. Envíale una vez una exportación de este teléfono para que los dos se reconozcan la próxima vez.';

  @override
  String get babyProfilesSectionTitle => 'Bebés';

  @override
  String get babyProfilesEmpty => 'Sin perfiles de bebé';

  @override
  String get babyProfilesError => 'No se pudieron cargar los perfiles';

  @override
  String get addBaby => 'Añadir un bebé';

  @override
  String get editProfile => 'Editar perfil';

  @override
  String get babyName => 'Nombre del bebé';

  @override
  String get birthDate => 'Fecha de nacimiento';

  @override
  String get update => 'Modificar';

  @override
  String get activate => 'Activar';

  @override
  String get edit => 'Editar';

  @override
  String get babyAddedSuccess => 'Perfil de bebé añadido correctamente';

  @override
  String get babyAddError => 'No se pudo añadir el perfil de bebé';

  @override
  String get babyUpdatedSuccess => 'Perfil de bebé modificado correctamente';

  @override
  String get babyUpdateError => 'No se pudo modificar el perfil de bebé';

  @override
  String get babyDeletedSuccess => 'Perfil de bebé eliminado';

  @override
  String get babyDeleteError => 'No se pudo eliminar el perfil de bebé';

  @override
  String babyAddedWithName(Object name) {
    return '\'$name\' añadido';
  }

  @override
  String babyUpdatedWithName(Object name) {
    return '\'$name\' modificado';
  }

  @override
  String babyDeletedWithName(Object name) {
    return '\'$name\' eliminado';
  }

  @override
  String get deleteBabyConfirm => '¿Eliminar perfil de bebé?';

  @override
  String deleteBabyWarning(Object formatName) {
    return '¿Estás seguro de que quieres eliminar a \'$formatName\'?';
  }

  @override
  String get deleteBabyDataWarning =>
      'Todos los eventos registrados para este bebé también se eliminarán.';

  @override
  String get delete => 'Eliminar';

  @override
  String get dayOld => 'día';

  @override
  String get daysOld => 'días';

  @override
  String get monthOld => 'mes';

  @override
  String get monthsOld => 'meses';

  @override
  String get yearOld => 'año';

  @override
  String get yearsOld => 'años';

  @override
  String get onboardingWelcome => '¡Bienvenido/a a Mamadera!';

  @override
  String get onboardingSubtitle =>
      'Crea el primer perfil de bebé para comenzar.';

  @override
  String get onboardingNameHint => 'Nombre del bebé';

  @override
  String get onboardingSuccess => '¡Perfil de bebé creado!';

  @override
  String get onboardingError => 'No se pudo crear el perfil de bebé';

  @override
  String babyNameAlreadyExists(Object name) {
    return 'Ya existe un bebé con el nombre «$name».';
  }

  @override
  String get termsTitle => 'Términos y Condiciones';

  @override
  String get termsAcceptButton => 'Acepto';

  @override
  String get termsLoadingError =>
      'No se pudieron cargar los términos. Inténtalo de nuevo.';

  @override
  String get patchNotesTitle => 'Novedades';

  @override
  String get patchNotesUnavailable => 'No hay notas de la versión disponibles';

  @override
  String get patchNotesClose => 'Cerrar';

  @override
  String get patchNotesDontShowAgain => 'No volver a mostrar';

  @override
  String get patchNotesWhatChanged => 'Qué ha cambiado';

  @override
  String get patchNotesReleaseDate => 'Fecha de publicación';

  @override
  String get patchNotesSkipCreateLater => 'Después — Crear perfil de bebé';

  @override
  String get supportSectionTitle => 'Soporte';

  @override
  String get feedbackButtonTitle => 'Reportar un error o sugerir una idea';

  @override
  String get feedbackTitle => 'Comentarios';

  @override
  String get feedbackTypeBug => 'Error';

  @override
  String get feedbackTypeError => 'Idea';

  @override
  String get feedbackTypeLabel => 'Tipo';

  @override
  String get feedbackTitleLabel => 'Título';

  @override
  String get feedbackTitleHint => 'Resumen breve del problema o la idea';

  @override
  String get feedbackDescriptionLabel => 'Descripción';

  @override
  String get feedbackDescriptionHint =>
      'Describe el error o tu sugerencia en detalle…';

  @override
  String get feedbackSubmitGitHub => 'Enviar por GitHub';

  @override
  String get feedbackSubmitEmail => 'Enviar por email';

  @override
  String get feedbackValidationTitle => 'El título es obligatorio';

  @override
  String get feedbackValidationDescription => 'La descripción es obligatoria';

  @override
  String get feedbackLaunchError => 'No se puede abrir la aplicación destino.';

  @override
  String get feedbackGitHubHint =>
      'Requiere una cuenta de GitHub. Si no has iniciado sesión, te lo pedirá.';

  @override
  String get aboutSectionTitle => 'Acerca de';

  @override
  String get aboutButtonTitle => 'Información y créditos';

  @override
  String get aboutTitle => 'Acerca de Mamadera';

  @override
  String get aboutVersionLabel => 'Versión';

  @override
  String get aboutDescription =>
      'Aplicación de seguimiento para recién nacidos respetuosa con su privacidad — sin telemetría, sin nube, sus datos permanecen en su dispositivo.';

  @override
  String get aboutAttributionsSectionTitle => 'Créditos y atribuciones';

  @override
  String get aboutFlaticonCredit =>
      'Icono splash proporcionado por Flaticon (Magnific)';

  @override
  String get aboutLicenseLabel =>
      'Licencia MIT — Código fuente abierto disponible en GitHub';

  @override
  String get close => 'Cerrar';

  @override
  String get menuTileSync => 'Sincronizar dispositivos';

  @override
  String get menuTileSyncHelp => 'Vincular un teléfono de su red Wi-Fi';

  @override
  String get syncScreenTitle => 'Sincronizar dispositivos';

  @override
  String get syncStorageUnavailable =>
      'No se pudieron leer los dispositivos vinculados en el almacenamiento seguro de este teléfono. No se ha compartido nada.';

  @override
  String get syncConsentTitle => 'Sincronización por red local';

  @override
  String get syncConsentLead =>
      'Esta función enlaza un teléfono con este, en su propia red Wi-Fi, para que compartan los datos de un mismo bebé sin subir nada.';

  @override
  String get syncConsentPointNetwork =>
      'Solo se ven los teléfonos de la misma red local — su Wi-Fi doméstico. Nada pasa por un servidor, porque no hay servidor.';

  @override
  String get syncConsentPointEncrypted =>
      'Todo lo que se envía va cifrado con una clave creada durante la vinculación, y esa clave nunca sale de los dos teléfonos.';

  @override
  String get syncConsentPointManual =>
      'Nada ocurre solo. Ningún teléfono escucha, se anuncia ni envía hasta que pulse un botón de esta pantalla.';

  @override
  String get syncConsentPointCode =>
      'Durante la vinculación, los dos teléfonos muestran un código de seis cifras. Continúe solo si ambos códigos son idénticos: es lo que impide que el teléfono de un tercero se cuele entre ustedes.';

  @override
  String get syncConsentPointReview =>
      'Una sincronización nunca reescribe sus datos sola. Lo que envió el otro teléfono se le muestra primero, y usted elige qué fusionar.';

  @override
  String get syncConsentPointOff =>
      'Desactivarlo olvida de golpe todos los dispositivos vinculados. La clave del otro teléfono deja de funcionar.';

  @override
  String get syncConsentEnable => 'Activar la sincronización de dispositivos';

  @override
  String get syncEnabledToast => 'Sincronización de dispositivos activada';

  @override
  String get syncThisDeviceTitle => 'Este teléfono';

  @override
  String get syncThisDeviceDescription =>
      'El nombre que el otro teléfono ve durante la vinculación. Dé nombres distintos a los dos teléfonos.';

  @override
  String syncThisDeviceHelp(String id) {
    return 'ID de dispositivo $id';
  }

  @override
  String get syncRenameAction => 'Renombrar';

  @override
  String get syncRenameTitle => 'Nombre de este teléfono';

  @override
  String get syncRenameHint => 'p. ej. Teléfono de papá';

  @override
  String get syncRenameConfirm => 'Guardar';

  @override
  String get syncPairedTitle => 'Dispositivos vinculados';

  @override
  String get syncPairedDescription =>
      'Cada dispositivo de esta lista guarda una clave que solo estos dos teléfonos tienen.';

  @override
  String get syncPairedEmpty => 'Todavía no hay dispositivos vinculados.';

  @override
  String get syncPeerNeverSynced => 'Vinculado, nunca sincronizado';

  @override
  String syncPeerLastSynced(String time) {
    return 'Última sincronización $time';
  }

  @override
  String syncTimestamp(String date, String time) {
    return '$date a las $time';
  }

  @override
  String get syncPeerSync => 'Sincronizar';

  @override
  String get syncAutoTitle => 'Sincronización automática';

  @override
  String get syncAutoSubtitle =>
      'Intercambia datos automáticamente mientras ambos teléfonos están en uso, en la misma red Wi-Fi. Nunca en segundo plano: cada fusión sigue esperando su confirmación.';

  @override
  String get syncPeerRevoke => 'Olvidar este dispositivo';

  @override
  String syncPeerRevokeTitle(String label) {
    return '¿Olvidar $label?';
  }

  @override
  String get syncPeerRevokeBody =>
      'Los dos teléfonos ya no podrán sincronizarse. No se borra nada aquí ni allí, solo la clave que les permitía comunicarse.';

  @override
  String get syncPeerRevokeConfirm => 'Olvidar';

  @override
  String get syncPeerRevokeDone => 'Dispositivo olvidado';

  @override
  String get syncPeerUnreachable =>
      'El otro dispositivo no responde: vuélvalo a vincular o elimínelo.';

  @override
  String get syncPairNewTitle => 'Vincular un dispositivo nuevo';

  @override
  String get syncPairNewDescription =>
      'Los dos teléfonos necesitan Mamadera abierto en esta pantalla, en el mismo Wi-Fi.';

  @override
  String get syncPairInstruction =>
      'En el otro teléfono, elija lo contrario de lo que elija aquí: uno espera, el otro busca.';

  @override
  String get syncPairWait => 'Esperar al otro teléfono';

  @override
  String get syncPairSearch => 'Buscar en la red';

  @override
  String get syncPairRescan => 'Buscar otra vez';

  @override
  String get syncPairWithThisDevice => 'Vincular';

  @override
  String get syncScanButton => 'Escanear el código del otro teléfono';

  @override
  String get syncScanConsentTitle =>
      'Acceso a la cámara para escanear el código';

  @override
  String get syncScanConsentBody =>
      'Mamadera abre la cámara una vez, para leer el código del otro teléfono. La imagen se queda en este teléfono: se decodifica aquí, y nunca se guarda ni se envía.';

  @override
  String get syncScanConsentContinue => 'Abrir la cámara';

  @override
  String get syncScanCameraDenied =>
      'Mamadera no pudo abrir la cámara. Compruebe el acceso a la cámara de Mamadera en los ajustes de su teléfono y vuelva a escanear.';

  @override
  String get syncScanNotMamadera => 'Ese no es un código de Mamadera.';

  @override
  String get syncScanRescan => 'Escanear de nuevo';

  @override
  String get syncScanCompareAddress =>
      'Compruebe esta dirección con la que aparece en la pantalla del otro teléfono antes de continuar — así sabrá que llegas al dispositivo correcto.';

  @override
  String get syncScanConnect => 'Conectarse a este dispositivo';

  @override
  String get syncQrNoAddress =>
      'Este teléfono no tiene ninguna dirección de red local que poner en el código. Conéctelo a una red y vuelva a empezar el emparejamiento.';

  @override
  String get syncQrPickAddress =>
      'Este teléfono tiene varias direcciones locales. Elija la en la que está el otro teléfono:';

  @override
  String syncPeerAddress(String host, int port) {
    return '$host, puerto $port';
  }

  @override
  String get syncNoPeersFound =>
      'No se encontró ningún Mamadera en esta red. Abra esta pantalla en los dos teléfonos y compruebe que están en el mismo Wi-Fi.';

  @override
  String get syncUnknownDevice => 'el otro teléfono';

  @override
  String syncCodeQuestion(String peer) {
    return '¿$peer muestra el mismo código?';
  }

  @override
  String get syncCodeHelp =>
      'Compruebe la pantalla del otro teléfono. Si los códigos difieren, cancelen los dos — no continúe.';

  @override
  String get syncCodeMatch => 'Los códigos son iguales';

  @override
  String get syncCodeNoMatch => 'Son diferentes';

  @override
  String get syncConnecting => 'Conectando…';

  @override
  String get syncWaitingForPeer => 'Esperando al otro teléfono…';

  @override
  String get syncExchanging => 'Intercambiando…';

  @override
  String syncSendingBytes(String size) {
    return 'Enviando $size…';
  }

  @override
  String syncReceivingBytes(String size) {
    return 'Recibiendo $size…';
  }

  @override
  String get syncPeerReady => 'El otro teléfono envió sus datos';

  @override
  String get syncPeerReadyHelp =>
      'Todavía no ha cambiado nada en este teléfono. Revise lo enviado y decida fusionarlo.';

  @override
  String get syncReviewButton => 'Revisar y fusionar';

  @override
  String get syncDiscardButton => 'Descartar lo enviado';

  @override
  String get syncDonePaired => 'Vinculado. Ya puede sincronizar.';

  @override
  String get syncDoneNothingNew => 'Nada nuevo que fusionar.';

  @override
  String get syncDoneMerged => 'Sincronización terminada.';

  @override
  String get syncTurnOffAction =>
      'Desactivar y olvidar los dispositivos vinculados';

  @override
  String get syncTurnOffTitle =>
      '¿Desactivar la sincronización de dispositivos?';

  @override
  String get syncTurnOffBody =>
      'Se olvidan todos los dispositivos vinculados y este teléfono deja de esperar a ninguno. Los archivos de copia exportados siguen funcionando.';

  @override
  String get syncTurnOffConfirm => 'Desactivar';

  @override
  String get syncTurnOffDone => 'Sincronización de dispositivos desactivada';

  @override
  String get syncFailedCodeDeclined =>
      'Canceló la vinculación en este teléfono.';

  @override
  String get syncFailedPeerRejected =>
      'El otro teléfono rechazó la vinculación.';

  @override
  String get syncFailedAuthentication =>
      'La vinculación no se confirmó. No se compartió nada.';

  @override
  String get syncAuthRemoveAction => 'Eliminar esta vinculación';

  @override
  String get syncAuthRevokedHint =>
      'El otro dispositivo ya no reconoce esta vinculación. Elimínela aquí o vuélvala a vincular.';

  @override
  String get syncFailedReplay =>
      'Esta sesión se detuvo porque un mensaje llegó dos veces. Vuelva a empezar.';

  @override
  String get syncFailedExpired =>
      'La ventana de vinculación se cerró. Vuelva a empezar en los dos teléfonos.';

  @override
  String get syncFailedVersion =>
      'El otro teléfono habla otra versión de sincronización. Actualice las dos aplicaciones.';

  @override
  String get syncFailedTooLarge =>
      'Demasiados datos para enviar de una vez. Use un archivo de copia.';

  @override
  String get syncFailedMalformed =>
      'Un mensaje llegó en una forma que esta versión no entiende.';

  @override
  String get syncFailedInterrupted =>
      'La conexión se cortó durante la transferencia. No se cambió nada.';

  @override
  String get syncFailedTransport =>
      'La red rechazó la conexión. Compruebe que los dos teléfonos están en el mismo Wi-Fi.';

  @override
  String get syncFailedCancelled => 'Cancelado.';

  @override
  String get syncFailedRateLimited =>
      'Demasiados intentos de vinculación. Espere un minuto y vuelva a empezar en los dos teléfonos.';

  @override
  String get syncFailedEndpointRefused =>
      'No está en la misma red Wi-Fi — vuelva a escanear el código del otro teléfono.';

  @override
  String get syncFailedWindowNonceExpired =>
      'Ese código ha caducado — vuelva a escanear el código del otro teléfono.';

  @override
  String syncCodeUnverifiedName(String name) {
    return 'El nombre «$name» lo eligió el propio dispositivo — el código, no el nombre, es lo que lo identifica.';
  }
}
