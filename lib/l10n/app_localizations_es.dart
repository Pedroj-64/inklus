// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonOk => 'Aceptar';

  @override
  String get commonRestore => 'Restaurar';

  @override
  String get commonShare => 'Compartir';

  @override
  String get commonGotIt => 'Entendido';

  @override
  String commonError(String error) {
    return 'Error: $error';
  }

  @override
  String get settingsTitle => 'Configuración';

  @override
  String settingsSubtitle(String version) {
    return 'Inklus $version · tus notas se guardan en este dispositivo';
  }

  @override
  String get settingsSectionDrive => 'Google Drive';

  @override
  String get settingsSectionAppearance => 'Apariencia';

  @override
  String get settingsSectionFiles => 'Copias y archivos';

  @override
  String get settingsSectionTools => 'Herramientas';

  @override
  String get settingsSectionAbout => 'Acerca de';

  @override
  String get settingsImportTitle => 'Importar .inklus o respaldo';

  @override
  String get settingsImportSubtitle =>
      'Un cuaderno (.inklus) o un respaldo completo (.zip); se reconoce solo';

  @override
  String get settingsExportTitle => 'Exportar respaldo completo';

  @override
  String get settingsExportSubtitle =>
      'Todos los cuadernos, imágenes y papelera en un .zip';

  @override
  String get settingsAutosaveTitle => 'Guardado automático';

  @override
  String get settingsAutosaveSubtitle =>
      'Cada cambio se guarda al instante en este dispositivo. Al abrir y cerrar una nota se guarda una versión (menú ⋮ → Historial de versiones).';

  @override
  String get settingsStatsTitle => 'Estadísticas de escritura';

  @override
  String get settingsStatsSubtitle => 'Trazos, páginas, rachas y actividad';

  @override
  String get settingsRemindersTitle => 'Recordatorios';

  @override
  String get settingsRemindersSubtitle => 'Avisos vinculados a tus cuadernos';

  @override
  String get settingsTrashTitle => 'Papelera';

  @override
  String get settingsTrashSubtitle => 'Recupera cuadernos y notas eliminados';

  @override
  String get settingsAppTagline => 'Escritura a mano para tablets con lápiz';

  @override
  String get settingsFreeTitle => 'Libre y gratuito';

  @override
  String get settingsFreeSubtitle =>
      'Código abierto (GPL-3.0). Sin funciones de pago, sin anuncios y sin analítica.';

  @override
  String get settingsPrivacyTitle => 'Política de privacidad';

  @override
  String get settingsPrivacySubtitle => 'Qué datos maneja la app y adónde van';

  @override
  String get settingsSourceTitle => 'Código fuente';

  @override
  String get settingsSourceSubtitle =>
      'Informa de un fallo o sugiere mejoras en GitHub';

  @override
  String get settingsErrorLogTitle => 'Registro de errores';

  @override
  String get settingsErrorLogSubtitle =>
      'Se guarda solo en este dispositivo; puedes compartirlo para ayudar a corregir un fallo';

  @override
  String get settingsErrorLogEmpty => 'No hay errores registrados';

  @override
  String settingsErrorLogCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errores registrados',
      one: '1 error registrado',
    );
    return '$_temp0';
  }

  @override
  String get settingsErrorLogShareSubtitle =>
      'Por correo o en un issue de GitHub';

  @override
  String get settingsErrorLogClear => 'Borrar registro';

  @override
  String get settingsErrorLogCleared => 'Registro borrado';

  @override
  String settingsErrorLogSubject(String version) {
    return 'Registro de errores de Inklus $version';
  }

  @override
  String settingsOpenFailed(String url) {
    return 'No se pudo abrir $url';
  }

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsLowPowerTitle => 'Modo ahorro';

  @override
  String get settingsLowPowerSubtitle =>
      'Menos memoria para tablets y móviles modestos: imágenes más ligeras. Se aplica al abrir la siguiente nota.';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeDark => 'Oscuro';

  @override
  String get settingsThemeSystem => 'Sistema';

  @override
  String get driveConnected => 'Conectado';

  @override
  String get driveCloudCopy => 'Copia en la nube';

  @override
  String get driveGoogleAccount => 'Cuenta de Google';

  @override
  String get driveOptionalPitch =>
      'Opcional: guarda una copia de tus notas en tu Google Drive';

  @override
  String get driveConnect => 'Conectar';

  @override
  String get driveUploadNow => 'Subir ahora';

  @override
  String get driveUploadNowSubtitle =>
      'Sube las notas de los cuadernos con sincronización activa';

  @override
  String get driveRestore => 'Restaurar desde Drive';

  @override
  String get driveRestoreSubtitle =>
      'Trae las versiones más recientes y recupera las notas que no estén en este dispositivo';

  @override
  String get driveNoteVersions => 'Versiones de una nota';

  @override
  String get driveNoteVersionsSubtitle =>
      'En el editor: ⋮ → Historial de versiones';

  @override
  String get driveSwitchAccount => 'Cambiar de cuenta';

  @override
  String get driveSignOut => 'Cerrar sesión';

  @override
  String get driveAccount => 'Cuenta';

  @override
  String driveConnectedAs(String email) {
    return 'Conectado como $email';
  }

  @override
  String get driveNotConfigured => 'Google no está configurado';

  @override
  String get driveSignOutQuestion => '¿Cerrar sesión?';

  @override
  String get driveSignOutBody =>
      'Dejarán de subirse copias a Google Drive. Las copias que ya están en Drive no se borran.';

  @override
  String get driveSignedOut => 'Sesión cerrada';

  @override
  String driveUploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas subidas a Drive',
      one: '1 nota subida a Drive',
      zero: 'No hay cuadernos con sincronización activa',
    );
    return '$_temp0';
  }

  @override
  String get driveRestoreBody =>
      'Las notas de este dispositivo se reemplazan solo si la copia de Drive es más reciente. Las que no existan aquí vuelven a su cuaderno (o a uno nuevo \"Recuperado de Drive\").';

  @override
  String get backupSaveTitle => 'Guardar respaldo de Inklus';

  @override
  String get backupSaved => 'Respaldo guardado';

  @override
  String get driveSignInIncomplete => 'No se completó el inicio de sesión';

  @override
  String get driveDetails => 'Detalles';

  @override
  String get driveSignInHelpTitle => 'No se pudo iniciar sesión';

  @override
  String driveSignInHelpBody(String details) {
    return 'Si cerraste el selector de cuentas, no pasa nada. Si elegiste una cuenta y no se conectó, casi siempre es que la firma de esta app (SHA-1) no está registrada en Google Cloud para com.inklus.inklus.\n\nDetalle técnico:\n$details';
  }

  @override
  String get driveNotebooksTitle => 'Cuadernos que se sincronizan';

  @override
  String get driveNotebooksSubtitle =>
      'Cada cuaderno se guarda en Drive → Inklus → su carpeta. Elige cuáles.';

  @override
  String get driveNotebooksEmpty => 'Aún no hay cuadernos.';

  @override
  String get driveSyncMenu => 'Sincronizar con Drive';

  @override
  String get driveSyncEnabled => 'Sincronización activada';

  @override
  String get driveSyncDisabled => 'Sincronización desactivada';

  @override
  String get textEditHint => 'Escribe aquí…';

  @override
  String get textEditMove => 'Mover caja';

  @override
  String get textEditWidth => 'Ancho de la caja';

  @override
  String get textEditSmaller => 'Más pequeño';

  @override
  String get textEditLarger => 'Más grande';

  @override
  String get textEditBold => 'Negrita';

  @override
  String get textEditItalic => 'Cursiva';

  @override
  String get textEditUnderline => 'Subrayado';

  @override
  String get textEditStrike => 'Tachado';

  @override
  String get textEditColor => 'Color del texto';

  @override
  String get textEditHighlight => 'Resaltar';

  @override
  String get textEditAlign => 'Alineación';

  @override
  String get textEditSpacing => 'Interlineado';

  @override
  String get textEditLinkActive => 'Enlace a página (activo)';

  @override
  String get textEditLink => 'Vincular a página';

  @override
  String get textEditDelete => 'Eliminar caja';

  @override
  String get textEditDone => 'Listo';

  @override
  String get textEditWholeBox => 'Toda la caja';

  @override
  String get textEditNoHighlight => 'Sin resaltado';

  @override
  String get textEditUnlink => 'Quitar enlace';

  @override
  String commonPageN(int n) {
    return 'Página $n';
  }

  @override
  String get marketWhereTemplate => 'en Plantilla de la página';

  @override
  String get marketWherePalette => 'en los colores de cada pluma';

  @override
  String get marketWhereStickers => 'en Más herramientas → Insertar sticker';

  @override
  String get marketHeroTitle => 'Descubre y personaliza';

  @override
  String get marketHeroSubtitle =>
      'Plantillas, paletas y stickers de la comunidad. Gratis y de licencia libre.';

  @override
  String get marketSearch => 'Buscar paquetes';

  @override
  String get marketTitle => 'Marketplace';

  @override
  String get marketOfflineCache => 'Sin conexión: último catálogo descargado';

  @override
  String get marketOfflineBundled =>
      'Sin conexión: paquetes incluidos en la app';

  @override
  String get marketAll => 'Todo';

  @override
  String get marketTemplates => 'Plantillas';

  @override
  String get marketPalettes => 'Paletas';

  @override
  String get marketStickers => 'Stickers';

  @override
  String get marketPalette => 'Paleta';

  @override
  String get marketNoResults => 'No hay paquetes que coincidan';

  @override
  String get marketRemove => 'Quitar';

  @override
  String get marketInstall => 'Instalar';

  @override
  String marketUninstalled(String name) {
    return '«$name» desinstalado';
  }

  @override
  String marketInstalled(String name, String where) {
    return '«$name» instalado: $where';
  }

  @override
  String marketInstallFailed(String name, String error) {
    return 'No se pudo instalar «$name»: $error';
  }

  @override
  String get createTplBlank => 'Blanco';

  @override
  String get createTplRuled => 'Rayas';

  @override
  String get createTplGrid => 'Cuadrícula';

  @override
  String get createTplDots => 'Puntos';

  @override
  String get createTplMusic => 'Pentagrama';

  @override
  String get createTplPlanner => 'Agenda';

  @override
  String get createTplHabit => 'Hábitos';

  @override
  String get createTplCornell => 'Cornell';

  @override
  String get createTplWeekly => 'Semana';

  @override
  String get createTplMonthly => 'Mes';

  @override
  String get createTplTodo => 'Tareas';

  @override
  String get createTplStoryboard => 'Storyboard';

  @override
  String get createTplMillimeter => 'Milimetrado';

  @override
  String get createTplSheet => 'Hoja A4';

  @override
  String get createTitle => 'Nuevo cuaderno';

  @override
  String get createName => 'Nombre';

  @override
  String get createNameHint => 'Mi cuaderno';

  @override
  String get createCover => 'Portada';

  @override
  String get createYourImage => 'Tu imagen';

  @override
  String get createChangeImage => 'Cambiar imagen';

  @override
  String get createColor => 'Color';

  @override
  String get createNext => 'Siguiente';

  @override
  String get createInfinite => 'Lienzo infinito';

  @override
  String get createInfiniteOn => 'El lienzo se alarga al escribir';

  @override
  String get createInfiniteOff => 'Hoja de tamaño fijo (A4)';

  @override
  String get createAction => 'Crear cuaderno';

  @override
  String createDefaultName(int n) {
    return 'Cuaderno $n';
  }

  @override
  String get libRenameTitle => 'Renombrar cuaderno';

  @override
  String get libDeleteTitle => 'Eliminar cuaderno';

  @override
  String get libDelete => 'Eliminar';

  @override
  String get commonSave => 'Guardar';

  @override
  String get libSortTitle => 'Ordenar cuadernos';

  @override
  String get libSortNewestFirst => 'Más recientes primero';

  @override
  String get libSortOldestFirst => 'Más antiguos primero';

  @override
  String get libSortTitleAZ => 'Título A → Z';

  @override
  String get libSortTitleZA => 'Título Z → A';

  @override
  String get libNavAll => 'Todos';

  @override
  String get libNavRecent => 'Recientes';

  @override
  String get libNavFavorites => 'Favoritos';

  @override
  String get libImport => 'Importar .inklus';

  @override
  String get libTrash => 'Papelera';

  @override
  String get libLightMode => 'Modo claro';

  @override
  String get libDarkMode => 'Modo oscuro';

  @override
  String get libMoreOptions => 'Más opciones';

  @override
  String get libMyNotebooks => 'Mis cuadernos';

  @override
  String get libClearFilter => 'Quitar filtro';

  @override
  String get libSearchHint => 'Buscar por nombre o etiqueta';

  @override
  String get libSearchInNotes =>
      'Buscar dentro de las notas (texto y escritura)';

  @override
  String get libSearchContent => 'En el contenido';

  @override
  String get libSortNewest => 'Más recientes';

  @override
  String get libSortOldest => 'Más antiguos';

  @override
  String get libSortNameAZ => 'Nombre A–Z';

  @override
  String get libSortNameZA => 'Nombre Z–A';

  @override
  String get libGrid => 'Cuadrícula';

  @override
  String get libList => 'Lista';

  @override
  String get libNoResults => 'No se encontraron cuadernos';

  @override
  String get libEmptyTitle => 'Empieza a escribir';

  @override
  String get libNoResultsHint => 'Prueba con otro nombre o etiqueta.';

  @override
  String get libUnfavorite => 'Quitar de favoritos';

  @override
  String get libFavorite => 'Añadir a favoritos';

  @override
  String get libRename => 'Renombrar';

  @override
  String get libDuplicate => 'Duplicar';

  @override
  String get libTags => 'Etiquetas';

  @override
  String get libSyncOff => 'Dejar de sincronizar con Drive';

  @override
  String get libMoveToTrash => 'Mover a la papelera';

  @override
  String get libNotebookOptions => 'Opciones del cuaderno';

  @override
  String libSyncWillSync(String title) {
    return '«$title» se sincronizará con Drive';
  }

  @override
  String libSyncStopped(String title) {
    return '«$title» ya no se sincroniza';
  }

  @override
  String libDeleteBody(String title) {
    return 'Se enviará \"$title\" a la papelera. Podrás recuperarlo desde ahí.';
  }

  @override
  String libImportError(String error) {
    return 'Error al importar: $error';
  }

  @override
  String libCountAll(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total cuadernos',
      one: '1 cuaderno',
    );
    return '$_temp0';
  }

  @override
  String libCountOf(int shown, int total) {
    return '$shown de $total cuadernos';
  }

  @override
  String libNotebookSemantics(String title, String when) {
    return 'Cuaderno $title, $when';
  }

  @override
  String get libEmptyHint =>
      'Crea un cuaderno nuevo o importa uno existente\\npara comenzar.';

  @override
  String get noteRenameTitle => 'Renombrar nota';

  @override
  String get noteDeleteTitle => 'Eliminar nota';

  @override
  String get noteNew => 'Nueva nota';

  @override
  String get noteNameHint => 'Mi nota';

  @override
  String get noteCreate => 'Crear';

  @override
  String get noteEmptyTitle => 'Sin notas';

  @override
  String get noteEmptyHint => 'Crea tu primera nota para empezar a escribir.';

  @override
  String get noteCreateAction => 'Crear nota';

  @override
  String get noteOptions => 'Opciones';

  @override
  String get timeNow => 'ahora';

  @override
  String get tplInfiniteHint => 'Infinitas se alargan al escribir';

  @override
  String get tplOwn => 'Imagen o PDF';

  @override
  String get tplFromMarket => 'Del marketplace';

  @override
  String get tplMine => 'Mis plantillas';

  @override
  String get tplSaveCurrent => 'Guardar actual';

  @override
  String get tplCustomize => 'Personalizar';

  @override
  String get tplLineColor => 'Color de línea';

  @override
  String get tplSpacing => 'Separación';

  @override
  String get tplFixedSheet => 'Hoja de tamaño fijo';

  @override
  String get tplSheetSize => 'Tamaño de hoja';

  @override
  String get tplLetter => 'Carta';

  @override
  String get tplHowTitle => '¿Cómo usar la plantilla?';

  @override
  String get tplHowBody =>
      'La imagen se usará como fondo para escribir encima.';

  @override
  String get tplAsSheet => 'Como hoja fija';

  @override
  String get tplAsFill => 'Relleno infinito';

  @override
  String get tplOnlyImage => 'Solo se pueden guardar plantillas con imagen';

  @override
  String get tplSaveTitle => 'Guardar plantilla';

  @override
  String get tplDefaultName => 'Mi plantilla';

  @override
  String get tplSaved => 'Plantilla guardada';

  @override
  String get tplDeleteTitle => 'Eliminar plantilla';

  @override
  String get tplDeleteBody => '¿Eliminar esta plantilla guardada?';

  @override
  String get colorCustomTitle => 'Color personalizado';

  @override
  String get colorCurrent => 'Actual';

  @override
  String get colorNew => 'Nuevo';

  @override
  String get colorWheel => 'Rueda';

  @override
  String get colorHue => 'Matiz';

  @override
  String get colorSaturation => 'Saturación';

  @override
  String get colorBrightness => 'Brillo';

  @override
  String get colorUse => 'Usar';

  @override
  String timeMinAgo(int n) {
    return 'hace $n min';
  }

  @override
  String timeHoursAgo(int n) {
    return 'hace $n h';
  }

  @override
  String timeDaysAgo(int n) {
    return 'hace $n d';
  }

  @override
  String get timeDeletedNow => 'eliminado ahora';

  @override
  String timeDeletedMin(int n) {
    return 'eliminado hace $n min';
  }

  @override
  String timeDeletedHours(int n) {
    return 'eliminado hace $n h';
  }

  @override
  String timeDeletedDays(int n) {
    return 'eliminado hace $n días';
  }

  @override
  String timeDeletedOn(String date) {
    return 'eliminado $date';
  }

  @override
  String noteDeleteBody(String title) {
    return 'Se eliminará \"$title\" de este cuaderno.';
  }

  @override
  String noteDefaultName(int n) {
    return 'Nota $n';
  }

  @override
  String noteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas',
      one: '1 nota',
    );
    return '$_temp0';
  }

  @override
  String notePageCount(int count, String when) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0 · $when';
  }

  @override
  String tplImageLoadFailed(String error) {
    return 'No se pudo cargar la imagen: $error';
  }

  @override
  String tplSaveFailed(String error) {
    return 'Error al guardar: $error';
  }

  @override
  String get colorSliders => 'Sliders';

  @override
  String get selPaste => 'Pegar';

  @override
  String get selCopy => 'Copiar';

  @override
  String get selCopied => 'Copiado';

  @override
  String get selThinner => 'Más fino';

  @override
  String get selThicker => 'Más grueso';

  @override
  String get selToText => 'Convertir a texto';

  @override
  String get selDeselect => 'Deseleccionar';

  @override
  String get selNoText => 'No se reconoció texto en la selección';

  @override
  String get selConvert => 'Convertir';

  @override
  String get popPenType => 'Tipo de pluma';

  @override
  String get popThickness => 'Grosor';

  @override
  String get popStraighten => 'Enderezar figuras';

  @override
  String get popNo => 'No';

  @override
  String get popOnHold => 'Al mantener';

  @override
  String get popAlways => 'Siempre';

  @override
  String get popShapeOffHint => 'Los trazos quedan tal cual.';

  @override
  String get popShapeHoldHint =>
      'Dibuja una figura y deja el lápiz quieto al final: se endereza. Sin levantarlo, muévelo para ajustarla. Deshacer recupera tu trazo.';

  @override
  String get popShapeAlwaysHint =>
      'Toda figura reconocible se endereza al soltar.';

  @override
  String get popAdvanced => 'Ajustes avanzados del trazo';

  @override
  String get popMode => 'Modo';

  @override
  String get popPartial => 'Parcial';

  @override
  String get popStroke => 'Trazo';

  @override
  String get popHighlighter => 'Resaltador';

  @override
  String get popEraseOff => 'Borra solo lo que tocas, como una goma.';

  @override
  String get popEraseStroke => 'Borra el trazo entero al tocarlo.';

  @override
  String get popEraseHighlighter =>
      'Solo borra resaltador; la tinta no se toca.';

  @override
  String get popSize => 'Tamaño';

  @override
  String get tbBackToLibrary => 'Volver a la biblioteca';

  @override
  String get tbHidePages => 'Ocultar páginas';

  @override
  String get tbPages => 'Páginas';

  @override
  String get tbHideLayers => 'Ocultar capas';

  @override
  String get tbLayers => 'Capas';

  @override
  String get tbInsertImage => 'Insertar imagen';

  @override
  String get tbRuler => 'Regla';

  @override
  String get tbRulerNext => 'Regla (toca: transportador)';

  @override
  String get tbProtractorNext => 'Transportador (toca: ocultar)';

  @override
  String get tbMoveSelect => 'Mover / seleccionar imágenes y trazos';

  @override
  String get tbFill => 'Rellenar área';

  @override
  String get tbHideMagnifier => 'Ocultar lupa';

  @override
  String get tbMagnifier => 'Lupa';

  @override
  String get tbLaserOff => 'Desactivar puntero láser';

  @override
  String get tbLaser => 'Puntero láser';

  @override
  String get tbInsertSticker => 'Insertar sticker';

  @override
  String get tbPageTemplate => 'Plantilla de la página';

  @override
  String get tbMoreTools => 'Más herramientas';

  @override
  String get tbUndo => 'Deshacer';

  @override
  String get tbRedo => 'Rehacer';

  @override
  String get pgUnbookmark => 'Quitar marcador';

  @override
  String get pgBookmark => 'Marcar página';

  @override
  String get pgShowAll => 'Mostrar todas';

  @override
  String get pgOnlyBookmarked => 'Solo marcadas';

  @override
  String get commonClose => 'Cerrar';

  @override
  String get pgOptions => 'Opciones de la página';

  @override
  String get pgNew => 'Nueva página';

  @override
  String get tagTitle => 'Etiquetas del cuaderno';

  @override
  String get tagSubtitle =>
      'Para encontrarlo y agruparlo en carpetas inteligentes';

  @override
  String get tagActive => 'Etiquetas activas';

  @override
  String get tagOthers => 'Otras etiquetas';

  @override
  String get tagNew => 'Nueva etiqueta…';

  @override
  String get tagAdd => 'Añadir etiqueta';

  @override
  String get tagSave => 'Guardar etiquetas';

  @override
  String get trashDeleteForever => 'Eliminar definitivamente';

  @override
  String get trashEmptyTitle => 'Vaciar papelera';

  @override
  String get trashEmpty => 'Vaciar';

  @override
  String get trashSubtitleEmpty => 'Lo que elimines se guarda aquí 30 días';

  @override
  String get trashEmptyState => 'Papelera vacía';

  @override
  String get trashLegacy => 'Cuaderno (formato antiguo)';

  @override
  String get trashNote => 'Nota';

  @override
  String get trashReturn => 'Devolver a su cuaderno';

  @override
  String get strokeSubtitle => 'Presión, suavizado y fluidez del trazo';

  @override
  String get strokeNone =>
      'El borrador y la selección no tienen opciones de trazo.';

  @override
  String get strokeQuickSize => 'Tamaño rápido';

  @override
  String get strokePressure => 'Variación con la presión';

  @override
  String get strokePressureDesc => 'Cuánto cambia el grosor al apretar';

  @override
  String get strokeSmoothing => 'Suavizado';

  @override
  String get strokeSmoothingDesc => 'Redondea las curvas del trazo';

  @override
  String get strokeStabilizer => 'Estabilizador';

  @override
  String get strokeStabilizerDesc => 'Reduce el temblor del pulso';

  @override
  String get strokeReset => 'Restablecer ajustes';

  @override
  String get sizeThin => 'Fino';

  @override
  String get sizeMedium => 'Medio';

  @override
  String get sizeThick => 'Grueso';

  @override
  String get sizeExtra => 'Extra';

  @override
  String get sizeSmall => 'Pequeño';

  @override
  String get sizeLarge => 'Grande';

  @override
  String get toolPen => 'Bolígrafo';

  @override
  String get toolPencil => 'Lápiz';

  @override
  String get toolCalligraphy => 'Pluma caligráfica';

  @override
  String get toolBrush => 'Pincel';

  @override
  String get toolMarker => 'Marcador';

  @override
  String get toolSpray => 'Aerosol';

  @override
  String get toolEraser => 'Borrador';

  @override
  String get toolSelect => 'Mover / seleccionar';

  @override
  String get toolLasso => 'Lazo';

  @override
  String get toolFill => 'Rellenar';

  @override
  String get toolText => 'Texto';

  @override
  String selRecognizeFailed(String error) {
    return 'No se pudo reconocer: $error';
  }

  @override
  String tbPenSlot(String tool, int n) {
    return '$tool $n';
  }

  @override
  String get canvasSemantics => 'Lienzo de dibujo';

  @override
  String tbPageOf(int n, int total) {
    return 'Pág. $n de $total';
  }

  @override
  String pgPagesCount(int n) {
    return 'Páginas ($n)';
  }

  @override
  String strokeOptionsOf(String tool) {
    return 'Opciones de $tool';
  }

  @override
  String trashRestoredMsg(String title) {
    return '\"$title\" restaurado';
  }

  @override
  String trashPurgeBody(String title) {
    return 'Se eliminará \"$title\" permanentemente. Esta acción no se puede deshacer.';
  }

  @override
  String trashEmptyBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
    );
    return 'Se eliminarán permanentemente $_temp0. Esta acción no se puede deshacer.';
  }

  @override
  String trashSubtitleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
    );
    return '$_temp0 · se borran solos a los 30 días';
  }

  @override
  String get trashEmptyStateBody =>
      'Los cuadernos y notas que elimines se guardarán aquí durante 30 días antes de borrarse definitivamente.';

  @override
  String trashNotebookKind(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas',
      one: '1 nota',
    );
    return 'Cuaderno · $_temp0';
  }

  @override
  String trashNoteOf(String title) {
    return 'Nota de «$title»';
  }

  @override
  String get trashLeftTomorrow => 'se borra mañana';

  @override
  String trashLeftDays(int n) {
    return 'quedan $n días';
  }

  @override
  String trashInfoLine(String what, String deleted, String left) {
    return '$what · $deleted · $left';
  }

  @override
  String get edLayerLocked => 'Capa bloqueada — desbloquea para editar';

  @override
  String get expTitle => 'Opciones de exportación';

  @override
  String get expLow => 'Baja (1024 px)';

  @override
  String get expMedium => 'Media (2048 px)';

  @override
  String get expHigh => 'Alta (4096 px)';

  @override
  String get expMax => 'Máxima (8192 px)';

  @override
  String get expTransparent => 'Fondo transparente';

  @override
  String get expTransparentHint => 'Sin plantilla ni papel';

  @override
  String get expStrokesOnly => 'Solo trazos';

  @override
  String get expStrokesOnlyHint => 'Sin imágenes ni plantilla';

  @override
  String get expExport => 'Exportar';

  @override
  String get ocrUnsupported => 'OCR solo está disponible en Android e iOS';

  @override
  String get ocrWorking => 'Reconociendo texto…';

  @override
  String get ocrNoText => 'No se reconoció texto en esta página';

  @override
  String get ocrResultTitle => 'Texto reconocido';

  @override
  String get ocrCopied => 'Texto copiado al portapapeles';

  @override
  String get edGoogleAccount => 'Cuenta Google';

  @override
  String get edSyncedCloud => 'Sincronizado con la nube';

  @override
  String get edRestoreCloud => 'Restaurar desde la nube';

  @override
  String get edRestoreCloudHint => 'Última versión (last-write-wins)';

  @override
  String get edDriveVersions => 'Ver versiones en Drive';

  @override
  String get edUploadInklus => 'Subir archivo .inklus';

  @override
  String get edSyncOnForNotebook => 'Sync: activada para este cuaderno';

  @override
  String get edSyncOffForNotebook => 'Sync: desactivada para este cuaderno';

  @override
  String get edSyncDisabledMsg => 'Sync desactivada para este cuaderno';

  @override
  String get edSyncEnabledMsg => 'Sync activada para este cuaderno';

  @override
  String get edNoteSynced => 'Nota sincronizada con Google Drive';

  @override
  String get edPasswordHint => 'Contraseña (dejar vacío si no está cifrado)';

  @override
  String get edNoCloudCopy =>
      'Todavía no hay ninguna copia de esta nota en Google Drive';

  @override
  String get edNoteRestored => 'Nota restaurada desde Google Drive';

  @override
  String get edIsFullBackup =>
      'Ese archivo es un respaldo completo, no un cuaderno .inklus';

  @override
  String get edNoPassword => 'Sin contraseña';

  @override
  String get edNotebookTitle => 'Título del cuaderno';

  @override
  String get pdfUnsupported =>
      'Importar PDF por ahora solo está disponible en Android/iOS';

  @override
  String get pdfReadFailed => 'No se pudo leer el PDF';

  @override
  String get verRestoreTitle => 'Restaurar versión';

  @override
  String get verRestored => 'Versión restaurada';

  @override
  String get verEncrypted => 'Copia cifrada';

  @override
  String get verPasswordHint => 'Contraseña de la copia';

  @override
  String get verDecrypt => 'Descifrar';

  @override
  String get inkUnsupported =>
      'Reconocer escritura solo está disponible en Android e iOS';

  @override
  String get edDeleteImage => 'Eliminar imagen';

  @override
  String get edExitPresent => 'Salir de presentación';

  @override
  String get edLaserOff => 'Desactivar láser';

  @override
  String get edGoToPage => 'Ir a página';

  @override
  String get edGo => 'Ir';

  @override
  String get edNoStickers => 'Aún no tienes stickers instalados.';

  @override
  String get edOpenMarket => 'Abrir el marketplace';

  @override
  String get edSyncing => 'Sincronizando…';

  @override
  String get edSyncToDrive => 'Sincronizar con Google Drive';

  @override
  String get edSynced => 'Sincronizado';

  @override
  String get edSyncError => 'Error de sincronización';

  @override
  String get menuPagePng => 'Página como imagen (PNG)';

  @override
  String get menuPagePdf => 'Página como PDF';

  @override
  String get menuNotePdf => 'Nota completa (PDF)';

  @override
  String get menuStrokesSvg => 'Trazos (SVG)';

  @override
  String get menuPptx => 'Presentación (PowerPoint)';

  @override
  String get menuInklusCopy => 'Copia .inklus';

  @override
  String get menuShareImage => 'Compartir imagen';

  @override
  String get menuSharePdf => 'Compartir PDF';

  @override
  String get menuShareInklus => 'Compartir .inklus';

  @override
  String get menuExportShare => 'Exportar y compartir';

  @override
  String get menuTemplate => 'Plantilla…';

  @override
  String get menuGoToPage => 'Ir a página…';

  @override
  String get menuImportPdf => 'Importar PDF para anotar';

  @override
  String get menuClearPage => 'Limpiar página';

  @override
  String get menuSearchNote => 'Buscar en la nota';

  @override
  String get menuIndexInk => 'Indexar escritura (para buscarla)';

  @override
  String get menuOcr => 'Reconocer texto (OCR)';

  @override
  String get menuVersions => 'Historial de versiones';

  @override
  String get menuReminder => 'Crear recordatorio';

  @override
  String get menuNightOff => 'Desactivar modo nocturno';

  @override
  String get menuNightOn => 'Modo nocturno de escritura';

  @override
  String get menuPresent => 'Modo presentación';

  @override
  String get menuContinuousScroll => 'Desplazamiento continuo entre hojas';

  @override
  String get menuView => 'Ver';

  @override
  String get clearPageBody =>
      'Se borrará todo el contenido de la página. Puedes deshacerlo después.';

  @override
  String get clearPageAction => 'Limpiar';

  @override
  String get pgPrev => 'Página anterior';

  @override
  String get pgNext => 'Página siguiente';

  @override
  String get zoomOut => 'Alejar';

  @override
  String get zoomFit => 'Ajustar a la vista';

  @override
  String get zoomIn => 'Acercar';

  @override
  String get shareTextPage => 'Página de Inklus';

  @override
  String get shareTextNotebook => 'Cuaderno de Inklus';

  @override
  String edInsertImageFailed(String error) {
    return 'No se pudo insertar la imagen: $error';
  }

  @override
  String expSvgFailed(String error) {
    return 'Error al exportar SVG: $error';
  }

  @override
  String ocrFailed(String error) {
    return 'Error al reconocer texto: $error';
  }

  @override
  String expFailed(String error) {
    return 'Error al exportar: $error';
  }

  @override
  String expPreview(String name) {
    return 'Previsualización: $name';
  }

  @override
  String expSaveDialog(String name) {
    return 'Guardar $name';
  }

  @override
  String expDone(String path) {
    return 'Exportado: $path';
  }

  @override
  String expSaveFailed(String error) {
    return 'No se pudo guardar el archivo: $error';
  }

  @override
  String shareFailed(String error) {
    return 'Error al compartir: $error';
  }

  @override
  String edSignInIncomplete(String detail) {
    return 'No se completó el inicio de sesión. Detalle: $detail';
  }

  @override
  String uploadFailed(String error) {
    return 'Error al subir: $error';
  }

  @override
  String restoreFailed(String error) {
    return 'Error al restaurar: $error';
  }

  @override
  String edFileUploaded(String name) {
    return 'Archivo \"$name\" subido a Google Drive';
  }

  @override
  String pdfImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return 'PDF importado: $_temp0 para anotar';
  }

  @override
  String verRestoreBody(String date) {
    return 'La nota volverá a como estaba el $date.\\n\\nEl estado actual se guarda antes como una versión local, así que puedes deshacer la restauración desde este mismo historial.';
  }

  @override
  String verRestoreFailed(String error) {
    return 'No se pudo restaurar la versión: $error';
  }

  @override
  String pptxFailed(String error) {
    return 'Error al exportar PowerPoint: $error';
  }

  @override
  String reminderCreated(String date, String time) {
    return 'Recordatorio creado para $date a las $time';
  }

  @override
  String inkIndexed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return 'Escritura indexada en $_temp0: ya puedes buscarla';
  }

  @override
  String inkFailed(String error) {
    return 'No se pudo reconocer la escritura: $error';
  }

  @override
  String noteHasPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return 'La nota tiene $_temp0';
  }

  @override
  String stickerInsertFailed(String error) {
    return 'No se pudo insertar el sticker: $error';
  }

  @override
  String get remNoNotebooks => 'No hay cuadernos para vincular';

  @override
  String get remPickNotebook => 'Seleccionar cuaderno';

  @override
  String get remPickHint => 'El recordatorio abrirá este cuaderno';

  @override
  String get remCreated => 'Recordatorio creado';

  @override
  String get remMessageTitle => 'Mensaje del recordatorio';

  @override
  String get remMessageHint => 'Ej: Revisar apuntes de clase';

  @override
  String get remNoMessage => 'Sin mensaje';

  @override
  String get remTitle => 'Recordatorios';

  @override
  String get remSubtitle => 'Avisos vinculados a tus cuadernos';

  @override
  String get remEmptyTitle => 'Sin recordatorios';

  @override
  String get remPending => 'Pendientes';

  @override
  String get remDone => 'Completados';

  @override
  String get statsTitle => 'Estadísticas';

  @override
  String get statsSubtitle => 'Tu actividad de escritura en este dispositivo';

  @override
  String get statsEmptyTitle => 'Sin datos todavía';

  @override
  String get statsStrokes => 'Trazos';

  @override
  String get statsMinutes => 'Minutos';

  @override
  String get statsActiveDays => 'Días activos';

  @override
  String get statsStreaks => 'Rachas';

  @override
  String get statsCurrentStreak => 'Racha actual';

  @override
  String get statsRecord => 'Récord';

  @override
  String get statsActivity => 'Actividad — últimos 30 días';

  @override
  String get statsDaysWithPages => 'Días con páginas nuevas';

  @override
  String get smartTitle => 'Carpetas inteligentes';

  @override
  String get smartSubtitle => 'Organiza tus cuadernos automáticamente';

  @override
  String get smartByColor => 'Por color';

  @override
  String get smartByTag => 'Por etiqueta';

  @override
  String get onbSkip => 'Saltar';

  @override
  String get onbStart => 'Empezar';

  @override
  String get onb1Title => 'Escribe con tu lápiz';

  @override
  String get onb2Title => 'Muévete con los dedos';

  @override
  String get onb3Title => 'Herramientas arriba';

  @override
  String get onb4Title => 'Tus notas son tuyas';

  @override
  String get layerAdd => 'Añadir capa';

  @override
  String get layerRename => 'Renombrar capa';

  @override
  String get verSubtitle => 'Al restaurar, el estado actual se guarda antes';

  @override
  String get verOnDevice => 'En este dispositivo';

  @override
  String get verNoLocal => 'Aún no hay copias locales de esta nota.';

  @override
  String get verOnDrive => 'En Google Drive';

  @override
  String get verNotUploaded => 'Esta nota aún no se ha subido a Drive.';

  @override
  String get smartThisWeek => 'Esta semana';

  @override
  String get smartNoTags => 'Sin etiquetas';

  @override
  String get smartOther => 'Otro';

  @override
  String get colorNone => 'Sin color';

  @override
  String get colorBlue => 'Azul';

  @override
  String get colorGreen => 'Verde';

  @override
  String get colorRed => 'Rojo';

  @override
  String get colorOrange => 'Naranja';

  @override
  String get colorPurple => 'Morado';

  @override
  String get colorPink => 'Rosa';

  @override
  String get colorTurquoise => 'Turquesa';

  @override
  String get colorGray => 'Gris';

  @override
  String get onb1Body =>
      'Apoya la mano sin miedo: Inklus reconoce el lápiz y descarta la palma. La goma del lápiz o el botón lateral borran.';

  @override
  String get onb2Body =>
      'Con el lápiz, un dedo desplaza la página y dos dedos acercan o alejan. Puedes volver a dibujar con el dedo desde la barra.';

  @override
  String get onb3Body =>
      'Toca una herramienta para usarla y tócala otra vez para ver sus opciones: grosor, color, borrador parcial, figuras…';

  @override
  String get onb4Body =>
      'Todo se guarda en este dispositivo, sin cuentas ni anuncios. Si quieres, puedes hacer copia en tu Google Drive.';

  @override
  String get remEmptyBody =>
      'Crea recordatorios vinculados a tus cuadernos para no olvidar nada.';

  @override
  String get statsEmptyBody =>
      'Empieza a escribir en tus cuadernos y tus estadísticas aparecerán aquí.';

  @override
  String get remOverdue => ' · vencido';

  @override
  String statsDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String statsDayTooltip(String date, int strokes, int pages) {
    return '$date: $strokes trazos, $pages páginas';
  }

  @override
  String get searchInNote => 'Buscar en esta nota';

  @override
  String get searchInAll => 'Buscar en todas las notas';

  @override
  String get searchPrompt => 'Escribe para buscar';

  @override
  String searchMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count coincidencias',
      one: '1 coincidencia',
    );
    return '$_temp0';
  }

  @override
  String get searchInfo =>
      'Incluye cajas de texto y la escritura a mano ya reconocida (menú Nota → Indexar escritura).';

  @override
  String get searchTitleMatch => 'Título';

  @override
  String get pgDuplicate => 'Duplicar página';

  @override
  String get pgDelete => 'Eliminar página';

  @override
  String verDriveFailed(String error) {
    return 'No se pudo consultar Drive: $error';
  }

  @override
  String colorSemantics(String hex) {
    return 'Color #$hex';
  }

  @override
  String get errNotInklus =>
      'El archivo no es un cuaderno .inklus ni un respaldo de Inklus.';

  @override
  String get errNotInklusFile => 'No es un cuaderno .inklus válido';

  @override
  String get errNotInklusV2 => 'No es un cuaderno .inklus v2 válido';

  @override
  String get errCatalogTooLarge => 'Catálogo demasiado grande';

  @override
  String errCatalogVersion(String version) {
    return 'Versión de catálogo no soportada: $version';
  }

  @override
  String get errOcrUnsupported => 'OCR solo está disponible en Android e iOS.';

  @override
  String get errNotSignedIn => 'Inicia sesión con Google primero.';

  @override
  String get errEncrypted => 'La copia está cifrada: hace falta la contraseña';

  @override
  String driveConfigBody(String details) {
    return 'Error de configuración de Google (clientConfigurationError).\\n\\nCausa probable: la SHA-1 de la firma de esta app no está registrada en Google Cloud Console para el paquete com.inklus.inklus.\\n\\nSolución:\\n1. Ve a Google Cloud Console → APIs y servicios → Credenciales\\n2. Crea o edita el ID de cliente OAuth de Android con el paquete com.inklus.inklus y la SHA-1 de tu firma\\n3. Habilita Google Sign-In en la pantalla de consentimiento\\n\\nError original: $details';
  }

  @override
  String get noticeStylus =>
      'Lápiz detectado: ahora el dedo desplaza la página. Puedes cambiarlo en ⋮ → Lápiz y botones';

  @override
  String get noticePageDeleted => 'Página eliminada';

  @override
  String get noticeFileUploaded => 'Archivo subido a Google Drive';

  @override
  String importBackupRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cuadernos',
      one: '1 cuaderno',
    );
    return 'Respaldo restaurado: $_temp0';
  }

  @override
  String importNotebookDone(String title, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas',
      one: '1 nota',
    );
    return 'Cuaderno \"$title\" importado ($_temp0)';
  }

  @override
  String importNotebookSimple(String title) {
    return 'Cuaderno \"$title\" importado';
  }

  @override
  String get driveRestoreNone => 'No hay copias de Inklus en tu Google Drive';

  @override
  String get driveRestoreUpToDate => 'Todo está al día: nada que restaurar';

  @override
  String driveRestoreUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas actualizadas',
      one: '1 nota actualizada',
    );
    return '$_temp0';
  }

  @override
  String driveRestoreAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recuperadas',
      one: '1 recuperada',
    );
    return '$_temp0';
  }

  @override
  String get driveRecovered => 'Recuperado de Drive';

  @override
  String get packClassicName => 'Cuadernos clásicos';

  @override
  String get packClassicDesc =>
      'Rayado ancho y estrecho, cuadrícula de 5 mm, puntos y pentagrama.';

  @override
  String get packTechName => 'Papel técnico';

  @override
  String get packTechDesc =>
      'Cuadrícula fina tipo milimetrado y agenda por columnas, en tonos suaves.';

  @override
  String get packStudyName => 'Paleta Estudio';

  @override
  String get packStudyDesc =>
      'Tinta azul y negra, rojo de corrección, verde y naranja para destacar.';

  @override
  String get packPastelName => 'Paleta Pastel';

  @override
  String get packPastelDesc => 'Tonos suaves para apuntes bonitos y diagramas.';

  @override
  String get packEarthName => 'Paleta Tierra';

  @override
  String get packEarthDesc =>
      'Ocres, oliva y terracota, con buen contraste sobre papel.';

  @override
  String get coverSimple => 'Degradado';

  @override
  String get coverClassic => 'Clásico';

  @override
  String get coverAurora => 'Aurora';

  @override
  String get coverWaves => 'Olas';

  @override
  String get coverGeometric => 'Geométrico';

  @override
  String get coverSun => 'Sol';

  @override
  String get coverDots => 'Puntos';

  @override
  String get coverLines => 'Rayas';

  @override
  String get untitled => 'Sin título';

  @override
  String get defaultNotebookTitle => 'Mi cuaderno';

  @override
  String get createFromPdf => 'Desde un PDF';

  @override
  String get createFromImages => 'Desde imágenes';

  @override
  String createFromFilePages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0';
  }

  @override
  String get menuTwoFingerUndo => 'Deshacer con toque de dos dedos';

  @override
  String get menuStrictPalm => 'Ignorar el dedo con el lápiz cerca';

  @override
  String get popEraserAutoRevert =>
      'Volver a la herramienta anterior al borrar';

  @override
  String get saveFailed =>
      'No se pudo guardar la nota. Libera espacio: se reintentará solo.';

  @override
  String get tplHalfLetter => 'Media carta';

  @override
  String get strokeCurve => 'Sensibilidad del lápiz';

  @override
  String get strokeCurveDesc =>
      'Izquierda: hay que apretar más · Derecha: más tinta con poca presión';

  @override
  String get toolTape => 'Cinta para estudiar';

  @override
  String get tapeHint =>
      'Cubre una respuesta con la cinta; tócala para destaparla o taparla';

  @override
  String get pgRename => 'Poner título';

  @override
  String get pgIndex => 'Índice';

  @override
  String get pgIndexEmpty => 'Marca páginas o ponles título para verlas aquí';

  @override
  String get selLink => 'Enlazar a página';

  @override
  String selLinkTitle(int count) {
    return '¿A qué página lleva? (1–$count)';
  }

  @override
  String get selLinkHint =>
      'Déjalo vacío para quitar el enlace. Tócalo con el dedo para saltar.';

  @override
  String get audioRecord => 'Grabar audio';

  @override
  String get audioStop => 'Detener grabación';

  @override
  String get audioTitle => 'Grabaciones';

  @override
  String get audioHint =>
      'Al reproducir, la escritura aparece al ritmo del audio; toca un trazo con el dedo para oír ese momento';

  @override
  String get audioRecordNew => 'Nueva grabación';

  @override
  String audioItem(int n) {
    return 'Grabación $n';
  }

  @override
  String get audioDeleteTitle => '¿Eliminar la grabación?';

  @override
  String get audioDeleteBody =>
      'Se borrará el audio. La escritura se queda tal cual.';

  @override
  String get audioPlay => 'Reproducir';

  @override
  String get audioPause => 'Pausa';

  @override
  String get errMicPermission =>
      'Inklus necesita permiso para usar el micrófono';

  @override
  String get cardCreate => 'Tarjeta de estudio';

  @override
  String get cardSetBack => 'Usar como respuesta';

  @override
  String get cardAskBack =>
      'Lo seleccionado es la pregunta. ¿La respuesta está en otra zona?';

  @override
  String get cardNoBack => 'No, guardar así';

  @override
  String get cardPickBack => 'Elegir respuesta';

  @override
  String get cardPickBackHint =>
      'Selecciona la respuesta con el lazo y pulsa «Usar como respuesta»';

  @override
  String get cardCreated => 'Tarjeta creada: repásala en ⋮ → Nota → Estudiar';

  @override
  String menuStudy(int n) {
    return 'Estudiar tarjetas ($n pendientes)';
  }

  @override
  String get studyTitle => 'Estudiar';

  @override
  String studyProgress(int done, int left) {
    return '$done repasadas · $left por repasar';
  }

  @override
  String get studyShow => 'Mostrar respuesta';

  @override
  String get studyAgain => 'Otra vez';

  @override
  String get studyGood => 'Bien';

  @override
  String get studyEasy => 'Fácil';

  @override
  String get studyDelete => 'Eliminar tarjeta';

  @override
  String get studyDeleteTitle => '¿Eliminar la tarjeta?';

  @override
  String get studyDeleteBody =>
      'La página no cambia; solo se quita la tarjeta.';

  @override
  String get studyDoneTitle => '¡Al día!';

  @override
  String get studyDoneBody =>
      'No hay tarjetas pendientes por ahora. Vuelve más tarde.';

  @override
  String get studyNoCards =>
      'Selecciona algo con el lazo y pulsa «Tarjeta de estudio» para crear la primera.';

  @override
  String updateAvailable(String version) {
    return 'Inklus $version disponible';
  }

  @override
  String get updateDownload => 'Descargar';

  @override
  String get updateBody =>
      'Se descargará el instalador desde GitHub. Se instala encima de la versión actual sin perder tus notas.';

  @override
  String updateNone(String version) {
    return 'Tienes la última versión ($version)';
  }

  @override
  String get updateAutoTitle => 'Avisar de nuevas versiones';

  @override
  String get updateAutoSubtitle =>
      'Una vez al día consulta GitHub (solo la versión publicada; no se envían datos)';

  @override
  String get updateCheckNow => 'Buscar actualizaciones ahora';

  @override
  String get tabOpen => 'Abrir en pestaña';

  @override
  String get tabClose => 'Cerrar pestaña';

  @override
  String tabLimit(int n) {
    return 'Como máximo $n pestañas: cierra alguna primero';
  }

  @override
  String get commonDelete => 'Eliminar';

  @override
  String get docAutoColor => 'Automático';

  @override
  String get docBlockMenu => 'Opciones del bloque';

  @override
  String get docBullets => 'Viñetas';

  @override
  String get docChecklist => 'Lista de tareas';

  @override
  String get docClearFormat => 'Quitar formato';

  @override
  String get docCode => 'Código';

  @override
  String get docDeleteBlock => 'Eliminar bloque';

  @override
  String get docEmptyLineHint =>
      'Escribe, o usa # para un título y - para una lista';

  @override
  String get docFind => 'Buscar';

  @override
  String get docFindNext => 'Siguiente';

  @override
  String get docFindNone => 'No se encontró';

  @override
  String get docFont => 'Fuente';

  @override
  String get docH1 => 'Título 1';

  @override
  String get docH2 => 'Título 2';

  @override
  String get docH3 => 'Título 3';

  @override
  String get docImageFull => 'Ancho completo';

  @override
  String get docImageMedium => 'Mediana';

  @override
  String get docImageSmall => 'Pequeña';

  @override
  String get docIndent => 'Aumentar sangría';

  @override
  String get docInsert => 'Insertar';

  @override
  String get docInsertDivider => 'Línea divisoria';

  @override
  String get docInsertImage => 'Imagen';

  @override
  String get docInsertTable => 'Tabla';

  @override
  String get docMoveDown => 'Bajar';

  @override
  String get docMoveUp => 'Subir';

  @override
  String get docNormal => 'Texto normal';

  @override
  String get docNumbered => 'Lista numerada';

  @override
  String get docOutdent => 'Reducir sangría';

  @override
  String get docPlainText => 'Texto (.txt)';

  @override
  String get docQuote => 'Cita';

  @override
  String get docReplaceAll => 'Reemplazar todo';

  @override
  String docReplaced(int count) {
    return 'Reemplazos: $count';
  }

  @override
  String get docReplaceWith => 'Reemplazar por';

  @override
  String get docSettings => 'Ajustes del documento';

  @override
  String get docStartHint => 'Empieza a escribir…';

  @override
  String get docStyle => 'Estilo de párrafo';

  @override
  String get docTableAddCol => 'Columna';

  @override
  String get docTableAddRow => 'Fila';

  @override
  String get docTableDelCol => 'Columna';

  @override
  String get docTableDelRow => 'Fila';

  @override
  String get docTextColor => 'Color del texto';

  @override
  String docTextSize(int size) {
    return 'Tamaño del texto: $size';
  }

  @override
  String docWordCount(int count) {
    return 'Palabras: $count';
  }

  @override
  String get graphAddExpr => 'Añadir expresión';

  @override
  String get graphColor => 'Color';

  @override
  String get graphDone => 'Listo';

  @override
  String get graphEdit => 'Editar gráfica';

  @override
  String get graphExprHint => 'Otra expresión';

  @override
  String get graphGrid => 'Cuadrícula';

  @override
  String get graphHelp =>
      'Ejemplos: y = 2x + 1 · f(x) = sin(x) · x^2 + y^2 = 9 · y <= x^2 · g(x) = f(x) + a. Las letras sueltas (a, b, k…) se vuelven deslizadores. Arrastra la gráfica para moverla y pellizca para acercar.';

  @override
  String get graphInsert => 'Gráfica de funciones';

  @override
  String get graphNo3d => 'Las gráficas en 3D aún no están disponibles';

  @override
  String get graphParameters => 'Parámetros';

  @override
  String get graphResetView => 'Volver a centrar';

  @override
  String get graphTitle => 'Gráfica';

  @override
  String get graphUnreadable => 'No se entiende esta expresión';

  @override
  String get graphZoomIn => 'Acercar';

  @override
  String get graphZoomOut => 'Alejar';

  @override
  String get sheetCut => 'Cortado';

  @override
  String get sheetCopied => 'Copiado';

  @override
  String sheetColWidth(String col) {
    return 'Ancho de la columna $col';
  }

  @override
  String get sheetCutAction => 'Cortar';

  @override
  String get sheetCopyAction => 'Copiar';

  @override
  String get sheetPasteAction => 'Pegar';

  @override
  String get sheetClear => 'Borrar contenido';

  @override
  String get sheetRowAbove => 'Insertar fila arriba';

  @override
  String get sheetRowBelow => 'Insertar fila debajo';

  @override
  String get sheetRowDelete => 'Eliminar fila';

  @override
  String get sheetColLeft => 'Insertar columna a la izquierda';

  @override
  String get sheetColRight => 'Insertar columna a la derecha';

  @override
  String get sheetColDelete => 'Eliminar columna';

  @override
  String get sheetFillDown => 'Rellenar hacia abajo';

  @override
  String get sheetFillRight => 'Rellenar a la derecha';

  @override
  String get sheetSortAsc => 'Ordenar A → Z';

  @override
  String get sheetSortDesc => 'Ordenar Z → A';

  @override
  String get sheetColWidthAction => 'Ancho de columna…';

  @override
  String get sheetRenameTab => 'Renombrar hoja';

  @override
  String get sheetDeleteTab => '¿Eliminar esta hoja?';

  @override
  String sheetTabName(int n) {
    return 'Hoja $n';
  }

  @override
  String get sheetAddTab => 'Nueva hoja';

  @override
  String get sheetChartSelectFirst =>
      'Selecciona primero los datos (mantén pulsado y arrastra)';

  @override
  String get sheetChartBar => 'Barras';

  @override
  String get sheetChartLine => 'Líneas';

  @override
  String get sheetChartPie => 'Circular';

  @override
  String get sheetChartTitle => 'Título del gráfico';

  @override
  String get sheetFormulaHint => 'Valor o fórmula, p. ej. =SUMA(A1:A5)';

  @override
  String get sheetFill => 'Color de relleno';

  @override
  String get sheetNumberFormat => 'Formato de número';

  @override
  String get sheetFmtAuto => 'Automático';

  @override
  String get sheetFmtNumber => 'Número (1,234.50)';

  @override
  String get sheetFmtCurrency => 'Moneda (\$)';

  @override
  String get sheetFmtText => 'Texto';

  @override
  String get sheetLessDecimals => 'Menos decimales';

  @override
  String get sheetMoreDecimals => 'Más decimales';

  @override
  String get sheetAutoSum => 'Autosuma';

  @override
  String get sheetFreeze => 'Fijar la primera fila';

  @override
  String get sheetInsertChart => 'Insertar gráfico';

  @override
  String get sheetCellActions => 'Más acciones de celda';

  @override
  String get bookAddNote => 'Añadir nota';

  @override
  String get bookEditNote => 'Editar nota';

  @override
  String get bookRemoveHighlight => 'Quitar subrayado';

  @override
  String get bookNoteTitle => 'Nota del subrayado';

  @override
  String bookChapterN(int n) {
    return 'Capítulo $n';
  }

  @override
  String get bookNoNotes =>
      'Aún no hay subrayados ni marcadores.\nSelecciona texto y elige «Subrayar».';

  @override
  String get bookSearch => 'Buscar en el libro';

  @override
  String get bookNoResults => 'Sin resultados';

  @override
  String get bookTextSize => 'Tamaño del texto';

  @override
  String get bookLineHeight => 'Interlineado';

  @override
  String get bookThemePaper => 'Papel';

  @override
  String get bookThemeSepia => 'Sepia';

  @override
  String get bookThemeNight => 'Noche';

  @override
  String get bookContents => 'Índice';

  @override
  String get bookBookmark => 'Marcador';

  @override
  String get bookNotes => 'Subrayados y marcadores';

  @override
  String get bookReadingSettings => 'Ajustes de lectura';

  @override
  String get bookOpenFailed =>
      'No se pudo abrir el libro. El archivo puede estar dañado o protegido con DRM.';

  @override
  String get bookPrevChapter => 'Capítulo anterior';

  @override
  String get bookNextChapter => 'Siguiente capítulo';

  @override
  String get bookHighlight => 'Subrayar';

  @override
  String get kindInk => 'Escritura a mano';

  @override
  String get kindDocument => 'Documento';

  @override
  String get kindSheet => 'Hoja de cálculo';

  @override
  String get kindBook => 'Libro (EPUB)';

  @override
  String get kindInkHint => 'Páginas para el lápiz: apuntes, dibujos y PDF';

  @override
  String get kindDocumentHint =>
      'Texto con formato, títulos, listas, tablas y gráficas';

  @override
  String get kindSheetHint =>
      'Celdas, fórmulas y gráficos (abre y guarda Excel)';

  @override
  String get kindBookHint => 'Lee un EPUB con subrayados, notas y marcadores';

  @override
  String get importAnyTitle => 'Importar archivos';

  @override
  String get importAnyHint =>
      'PDF, Word, Excel, CSV, EPUB, Markdown, Xournal++, imágenes…';

  @override
  String importAnyDone(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n notas importadas',
      one: '1 nota importada',
    );
    return '$_temp0';
  }

  @override
  String importAnyNotebooks(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cuadernos añadidos',
      one: '1 cuaderno añadido',
    );
    return '$_temp0';
  }

  @override
  String importAnyFailed(String files) {
    return 'No se pudo leer: $files';
  }

  @override
  String get settingsSectionModules => 'Módulos de estudio';

  @override
  String get moduleDocumentHint => 'Escribir como en Word o Google Docs';

  @override
  String get moduleSheetHint => 'Tablas con fórmulas y gráficos';

  @override
  String get moduleBookHint => 'Lector de EPUB con subrayados';

  @override
  String get moduleMath => 'Matemáticas';

  @override
  String get moduleMathHint =>
      'Hoja matemática y gráficas: operaciones, ecuaciones, derivadas e integrales';

  @override
  String get migrateTitle => 'Migrar desde otra app';

  @override
  String get migrateSubtitle =>
      'Trae tus notas de GoodNotes, Notability, KiloNotes, Samsung Notes y más';

  @override
  String get migrateNotebookName => 'Importado';

  @override
  String get migrateHowTitle => 'Cómo funciona';

  @override
  String get migrateHowBody =>
      'Exporta tus notas desde la otra app (abajo verás cómo) y elige aquí todos los archivos a la vez. Inklus reconoce cada uno por su contenido y crea un cuaderno «Importado»: los PDF quedan listos para seguir escribiendo encima, los Word como documentos editables, los Excel como hojas de cálculo y los EPUB como libros.';

  @override
  String get migrateChooseFiles => 'Elegir archivos';

  @override
  String get migrateByApp => 'Paso a paso según tu app';

  @override
  String get migrateGoodNotes =>
      '1. En GoodNotes, abre el cuaderno y toca Compartir → Exportar.\n2. Elige PDF (incluye las páginas que quieras).\n3. Guárdalo en Archivos o Drive e impórtalo aquí: cada página se convierte en una hoja donde puedes seguir escribiendo.';

  @override
  String get migrateNotability =>
      '1. En Notability, desliza la nota (o selecciona varias) y toca Compartir.\n2. Elige el formato PDF.\n3. Guárdalo y elige el archivo aquí.';

  @override
  String get migrateKiloNotes =>
      '1. En KiloNotes, abre el cuaderno y toca el menú ⋯ → Compartir/Exportar.\n2. Elige PDF (todas las páginas).\n3. Guárdalo en el dispositivo e impórtalo aquí.';

  @override
  String get migrateSamsung =>
      '1. En Samsung Notes, mantén pulsada la nota y toca Compartir (o Guardar como archivo).\n2. Elige «Archivo PDF» para notas a mano o «Archivo de Microsoft Word» para notas de texto.\n3. Impórtalo aquí: el PDF queda para escribir encima y el Word como documento editable.';

  @override
  String get migrateGenericPdf =>
      'Casi todas las apps de notas a mano pueden exportar a PDF desde Compartir o Exportar. Exporta cada cuaderno como PDF y elígelos aquí todos juntos.';

  @override
  String get migrateOneNote =>
      'En OneNote: Archivo → Exportar → Página o Sección → PDF (para tinta) o Word (.docx) para texto. Luego elige los archivos aquí.';

  @override
  String get migrateXournal =>
      'Elige tus archivos .xopp o .xoj directamente: los trazos llegan como tinta editable (con presión y color), junto con los textos y las imágenes.';

  @override
  String get migrateDocs =>
      'En Google Docs: Archivo → Descargar → Microsoft Word (.docx). En Word, guarda como .docx. Se abren como documentos editables con títulos, listas, tablas e imágenes.';

  @override
  String get migrateSheets =>
      'En Google Sheets: Archivo → Descargar → Microsoft Excel (.xlsx) o CSV. Se conservan las pestañas, los valores, las fórmulas y las negritas.';

  @override
  String get migrateMarkdown =>
      'Exporta tus páginas como Markdown (.md) —en Notion: ⋯ → Exportar → Markdown— y elígelas aquí. Los títulos, listas, casillas y citas se convierten al formato del documento.';

  @override
  String get migrateEpub =>
      'Los libros EPUB sin DRM se abren en el lector con índice, subrayados, notas y marcadores. Los libros comprados con DRM (Kindle, Google Play) no se pueden abrir fuera de su app.';

  @override
  String get selGraph => 'Graficar escritura';

  @override
  String get docBigger => 'Aumentar tamaño';

  @override
  String get docSmaller => 'Reducir tamaño';

  @override
  String get docFontSize => 'Tamaño de fuente';

  @override
  String get docFontSizeOther => 'Otro tamaño…';

  @override
  String get docSuperscript => 'Superíndice';

  @override
  String get docSubscript => 'Subíndice';

  @override
  String get docMoreColors => 'Más colores (RGB)…';

  @override
  String get docFormatPainter => 'Copiar formato';

  @override
  String get docLineSpacing => 'Interlineado';

  @override
  String get docLineSpacingDefault => 'Por defecto';

  @override
  String get docLinkTitle => 'Enlace';

  @override
  String get docLinkOpen => 'Abrir enlace';

  @override
  String get docLinkEdit => 'Editar enlace';

  @override
  String get docLinkRemove => 'Quitar enlace';

  @override
  String get docLinkSelectFirst => 'Selecciona el texto del enlace';

  @override
  String get docLinkInvalid => 'Enlace no válido (usa http, https o un correo)';

  @override
  String get docChangeCase => 'Mayúsculas y minúsculas';

  @override
  String get docCaseSentence => 'Tipo oración';

  @override
  String get docCaseLower => 'minúsculas';

  @override
  String get docCaseUpper => 'MAYÚSCULAS';

  @override
  String get docCaseTitle => 'Cada Palabra En Mayúscula';

  @override
  String get docPageBreak => 'Salto de página';

  @override
  String get docInsertSymbol => 'Símbolo';

  @override
  String get docInsertDate => 'Fecha de hoy';

  @override
  String fontSearch(int count) {
    return 'Buscar entre $count fuentes';
  }

  @override
  String get fontCatAll => 'Todas';

  @override
  String get fontCatSans => 'Sin serifa';

  @override
  String get fontCatSerif => 'Con serifa';

  @override
  String get fontCatDisplay => 'Títulos';

  @override
  String get fontCatHandwriting => 'Manuscritas';

  @override
  String get fontCatMono => 'Monoespaciadas';

  @override
  String get fontCatDownloaded => 'Descargadas';

  @override
  String get fontTapToDownload => 'Toca para descargar';

  @override
  String get fontDownloadFailed =>
      'No se pudo descargar la fuente. Revisa la conexión.';

  @override
  String get commonMore => 'Más opciones';

  @override
  String get kindMath => 'Hoja matemática';

  @override
  String get kindMathHint =>
      'Calcula, resuelve ecuaciones, deriva e integra línea a línea';

  @override
  String get mathCopied => 'Copiado';

  @override
  String get mathCopyAll => 'Copiar todo';

  @override
  String get mathErrParse => 'No entiendo esta línea';

  @override
  String get mathErrUnsupported => 'Todavía no sé hacer esto';

  @override
  String get mathErrNoClosedForm =>
      'No tiene una primitiva elemental conocida (prueba con límites: int(f, a, b))';

  @override
  String get mathErrUndefined =>
      'No está definido (división por cero, raíz de un negativo…)';

  @override
  String get mathErrUnknowns =>
      'Hay varias incógnitas: usa resolver(ecuación, x) o un sistema';

  @override
  String get mathErrNoSolution => 'No tiene solución';

  @override
  String get mathErrIdentity => 'Se cumple para cualquier valor';

  @override
  String get mathExBasic => 'Operaciones';

  @override
  String get mathExAlgebra => 'Ecuaciones y álgebra';

  @override
  String get mathExFunctions => 'Variables y funciones';

  @override
  String get mathExCalculus => 'Cálculo';

  @override
  String get mathTrue => 'Verdadero';

  @override
  String get mathFalse => 'Falso';

  @override
  String get mathGraph => 'Graficar';

  @override
  String get mathRemoveGraph => 'Quitar gráfica';

  @override
  String get mathLineBelow => 'Línea debajo';

  @override
  String get mathLineHint =>
      'Escribe una operación: 2+2, x^2=9, integrar(x·sin x)…';

  @override
  String get mathNumericRange => 'Soluciones numéricas entre −100 y 100';

  @override
  String get mathHelpTitle => 'Qué puedo escribir';

  @override
  String get mathHelpBody =>
      'Una operación por línea; cada línea ve las variables y funciones de las anteriores. Las líneas que empiezan por # son notas. Toca un resultado para copiarlo y ⋮ para graficarlo.';

  @override
  String get selCalculate => 'Calcular';

  @override
  String get commonEdit => 'Editar';

  @override
  String get docColumns => 'Columnas (al exportar a Word)';

  @override
  String get docComment => 'Comentario';

  @override
  String get docFootnote => 'Nota al pie';

  @override
  String get docHeader => 'Encabezado';

  @override
  String get docFooter => 'Pie de página';

  @override
  String get docLandscape => 'Horizontal';

  @override
  String get docPageNumbers => 'Números de página';

  @override
  String get docPageSetup => 'Página (al exportar e imprimir)';

  @override
  String get docPrint => 'Imprimir';

  @override
  String get docReview => 'Comentarios y notas';

  @override
  String get docReviewEmpty =>
      'Todavía no hay comentarios ni notas al pie. Selecciona texto y usa 💬 o 📝.';

  @override
  String get docSelectTextFirst => 'Selecciona antes el texto';

  @override
  String get docToc => 'Índice';

  @override
  String get docTocEmpty => 'Añade títulos y aparecerán aquí';

  @override
  String get docUnderlineStyle => 'Estilo de subrayado';

  @override
  String docMargins(int mm) {
    return 'Márgenes: $mm mm';
  }

  @override
  String get menuScribbleErase => 'Tachar para borrar';

  @override
  String get popLineStyle => 'Línea';

  @override
  String get popLineSolid => 'Continua';

  @override
  String get popLineDashed => 'Discontinua';

  @override
  String get popLineDotted => 'Punteada';

  @override
  String get settingsSectionPen => 'Lápiz';

  @override
  String get penTitle => 'Lápiz y botones';

  @override
  String get penSubtitle => 'Prueba tu lápiz y elige qué hace cada botón';

  @override
  String get penNone => 'Acerca el lápiz a la pantalla';

  @override
  String get penGeneric => 'Lápiz detectado';

  @override
  String penOf(String brand) {
    return 'Lápiz detectado en tu $brand';
  }

  @override
  String get penTry => 'Escribe aquí y pulsa los botones para probarlos';

  @override
  String penPressure(int percent) {
    return 'Presión $percent %';
  }

  @override
  String get penTail => 'Goma del lápiz';

  @override
  String get penButtonPrimary => 'Botón principal';

  @override
  String get penButtonSecondary => 'Segundo botón';

  @override
  String get penButtonTail => 'Botón del extremo';

  @override
  String get penHold => 'Mantener y escribir';

  @override
  String get penClick => 'Pulsar una vez';

  @override
  String get penDouble => 'Pulsar o tocar dos veces';

  @override
  String get penActNone => 'Nada';

  @override
  String get penActPrevious => 'Herramienta anterior';

  @override
  String get penActNextPen => 'Siguiente pluma';

  @override
  String get penTeach => '¿Un botón no responde?';

  @override
  String get penTeachHint => 'Toca aquí y pulsa el botón: Inklus lo aprenderá';

  @override
  String get penLearning => 'Pulsa ahora el botón del lápiz…';

  @override
  String get penDiagnostics => 'Copiar diagnóstico';

  @override
  String get penDiagnosticsHint =>
      'Modelo del lápiz y lo que envía, para informar de un problema';

  @override
  String get penDiagnosticsCopied => 'Diagnóstico copiado';

  @override
  String get penReset => 'Restablecer los botones';

  @override
  String get penWriting => 'Escritura';

  @override
  String get penFinger => 'Escribir también con el dedo';

  @override
  String get penFingerHint =>
      'Apagado: el dedo desplaza la página y la palma no raya';

  @override
  String get penHaptics => 'Vibración al escribir';

  @override
  String get errPdfLocked =>
      'El PDF tiene contraseña. Quítasela y vuelve a intentarlo';

  @override
  String get pdfNotPdf => 'Ese archivo no es un PDF';

  @override
  String get pdfReading => 'Abriendo el PDF…';

  @override
  String pdfProgress(int done) {
    return 'Página $done…';
  }

  @override
  String pdfProgressOf(int done, int total) {
    return 'Página $done de $total';
  }

  @override
  String tplPdfTitle(int count) {
    return 'El PDF tiene $count páginas';
  }

  @override
  String get tplPdfBody =>
      'Usa la primera como papel de esta página o añade todas para escribir encima.';

  @override
  String get tplPdfFirst => 'Solo la primera';

  @override
  String get tplPdfAll => 'Añadir todas';

  @override
  String get tplNotImageOrPdf => 'Ese archivo no es una imagen ni un PDF';

  @override
  String get updateFailed =>
      'No se pudo comprobar. Revisa la conexión e inténtalo otra vez.';

  @override
  String get folderNew => 'Nueva carpeta';

  @override
  String get folderEdit => 'Editar carpeta';

  @override
  String get folderNameHint => 'Universidad, trabajo, recetas…';

  @override
  String get folderNone => 'Sin carpeta';

  @override
  String get folderMove => 'Mover a una carpeta';

  @override
  String folderMoved(String name) {
    return 'Movido a $name';
  }

  @override
  String get folderTakenOut => 'Fuera de la carpeta';

  @override
  String get folderDelete => 'Eliminar carpeta';

  @override
  String get folderDeleteBody =>
      'Sus cuadernos no se borran: vuelven a Mis cuadernos.';

  @override
  String folderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cuadernos',
      one: '1 cuaderno',
      zero: 'Sin cuadernos',
    );
    return '$_temp0';
  }

  @override
  String get folderOptions => 'Opciones de la carpeta';

  @override
  String get folderEmptyTitle => 'Esta carpeta está vacía';

  @override
  String get folderEmptyHint =>
      'Crea un cuaderno aquí, o mantén pulsado uno y arrástralo a la carpeta.';

  @override
  String get folderAllFiled => 'Todos tus cuadernos están en carpetas';

  @override
  String get libNotebooks => 'Cuadernos';

  @override
  String get libFilter => 'Filtrar';

  @override
  String get libEditNotebook => 'Nombre y portada';

  @override
  String get createWhat => '¿Con qué empiezas?';

  @override
  String get createPaper => 'Papel';

  @override
  String get createSticker => 'Sticker';

  @override
  String get createStickerNone => 'Sin sticker';

  @override
  String createStickerN(int n) {
    return 'Sticker $n';
  }

  @override
  String get createPdfHint => 'Escribe sobre cada hoja';

  @override
  String get createImagesHint => 'Una página por foto';

  @override
  String get popLassoShape => 'Forma';

  @override
  String get popLassoFree => 'Libre';

  @override
  String get popLassoRect => 'Rectángulo';

  @override
  String get popLassoPicks => 'Selecciona';

  @override
  String get popLassoInk => 'Escritura';

  @override
  String get popLassoHint =>
      'Rodea algo o tócalo para seleccionarlo; arrástralo para moverlo. Fuera, empiezas otro lazo.';

  @override
  String get selCut => 'Cortar';

  @override
  String get selMore => 'Más acciones';

  @override
  String get selStraighten => 'Convertir en figura';

  @override
  String get selStraightenNone => 'No se parece a ninguna figura';

  @override
  String get settingsLicenses => 'Créditos y licencias';

  @override
  String get popLassoImages => 'Imágenes';
}
