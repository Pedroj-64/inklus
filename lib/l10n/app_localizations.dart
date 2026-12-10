// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_pt.dart';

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
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('pt'),
  ];

  /// No description provided for @commonCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get commonCancel;

  /// No description provided for @commonOk.
  ///
  /// In es, this message translates to:
  /// **'Aceptar'**
  String get commonOk;

  /// No description provided for @commonRestore.
  ///
  /// In es, this message translates to:
  /// **'Restaurar'**
  String get commonRestore;

  /// No description provided for @commonShare.
  ///
  /// In es, this message translates to:
  /// **'Compartir'**
  String get commonShare;

  /// No description provided for @commonGotIt.
  ///
  /// In es, this message translates to:
  /// **'Entendido'**
  String get commonGotIt;

  /// No description provided for @commonError.
  ///
  /// In es, this message translates to:
  /// **'Error: {error}'**
  String commonError(String error);

  /// No description provided for @settingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Configuración'**
  String get settingsTitle;

  /// No description provided for @settingsSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Inklus {version} · tus notas se guardan en este dispositivo'**
  String settingsSubtitle(String version);

  /// No description provided for @settingsSectionDrive.
  ///
  /// In es, this message translates to:
  /// **'Google Drive'**
  String get settingsSectionDrive;

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get settingsSectionAppearance;

  /// No description provided for @settingsSectionFiles.
  ///
  /// In es, this message translates to:
  /// **'Copias y archivos'**
  String get settingsSectionFiles;

  /// No description provided for @settingsSectionTools.
  ///
  /// In es, this message translates to:
  /// **'Herramientas'**
  String get settingsSectionTools;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In es, this message translates to:
  /// **'Acerca de'**
  String get settingsSectionAbout;

  /// No description provided for @settingsImportTitle.
  ///
  /// In es, this message translates to:
  /// **'Importar .inklus o respaldo'**
  String get settingsImportTitle;

  /// No description provided for @settingsImportSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Un cuaderno (.inklus) o un respaldo completo (.zip); se reconoce solo'**
  String get settingsImportSubtitle;

  /// No description provided for @settingsExportTitle.
  ///
  /// In es, this message translates to:
  /// **'Exportar respaldo completo'**
  String get settingsExportTitle;

  /// No description provided for @settingsExportSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Todos los cuadernos, imágenes y papelera en un .zip'**
  String get settingsExportSubtitle;

  /// No description provided for @settingsAutosaveTitle.
  ///
  /// In es, this message translates to:
  /// **'Guardado automático'**
  String get settingsAutosaveTitle;

  /// No description provided for @settingsAutosaveSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Cada cambio se guarda al instante en este dispositivo. Al abrir y cerrar una nota se guarda una versión (menú ⋮ → Historial de versiones).'**
  String get settingsAutosaveSubtitle;

  /// No description provided for @settingsStatsTitle.
  ///
  /// In es, this message translates to:
  /// **'Estadísticas de escritura'**
  String get settingsStatsTitle;

  /// No description provided for @settingsStatsSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Trazos, páginas, rachas y actividad'**
  String get settingsStatsSubtitle;

  /// No description provided for @settingsRemindersTitle.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios'**
  String get settingsRemindersTitle;

  /// No description provided for @settingsRemindersSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Avisos vinculados a tus cuadernos'**
  String get settingsRemindersSubtitle;

  /// No description provided for @settingsTrashTitle.
  ///
  /// In es, this message translates to:
  /// **'Papelera'**
  String get settingsTrashTitle;

  /// No description provided for @settingsTrashSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Recupera cuadernos y notas eliminados'**
  String get settingsTrashSubtitle;

  /// No description provided for @settingsAppTagline.
  ///
  /// In es, this message translates to:
  /// **'Escritura a mano para tablets con lápiz'**
  String get settingsAppTagline;

  /// No description provided for @settingsFreeTitle.
  ///
  /// In es, this message translates to:
  /// **'Libre y gratuito'**
  String get settingsFreeTitle;

  /// No description provided for @settingsFreeSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Código abierto (GPL-3.0). Sin funciones de pago, sin anuncios y sin analítica.'**
  String get settingsFreeSubtitle;

  /// No description provided for @settingsPrivacyTitle.
  ///
  /// In es, this message translates to:
  /// **'Política de privacidad'**
  String get settingsPrivacyTitle;

  /// No description provided for @settingsPrivacySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Qué datos maneja la app y adónde van'**
  String get settingsPrivacySubtitle;

  /// No description provided for @settingsSourceTitle.
  ///
  /// In es, this message translates to:
  /// **'Código fuente'**
  String get settingsSourceTitle;

  /// No description provided for @settingsSourceSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Informa de un fallo o sugiere mejoras en GitHub'**
  String get settingsSourceSubtitle;

  /// No description provided for @settingsErrorLogTitle.
  ///
  /// In es, this message translates to:
  /// **'Registro de errores'**
  String get settingsErrorLogTitle;

  /// No description provided for @settingsErrorLogSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Se guarda solo en este dispositivo; puedes compartirlo para ayudar a corregir un fallo'**
  String get settingsErrorLogSubtitle;

  /// No description provided for @settingsErrorLogEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay errores registrados'**
  String get settingsErrorLogEmpty;

  /// No description provided for @settingsErrorLogCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 error registrado} other{{count} errores registrados}}'**
  String settingsErrorLogCount(int count);

  /// No description provided for @settingsErrorLogShareSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Por correo o en un issue de GitHub'**
  String get settingsErrorLogShareSubtitle;

  /// No description provided for @settingsErrorLogClear.
  ///
  /// In es, this message translates to:
  /// **'Borrar registro'**
  String get settingsErrorLogClear;

  /// No description provided for @settingsErrorLogCleared.
  ///
  /// In es, this message translates to:
  /// **'Registro borrado'**
  String get settingsErrorLogCleared;

  /// No description provided for @settingsErrorLogSubject.
  ///
  /// In es, this message translates to:
  /// **'Registro de errores de Inklus {version}'**
  String settingsErrorLogSubject(String version);

  /// No description provided for @settingsOpenFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir {url}'**
  String settingsOpenFailed(String url);

  /// No description provided for @settingsTheme.
  ///
  /// In es, this message translates to:
  /// **'Tema'**
  String get settingsTheme;

  /// No description provided for @settingsLowPowerTitle.
  ///
  /// In es, this message translates to:
  /// **'Modo ahorro'**
  String get settingsLowPowerTitle;

  /// No description provided for @settingsLowPowerSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Menos memoria para tablets y móviles modestos: imágenes más ligeras. Se aplica al abrir la siguiente nota.'**
  String get settingsLowPowerSubtitle;

  /// No description provided for @settingsThemeLight.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get settingsThemeSystem;

  /// No description provided for @driveConnected.
  ///
  /// In es, this message translates to:
  /// **'Conectado'**
  String get driveConnected;

  /// No description provided for @driveCloudCopy.
  ///
  /// In es, this message translates to:
  /// **'Copia en la nube'**
  String get driveCloudCopy;

  /// No description provided for @driveGoogleAccount.
  ///
  /// In es, this message translates to:
  /// **'Cuenta de Google'**
  String get driveGoogleAccount;

  /// No description provided for @driveOptionalPitch.
  ///
  /// In es, this message translates to:
  /// **'Opcional: guarda una copia de tus notas en tu Google Drive'**
  String get driveOptionalPitch;

  /// No description provided for @driveConnect.
  ///
  /// In es, this message translates to:
  /// **'Conectar'**
  String get driveConnect;

  /// No description provided for @driveUploadNow.
  ///
  /// In es, this message translates to:
  /// **'Subir ahora'**
  String get driveUploadNow;

  /// No description provided for @driveUploadNowSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Sube las notas de los cuadernos con sincronización activa'**
  String get driveUploadNowSubtitle;

  /// No description provided for @driveRestore.
  ///
  /// In es, this message translates to:
  /// **'Restaurar desde Drive'**
  String get driveRestore;

  /// No description provided for @driveRestoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Trae las versiones más recientes y recupera las notas que no estén en este dispositivo'**
  String get driveRestoreSubtitle;

  /// No description provided for @driveNoteVersions.
  ///
  /// In es, this message translates to:
  /// **'Versiones de una nota'**
  String get driveNoteVersions;

  /// No description provided for @driveNoteVersionsSubtitle.
  ///
  /// In es, this message translates to:
  /// **'En el editor: ⋮ → Historial de versiones'**
  String get driveNoteVersionsSubtitle;

  /// No description provided for @driveSwitchAccount.
  ///
  /// In es, this message translates to:
  /// **'Cambiar de cuenta'**
  String get driveSwitchAccount;

  /// No description provided for @driveSignOut.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get driveSignOut;

  /// No description provided for @driveAccount.
  ///
  /// In es, this message translates to:
  /// **'Cuenta'**
  String get driveAccount;

  /// No description provided for @driveConnectedAs.
  ///
  /// In es, this message translates to:
  /// **'Conectado como {email}'**
  String driveConnectedAs(String email);

  /// No description provided for @driveNotConfigured.
  ///
  /// In es, this message translates to:
  /// **'Google no está configurado'**
  String get driveNotConfigured;

  /// No description provided for @driveSignOutQuestion.
  ///
  /// In es, this message translates to:
  /// **'¿Cerrar sesión?'**
  String get driveSignOutQuestion;

  /// No description provided for @driveSignOutBody.
  ///
  /// In es, this message translates to:
  /// **'Dejarán de subirse copias a Google Drive. Las copias que ya están en Drive no se borran.'**
  String get driveSignOutBody;

  /// No description provided for @driveSignedOut.
  ///
  /// In es, this message translates to:
  /// **'Sesión cerrada'**
  String get driveSignedOut;

  /// No description provided for @driveUploaded.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{No hay cuadernos con sincronización activa} =1{1 nota subida a Drive} other{{count} notas subidas a Drive}}'**
  String driveUploaded(int count);

  /// No description provided for @driveRestoreBody.
  ///
  /// In es, this message translates to:
  /// **'Las notas de este dispositivo se reemplazan solo si la copia de Drive es más reciente. Las que no existan aquí vuelven a su cuaderno (o a uno nuevo \"Recuperado de Drive\").'**
  String get driveRestoreBody;

  /// No description provided for @backupSaveTitle.
  ///
  /// In es, this message translates to:
  /// **'Guardar respaldo de Inklus'**
  String get backupSaveTitle;

  /// No description provided for @backupSaved.
  ///
  /// In es, this message translates to:
  /// **'Respaldo guardado'**
  String get backupSaved;

  /// No description provided for @driveSignInIncomplete.
  ///
  /// In es, this message translates to:
  /// **'No se completó el inicio de sesión'**
  String get driveSignInIncomplete;

  /// No description provided for @driveDetails.
  ///
  /// In es, this message translates to:
  /// **'Detalles'**
  String get driveDetails;

  /// No description provided for @driveSignInHelpTitle.
  ///
  /// In es, this message translates to:
  /// **'No se pudo iniciar sesión'**
  String get driveSignInHelpTitle;

  /// No description provided for @driveSignInHelpBody.
  ///
  /// In es, this message translates to:
  /// **'Si cerraste el selector de cuentas, no pasa nada. Si elegiste una cuenta y no se conectó, casi siempre es que la firma de esta app (SHA-1) no está registrada en Google Cloud para com.inklus.inklus.\n\nDetalle técnico:\n{details}'**
  String driveSignInHelpBody(String details);

  /// No description provided for @driveNotebooksTitle.
  ///
  /// In es, this message translates to:
  /// **'Cuadernos que se sincronizan'**
  String get driveNotebooksTitle;

  /// No description provided for @driveNotebooksSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Cada cuaderno se guarda en Drive → Inklus → su carpeta. Elige cuáles.'**
  String get driveNotebooksSubtitle;

  /// No description provided for @driveNotebooksEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay cuadernos.'**
  String get driveNotebooksEmpty;

  /// No description provided for @driveSyncMenu.
  ///
  /// In es, this message translates to:
  /// **'Sincronizar con Drive'**
  String get driveSyncMenu;

  /// No description provided for @driveSyncEnabled.
  ///
  /// In es, this message translates to:
  /// **'Sincronización activada'**
  String get driveSyncEnabled;

  /// No description provided for @driveSyncDisabled.
  ///
  /// In es, this message translates to:
  /// **'Sincronización desactivada'**
  String get driveSyncDisabled;

  /// No description provided for @textEditHint.
  ///
  /// In es, this message translates to:
  /// **'Escribe aquí…'**
  String get textEditHint;

  /// No description provided for @textEditMove.
  ///
  /// In es, this message translates to:
  /// **'Mover caja'**
  String get textEditMove;

  /// No description provided for @textEditWidth.
  ///
  /// In es, this message translates to:
  /// **'Ancho de la caja'**
  String get textEditWidth;

  /// No description provided for @textEditSmaller.
  ///
  /// In es, this message translates to:
  /// **'Más pequeño'**
  String get textEditSmaller;

  /// No description provided for @textEditLarger.
  ///
  /// In es, this message translates to:
  /// **'Más grande'**
  String get textEditLarger;

  /// No description provided for @textEditBold.
  ///
  /// In es, this message translates to:
  /// **'Negrita'**
  String get textEditBold;

  /// No description provided for @textEditItalic.
  ///
  /// In es, this message translates to:
  /// **'Cursiva'**
  String get textEditItalic;

  /// No description provided for @textEditUnderline.
  ///
  /// In es, this message translates to:
  /// **'Subrayado'**
  String get textEditUnderline;

  /// No description provided for @textEditStrike.
  ///
  /// In es, this message translates to:
  /// **'Tachado'**
  String get textEditStrike;

  /// No description provided for @textEditColor.
  ///
  /// In es, this message translates to:
  /// **'Color del texto'**
  String get textEditColor;

  /// No description provided for @textEditHighlight.
  ///
  /// In es, this message translates to:
  /// **'Resaltar'**
  String get textEditHighlight;

  /// No description provided for @textEditAlign.
  ///
  /// In es, this message translates to:
  /// **'Alineación'**
  String get textEditAlign;

  /// No description provided for @textEditSpacing.
  ///
  /// In es, this message translates to:
  /// **'Interlineado'**
  String get textEditSpacing;

  /// No description provided for @textEditLinkActive.
  ///
  /// In es, this message translates to:
  /// **'Enlace a página (activo)'**
  String get textEditLinkActive;

  /// No description provided for @textEditLink.
  ///
  /// In es, this message translates to:
  /// **'Vincular a página'**
  String get textEditLink;

  /// No description provided for @textEditDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar caja'**
  String get textEditDelete;

  /// No description provided for @textEditDone.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get textEditDone;

  /// No description provided for @textEditWholeBox.
  ///
  /// In es, this message translates to:
  /// **'Toda la caja'**
  String get textEditWholeBox;

  /// No description provided for @textEditNoHighlight.
  ///
  /// In es, this message translates to:
  /// **'Sin resaltado'**
  String get textEditNoHighlight;

  /// No description provided for @textEditUnlink.
  ///
  /// In es, this message translates to:
  /// **'Quitar enlace'**
  String get textEditUnlink;

  /// No description provided for @commonPageN.
  ///
  /// In es, this message translates to:
  /// **'Página {n}'**
  String commonPageN(int n);

  /// No description provided for @marketWhereTemplate.
  ///
  /// In es, this message translates to:
  /// **'en Plantilla de la página'**
  String get marketWhereTemplate;

  /// No description provided for @marketWherePalette.
  ///
  /// In es, this message translates to:
  /// **'en los colores de cada pluma'**
  String get marketWherePalette;

  /// No description provided for @marketWhereStickers.
  ///
  /// In es, this message translates to:
  /// **'en Más herramientas → Insertar sticker'**
  String get marketWhereStickers;

  /// No description provided for @marketHeroTitle.
  ///
  /// In es, this message translates to:
  /// **'Descubre y personaliza'**
  String get marketHeroTitle;

  /// No description provided for @marketHeroSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Plantillas, paletas y stickers de la comunidad. Gratis y de licencia libre.'**
  String get marketHeroSubtitle;

  /// No description provided for @marketSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar paquetes'**
  String get marketSearch;

  /// No description provided for @marketTitle.
  ///
  /// In es, this message translates to:
  /// **'Marketplace'**
  String get marketTitle;

  /// No description provided for @marketOfflineCache.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: último catálogo descargado'**
  String get marketOfflineCache;

  /// No description provided for @marketOfflineBundled.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: paquetes incluidos en la app'**
  String get marketOfflineBundled;

  /// No description provided for @marketAll.
  ///
  /// In es, this message translates to:
  /// **'Todo'**
  String get marketAll;

  /// No description provided for @marketTemplates.
  ///
  /// In es, this message translates to:
  /// **'Plantillas'**
  String get marketTemplates;

  /// No description provided for @marketPalettes.
  ///
  /// In es, this message translates to:
  /// **'Paletas'**
  String get marketPalettes;

  /// No description provided for @marketStickers.
  ///
  /// In es, this message translates to:
  /// **'Stickers'**
  String get marketStickers;

  /// No description provided for @marketPalette.
  ///
  /// In es, this message translates to:
  /// **'Paleta'**
  String get marketPalette;

  /// No description provided for @marketNoResults.
  ///
  /// In es, this message translates to:
  /// **'No hay paquetes que coincidan'**
  String get marketNoResults;

  /// No description provided for @marketRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get marketRemove;

  /// No description provided for @marketInstall.
  ///
  /// In es, this message translates to:
  /// **'Instalar'**
  String get marketInstall;

  /// No description provided for @marketUninstalled.
  ///
  /// In es, this message translates to:
  /// **'«{name}» desinstalado'**
  String marketUninstalled(String name);

  /// No description provided for @marketInstalled.
  ///
  /// In es, this message translates to:
  /// **'«{name}» instalado: {where}'**
  String marketInstalled(String name, String where);

  /// No description provided for @marketInstallFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo instalar «{name}»: {error}'**
  String marketInstallFailed(String name, String error);

  /// No description provided for @createTplBlank.
  ///
  /// In es, this message translates to:
  /// **'Blanco'**
  String get createTplBlank;

  /// No description provided for @createTplRuled.
  ///
  /// In es, this message translates to:
  /// **'Rayas'**
  String get createTplRuled;

  /// No description provided for @createTplGrid.
  ///
  /// In es, this message translates to:
  /// **'Cuadrícula'**
  String get createTplGrid;

  /// No description provided for @createTplDots.
  ///
  /// In es, this message translates to:
  /// **'Puntos'**
  String get createTplDots;

  /// No description provided for @createTplMusic.
  ///
  /// In es, this message translates to:
  /// **'Pentagrama'**
  String get createTplMusic;

  /// No description provided for @createTplPlanner.
  ///
  /// In es, this message translates to:
  /// **'Agenda'**
  String get createTplPlanner;

  /// No description provided for @createTplHabit.
  ///
  /// In es, this message translates to:
  /// **'Hábitos'**
  String get createTplHabit;

  /// No description provided for @createTplCornell.
  ///
  /// In es, this message translates to:
  /// **'Cornell'**
  String get createTplCornell;

  /// No description provided for @createTplWeekly.
  ///
  /// In es, this message translates to:
  /// **'Semana'**
  String get createTplWeekly;

  /// No description provided for @createTplMonthly.
  ///
  /// In es, this message translates to:
  /// **'Mes'**
  String get createTplMonthly;

  /// No description provided for @createTplTodo.
  ///
  /// In es, this message translates to:
  /// **'Tareas'**
  String get createTplTodo;

  /// No description provided for @createTplStoryboard.
  ///
  /// In es, this message translates to:
  /// **'Storyboard'**
  String get createTplStoryboard;

  /// No description provided for @createTplMillimeter.
  ///
  /// In es, this message translates to:
  /// **'Milimetrado'**
  String get createTplMillimeter;

  /// No description provided for @createTplSheet.
  ///
  /// In es, this message translates to:
  /// **'Hoja A4'**
  String get createTplSheet;

  /// No description provided for @createTitle.
  ///
  /// In es, this message translates to:
  /// **'Nuevo cuaderno'**
  String get createTitle;

  /// No description provided for @createName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get createName;

  /// No description provided for @createNameHint.
  ///
  /// In es, this message translates to:
  /// **'Mi cuaderno'**
  String get createNameHint;

  /// No description provided for @createCover.
  ///
  /// In es, this message translates to:
  /// **'Portada'**
  String get createCover;

  /// No description provided for @createYourImage.
  ///
  /// In es, this message translates to:
  /// **'Tu imagen'**
  String get createYourImage;

  /// No description provided for @createChangeImage.
  ///
  /// In es, this message translates to:
  /// **'Cambiar imagen'**
  String get createChangeImage;

  /// No description provided for @createColor.
  ///
  /// In es, this message translates to:
  /// **'Color'**
  String get createColor;

  /// No description provided for @createNext.
  ///
  /// In es, this message translates to:
  /// **'Siguiente'**
  String get createNext;

  /// No description provided for @createInfinite.
  ///
  /// In es, this message translates to:
  /// **'Lienzo infinito'**
  String get createInfinite;

  /// No description provided for @createInfiniteOn.
  ///
  /// In es, this message translates to:
  /// **'El lienzo se alarga al escribir'**
  String get createInfiniteOn;

  /// No description provided for @createInfiniteOff.
  ///
  /// In es, this message translates to:
  /// **'Hoja de tamaño fijo (A4)'**
  String get createInfiniteOff;

  /// No description provided for @createAction.
  ///
  /// In es, this message translates to:
  /// **'Crear cuaderno'**
  String get createAction;

  /// No description provided for @createDefaultName.
  ///
  /// In es, this message translates to:
  /// **'Cuaderno {n}'**
  String createDefaultName(int n);

  /// No description provided for @libRenameTitle.
  ///
  /// In es, this message translates to:
  /// **'Renombrar cuaderno'**
  String get libRenameTitle;

  /// No description provided for @libDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'Eliminar cuaderno'**
  String get libDeleteTitle;

  /// No description provided for @libDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get libDelete;

  /// No description provided for @commonSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get commonSave;

  /// No description provided for @libSortTitle.
  ///
  /// In es, this message translates to:
  /// **'Ordenar cuadernos'**
  String get libSortTitle;

  /// No description provided for @libSortNewestFirst.
  ///
  /// In es, this message translates to:
  /// **'Más recientes primero'**
  String get libSortNewestFirst;

  /// No description provided for @libSortOldestFirst.
  ///
  /// In es, this message translates to:
  /// **'Más antiguos primero'**
  String get libSortOldestFirst;

  /// No description provided for @libSortTitleAZ.
  ///
  /// In es, this message translates to:
  /// **'Título A → Z'**
  String get libSortTitleAZ;

  /// No description provided for @libSortTitleZA.
  ///
  /// In es, this message translates to:
  /// **'Título Z → A'**
  String get libSortTitleZA;

  /// No description provided for @libNavAll.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get libNavAll;

  /// No description provided for @libNavRecent.
  ///
  /// In es, this message translates to:
  /// **'Recientes'**
  String get libNavRecent;

  /// No description provided for @libNavFavorites.
  ///
  /// In es, this message translates to:
  /// **'Favoritos'**
  String get libNavFavorites;

  /// No description provided for @libImport.
  ///
  /// In es, this message translates to:
  /// **'Importar .inklus'**
  String get libImport;

  /// No description provided for @libTrash.
  ///
  /// In es, this message translates to:
  /// **'Papelera'**
  String get libTrash;

  /// No description provided for @libLightMode.
  ///
  /// In es, this message translates to:
  /// **'Modo claro'**
  String get libLightMode;

  /// No description provided for @libDarkMode.
  ///
  /// In es, this message translates to:
  /// **'Modo oscuro'**
  String get libDarkMode;

  /// No description provided for @libMoreOptions.
  ///
  /// In es, this message translates to:
  /// **'Más opciones'**
  String get libMoreOptions;

  /// No description provided for @libMyNotebooks.
  ///
  /// In es, this message translates to:
  /// **'Mis cuadernos'**
  String get libMyNotebooks;

  /// No description provided for @libClearFilter.
  ///
  /// In es, this message translates to:
  /// **'Quitar filtro'**
  String get libClearFilter;

  /// No description provided for @libSearchHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar por nombre o etiqueta'**
  String get libSearchHint;

  /// No description provided for @libSearchInNotes.
  ///
  /// In es, this message translates to:
  /// **'Buscar dentro de las notas (texto y escritura)'**
  String get libSearchInNotes;

  /// No description provided for @libSearchContent.
  ///
  /// In es, this message translates to:
  /// **'En el contenido'**
  String get libSearchContent;

  /// No description provided for @libSortNewest.
  ///
  /// In es, this message translates to:
  /// **'Más recientes'**
  String get libSortNewest;

  /// No description provided for @libSortOldest.
  ///
  /// In es, this message translates to:
  /// **'Más antiguos'**
  String get libSortOldest;

  /// No description provided for @libSortNameAZ.
  ///
  /// In es, this message translates to:
  /// **'Nombre A–Z'**
  String get libSortNameAZ;

  /// No description provided for @libSortNameZA.
  ///
  /// In es, this message translates to:
  /// **'Nombre Z–A'**
  String get libSortNameZA;

  /// No description provided for @libGrid.
  ///
  /// In es, this message translates to:
  /// **'Cuadrícula'**
  String get libGrid;

  /// No description provided for @libList.
  ///
  /// In es, this message translates to:
  /// **'Lista'**
  String get libList;

  /// No description provided for @libNoResults.
  ///
  /// In es, this message translates to:
  /// **'No se encontraron cuadernos'**
  String get libNoResults;

  /// No description provided for @libEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Empieza a escribir'**
  String get libEmptyTitle;

  /// No description provided for @libNoResultsHint.
  ///
  /// In es, this message translates to:
  /// **'Prueba con otro nombre o etiqueta.'**
  String get libNoResultsHint;

  /// No description provided for @libUnfavorite.
  ///
  /// In es, this message translates to:
  /// **'Quitar de favoritos'**
  String get libUnfavorite;

  /// No description provided for @libFavorite.
  ///
  /// In es, this message translates to:
  /// **'Añadir a favoritos'**
  String get libFavorite;

  /// No description provided for @libRename.
  ///
  /// In es, this message translates to:
  /// **'Renombrar'**
  String get libRename;

  /// No description provided for @libDuplicate.
  ///
  /// In es, this message translates to:
  /// **'Duplicar'**
  String get libDuplicate;

  /// No description provided for @libTags.
  ///
  /// In es, this message translates to:
  /// **'Etiquetas'**
  String get libTags;

  /// No description provided for @libSyncOff.
  ///
  /// In es, this message translates to:
  /// **'Dejar de sincronizar con Drive'**
  String get libSyncOff;

  /// No description provided for @libMoveToTrash.
  ///
  /// In es, this message translates to:
  /// **'Mover a la papelera'**
  String get libMoveToTrash;

  /// No description provided for @libNotebookOptions.
  ///
  /// In es, this message translates to:
  /// **'Opciones del cuaderno'**
  String get libNotebookOptions;

  /// No description provided for @libSyncWillSync.
  ///
  /// In es, this message translates to:
  /// **'«{title}» se sincronizará con Drive'**
  String libSyncWillSync(String title);

  /// No description provided for @libSyncStopped.
  ///
  /// In es, this message translates to:
  /// **'«{title}» ya no se sincroniza'**
  String libSyncStopped(String title);

  /// No description provided for @libDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Se enviará \"{title}\" a la papelera. Podrás recuperarlo desde ahí.'**
  String libDeleteBody(String title);

  /// No description provided for @libImportError.
  ///
  /// In es, this message translates to:
  /// **'Error al importar: {error}'**
  String libImportError(String error);

  /// No description provided for @libCountAll.
  ///
  /// In es, this message translates to:
  /// **'{total, plural, =1{1 cuaderno} other{{total} cuadernos}}'**
  String libCountAll(int total);

  /// No description provided for @libCountOf.
  ///
  /// In es, this message translates to:
  /// **'{shown} de {total} cuadernos'**
  String libCountOf(int shown, int total);

  /// No description provided for @libNotebookSemantics.
  ///
  /// In es, this message translates to:
  /// **'Cuaderno {title}, {when}'**
  String libNotebookSemantics(String title, String when);

  /// No description provided for @libEmptyHint.
  ///
  /// In es, this message translates to:
  /// **'Crea un cuaderno nuevo o importa uno existente\\npara comenzar.'**
  String get libEmptyHint;

  /// No description provided for @noteRenameTitle.
  ///
  /// In es, this message translates to:
  /// **'Renombrar nota'**
  String get noteRenameTitle;

  /// No description provided for @noteDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'Eliminar nota'**
  String get noteDeleteTitle;

  /// No description provided for @noteNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva nota'**
  String get noteNew;

  /// No description provided for @noteNameHint.
  ///
  /// In es, this message translates to:
  /// **'Mi nota'**
  String get noteNameHint;

  /// No description provided for @noteCreate.
  ///
  /// In es, this message translates to:
  /// **'Crear'**
  String get noteCreate;

  /// No description provided for @noteEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin notas'**
  String get noteEmptyTitle;

  /// No description provided for @noteEmptyHint.
  ///
  /// In es, this message translates to:
  /// **'Crea tu primera nota para empezar a escribir.'**
  String get noteEmptyHint;

  /// No description provided for @noteCreateAction.
  ///
  /// In es, this message translates to:
  /// **'Crear nota'**
  String get noteCreateAction;

  /// No description provided for @noteOptions.
  ///
  /// In es, this message translates to:
  /// **'Opciones'**
  String get noteOptions;

  /// No description provided for @timeNow.
  ///
  /// In es, this message translates to:
  /// **'ahora'**
  String get timeNow;

  /// No description provided for @tplInfiniteHint.
  ///
  /// In es, this message translates to:
  /// **'Infinitas se alargan al escribir'**
  String get tplInfiniteHint;

  /// No description provided for @tplOwn.
  ///
  /// In es, this message translates to:
  /// **'Imagen o PDF'**
  String get tplOwn;

  /// No description provided for @tplFromMarket.
  ///
  /// In es, this message translates to:
  /// **'Del marketplace'**
  String get tplFromMarket;

  /// No description provided for @tplMine.
  ///
  /// In es, this message translates to:
  /// **'Mis plantillas'**
  String get tplMine;

  /// No description provided for @tplSaveCurrent.
  ///
  /// In es, this message translates to:
  /// **'Guardar actual'**
  String get tplSaveCurrent;

  /// No description provided for @tplCustomize.
  ///
  /// In es, this message translates to:
  /// **'Personalizar'**
  String get tplCustomize;

  /// No description provided for @tplLineColor.
  ///
  /// In es, this message translates to:
  /// **'Color de línea'**
  String get tplLineColor;

  /// No description provided for @tplSpacing.
  ///
  /// In es, this message translates to:
  /// **'Separación'**
  String get tplSpacing;

  /// No description provided for @tplFixedSheet.
  ///
  /// In es, this message translates to:
  /// **'Hoja de tamaño fijo'**
  String get tplFixedSheet;

  /// No description provided for @tplSheetSize.
  ///
  /// In es, this message translates to:
  /// **'Tamaño de hoja'**
  String get tplSheetSize;

  /// No description provided for @tplLetter.
  ///
  /// In es, this message translates to:
  /// **'Carta'**
  String get tplLetter;

  /// No description provided for @tplHowTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo usar la plantilla?'**
  String get tplHowTitle;

  /// No description provided for @tplHowBody.
  ///
  /// In es, this message translates to:
  /// **'La imagen se usará como fondo para escribir encima.'**
  String get tplHowBody;

  /// No description provided for @tplAsSheet.
  ///
  /// In es, this message translates to:
  /// **'Como hoja fija'**
  String get tplAsSheet;

  /// No description provided for @tplAsFill.
  ///
  /// In es, this message translates to:
  /// **'Relleno infinito'**
  String get tplAsFill;

  /// No description provided for @tplOnlyImage.
  ///
  /// In es, this message translates to:
  /// **'Solo se pueden guardar plantillas con imagen'**
  String get tplOnlyImage;

  /// No description provided for @tplSaveTitle.
  ///
  /// In es, this message translates to:
  /// **'Guardar plantilla'**
  String get tplSaveTitle;

  /// No description provided for @tplDefaultName.
  ///
  /// In es, this message translates to:
  /// **'Mi plantilla'**
  String get tplDefaultName;

  /// No description provided for @tplSaved.
  ///
  /// In es, this message translates to:
  /// **'Plantilla guardada'**
  String get tplSaved;

  /// No description provided for @tplDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'Eliminar plantilla'**
  String get tplDeleteTitle;

  /// No description provided for @tplDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar esta plantilla guardada?'**
  String get tplDeleteBody;

  /// No description provided for @colorCustomTitle.
  ///
  /// In es, this message translates to:
  /// **'Color personalizado'**
  String get colorCustomTitle;

  /// No description provided for @colorCurrent.
  ///
  /// In es, this message translates to:
  /// **'Actual'**
  String get colorCurrent;

  /// No description provided for @colorNew.
  ///
  /// In es, this message translates to:
  /// **'Nuevo'**
  String get colorNew;

  /// No description provided for @colorWheel.
  ///
  /// In es, this message translates to:
  /// **'Rueda'**
  String get colorWheel;

  /// No description provided for @colorHue.
  ///
  /// In es, this message translates to:
  /// **'Matiz'**
  String get colorHue;

  /// No description provided for @colorSaturation.
  ///
  /// In es, this message translates to:
  /// **'Saturación'**
  String get colorSaturation;

  /// No description provided for @colorBrightness.
  ///
  /// In es, this message translates to:
  /// **'Brillo'**
  String get colorBrightness;

  /// No description provided for @colorUse.
  ///
  /// In es, this message translates to:
  /// **'Usar'**
  String get colorUse;

  /// No description provided for @timeMinAgo.
  ///
  /// In es, this message translates to:
  /// **'hace {n} min'**
  String timeMinAgo(int n);

  /// No description provided for @timeHoursAgo.
  ///
  /// In es, this message translates to:
  /// **'hace {n} h'**
  String timeHoursAgo(int n);

  /// No description provided for @timeDaysAgo.
  ///
  /// In es, this message translates to:
  /// **'hace {n} d'**
  String timeDaysAgo(int n);

  /// No description provided for @timeDeletedNow.
  ///
  /// In es, this message translates to:
  /// **'eliminado ahora'**
  String get timeDeletedNow;

  /// No description provided for @timeDeletedMin.
  ///
  /// In es, this message translates to:
  /// **'eliminado hace {n} min'**
  String timeDeletedMin(int n);

  /// No description provided for @timeDeletedHours.
  ///
  /// In es, this message translates to:
  /// **'eliminado hace {n} h'**
  String timeDeletedHours(int n);

  /// No description provided for @timeDeletedDays.
  ///
  /// In es, this message translates to:
  /// **'eliminado hace {n} días'**
  String timeDeletedDays(int n);

  /// No description provided for @timeDeletedOn.
  ///
  /// In es, this message translates to:
  /// **'eliminado {date}'**
  String timeDeletedOn(String date);

  /// No description provided for @noteDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Se eliminará \"{title}\" de este cuaderno.'**
  String noteDeleteBody(String title);

  /// No description provided for @noteDefaultName.
  ///
  /// In es, this message translates to:
  /// **'Nota {n}'**
  String noteDefaultName(int n);

  /// No description provided for @noteCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 nota} other{{count} notas}}'**
  String noteCount(int count);

  /// No description provided for @notePageCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 página} other{{count} páginas}} · {when}'**
  String notePageCount(int count, String when);

  /// No description provided for @tplImageLoadFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar la imagen: {error}'**
  String tplImageLoadFailed(String error);

  /// No description provided for @tplSaveFailed.
  ///
  /// In es, this message translates to:
  /// **'Error al guardar: {error}'**
  String tplSaveFailed(String error);

  /// No description provided for @colorSliders.
  ///
  /// In es, this message translates to:
  /// **'Sliders'**
  String get colorSliders;

  /// No description provided for @selPaste.
  ///
  /// In es, this message translates to:
  /// **'Pegar'**
  String get selPaste;

  /// No description provided for @selCopy.
  ///
  /// In es, this message translates to:
  /// **'Copiar'**
  String get selCopy;

  /// No description provided for @selCopied.
  ///
  /// In es, this message translates to:
  /// **'Copiado'**
  String get selCopied;

  /// No description provided for @selThinner.
  ///
  /// In es, this message translates to:
  /// **'Más fino'**
  String get selThinner;

  /// No description provided for @selThicker.
  ///
  /// In es, this message translates to:
  /// **'Más grueso'**
  String get selThicker;

  /// No description provided for @selToText.
  ///
  /// In es, this message translates to:
  /// **'Convertir a texto'**
  String get selToText;

  /// No description provided for @selDeselect.
  ///
  /// In es, this message translates to:
  /// **'Deseleccionar'**
  String get selDeselect;

  /// No description provided for @selNoText.
  ///
  /// In es, this message translates to:
  /// **'No se reconoció texto en la selección'**
  String get selNoText;

  /// No description provided for @selConvert.
  ///
  /// In es, this message translates to:
  /// **'Convertir'**
  String get selConvert;

  /// No description provided for @popPenType.
  ///
  /// In es, this message translates to:
  /// **'Tipo de pluma'**
  String get popPenType;

  /// No description provided for @popThickness.
  ///
  /// In es, this message translates to:
  /// **'Grosor'**
  String get popThickness;

  /// No description provided for @popStraighten.
  ///
  /// In es, this message translates to:
  /// **'Enderezar figuras'**
  String get popStraighten;

  /// No description provided for @popNo.
  ///
  /// In es, this message translates to:
  /// **'No'**
  String get popNo;

  /// No description provided for @popOnHold.
  ///
  /// In es, this message translates to:
  /// **'Al mantener'**
  String get popOnHold;

  /// No description provided for @popAlways.
  ///
  /// In es, this message translates to:
  /// **'Siempre'**
  String get popAlways;

  /// No description provided for @popShapeOffHint.
  ///
  /// In es, this message translates to:
  /// **'Los trazos quedan tal cual.'**
  String get popShapeOffHint;

  /// No description provided for @popShapeHoldHint.
  ///
  /// In es, this message translates to:
  /// **'Dibuja una figura y deja el lápiz quieto al final: se endereza. Sin levantarlo, muévelo para ajustarla. Deshacer recupera tu trazo.'**
  String get popShapeHoldHint;

  /// No description provided for @popShapeAlwaysHint.
  ///
  /// In es, this message translates to:
  /// **'Toda figura reconocible se endereza al soltar.'**
  String get popShapeAlwaysHint;

  /// No description provided for @popAdvanced.
  ///
  /// In es, this message translates to:
  /// **'Ajustes avanzados del trazo'**
  String get popAdvanced;

  /// No description provided for @popMode.
  ///
  /// In es, this message translates to:
  /// **'Modo'**
  String get popMode;

  /// No description provided for @popPartial.
  ///
  /// In es, this message translates to:
  /// **'Parcial'**
  String get popPartial;

  /// No description provided for @popStroke.
  ///
  /// In es, this message translates to:
  /// **'Trazo'**
  String get popStroke;

  /// No description provided for @popHighlighter.
  ///
  /// In es, this message translates to:
  /// **'Resaltador'**
  String get popHighlighter;

  /// No description provided for @popEraseOff.
  ///
  /// In es, this message translates to:
  /// **'Borra solo lo que tocas, como una goma.'**
  String get popEraseOff;

  /// No description provided for @popEraseStroke.
  ///
  /// In es, this message translates to:
  /// **'Borra el trazo entero al tocarlo.'**
  String get popEraseStroke;

  /// No description provided for @popEraseHighlighter.
  ///
  /// In es, this message translates to:
  /// **'Solo borra resaltador; la tinta no se toca.'**
  String get popEraseHighlighter;

  /// No description provided for @popSize.
  ///
  /// In es, this message translates to:
  /// **'Tamaño'**
  String get popSize;

  /// No description provided for @tbBackToLibrary.
  ///
  /// In es, this message translates to:
  /// **'Volver a la biblioteca'**
  String get tbBackToLibrary;

  /// No description provided for @tbHidePages.
  ///
  /// In es, this message translates to:
  /// **'Ocultar páginas'**
  String get tbHidePages;

  /// No description provided for @tbPages.
  ///
  /// In es, this message translates to:
  /// **'Páginas'**
  String get tbPages;

  /// No description provided for @tbHideLayers.
  ///
  /// In es, this message translates to:
  /// **'Ocultar capas'**
  String get tbHideLayers;

  /// No description provided for @tbLayers.
  ///
  /// In es, this message translates to:
  /// **'Capas'**
  String get tbLayers;

  /// No description provided for @tbInsertImage.
  ///
  /// In es, this message translates to:
  /// **'Insertar imagen'**
  String get tbInsertImage;

  /// No description provided for @tbRuler.
  ///
  /// In es, this message translates to:
  /// **'Regla'**
  String get tbRuler;

  /// No description provided for @tbRulerNext.
  ///
  /// In es, this message translates to:
  /// **'Regla (toca: transportador)'**
  String get tbRulerNext;

  /// No description provided for @tbProtractorNext.
  ///
  /// In es, this message translates to:
  /// **'Transportador (toca: ocultar)'**
  String get tbProtractorNext;

  /// No description provided for @tbMoveSelect.
  ///
  /// In es, this message translates to:
  /// **'Mover / seleccionar imágenes y trazos'**
  String get tbMoveSelect;

  /// No description provided for @tbFill.
  ///
  /// In es, this message translates to:
  /// **'Rellenar área'**
  String get tbFill;

  /// No description provided for @tbHideMagnifier.
  ///
  /// In es, this message translates to:
  /// **'Ocultar lupa'**
  String get tbHideMagnifier;

  /// No description provided for @tbMagnifier.
  ///
  /// In es, this message translates to:
  /// **'Lupa'**
  String get tbMagnifier;

  /// No description provided for @tbLaserOff.
  ///
  /// In es, this message translates to:
  /// **'Desactivar puntero láser'**
  String get tbLaserOff;

  /// No description provided for @tbLaser.
  ///
  /// In es, this message translates to:
  /// **'Puntero láser'**
  String get tbLaser;

  /// No description provided for @tbInsertSticker.
  ///
  /// In es, this message translates to:
  /// **'Insertar sticker'**
  String get tbInsertSticker;

  /// No description provided for @tbPageTemplate.
  ///
  /// In es, this message translates to:
  /// **'Plantilla de la página'**
  String get tbPageTemplate;

  /// No description provided for @tbMoreTools.
  ///
  /// In es, this message translates to:
  /// **'Más herramientas'**
  String get tbMoreTools;

  /// No description provided for @tbUndo.
  ///
  /// In es, this message translates to:
  /// **'Deshacer'**
  String get tbUndo;

  /// No description provided for @tbRedo.
  ///
  /// In es, this message translates to:
  /// **'Rehacer'**
  String get tbRedo;

  /// No description provided for @pgUnbookmark.
  ///
  /// In es, this message translates to:
  /// **'Quitar marcador'**
  String get pgUnbookmark;

  /// No description provided for @pgBookmark.
  ///
  /// In es, this message translates to:
  /// **'Marcar página'**
  String get pgBookmark;

  /// No description provided for @pgShowAll.
  ///
  /// In es, this message translates to:
  /// **'Mostrar todas'**
  String get pgShowAll;

  /// No description provided for @pgOnlyBookmarked.
  ///
  /// In es, this message translates to:
  /// **'Solo marcadas'**
  String get pgOnlyBookmarked;

  /// No description provided for @commonClose.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get commonClose;

  /// No description provided for @pgOptions.
  ///
  /// In es, this message translates to:
  /// **'Opciones de la página'**
  String get pgOptions;

  /// No description provided for @pgNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva página'**
  String get pgNew;

  /// No description provided for @tagTitle.
  ///
  /// In es, this message translates to:
  /// **'Etiquetas del cuaderno'**
  String get tagTitle;

  /// No description provided for @tagSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Para encontrarlo y agruparlo en carpetas inteligentes'**
  String get tagSubtitle;

  /// No description provided for @tagActive.
  ///
  /// In es, this message translates to:
  /// **'Etiquetas activas'**
  String get tagActive;

  /// No description provided for @tagOthers.
  ///
  /// In es, this message translates to:
  /// **'Otras etiquetas'**
  String get tagOthers;

  /// No description provided for @tagNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva etiqueta…'**
  String get tagNew;

  /// No description provided for @tagAdd.
  ///
  /// In es, this message translates to:
  /// **'Añadir etiqueta'**
  String get tagAdd;

  /// No description provided for @tagSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar etiquetas'**
  String get tagSave;

  /// No description provided for @trashDeleteForever.
  ///
  /// In es, this message translates to:
  /// **'Eliminar definitivamente'**
  String get trashDeleteForever;

  /// No description provided for @trashEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Vaciar papelera'**
  String get trashEmptyTitle;

  /// No description provided for @trashEmpty.
  ///
  /// In es, this message translates to:
  /// **'Vaciar'**
  String get trashEmpty;

  /// No description provided for @trashSubtitleEmpty.
  ///
  /// In es, this message translates to:
  /// **'Lo que elimines se guarda aquí 30 días'**
  String get trashSubtitleEmpty;

  /// No description provided for @trashEmptyState.
  ///
  /// In es, this message translates to:
  /// **'Papelera vacía'**
  String get trashEmptyState;

  /// No description provided for @trashLegacy.
  ///
  /// In es, this message translates to:
  /// **'Cuaderno (formato antiguo)'**
  String get trashLegacy;

  /// No description provided for @trashNote.
  ///
  /// In es, this message translates to:
  /// **'Nota'**
  String get trashNote;

  /// No description provided for @trashReturn.
  ///
  /// In es, this message translates to:
  /// **'Devolver a su cuaderno'**
  String get trashReturn;

  /// No description provided for @strokeSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Presión, suavizado y fluidez del trazo'**
  String get strokeSubtitle;

  /// No description provided for @strokeNone.
  ///
  /// In es, this message translates to:
  /// **'El borrador y la selección no tienen opciones de trazo.'**
  String get strokeNone;

  /// No description provided for @strokeQuickSize.
  ///
  /// In es, this message translates to:
  /// **'Tamaño rápido'**
  String get strokeQuickSize;

  /// No description provided for @strokePressure.
  ///
  /// In es, this message translates to:
  /// **'Variación con la presión'**
  String get strokePressure;

  /// No description provided for @strokePressureDesc.
  ///
  /// In es, this message translates to:
  /// **'Cuánto cambia el grosor al apretar'**
  String get strokePressureDesc;

  /// No description provided for @strokeSmoothing.
  ///
  /// In es, this message translates to:
  /// **'Suavizado'**
  String get strokeSmoothing;

  /// No description provided for @strokeSmoothingDesc.
  ///
  /// In es, this message translates to:
  /// **'Redondea las curvas del trazo'**
  String get strokeSmoothingDesc;

  /// No description provided for @strokeStabilizer.
  ///
  /// In es, this message translates to:
  /// **'Estabilizador'**
  String get strokeStabilizer;

  /// No description provided for @strokeStabilizerDesc.
  ///
  /// In es, this message translates to:
  /// **'Reduce el temblor del pulso'**
  String get strokeStabilizerDesc;

  /// No description provided for @strokeReset.
  ///
  /// In es, this message translates to:
  /// **'Restablecer ajustes'**
  String get strokeReset;

  /// No description provided for @sizeThin.
  ///
  /// In es, this message translates to:
  /// **'Fino'**
  String get sizeThin;

  /// No description provided for @sizeMedium.
  ///
  /// In es, this message translates to:
  /// **'Medio'**
  String get sizeMedium;

  /// No description provided for @sizeThick.
  ///
  /// In es, this message translates to:
  /// **'Grueso'**
  String get sizeThick;

  /// No description provided for @sizeExtra.
  ///
  /// In es, this message translates to:
  /// **'Extra'**
  String get sizeExtra;

  /// No description provided for @sizeSmall.
  ///
  /// In es, this message translates to:
  /// **'Pequeño'**
  String get sizeSmall;

  /// No description provided for @sizeLarge.
  ///
  /// In es, this message translates to:
  /// **'Grande'**
  String get sizeLarge;

  /// No description provided for @toolPen.
  ///
  /// In es, this message translates to:
  /// **'Bolígrafo'**
  String get toolPen;

  /// No description provided for @toolPencil.
  ///
  /// In es, this message translates to:
  /// **'Lápiz'**
  String get toolPencil;

  /// No description provided for @toolCalligraphy.
  ///
  /// In es, this message translates to:
  /// **'Pluma caligráfica'**
  String get toolCalligraphy;

  /// No description provided for @toolBrush.
  ///
  /// In es, this message translates to:
  /// **'Pincel'**
  String get toolBrush;

  /// No description provided for @toolMarker.
  ///
  /// In es, this message translates to:
  /// **'Marcador'**
  String get toolMarker;

  /// No description provided for @toolSpray.
  ///
  /// In es, this message translates to:
  /// **'Aerosol'**
  String get toolSpray;

  /// No description provided for @toolEraser.
  ///
  /// In es, this message translates to:
  /// **'Borrador'**
  String get toolEraser;

  /// No description provided for @toolSelect.
  ///
  /// In es, this message translates to:
  /// **'Mover / seleccionar'**
  String get toolSelect;

  /// No description provided for @toolLasso.
  ///
  /// In es, this message translates to:
  /// **'Lazo'**
  String get toolLasso;

  /// No description provided for @toolFill.
  ///
  /// In es, this message translates to:
  /// **'Rellenar'**
  String get toolFill;

  /// No description provided for @toolText.
  ///
  /// In es, this message translates to:
  /// **'Texto'**
  String get toolText;

  /// No description provided for @selRecognizeFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo reconocer: {error}'**
  String selRecognizeFailed(String error);

  /// No description provided for @tbPenSlot.
  ///
  /// In es, this message translates to:
  /// **'{tool} {n}'**
  String tbPenSlot(String tool, int n);

  /// No description provided for @canvasSemantics.
  ///
  /// In es, this message translates to:
  /// **'Lienzo de dibujo'**
  String get canvasSemantics;

  /// No description provided for @tbPageOf.
  ///
  /// In es, this message translates to:
  /// **'Pág. {n} de {total}'**
  String tbPageOf(int n, int total);

  /// No description provided for @pgPagesCount.
  ///
  /// In es, this message translates to:
  /// **'Páginas ({n})'**
  String pgPagesCount(int n);

  /// No description provided for @strokeOptionsOf.
  ///
  /// In es, this message translates to:
  /// **'Opciones de {tool}'**
  String strokeOptionsOf(String tool);

  /// No description provided for @trashRestoredMsg.
  ///
  /// In es, this message translates to:
  /// **'\"{title}\" restaurado'**
  String trashRestoredMsg(String title);

  /// No description provided for @trashPurgeBody.
  ///
  /// In es, this message translates to:
  /// **'Se eliminará \"{title}\" permanentemente. Esta acción no se puede deshacer.'**
  String trashPurgeBody(String title);

  /// No description provided for @trashEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Se eliminarán permanentemente {count, plural, =1{1 elemento} other{{count} elementos}}. Esta acción no se puede deshacer.'**
  String trashEmptyBody(int count);

  /// No description provided for @trashSubtitleCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 elemento} other{{count} elementos}} · se borran solos a los 30 días'**
  String trashSubtitleCount(int count);

  /// No description provided for @trashEmptyStateBody.
  ///
  /// In es, this message translates to:
  /// **'Los cuadernos y notas que elimines se guardarán aquí durante 30 días antes de borrarse definitivamente.'**
  String get trashEmptyStateBody;

  /// No description provided for @trashNotebookKind.
  ///
  /// In es, this message translates to:
  /// **'Cuaderno · {count, plural, =1{1 nota} other{{count} notas}}'**
  String trashNotebookKind(int count);

  /// No description provided for @trashNoteOf.
  ///
  /// In es, this message translates to:
  /// **'Nota de «{title}»'**
  String trashNoteOf(String title);

  /// No description provided for @trashLeftTomorrow.
  ///
  /// In es, this message translates to:
  /// **'se borra mañana'**
  String get trashLeftTomorrow;

  /// No description provided for @trashLeftDays.
  ///
  /// In es, this message translates to:
  /// **'quedan {n} días'**
  String trashLeftDays(int n);

  /// No description provided for @trashInfoLine.
  ///
  /// In es, this message translates to:
  /// **'{what} · {deleted} · {left}'**
  String trashInfoLine(String what, String deleted, String left);

  /// No description provided for @edLayerLocked.
  ///
  /// In es, this message translates to:
  /// **'Capa bloqueada — desbloquea para editar'**
  String get edLayerLocked;

  /// No description provided for @expTitle.
  ///
  /// In es, this message translates to:
  /// **'Opciones de exportación'**
  String get expTitle;

  /// No description provided for @expLow.
  ///
  /// In es, this message translates to:
  /// **'Baja (1024 px)'**
  String get expLow;

  /// No description provided for @expMedium.
  ///
  /// In es, this message translates to:
  /// **'Media (2048 px)'**
  String get expMedium;

  /// No description provided for @expHigh.
  ///
  /// In es, this message translates to:
  /// **'Alta (4096 px)'**
  String get expHigh;

  /// No description provided for @expMax.
  ///
  /// In es, this message translates to:
  /// **'Máxima (8192 px)'**
  String get expMax;

  /// No description provided for @expTransparent.
  ///
  /// In es, this message translates to:
  /// **'Fondo transparente'**
  String get expTransparent;

  /// No description provided for @expTransparentHint.
  ///
  /// In es, this message translates to:
  /// **'Sin plantilla ni papel'**
  String get expTransparentHint;

  /// No description provided for @expStrokesOnly.
  ///
  /// In es, this message translates to:
  /// **'Solo trazos'**
  String get expStrokesOnly;

  /// No description provided for @expStrokesOnlyHint.
  ///
  /// In es, this message translates to:
  /// **'Sin imágenes ni plantilla'**
  String get expStrokesOnlyHint;

  /// No description provided for @expExport.
  ///
  /// In es, this message translates to:
  /// **'Exportar'**
  String get expExport;

  /// No description provided for @ocrUnsupported.
  ///
  /// In es, this message translates to:
  /// **'OCR solo está disponible en Android e iOS'**
  String get ocrUnsupported;

  /// No description provided for @ocrWorking.
  ///
  /// In es, this message translates to:
  /// **'Reconociendo texto…'**
  String get ocrWorking;

  /// No description provided for @ocrNoText.
  ///
  /// In es, this message translates to:
  /// **'No se reconoció texto en esta página'**
  String get ocrNoText;

  /// No description provided for @ocrResultTitle.
  ///
  /// In es, this message translates to:
  /// **'Texto reconocido'**
  String get ocrResultTitle;

  /// No description provided for @ocrCopied.
  ///
  /// In es, this message translates to:
  /// **'Texto copiado al portapapeles'**
  String get ocrCopied;

  /// No description provided for @edGoogleAccount.
  ///
  /// In es, this message translates to:
  /// **'Cuenta Google'**
  String get edGoogleAccount;

  /// No description provided for @edSyncedCloud.
  ///
  /// In es, this message translates to:
  /// **'Sincronizado con la nube'**
  String get edSyncedCloud;

  /// No description provided for @edRestoreCloud.
  ///
  /// In es, this message translates to:
  /// **'Restaurar desde la nube'**
  String get edRestoreCloud;

  /// No description provided for @edRestoreCloudHint.
  ///
  /// In es, this message translates to:
  /// **'Última versión (last-write-wins)'**
  String get edRestoreCloudHint;

  /// No description provided for @edDriveVersions.
  ///
  /// In es, this message translates to:
  /// **'Ver versiones en Drive'**
  String get edDriveVersions;

  /// No description provided for @edUploadInklus.
  ///
  /// In es, this message translates to:
  /// **'Subir archivo .inklus'**
  String get edUploadInklus;

  /// No description provided for @edSyncOnForNotebook.
  ///
  /// In es, this message translates to:
  /// **'Sync: activada para este cuaderno'**
  String get edSyncOnForNotebook;

  /// No description provided for @edSyncOffForNotebook.
  ///
  /// In es, this message translates to:
  /// **'Sync: desactivada para este cuaderno'**
  String get edSyncOffForNotebook;

  /// No description provided for @edSyncDisabledMsg.
  ///
  /// In es, this message translates to:
  /// **'Sync desactivada para este cuaderno'**
  String get edSyncDisabledMsg;

  /// No description provided for @edSyncEnabledMsg.
  ///
  /// In es, this message translates to:
  /// **'Sync activada para este cuaderno'**
  String get edSyncEnabledMsg;

  /// No description provided for @edNoteSynced.
  ///
  /// In es, this message translates to:
  /// **'Nota sincronizada con Google Drive'**
  String get edNoteSynced;

  /// No description provided for @edPasswordHint.
  ///
  /// In es, this message translates to:
  /// **'Contraseña (dejar vacío si no está cifrado)'**
  String get edPasswordHint;

  /// No description provided for @edNoCloudCopy.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay ninguna copia de esta nota en Google Drive'**
  String get edNoCloudCopy;

  /// No description provided for @edNoteRestored.
  ///
  /// In es, this message translates to:
  /// **'Nota restaurada desde Google Drive'**
  String get edNoteRestored;

  /// No description provided for @edIsFullBackup.
  ///
  /// In es, this message translates to:
  /// **'Ese archivo es un respaldo completo, no un cuaderno .inklus'**
  String get edIsFullBackup;

  /// No description provided for @edNoPassword.
  ///
  /// In es, this message translates to:
  /// **'Sin contraseña'**
  String get edNoPassword;

  /// No description provided for @edNotebookTitle.
  ///
  /// In es, this message translates to:
  /// **'Título del cuaderno'**
  String get edNotebookTitle;

  /// No description provided for @pdfUnsupported.
  ///
  /// In es, this message translates to:
  /// **'Importar PDF por ahora solo está disponible en Android/iOS'**
  String get pdfUnsupported;

  /// No description provided for @pdfReadFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer el PDF'**
  String get pdfReadFailed;

  /// No description provided for @verRestoreTitle.
  ///
  /// In es, this message translates to:
  /// **'Restaurar versión'**
  String get verRestoreTitle;

  /// No description provided for @verRestored.
  ///
  /// In es, this message translates to:
  /// **'Versión restaurada'**
  String get verRestored;

  /// No description provided for @verEncrypted.
  ///
  /// In es, this message translates to:
  /// **'Copia cifrada'**
  String get verEncrypted;

  /// No description provided for @verPasswordHint.
  ///
  /// In es, this message translates to:
  /// **'Contraseña de la copia'**
  String get verPasswordHint;

  /// No description provided for @verDecrypt.
  ///
  /// In es, this message translates to:
  /// **'Descifrar'**
  String get verDecrypt;

  /// No description provided for @inkUnsupported.
  ///
  /// In es, this message translates to:
  /// **'Reconocer escritura solo está disponible en Android e iOS'**
  String get inkUnsupported;

  /// No description provided for @edDeleteImage.
  ///
  /// In es, this message translates to:
  /// **'Eliminar imagen'**
  String get edDeleteImage;

  /// No description provided for @edExitPresent.
  ///
  /// In es, this message translates to:
  /// **'Salir de presentación'**
  String get edExitPresent;

  /// No description provided for @edLaserOff.
  ///
  /// In es, this message translates to:
  /// **'Desactivar láser'**
  String get edLaserOff;

  /// No description provided for @edGoToPage.
  ///
  /// In es, this message translates to:
  /// **'Ir a página'**
  String get edGoToPage;

  /// No description provided for @edGo.
  ///
  /// In es, this message translates to:
  /// **'Ir'**
  String get edGo;

  /// No description provided for @edNoStickers.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes stickers instalados.'**
  String get edNoStickers;

  /// No description provided for @edOpenMarket.
  ///
  /// In es, this message translates to:
  /// **'Abrir el marketplace'**
  String get edOpenMarket;

  /// No description provided for @edSyncing.
  ///
  /// In es, this message translates to:
  /// **'Sincronizando…'**
  String get edSyncing;

  /// No description provided for @edSyncToDrive.
  ///
  /// In es, this message translates to:
  /// **'Sincronizar con Google Drive'**
  String get edSyncToDrive;

  /// No description provided for @edSynced.
  ///
  /// In es, this message translates to:
  /// **'Sincronizado'**
  String get edSynced;

  /// No description provided for @edSyncError.
  ///
  /// In es, this message translates to:
  /// **'Error de sincronización'**
  String get edSyncError;

  /// No description provided for @menuPagePng.
  ///
  /// In es, this message translates to:
  /// **'Página como imagen (PNG)'**
  String get menuPagePng;

  /// No description provided for @menuPagePdf.
  ///
  /// In es, this message translates to:
  /// **'Página como PDF'**
  String get menuPagePdf;

  /// No description provided for @menuNotePdf.
  ///
  /// In es, this message translates to:
  /// **'Nota completa (PDF)'**
  String get menuNotePdf;

  /// No description provided for @menuStrokesSvg.
  ///
  /// In es, this message translates to:
  /// **'Trazos (SVG)'**
  String get menuStrokesSvg;

  /// No description provided for @menuPptx.
  ///
  /// In es, this message translates to:
  /// **'Presentación (PowerPoint)'**
  String get menuPptx;

  /// No description provided for @menuInklusCopy.
  ///
  /// In es, this message translates to:
  /// **'Copia .inklus'**
  String get menuInklusCopy;

  /// No description provided for @menuShareImage.
  ///
  /// In es, this message translates to:
  /// **'Compartir imagen'**
  String get menuShareImage;

  /// No description provided for @menuSharePdf.
  ///
  /// In es, this message translates to:
  /// **'Compartir PDF'**
  String get menuSharePdf;

  /// No description provided for @menuShareInklus.
  ///
  /// In es, this message translates to:
  /// **'Compartir .inklus'**
  String get menuShareInklus;

  /// No description provided for @menuExportShare.
  ///
  /// In es, this message translates to:
  /// **'Exportar y compartir'**
  String get menuExportShare;

  /// No description provided for @menuTemplate.
  ///
  /// In es, this message translates to:
  /// **'Plantilla…'**
  String get menuTemplate;

  /// No description provided for @menuGoToPage.
  ///
  /// In es, this message translates to:
  /// **'Ir a página…'**
  String get menuGoToPage;

  /// No description provided for @menuImportPdf.
  ///
  /// In es, this message translates to:
  /// **'Importar PDF para anotar'**
  String get menuImportPdf;

  /// No description provided for @menuClearPage.
  ///
  /// In es, this message translates to:
  /// **'Limpiar página'**
  String get menuClearPage;

  /// No description provided for @menuSearchNote.
  ///
  /// In es, this message translates to:
  /// **'Buscar en la nota'**
  String get menuSearchNote;

  /// No description provided for @menuIndexInk.
  ///
  /// In es, this message translates to:
  /// **'Indexar escritura (para buscarla)'**
  String get menuIndexInk;

  /// No description provided for @menuOcr.
  ///
  /// In es, this message translates to:
  /// **'Reconocer texto (OCR)'**
  String get menuOcr;

  /// No description provided for @menuVersions.
  ///
  /// In es, this message translates to:
  /// **'Historial de versiones'**
  String get menuVersions;

  /// No description provided for @menuReminder.
  ///
  /// In es, this message translates to:
  /// **'Crear recordatorio'**
  String get menuReminder;

  /// No description provided for @menuNightOff.
  ///
  /// In es, this message translates to:
  /// **'Desactivar modo nocturno'**
  String get menuNightOff;

  /// No description provided for @menuNightOn.
  ///
  /// In es, this message translates to:
  /// **'Modo nocturno de escritura'**
  String get menuNightOn;

  /// No description provided for @menuPresent.
  ///
  /// In es, this message translates to:
  /// **'Modo presentación'**
  String get menuPresent;

  /// No description provided for @menuContinuousScroll.
  ///
  /// In es, this message translates to:
  /// **'Desplazamiento continuo entre hojas'**
  String get menuContinuousScroll;

  /// No description provided for @menuView.
  ///
  /// In es, this message translates to:
  /// **'Ver'**
  String get menuView;

  /// No description provided for @clearPageBody.
  ///
  /// In es, this message translates to:
  /// **'Se borrará todo el contenido de la página. Puedes deshacerlo después.'**
  String get clearPageBody;

  /// No description provided for @clearPageAction.
  ///
  /// In es, this message translates to:
  /// **'Limpiar'**
  String get clearPageAction;

  /// No description provided for @pgPrev.
  ///
  /// In es, this message translates to:
  /// **'Página anterior'**
  String get pgPrev;

  /// No description provided for @pgNext.
  ///
  /// In es, this message translates to:
  /// **'Página siguiente'**
  String get pgNext;

  /// No description provided for @zoomOut.
  ///
  /// In es, this message translates to:
  /// **'Alejar'**
  String get zoomOut;

  /// No description provided for @zoomFit.
  ///
  /// In es, this message translates to:
  /// **'Ajustar a la vista'**
  String get zoomFit;

  /// No description provided for @zoomIn.
  ///
  /// In es, this message translates to:
  /// **'Acercar'**
  String get zoomIn;

  /// No description provided for @shareTextPage.
  ///
  /// In es, this message translates to:
  /// **'Página de Inklus'**
  String get shareTextPage;

  /// No description provided for @shareTextNotebook.
  ///
  /// In es, this message translates to:
  /// **'Cuaderno de Inklus'**
  String get shareTextNotebook;

  /// No description provided for @edInsertImageFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo insertar la imagen: {error}'**
  String edInsertImageFailed(String error);

  /// No description provided for @expSvgFailed.
  ///
  /// In es, this message translates to:
  /// **'Error al exportar SVG: {error}'**
  String expSvgFailed(String error);

  /// No description provided for @ocrFailed.
  ///
  /// In es, this message translates to:
  /// **'Error al reconocer texto: {error}'**
  String ocrFailed(String error);

  /// No description provided for @expFailed.
  ///
  /// In es, this message translates to:
  /// **'Error al exportar: {error}'**
  String expFailed(String error);

  /// No description provided for @expPreview.
  ///
  /// In es, this message translates to:
  /// **'Previsualización: {name}'**
  String expPreview(String name);

  /// No description provided for @expSaveDialog.
  ///
  /// In es, this message translates to:
  /// **'Guardar {name}'**
  String expSaveDialog(String name);

  /// No description provided for @expDone.
  ///
  /// In es, this message translates to:
  /// **'Exportado: {path}'**
  String expDone(String path);

  /// No description provided for @expSaveFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el archivo: {error}'**
  String expSaveFailed(String error);

  /// No description provided for @shareFailed.
  ///
  /// In es, this message translates to:
  /// **'Error al compartir: {error}'**
  String shareFailed(String error);

  /// No description provided for @edSignInIncomplete.
  ///
  /// In es, this message translates to:
  /// **'No se completó el inicio de sesión. Detalle: {detail}'**
  String edSignInIncomplete(String detail);

  /// No description provided for @uploadFailed.
  ///
  /// In es, this message translates to:
  /// **'Error al subir: {error}'**
  String uploadFailed(String error);

  /// No description provided for @restoreFailed.
  ///
  /// In es, this message translates to:
  /// **'Error al restaurar: {error}'**
  String restoreFailed(String error);

  /// No description provided for @edFileUploaded.
  ///
  /// In es, this message translates to:
  /// **'Archivo \"{name}\" subido a Google Drive'**
  String edFileUploaded(String name);

  /// No description provided for @pdfImported.
  ///
  /// In es, this message translates to:
  /// **'PDF importado: {count, plural, =1{1 página} other{{count} páginas}} para anotar'**
  String pdfImported(int count);

  /// No description provided for @verRestoreBody.
  ///
  /// In es, this message translates to:
  /// **'La nota volverá a como estaba el {date}.\\n\\nEl estado actual se guarda antes como una versión local, así que puedes deshacer la restauración desde este mismo historial.'**
  String verRestoreBody(String date);

  /// No description provided for @verRestoreFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo restaurar la versión: {error}'**
  String verRestoreFailed(String error);

  /// No description provided for @pptxFailed.
  ///
  /// In es, this message translates to:
  /// **'Error al exportar PowerPoint: {error}'**
  String pptxFailed(String error);

  /// No description provided for @reminderCreated.
  ///
  /// In es, this message translates to:
  /// **'Recordatorio creado para {date} a las {time}'**
  String reminderCreated(String date, String time);

  /// No description provided for @inkIndexed.
  ///
  /// In es, this message translates to:
  /// **'Escritura indexada en {count, plural, =1{1 página} other{{count} páginas}}: ya puedes buscarla'**
  String inkIndexed(int count);

  /// No description provided for @inkFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo reconocer la escritura: {error}'**
  String inkFailed(String error);

  /// No description provided for @noteHasPages.
  ///
  /// In es, this message translates to:
  /// **'La nota tiene {count, plural, =1{1 página} other{{count} páginas}}'**
  String noteHasPages(int count);

  /// No description provided for @stickerInsertFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo insertar el sticker: {error}'**
  String stickerInsertFailed(String error);

  /// No description provided for @remNoNotebooks.
  ///
  /// In es, this message translates to:
  /// **'No hay cuadernos para vincular'**
  String get remNoNotebooks;

  /// No description provided for @remPickNotebook.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar cuaderno'**
  String get remPickNotebook;

  /// No description provided for @remPickHint.
  ///
  /// In es, this message translates to:
  /// **'El recordatorio abrirá este cuaderno'**
  String get remPickHint;

  /// No description provided for @remCreated.
  ///
  /// In es, this message translates to:
  /// **'Recordatorio creado'**
  String get remCreated;

  /// No description provided for @remMessageTitle.
  ///
  /// In es, this message translates to:
  /// **'Mensaje del recordatorio'**
  String get remMessageTitle;

  /// No description provided for @remMessageHint.
  ///
  /// In es, this message translates to:
  /// **'Ej: Revisar apuntes de clase'**
  String get remMessageHint;

  /// No description provided for @remNoMessage.
  ///
  /// In es, this message translates to:
  /// **'Sin mensaje'**
  String get remNoMessage;

  /// No description provided for @remTitle.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios'**
  String get remTitle;

  /// No description provided for @remSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Avisos vinculados a tus cuadernos'**
  String get remSubtitle;

  /// No description provided for @remEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin recordatorios'**
  String get remEmptyTitle;

  /// No description provided for @remPending.
  ///
  /// In es, this message translates to:
  /// **'Pendientes'**
  String get remPending;

  /// No description provided for @remDone.
  ///
  /// In es, this message translates to:
  /// **'Completados'**
  String get remDone;

  /// No description provided for @statsTitle.
  ///
  /// In es, this message translates to:
  /// **'Estadísticas'**
  String get statsTitle;

  /// No description provided for @statsSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Tu actividad de escritura en este dispositivo'**
  String get statsSubtitle;

  /// No description provided for @statsEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin datos todavía'**
  String get statsEmptyTitle;

  /// No description provided for @statsStrokes.
  ///
  /// In es, this message translates to:
  /// **'Trazos'**
  String get statsStrokes;

  /// No description provided for @statsMinutes.
  ///
  /// In es, this message translates to:
  /// **'Minutos'**
  String get statsMinutes;

  /// No description provided for @statsActiveDays.
  ///
  /// In es, this message translates to:
  /// **'Días activos'**
  String get statsActiveDays;

  /// No description provided for @statsStreaks.
  ///
  /// In es, this message translates to:
  /// **'Rachas'**
  String get statsStreaks;

  /// No description provided for @statsCurrentStreak.
  ///
  /// In es, this message translates to:
  /// **'Racha actual'**
  String get statsCurrentStreak;

  /// No description provided for @statsRecord.
  ///
  /// In es, this message translates to:
  /// **'Récord'**
  String get statsRecord;

  /// No description provided for @statsActivity.
  ///
  /// In es, this message translates to:
  /// **'Actividad — últimos 30 días'**
  String get statsActivity;

  /// No description provided for @statsDaysWithPages.
  ///
  /// In es, this message translates to:
  /// **'Días con páginas nuevas'**
  String get statsDaysWithPages;

  /// No description provided for @smartTitle.
  ///
  /// In es, this message translates to:
  /// **'Carpetas inteligentes'**
  String get smartTitle;

  /// No description provided for @smartSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Organiza tus cuadernos automáticamente'**
  String get smartSubtitle;

  /// No description provided for @smartByColor.
  ///
  /// In es, this message translates to:
  /// **'Por color'**
  String get smartByColor;

  /// No description provided for @smartByTag.
  ///
  /// In es, this message translates to:
  /// **'Por etiqueta'**
  String get smartByTag;

  /// No description provided for @onbSkip.
  ///
  /// In es, this message translates to:
  /// **'Saltar'**
  String get onbSkip;

  /// No description provided for @onbStart.
  ///
  /// In es, this message translates to:
  /// **'Empezar'**
  String get onbStart;

  /// No description provided for @onb1Title.
  ///
  /// In es, this message translates to:
  /// **'Escribe con tu lápiz'**
  String get onb1Title;

  /// No description provided for @onb2Title.
  ///
  /// In es, this message translates to:
  /// **'Muévete con los dedos'**
  String get onb2Title;

  /// No description provided for @onb3Title.
  ///
  /// In es, this message translates to:
  /// **'Herramientas arriba'**
  String get onb3Title;

  /// No description provided for @onb4Title.
  ///
  /// In es, this message translates to:
  /// **'Tus notas son tuyas'**
  String get onb4Title;

  /// No description provided for @layerAdd.
  ///
  /// In es, this message translates to:
  /// **'Añadir capa'**
  String get layerAdd;

  /// No description provided for @layerRename.
  ///
  /// In es, this message translates to:
  /// **'Renombrar capa'**
  String get layerRename;

  /// No description provided for @verSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Al restaurar, el estado actual se guarda antes'**
  String get verSubtitle;

  /// No description provided for @verOnDevice.
  ///
  /// In es, this message translates to:
  /// **'En este dispositivo'**
  String get verOnDevice;

  /// No description provided for @verNoLocal.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay copias locales de esta nota.'**
  String get verNoLocal;

  /// No description provided for @verOnDrive.
  ///
  /// In es, this message translates to:
  /// **'En Google Drive'**
  String get verOnDrive;

  /// No description provided for @verNotUploaded.
  ///
  /// In es, this message translates to:
  /// **'Esta nota aún no se ha subido a Drive.'**
  String get verNotUploaded;

  /// No description provided for @smartThisWeek.
  ///
  /// In es, this message translates to:
  /// **'Esta semana'**
  String get smartThisWeek;

  /// No description provided for @smartNoTags.
  ///
  /// In es, this message translates to:
  /// **'Sin etiquetas'**
  String get smartNoTags;

  /// No description provided for @smartOther.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get smartOther;

  /// No description provided for @colorNone.
  ///
  /// In es, this message translates to:
  /// **'Sin color'**
  String get colorNone;

  /// No description provided for @colorBlue.
  ///
  /// In es, this message translates to:
  /// **'Azul'**
  String get colorBlue;

  /// No description provided for @colorGreen.
  ///
  /// In es, this message translates to:
  /// **'Verde'**
  String get colorGreen;

  /// No description provided for @colorRed.
  ///
  /// In es, this message translates to:
  /// **'Rojo'**
  String get colorRed;

  /// No description provided for @colorOrange.
  ///
  /// In es, this message translates to:
  /// **'Naranja'**
  String get colorOrange;

  /// No description provided for @colorPurple.
  ///
  /// In es, this message translates to:
  /// **'Morado'**
  String get colorPurple;

  /// No description provided for @colorPink.
  ///
  /// In es, this message translates to:
  /// **'Rosa'**
  String get colorPink;

  /// No description provided for @colorTurquoise.
  ///
  /// In es, this message translates to:
  /// **'Turquesa'**
  String get colorTurquoise;

  /// No description provided for @colorGray.
  ///
  /// In es, this message translates to:
  /// **'Gris'**
  String get colorGray;

  /// No description provided for @onb1Body.
  ///
  /// In es, this message translates to:
  /// **'Apoya la mano sin miedo: Inklus reconoce el lápiz y descarta la palma. La goma del lápiz o el botón lateral borran.'**
  String get onb1Body;

  /// No description provided for @onb2Body.
  ///
  /// In es, this message translates to:
  /// **'Con el lápiz, un dedo desplaza la página y dos dedos acercan o alejan. Puedes volver a dibujar con el dedo desde la barra.'**
  String get onb2Body;

  /// No description provided for @onb3Body.
  ///
  /// In es, this message translates to:
  /// **'Toca una herramienta para usarla y tócala otra vez para ver sus opciones: grosor, color, borrador parcial, figuras…'**
  String get onb3Body;

  /// No description provided for @onb4Body.
  ///
  /// In es, this message translates to:
  /// **'Todo se guarda en este dispositivo, sin cuentas ni anuncios. Si quieres, puedes hacer copia en tu Google Drive.'**
  String get onb4Body;

  /// No description provided for @remEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Crea recordatorios vinculados a tus cuadernos para no olvidar nada.'**
  String get remEmptyBody;

  /// No description provided for @statsEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Empieza a escribir en tus cuadernos y tus estadísticas aparecerán aquí.'**
  String get statsEmptyBody;

  /// No description provided for @remOverdue.
  ///
  /// In es, this message translates to:
  /// **' · vencido'**
  String get remOverdue;

  /// No description provided for @statsDays.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 día} other{{count} días}}'**
  String statsDays(int count);

  /// No description provided for @statsDayTooltip.
  ///
  /// In es, this message translates to:
  /// **'{date}: {strokes} trazos, {pages} páginas'**
  String statsDayTooltip(String date, int strokes, int pages);

  /// No description provided for @searchInNote.
  ///
  /// In es, this message translates to:
  /// **'Buscar en esta nota'**
  String get searchInNote;

  /// No description provided for @searchInAll.
  ///
  /// In es, this message translates to:
  /// **'Buscar en todas las notas'**
  String get searchInAll;

  /// No description provided for @searchPrompt.
  ///
  /// In es, this message translates to:
  /// **'Escribe para buscar'**
  String get searchPrompt;

  /// No description provided for @searchMatches.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 coincidencia} other{{count} coincidencias}}'**
  String searchMatches(int count);

  /// No description provided for @searchInfo.
  ///
  /// In es, this message translates to:
  /// **'Incluye cajas de texto y la escritura a mano ya reconocida (menú Nota → Indexar escritura).'**
  String get searchInfo;

  /// No description provided for @searchTitleMatch.
  ///
  /// In es, this message translates to:
  /// **'Título'**
  String get searchTitleMatch;

  /// No description provided for @pgDuplicate.
  ///
  /// In es, this message translates to:
  /// **'Duplicar página'**
  String get pgDuplicate;

  /// No description provided for @pgDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar página'**
  String get pgDelete;

  /// No description provided for @verDriveFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo consultar Drive: {error}'**
  String verDriveFailed(String error);

  /// No description provided for @colorSemantics.
  ///
  /// In es, this message translates to:
  /// **'Color #{hex}'**
  String colorSemantics(String hex);

  /// No description provided for @errNotInklus.
  ///
  /// In es, this message translates to:
  /// **'El archivo no es un cuaderno .inklus ni un respaldo de Inklus.'**
  String get errNotInklus;

  /// No description provided for @errNotInklusFile.
  ///
  /// In es, this message translates to:
  /// **'No es un cuaderno .inklus válido'**
  String get errNotInklusFile;

  /// No description provided for @errNotInklusV2.
  ///
  /// In es, this message translates to:
  /// **'No es un cuaderno .inklus v2 válido'**
  String get errNotInklusV2;

  /// No description provided for @errCatalogTooLarge.
  ///
  /// In es, this message translates to:
  /// **'Catálogo demasiado grande'**
  String get errCatalogTooLarge;

  /// No description provided for @errCatalogVersion.
  ///
  /// In es, this message translates to:
  /// **'Versión de catálogo no soportada: {version}'**
  String errCatalogVersion(String version);

  /// No description provided for @errOcrUnsupported.
  ///
  /// In es, this message translates to:
  /// **'OCR solo está disponible en Android e iOS.'**
  String get errOcrUnsupported;

  /// No description provided for @errNotSignedIn.
  ///
  /// In es, this message translates to:
  /// **'Inicia sesión con Google primero.'**
  String get errNotSignedIn;

  /// No description provided for @errEncrypted.
  ///
  /// In es, this message translates to:
  /// **'La copia está cifrada: hace falta la contraseña'**
  String get errEncrypted;

  /// No description provided for @driveConfigBody.
  ///
  /// In es, this message translates to:
  /// **'Error de configuración de Google (clientConfigurationError).\\n\\nCausa probable: la SHA-1 de la firma de esta app no está registrada en Google Cloud Console para el paquete com.inklus.inklus.\\n\\nSolución:\\n1. Ve a Google Cloud Console → APIs y servicios → Credenciales\\n2. Crea o edita el ID de cliente OAuth de Android con el paquete com.inklus.inklus y la SHA-1 de tu firma\\n3. Habilita Google Sign-In en la pantalla de consentimiento\\n\\nError original: {details}'**
  String driveConfigBody(String details);

  /// No description provided for @noticeStylus.
  ///
  /// In es, this message translates to:
  /// **'Lápiz detectado: ahora el dedo desplaza la página. Puedes cambiarlo en ⋮ → Lápiz y botones'**
  String get noticeStylus;

  /// No description provided for @noticePageDeleted.
  ///
  /// In es, this message translates to:
  /// **'Página eliminada'**
  String get noticePageDeleted;

  /// No description provided for @noticeFileUploaded.
  ///
  /// In es, this message translates to:
  /// **'Archivo subido a Google Drive'**
  String get noticeFileUploaded;

  /// No description provided for @importBackupRestored.
  ///
  /// In es, this message translates to:
  /// **'Respaldo restaurado: {count, plural, =1{1 cuaderno} other{{count} cuadernos}}'**
  String importBackupRestored(int count);

  /// No description provided for @importNotebookDone.
  ///
  /// In es, this message translates to:
  /// **'Cuaderno \"{title}\" importado ({count, plural, =1{1 nota} other{{count} notas}})'**
  String importNotebookDone(String title, int count);

  /// No description provided for @importNotebookSimple.
  ///
  /// In es, this message translates to:
  /// **'Cuaderno \"{title}\" importado'**
  String importNotebookSimple(String title);

  /// No description provided for @driveRestoreNone.
  ///
  /// In es, this message translates to:
  /// **'No hay copias de Inklus en tu Google Drive'**
  String get driveRestoreNone;

  /// No description provided for @driveRestoreUpToDate.
  ///
  /// In es, this message translates to:
  /// **'Todo está al día: nada que restaurar'**
  String get driveRestoreUpToDate;

  /// No description provided for @driveRestoreUpdated.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 nota actualizada} other{{count} notas actualizadas}}'**
  String driveRestoreUpdated(int count);

  /// No description provided for @driveRestoreAdded.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 recuperada} other{{count} recuperadas}}'**
  String driveRestoreAdded(int count);

  /// No description provided for @driveRecovered.
  ///
  /// In es, this message translates to:
  /// **'Recuperado de Drive'**
  String get driveRecovered;

  /// No description provided for @packClassicName.
  ///
  /// In es, this message translates to:
  /// **'Cuadernos clásicos'**
  String get packClassicName;

  /// No description provided for @packClassicDesc.
  ///
  /// In es, this message translates to:
  /// **'Rayado ancho y estrecho, cuadrícula de 5 mm, puntos y pentagrama.'**
  String get packClassicDesc;

  /// No description provided for @packTechName.
  ///
  /// In es, this message translates to:
  /// **'Papel técnico'**
  String get packTechName;

  /// No description provided for @packTechDesc.
  ///
  /// In es, this message translates to:
  /// **'Cuadrícula fina tipo milimetrado y agenda por columnas, en tonos suaves.'**
  String get packTechDesc;

  /// No description provided for @packStudyName.
  ///
  /// In es, this message translates to:
  /// **'Paleta Estudio'**
  String get packStudyName;

  /// No description provided for @packStudyDesc.
  ///
  /// In es, this message translates to:
  /// **'Tinta azul y negra, rojo de corrección, verde y naranja para destacar.'**
  String get packStudyDesc;

  /// No description provided for @packPastelName.
  ///
  /// In es, this message translates to:
  /// **'Paleta Pastel'**
  String get packPastelName;

  /// No description provided for @packPastelDesc.
  ///
  /// In es, this message translates to:
  /// **'Tonos suaves para apuntes bonitos y diagramas.'**
  String get packPastelDesc;

  /// No description provided for @packEarthName.
  ///
  /// In es, this message translates to:
  /// **'Paleta Tierra'**
  String get packEarthName;

  /// No description provided for @packEarthDesc.
  ///
  /// In es, this message translates to:
  /// **'Ocres, oliva y terracota, con buen contraste sobre papel.'**
  String get packEarthDesc;

  /// No description provided for @coverSimple.
  ///
  /// In es, this message translates to:
  /// **'Degradado'**
  String get coverSimple;

  /// No description provided for @coverClassic.
  ///
  /// In es, this message translates to:
  /// **'Clásico'**
  String get coverClassic;

  /// No description provided for @coverAurora.
  ///
  /// In es, this message translates to:
  /// **'Aurora'**
  String get coverAurora;

  /// No description provided for @coverWaves.
  ///
  /// In es, this message translates to:
  /// **'Olas'**
  String get coverWaves;

  /// No description provided for @coverGeometric.
  ///
  /// In es, this message translates to:
  /// **'Geométrico'**
  String get coverGeometric;

  /// No description provided for @coverSun.
  ///
  /// In es, this message translates to:
  /// **'Sol'**
  String get coverSun;

  /// No description provided for @coverDots.
  ///
  /// In es, this message translates to:
  /// **'Puntos'**
  String get coverDots;

  /// No description provided for @coverLines.
  ///
  /// In es, this message translates to:
  /// **'Rayas'**
  String get coverLines;

  /// No description provided for @untitled.
  ///
  /// In es, this message translates to:
  /// **'Sin título'**
  String get untitled;

  /// No description provided for @defaultNotebookTitle.
  ///
  /// In es, this message translates to:
  /// **'Mi cuaderno'**
  String get defaultNotebookTitle;

  /// No description provided for @createFromPdf.
  ///
  /// In es, this message translates to:
  /// **'Desde un PDF'**
  String get createFromPdf;

  /// No description provided for @createFromImages.
  ///
  /// In es, this message translates to:
  /// **'Desde imágenes'**
  String get createFromImages;

  /// No description provided for @createFromFilePages.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 página} other{{count} páginas}}'**
  String createFromFilePages(int count);

  /// No description provided for @menuTwoFingerUndo.
  ///
  /// In es, this message translates to:
  /// **'Deshacer con toque de dos dedos'**
  String get menuTwoFingerUndo;

  /// No description provided for @menuStrictPalm.
  ///
  /// In es, this message translates to:
  /// **'Ignorar el dedo con el lápiz cerca'**
  String get menuStrictPalm;

  /// No description provided for @popEraserAutoRevert.
  ///
  /// In es, this message translates to:
  /// **'Volver a la herramienta anterior al borrar'**
  String get popEraserAutoRevert;

  /// No description provided for @saveFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar la nota. Libera espacio: se reintentará solo.'**
  String get saveFailed;

  /// No description provided for @tplHalfLetter.
  ///
  /// In es, this message translates to:
  /// **'Media carta'**
  String get tplHalfLetter;

  /// No description provided for @strokeCurve.
  ///
  /// In es, this message translates to:
  /// **'Sensibilidad del lápiz'**
  String get strokeCurve;

  /// No description provided for @strokeCurveDesc.
  ///
  /// In es, this message translates to:
  /// **'Izquierda: hay que apretar más · Derecha: más tinta con poca presión'**
  String get strokeCurveDesc;

  /// No description provided for @toolTape.
  ///
  /// In es, this message translates to:
  /// **'Cinta para estudiar'**
  String get toolTape;

  /// No description provided for @tapeHint.
  ///
  /// In es, this message translates to:
  /// **'Cubre una respuesta con la cinta; tócala para destaparla o taparla'**
  String get tapeHint;

  /// No description provided for @pgRename.
  ///
  /// In es, this message translates to:
  /// **'Poner título'**
  String get pgRename;

  /// No description provided for @pgIndex.
  ///
  /// In es, this message translates to:
  /// **'Índice'**
  String get pgIndex;

  /// No description provided for @pgIndexEmpty.
  ///
  /// In es, this message translates to:
  /// **'Marca páginas o ponles título para verlas aquí'**
  String get pgIndexEmpty;

  /// No description provided for @selLink.
  ///
  /// In es, this message translates to:
  /// **'Enlazar a página'**
  String get selLink;

  /// No description provided for @selLinkTitle.
  ///
  /// In es, this message translates to:
  /// **'¿A qué página lleva? (1–{count})'**
  String selLinkTitle(int count);

  /// No description provided for @selLinkHint.
  ///
  /// In es, this message translates to:
  /// **'Déjalo vacío para quitar el enlace. Tócalo con el dedo para saltar.'**
  String get selLinkHint;

  /// No description provided for @audioRecord.
  ///
  /// In es, this message translates to:
  /// **'Grabar audio'**
  String get audioRecord;

  /// No description provided for @audioStop.
  ///
  /// In es, this message translates to:
  /// **'Detener grabación'**
  String get audioStop;

  /// No description provided for @audioTitle.
  ///
  /// In es, this message translates to:
  /// **'Grabaciones'**
  String get audioTitle;

  /// No description provided for @audioHint.
  ///
  /// In es, this message translates to:
  /// **'Al reproducir, la escritura aparece al ritmo del audio; toca un trazo con el dedo para oír ese momento'**
  String get audioHint;

  /// No description provided for @audioRecordNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva grabación'**
  String get audioRecordNew;

  /// No description provided for @audioItem.
  ///
  /// In es, this message translates to:
  /// **'Grabación {n}'**
  String audioItem(int n);

  /// No description provided for @audioDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar la grabación?'**
  String get audioDeleteTitle;

  /// No description provided for @audioDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Se borrará el audio. La escritura se queda tal cual.'**
  String get audioDeleteBody;

  /// No description provided for @audioPlay.
  ///
  /// In es, this message translates to:
  /// **'Reproducir'**
  String get audioPlay;

  /// No description provided for @audioPause.
  ///
  /// In es, this message translates to:
  /// **'Pausa'**
  String get audioPause;

  /// No description provided for @errMicPermission.
  ///
  /// In es, this message translates to:
  /// **'Inklus necesita permiso para usar el micrófono'**
  String get errMicPermission;

  /// No description provided for @cardCreate.
  ///
  /// In es, this message translates to:
  /// **'Tarjeta de estudio'**
  String get cardCreate;

  /// No description provided for @cardSetBack.
  ///
  /// In es, this message translates to:
  /// **'Usar como respuesta'**
  String get cardSetBack;

  /// No description provided for @cardAskBack.
  ///
  /// In es, this message translates to:
  /// **'Lo seleccionado es la pregunta. ¿La respuesta está en otra zona?'**
  String get cardAskBack;

  /// No description provided for @cardNoBack.
  ///
  /// In es, this message translates to:
  /// **'No, guardar así'**
  String get cardNoBack;

  /// No description provided for @cardPickBack.
  ///
  /// In es, this message translates to:
  /// **'Elegir respuesta'**
  String get cardPickBack;

  /// No description provided for @cardPickBackHint.
  ///
  /// In es, this message translates to:
  /// **'Selecciona la respuesta con el lazo y pulsa «Usar como respuesta»'**
  String get cardPickBackHint;

  /// No description provided for @cardCreated.
  ///
  /// In es, this message translates to:
  /// **'Tarjeta creada: repásala en ⋮ → Nota → Estudiar'**
  String get cardCreated;

  /// No description provided for @menuStudy.
  ///
  /// In es, this message translates to:
  /// **'Estudiar tarjetas ({n} pendientes)'**
  String menuStudy(int n);

  /// No description provided for @studyTitle.
  ///
  /// In es, this message translates to:
  /// **'Estudiar'**
  String get studyTitle;

  /// No description provided for @studyProgress.
  ///
  /// In es, this message translates to:
  /// **'{done} repasadas · {left} por repasar'**
  String studyProgress(int done, int left);

  /// No description provided for @studyShow.
  ///
  /// In es, this message translates to:
  /// **'Mostrar respuesta'**
  String get studyShow;

  /// No description provided for @studyAgain.
  ///
  /// In es, this message translates to:
  /// **'Otra vez'**
  String get studyAgain;

  /// No description provided for @studyGood.
  ///
  /// In es, this message translates to:
  /// **'Bien'**
  String get studyGood;

  /// No description provided for @studyEasy.
  ///
  /// In es, this message translates to:
  /// **'Fácil'**
  String get studyEasy;

  /// No description provided for @studyDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar tarjeta'**
  String get studyDelete;

  /// No description provided for @studyDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar la tarjeta?'**
  String get studyDeleteTitle;

  /// No description provided for @studyDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'La página no cambia; solo se quita la tarjeta.'**
  String get studyDeleteBody;

  /// No description provided for @studyDoneTitle.
  ///
  /// In es, this message translates to:
  /// **'¡Al día!'**
  String get studyDoneTitle;

  /// No description provided for @studyDoneBody.
  ///
  /// In es, this message translates to:
  /// **'No hay tarjetas pendientes por ahora. Vuelve más tarde.'**
  String get studyDoneBody;

  /// No description provided for @studyNoCards.
  ///
  /// In es, this message translates to:
  /// **'Selecciona algo con el lazo y pulsa «Tarjeta de estudio» para crear la primera.'**
  String get studyNoCards;

  /// No description provided for @updateAvailable.
  ///
  /// In es, this message translates to:
  /// **'Inklus {version} disponible'**
  String updateAvailable(String version);

  /// No description provided for @updateDownload.
  ///
  /// In es, this message translates to:
  /// **'Descargar'**
  String get updateDownload;

  /// No description provided for @updateBody.
  ///
  /// In es, this message translates to:
  /// **'Se descargará el instalador desde GitHub. Se instala encima de la versión actual sin perder tus notas.'**
  String get updateBody;

  /// No description provided for @updateNone.
  ///
  /// In es, this message translates to:
  /// **'Tienes la última versión ({version})'**
  String updateNone(String version);

  /// No description provided for @updateAutoTitle.
  ///
  /// In es, this message translates to:
  /// **'Avisar de nuevas versiones'**
  String get updateAutoTitle;

  /// No description provided for @updateAutoSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Una vez al día consulta GitHub (solo la versión publicada; no se envían datos)'**
  String get updateAutoSubtitle;

  /// No description provided for @updateCheckNow.
  ///
  /// In es, this message translates to:
  /// **'Buscar actualizaciones ahora'**
  String get updateCheckNow;

  /// No description provided for @tabOpen.
  ///
  /// In es, this message translates to:
  /// **'Abrir en pestaña'**
  String get tabOpen;

  /// No description provided for @tabClose.
  ///
  /// In es, this message translates to:
  /// **'Cerrar pestaña'**
  String get tabClose;

  /// No description provided for @tabLimit.
  ///
  /// In es, this message translates to:
  /// **'Como máximo {n} pestañas: cierra alguna primero'**
  String tabLimit(int n);

  /// No description provided for @commonDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get commonDelete;

  /// No description provided for @docAutoColor.
  ///
  /// In es, this message translates to:
  /// **'Automático'**
  String get docAutoColor;

  /// No description provided for @docBlockMenu.
  ///
  /// In es, this message translates to:
  /// **'Opciones del bloque'**
  String get docBlockMenu;

  /// No description provided for @docBullets.
  ///
  /// In es, this message translates to:
  /// **'Viñetas'**
  String get docBullets;

  /// No description provided for @docChecklist.
  ///
  /// In es, this message translates to:
  /// **'Lista de tareas'**
  String get docChecklist;

  /// No description provided for @docClearFormat.
  ///
  /// In es, this message translates to:
  /// **'Quitar formato'**
  String get docClearFormat;

  /// No description provided for @docCode.
  ///
  /// In es, this message translates to:
  /// **'Código'**
  String get docCode;

  /// No description provided for @docDeleteBlock.
  ///
  /// In es, this message translates to:
  /// **'Eliminar bloque'**
  String get docDeleteBlock;

  /// No description provided for @docEmptyLineHint.
  ///
  /// In es, this message translates to:
  /// **'Escribe, o usa # para un título y - para una lista'**
  String get docEmptyLineHint;

  /// No description provided for @docFind.
  ///
  /// In es, this message translates to:
  /// **'Buscar'**
  String get docFind;

  /// No description provided for @docFindNext.
  ///
  /// In es, this message translates to:
  /// **'Siguiente'**
  String get docFindNext;

  /// No description provided for @docFindNone.
  ///
  /// In es, this message translates to:
  /// **'No se encontró'**
  String get docFindNone;

  /// No description provided for @docFont.
  ///
  /// In es, this message translates to:
  /// **'Fuente'**
  String get docFont;

  /// No description provided for @docH1.
  ///
  /// In es, this message translates to:
  /// **'Título 1'**
  String get docH1;

  /// No description provided for @docH2.
  ///
  /// In es, this message translates to:
  /// **'Título 2'**
  String get docH2;

  /// No description provided for @docH3.
  ///
  /// In es, this message translates to:
  /// **'Título 3'**
  String get docH3;

  /// No description provided for @docImageFull.
  ///
  /// In es, this message translates to:
  /// **'Ancho completo'**
  String get docImageFull;

  /// No description provided for @docImageMedium.
  ///
  /// In es, this message translates to:
  /// **'Mediana'**
  String get docImageMedium;

  /// No description provided for @docImageSmall.
  ///
  /// In es, this message translates to:
  /// **'Pequeña'**
  String get docImageSmall;

  /// No description provided for @docIndent.
  ///
  /// In es, this message translates to:
  /// **'Aumentar sangría'**
  String get docIndent;

  /// No description provided for @docInsert.
  ///
  /// In es, this message translates to:
  /// **'Insertar'**
  String get docInsert;

  /// No description provided for @docInsertDivider.
  ///
  /// In es, this message translates to:
  /// **'Línea divisoria'**
  String get docInsertDivider;

  /// No description provided for @docInsertImage.
  ///
  /// In es, this message translates to:
  /// **'Imagen'**
  String get docInsertImage;

  /// No description provided for @docInsertTable.
  ///
  /// In es, this message translates to:
  /// **'Tabla'**
  String get docInsertTable;

  /// No description provided for @docMoveDown.
  ///
  /// In es, this message translates to:
  /// **'Bajar'**
  String get docMoveDown;

  /// No description provided for @docMoveUp.
  ///
  /// In es, this message translates to:
  /// **'Subir'**
  String get docMoveUp;

  /// No description provided for @docNormal.
  ///
  /// In es, this message translates to:
  /// **'Texto normal'**
  String get docNormal;

  /// No description provided for @docNumbered.
  ///
  /// In es, this message translates to:
  /// **'Lista numerada'**
  String get docNumbered;

  /// No description provided for @docOutdent.
  ///
  /// In es, this message translates to:
  /// **'Reducir sangría'**
  String get docOutdent;

  /// No description provided for @docPlainText.
  ///
  /// In es, this message translates to:
  /// **'Texto (.txt)'**
  String get docPlainText;

  /// No description provided for @docQuote.
  ///
  /// In es, this message translates to:
  /// **'Cita'**
  String get docQuote;

  /// No description provided for @docReplaceAll.
  ///
  /// In es, this message translates to:
  /// **'Reemplazar todo'**
  String get docReplaceAll;

  /// No description provided for @docReplaced.
  ///
  /// In es, this message translates to:
  /// **'Reemplazos: {count}'**
  String docReplaced(int count);

  /// No description provided for @docReplaceWith.
  ///
  /// In es, this message translates to:
  /// **'Reemplazar por'**
  String get docReplaceWith;

  /// No description provided for @docSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes del documento'**
  String get docSettings;

  /// No description provided for @docStartHint.
  ///
  /// In es, this message translates to:
  /// **'Empieza a escribir…'**
  String get docStartHint;

  /// No description provided for @docStyle.
  ///
  /// In es, this message translates to:
  /// **'Estilo de párrafo'**
  String get docStyle;

  /// No description provided for @docTableAddCol.
  ///
  /// In es, this message translates to:
  /// **'Columna'**
  String get docTableAddCol;

  /// No description provided for @docTableAddRow.
  ///
  /// In es, this message translates to:
  /// **'Fila'**
  String get docTableAddRow;

  /// No description provided for @docTableDelCol.
  ///
  /// In es, this message translates to:
  /// **'Columna'**
  String get docTableDelCol;

  /// No description provided for @docTableDelRow.
  ///
  /// In es, this message translates to:
  /// **'Fila'**
  String get docTableDelRow;

  /// No description provided for @docTextColor.
  ///
  /// In es, this message translates to:
  /// **'Color del texto'**
  String get docTextColor;

  /// No description provided for @docTextSize.
  ///
  /// In es, this message translates to:
  /// **'Tamaño del texto: {size}'**
  String docTextSize(int size);

  /// No description provided for @docWordCount.
  ///
  /// In es, this message translates to:
  /// **'Palabras: {count}'**
  String docWordCount(int count);

  /// No description provided for @graphAddExpr.
  ///
  /// In es, this message translates to:
  /// **'Añadir expresión'**
  String get graphAddExpr;

  /// No description provided for @graphColor.
  ///
  /// In es, this message translates to:
  /// **'Color'**
  String get graphColor;

  /// No description provided for @graphDone.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get graphDone;

  /// No description provided for @graphEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar gráfica'**
  String get graphEdit;

  /// No description provided for @graphExprHint.
  ///
  /// In es, this message translates to:
  /// **'Otra expresión'**
  String get graphExprHint;

  /// No description provided for @graphGrid.
  ///
  /// In es, this message translates to:
  /// **'Cuadrícula'**
  String get graphGrid;

  /// No description provided for @graphHelp.
  ///
  /// In es, this message translates to:
  /// **'Ejemplos: y = 2x + 1 · f(x) = sin(x) · x^2 + y^2 = 9 · y <= x^2 · g(x) = f(x) + a. Las letras sueltas (a, b, k…) se vuelven deslizadores. Arrastra la gráfica para moverla y pellizca para acercar.'**
  String get graphHelp;

  /// No description provided for @graphInsert.
  ///
  /// In es, this message translates to:
  /// **'Gráfica de funciones'**
  String get graphInsert;

  /// No description provided for @graphNo3d.
  ///
  /// In es, this message translates to:
  /// **'Las gráficas en 3D aún no están disponibles'**
  String get graphNo3d;

  /// No description provided for @graphParameters.
  ///
  /// In es, this message translates to:
  /// **'Parámetros'**
  String get graphParameters;

  /// No description provided for @graphResetView.
  ///
  /// In es, this message translates to:
  /// **'Volver a centrar'**
  String get graphResetView;

  /// No description provided for @graphTitle.
  ///
  /// In es, this message translates to:
  /// **'Gráfica'**
  String get graphTitle;

  /// No description provided for @graphUnreadable.
  ///
  /// In es, this message translates to:
  /// **'No se entiende esta expresión'**
  String get graphUnreadable;

  /// No description provided for @graphZoomIn.
  ///
  /// In es, this message translates to:
  /// **'Acercar'**
  String get graphZoomIn;

  /// No description provided for @graphZoomOut.
  ///
  /// In es, this message translates to:
  /// **'Alejar'**
  String get graphZoomOut;

  /// No description provided for @sheetCut.
  ///
  /// In es, this message translates to:
  /// **'Cortado'**
  String get sheetCut;

  /// No description provided for @sheetCopied.
  ///
  /// In es, this message translates to:
  /// **'Copiado'**
  String get sheetCopied;

  /// No description provided for @sheetColWidth.
  ///
  /// In es, this message translates to:
  /// **'Ancho de la columna {col}'**
  String sheetColWidth(String col);

  /// No description provided for @sheetCutAction.
  ///
  /// In es, this message translates to:
  /// **'Cortar'**
  String get sheetCutAction;

  /// No description provided for @sheetCopyAction.
  ///
  /// In es, this message translates to:
  /// **'Copiar'**
  String get sheetCopyAction;

  /// No description provided for @sheetPasteAction.
  ///
  /// In es, this message translates to:
  /// **'Pegar'**
  String get sheetPasteAction;

  /// No description provided for @sheetClear.
  ///
  /// In es, this message translates to:
  /// **'Borrar contenido'**
  String get sheetClear;

  /// No description provided for @sheetRowAbove.
  ///
  /// In es, this message translates to:
  /// **'Insertar fila arriba'**
  String get sheetRowAbove;

  /// No description provided for @sheetRowBelow.
  ///
  /// In es, this message translates to:
  /// **'Insertar fila debajo'**
  String get sheetRowBelow;

  /// No description provided for @sheetRowDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar fila'**
  String get sheetRowDelete;

  /// No description provided for @sheetColLeft.
  ///
  /// In es, this message translates to:
  /// **'Insertar columna a la izquierda'**
  String get sheetColLeft;

  /// No description provided for @sheetColRight.
  ///
  /// In es, this message translates to:
  /// **'Insertar columna a la derecha'**
  String get sheetColRight;

  /// No description provided for @sheetColDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar columna'**
  String get sheetColDelete;

  /// No description provided for @sheetFillDown.
  ///
  /// In es, this message translates to:
  /// **'Rellenar hacia abajo'**
  String get sheetFillDown;

  /// No description provided for @sheetFillRight.
  ///
  /// In es, this message translates to:
  /// **'Rellenar a la derecha'**
  String get sheetFillRight;

  /// No description provided for @sheetSortAsc.
  ///
  /// In es, this message translates to:
  /// **'Ordenar A → Z'**
  String get sheetSortAsc;

  /// No description provided for @sheetSortDesc.
  ///
  /// In es, this message translates to:
  /// **'Ordenar Z → A'**
  String get sheetSortDesc;

  /// No description provided for @sheetColWidthAction.
  ///
  /// In es, this message translates to:
  /// **'Ancho de columna…'**
  String get sheetColWidthAction;

  /// No description provided for @sheetRenameTab.
  ///
  /// In es, this message translates to:
  /// **'Renombrar hoja'**
  String get sheetRenameTab;

  /// No description provided for @sheetDeleteTab.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar esta hoja?'**
  String get sheetDeleteTab;

  /// No description provided for @sheetTabName.
  ///
  /// In es, this message translates to:
  /// **'Hoja {n}'**
  String sheetTabName(int n);

  /// No description provided for @sheetAddTab.
  ///
  /// In es, this message translates to:
  /// **'Nueva hoja'**
  String get sheetAddTab;

  /// No description provided for @sheetChartSelectFirst.
  ///
  /// In es, this message translates to:
  /// **'Selecciona primero los datos (mantén pulsado y arrastra)'**
  String get sheetChartSelectFirst;

  /// No description provided for @sheetChartBar.
  ///
  /// In es, this message translates to:
  /// **'Barras'**
  String get sheetChartBar;

  /// No description provided for @sheetChartLine.
  ///
  /// In es, this message translates to:
  /// **'Líneas'**
  String get sheetChartLine;

  /// No description provided for @sheetChartPie.
  ///
  /// In es, this message translates to:
  /// **'Circular'**
  String get sheetChartPie;

  /// No description provided for @sheetChartTitle.
  ///
  /// In es, this message translates to:
  /// **'Título del gráfico'**
  String get sheetChartTitle;

  /// No description provided for @sheetFormulaHint.
  ///
  /// In es, this message translates to:
  /// **'Valor o fórmula, p. ej. =SUMA(A1:A5)'**
  String get sheetFormulaHint;

  /// No description provided for @sheetFill.
  ///
  /// In es, this message translates to:
  /// **'Color de relleno'**
  String get sheetFill;

  /// No description provided for @sheetNumberFormat.
  ///
  /// In es, this message translates to:
  /// **'Formato de número'**
  String get sheetNumberFormat;

  /// No description provided for @sheetFmtAuto.
  ///
  /// In es, this message translates to:
  /// **'Automático'**
  String get sheetFmtAuto;

  /// No description provided for @sheetFmtNumber.
  ///
  /// In es, this message translates to:
  /// **'Número (1,234.50)'**
  String get sheetFmtNumber;

  /// No description provided for @sheetFmtCurrency.
  ///
  /// In es, this message translates to:
  /// **'Moneda (\$)'**
  String get sheetFmtCurrency;

  /// No description provided for @sheetFmtText.
  ///
  /// In es, this message translates to:
  /// **'Texto'**
  String get sheetFmtText;

  /// No description provided for @sheetLessDecimals.
  ///
  /// In es, this message translates to:
  /// **'Menos decimales'**
  String get sheetLessDecimals;

  /// No description provided for @sheetMoreDecimals.
  ///
  /// In es, this message translates to:
  /// **'Más decimales'**
  String get sheetMoreDecimals;

  /// No description provided for @sheetAutoSum.
  ///
  /// In es, this message translates to:
  /// **'Autosuma'**
  String get sheetAutoSum;

  /// No description provided for @sheetFreeze.
  ///
  /// In es, this message translates to:
  /// **'Fijar la primera fila'**
  String get sheetFreeze;

  /// No description provided for @sheetInsertChart.
  ///
  /// In es, this message translates to:
  /// **'Insertar gráfico'**
  String get sheetInsertChart;

  /// No description provided for @sheetCellActions.
  ///
  /// In es, this message translates to:
  /// **'Más acciones de celda'**
  String get sheetCellActions;

  /// No description provided for @bookAddNote.
  ///
  /// In es, this message translates to:
  /// **'Añadir nota'**
  String get bookAddNote;

  /// No description provided for @bookEditNote.
  ///
  /// In es, this message translates to:
  /// **'Editar nota'**
  String get bookEditNote;

  /// No description provided for @bookRemoveHighlight.
  ///
  /// In es, this message translates to:
  /// **'Quitar subrayado'**
  String get bookRemoveHighlight;

  /// No description provided for @bookNoteTitle.
  ///
  /// In es, this message translates to:
  /// **'Nota del subrayado'**
  String get bookNoteTitle;

  /// No description provided for @bookChapterN.
  ///
  /// In es, this message translates to:
  /// **'Capítulo {n}'**
  String bookChapterN(int n);

  /// No description provided for @bookNoNotes.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay subrayados ni marcadores.\nSelecciona texto y elige «Subrayar».'**
  String get bookNoNotes;

  /// No description provided for @bookSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar en el libro'**
  String get bookSearch;

  /// No description provided for @bookNoResults.
  ///
  /// In es, this message translates to:
  /// **'Sin resultados'**
  String get bookNoResults;

  /// No description provided for @bookTextSize.
  ///
  /// In es, this message translates to:
  /// **'Tamaño del texto'**
  String get bookTextSize;

  /// No description provided for @bookLineHeight.
  ///
  /// In es, this message translates to:
  /// **'Interlineado'**
  String get bookLineHeight;

  /// No description provided for @bookThemePaper.
  ///
  /// In es, this message translates to:
  /// **'Papel'**
  String get bookThemePaper;

  /// No description provided for @bookThemeSepia.
  ///
  /// In es, this message translates to:
  /// **'Sepia'**
  String get bookThemeSepia;

  /// No description provided for @bookThemeNight.
  ///
  /// In es, this message translates to:
  /// **'Noche'**
  String get bookThemeNight;

  /// No description provided for @bookContents.
  ///
  /// In es, this message translates to:
  /// **'Índice'**
  String get bookContents;

  /// No description provided for @bookBookmark.
  ///
  /// In es, this message translates to:
  /// **'Marcador'**
  String get bookBookmark;

  /// No description provided for @bookNotes.
  ///
  /// In es, this message translates to:
  /// **'Subrayados y marcadores'**
  String get bookNotes;

  /// No description provided for @bookReadingSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes de lectura'**
  String get bookReadingSettings;

  /// No description provided for @bookOpenFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir el libro. El archivo puede estar dañado o protegido con DRM.'**
  String get bookOpenFailed;

  /// No description provided for @bookPrevChapter.
  ///
  /// In es, this message translates to:
  /// **'Capítulo anterior'**
  String get bookPrevChapter;

  /// No description provided for @bookNextChapter.
  ///
  /// In es, this message translates to:
  /// **'Siguiente capítulo'**
  String get bookNextChapter;

  /// No description provided for @bookHighlight.
  ///
  /// In es, this message translates to:
  /// **'Subrayar'**
  String get bookHighlight;

  /// No description provided for @kindInk.
  ///
  /// In es, this message translates to:
  /// **'Escritura a mano'**
  String get kindInk;

  /// No description provided for @kindDocument.
  ///
  /// In es, this message translates to:
  /// **'Documento'**
  String get kindDocument;

  /// No description provided for @kindSheet.
  ///
  /// In es, this message translates to:
  /// **'Hoja de cálculo'**
  String get kindSheet;

  /// No description provided for @kindBook.
  ///
  /// In es, this message translates to:
  /// **'Libro (EPUB)'**
  String get kindBook;

  /// No description provided for @kindInkHint.
  ///
  /// In es, this message translates to:
  /// **'Páginas para el lápiz: apuntes, dibujos y PDF'**
  String get kindInkHint;

  /// No description provided for @kindDocumentHint.
  ///
  /// In es, this message translates to:
  /// **'Texto con formato, títulos, listas, tablas y gráficas'**
  String get kindDocumentHint;

  /// No description provided for @kindSheetHint.
  ///
  /// In es, this message translates to:
  /// **'Celdas, fórmulas y gráficos (abre y guarda Excel)'**
  String get kindSheetHint;

  /// No description provided for @kindBookHint.
  ///
  /// In es, this message translates to:
  /// **'Lee un EPUB con subrayados, notas y marcadores'**
  String get kindBookHint;

  /// No description provided for @importAnyTitle.
  ///
  /// In es, this message translates to:
  /// **'Importar archivos'**
  String get importAnyTitle;

  /// No description provided for @importAnyHint.
  ///
  /// In es, this message translates to:
  /// **'PDF, Word, Excel, CSV, EPUB, Markdown, Xournal++, imágenes…'**
  String get importAnyHint;

  /// No description provided for @importAnyDone.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 nota importada} other{{n} notas importadas}}'**
  String importAnyDone(int n);

  /// No description provided for @importAnyNotebooks.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 cuaderno añadido} other{{n} cuadernos añadidos}}'**
  String importAnyNotebooks(int n);

  /// No description provided for @importAnyFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer: {files}'**
  String importAnyFailed(String files);

  /// No description provided for @settingsSectionModules.
  ///
  /// In es, this message translates to:
  /// **'Módulos de estudio'**
  String get settingsSectionModules;

  /// No description provided for @moduleDocumentHint.
  ///
  /// In es, this message translates to:
  /// **'Escribir como en Word o Google Docs'**
  String get moduleDocumentHint;

  /// No description provided for @moduleSheetHint.
  ///
  /// In es, this message translates to:
  /// **'Tablas con fórmulas y gráficos'**
  String get moduleSheetHint;

  /// No description provided for @moduleBookHint.
  ///
  /// In es, this message translates to:
  /// **'Lector de EPUB con subrayados'**
  String get moduleBookHint;

  /// No description provided for @moduleMath.
  ///
  /// In es, this message translates to:
  /// **'Matemáticas'**
  String get moduleMath;

  /// No description provided for @moduleMathHint.
  ///
  /// In es, this message translates to:
  /// **'Hoja matemática y gráficas: operaciones, ecuaciones, derivadas e integrales'**
  String get moduleMathHint;

  /// No description provided for @migrateTitle.
  ///
  /// In es, this message translates to:
  /// **'Migrar desde otra app'**
  String get migrateTitle;

  /// No description provided for @migrateSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Trae tus notas de GoodNotes, Notability, KiloNotes, Samsung Notes y más'**
  String get migrateSubtitle;

  /// No description provided for @migrateNotebookName.
  ///
  /// In es, this message translates to:
  /// **'Importado'**
  String get migrateNotebookName;

  /// No description provided for @migrateHowTitle.
  ///
  /// In es, this message translates to:
  /// **'Cómo funciona'**
  String get migrateHowTitle;

  /// No description provided for @migrateHowBody.
  ///
  /// In es, this message translates to:
  /// **'Exporta tus notas desde la otra app (abajo verás cómo) y elige aquí todos los archivos a la vez. Inklus reconoce cada uno por su contenido y crea un cuaderno «Importado»: los PDF quedan listos para seguir escribiendo encima, los Word como documentos editables, los Excel como hojas de cálculo y los EPUB como libros.'**
  String get migrateHowBody;

  /// No description provided for @migrateChooseFiles.
  ///
  /// In es, this message translates to:
  /// **'Elegir archivos'**
  String get migrateChooseFiles;

  /// No description provided for @migrateByApp.
  ///
  /// In es, this message translates to:
  /// **'Paso a paso según tu app'**
  String get migrateByApp;

  /// No description provided for @migrateGoodNotes.
  ///
  /// In es, this message translates to:
  /// **'1. En GoodNotes, abre el cuaderno y toca Compartir → Exportar.\n2. Elige PDF (incluye las páginas que quieras).\n3. Guárdalo en Archivos o Drive e impórtalo aquí: cada página se convierte en una hoja donde puedes seguir escribiendo.'**
  String get migrateGoodNotes;

  /// No description provided for @migrateNotability.
  ///
  /// In es, this message translates to:
  /// **'1. En Notability, desliza la nota (o selecciona varias) y toca Compartir.\n2. Elige el formato PDF.\n3. Guárdalo y elige el archivo aquí.'**
  String get migrateNotability;

  /// No description provided for @migrateKiloNotes.
  ///
  /// In es, this message translates to:
  /// **'1. En KiloNotes, abre el cuaderno y toca el menú ⋯ → Compartir/Exportar.\n2. Elige PDF (todas las páginas).\n3. Guárdalo en el dispositivo e impórtalo aquí.'**
  String get migrateKiloNotes;

  /// No description provided for @migrateSamsung.
  ///
  /// In es, this message translates to:
  /// **'1. En Samsung Notes, mantén pulsada la nota y toca Compartir (o Guardar como archivo).\n2. Elige «Archivo PDF» para notas a mano o «Archivo de Microsoft Word» para notas de texto.\n3. Impórtalo aquí: el PDF queda para escribir encima y el Word como documento editable.'**
  String get migrateSamsung;

  /// No description provided for @migrateGenericPdf.
  ///
  /// In es, this message translates to:
  /// **'Casi todas las apps de notas a mano pueden exportar a PDF desde Compartir o Exportar. Exporta cada cuaderno como PDF y elígelos aquí todos juntos.'**
  String get migrateGenericPdf;

  /// No description provided for @migrateOneNote.
  ///
  /// In es, this message translates to:
  /// **'En OneNote: Archivo → Exportar → Página o Sección → PDF (para tinta) o Word (.docx) para texto. Luego elige los archivos aquí.'**
  String get migrateOneNote;

  /// No description provided for @migrateXournal.
  ///
  /// In es, this message translates to:
  /// **'Elige tus archivos .xopp o .xoj directamente: los trazos llegan como tinta editable (con presión y color), junto con los textos y las imágenes.'**
  String get migrateXournal;

  /// No description provided for @migrateDocs.
  ///
  /// In es, this message translates to:
  /// **'En Google Docs: Archivo → Descargar → Microsoft Word (.docx). En Word, guarda como .docx. Se abren como documentos editables con títulos, listas, tablas e imágenes.'**
  String get migrateDocs;

  /// No description provided for @migrateSheets.
  ///
  /// In es, this message translates to:
  /// **'En Google Sheets: Archivo → Descargar → Microsoft Excel (.xlsx) o CSV. Se conservan las pestañas, los valores, las fórmulas y las negritas.'**
  String get migrateSheets;

  /// No description provided for @migrateMarkdown.
  ///
  /// In es, this message translates to:
  /// **'Exporta tus páginas como Markdown (.md) —en Notion: ⋯ → Exportar → Markdown— y elígelas aquí. Los títulos, listas, casillas y citas se convierten al formato del documento.'**
  String get migrateMarkdown;

  /// No description provided for @migrateEpub.
  ///
  /// In es, this message translates to:
  /// **'Los libros EPUB sin DRM se abren en el lector con índice, subrayados, notas y marcadores. Los libros comprados con DRM (Kindle, Google Play) no se pueden abrir fuera de su app.'**
  String get migrateEpub;

  /// No description provided for @selGraph.
  ///
  /// In es, this message translates to:
  /// **'Graficar escritura'**
  String get selGraph;

  /// No description provided for @docBigger.
  ///
  /// In es, this message translates to:
  /// **'Aumentar tamaño'**
  String get docBigger;

  /// No description provided for @docSmaller.
  ///
  /// In es, this message translates to:
  /// **'Reducir tamaño'**
  String get docSmaller;

  /// No description provided for @docFontSize.
  ///
  /// In es, this message translates to:
  /// **'Tamaño de fuente'**
  String get docFontSize;

  /// No description provided for @docFontSizeOther.
  ///
  /// In es, this message translates to:
  /// **'Otro tamaño…'**
  String get docFontSizeOther;

  /// No description provided for @docSuperscript.
  ///
  /// In es, this message translates to:
  /// **'Superíndice'**
  String get docSuperscript;

  /// No description provided for @docSubscript.
  ///
  /// In es, this message translates to:
  /// **'Subíndice'**
  String get docSubscript;

  /// No description provided for @docMoreColors.
  ///
  /// In es, this message translates to:
  /// **'Más colores (RGB)…'**
  String get docMoreColors;

  /// No description provided for @docFormatPainter.
  ///
  /// In es, this message translates to:
  /// **'Copiar formato'**
  String get docFormatPainter;

  /// No description provided for @docLineSpacing.
  ///
  /// In es, this message translates to:
  /// **'Interlineado'**
  String get docLineSpacing;

  /// No description provided for @docLineSpacingDefault.
  ///
  /// In es, this message translates to:
  /// **'Por defecto'**
  String get docLineSpacingDefault;

  /// No description provided for @docLinkTitle.
  ///
  /// In es, this message translates to:
  /// **'Enlace'**
  String get docLinkTitle;

  /// No description provided for @docLinkOpen.
  ///
  /// In es, this message translates to:
  /// **'Abrir enlace'**
  String get docLinkOpen;

  /// No description provided for @docLinkEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar enlace'**
  String get docLinkEdit;

  /// No description provided for @docLinkRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar enlace'**
  String get docLinkRemove;

  /// No description provided for @docLinkSelectFirst.
  ///
  /// In es, this message translates to:
  /// **'Selecciona el texto del enlace'**
  String get docLinkSelectFirst;

  /// No description provided for @docLinkInvalid.
  ///
  /// In es, this message translates to:
  /// **'Enlace no válido (usa http, https o un correo)'**
  String get docLinkInvalid;

  /// No description provided for @docChangeCase.
  ///
  /// In es, this message translates to:
  /// **'Mayúsculas y minúsculas'**
  String get docChangeCase;

  /// No description provided for @docCaseSentence.
  ///
  /// In es, this message translates to:
  /// **'Tipo oración'**
  String get docCaseSentence;

  /// No description provided for @docCaseLower.
  ///
  /// In es, this message translates to:
  /// **'minúsculas'**
  String get docCaseLower;

  /// No description provided for @docCaseUpper.
  ///
  /// In es, this message translates to:
  /// **'MAYÚSCULAS'**
  String get docCaseUpper;

  /// No description provided for @docCaseTitle.
  ///
  /// In es, this message translates to:
  /// **'Cada Palabra En Mayúscula'**
  String get docCaseTitle;

  /// No description provided for @docPageBreak.
  ///
  /// In es, this message translates to:
  /// **'Salto de página'**
  String get docPageBreak;

  /// No description provided for @docInsertSymbol.
  ///
  /// In es, this message translates to:
  /// **'Símbolo'**
  String get docInsertSymbol;

  /// No description provided for @docInsertDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha de hoy'**
  String get docInsertDate;

  /// No description provided for @fontSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar entre {count} fuentes'**
  String fontSearch(int count);

  /// No description provided for @fontCatAll.
  ///
  /// In es, this message translates to:
  /// **'Todas'**
  String get fontCatAll;

  /// No description provided for @fontCatSans.
  ///
  /// In es, this message translates to:
  /// **'Sin serifa'**
  String get fontCatSans;

  /// No description provided for @fontCatSerif.
  ///
  /// In es, this message translates to:
  /// **'Con serifa'**
  String get fontCatSerif;

  /// No description provided for @fontCatDisplay.
  ///
  /// In es, this message translates to:
  /// **'Títulos'**
  String get fontCatDisplay;

  /// No description provided for @fontCatHandwriting.
  ///
  /// In es, this message translates to:
  /// **'Manuscritas'**
  String get fontCatHandwriting;

  /// No description provided for @fontCatMono.
  ///
  /// In es, this message translates to:
  /// **'Monoespaciadas'**
  String get fontCatMono;

  /// No description provided for @fontCatDownloaded.
  ///
  /// In es, this message translates to:
  /// **'Descargadas'**
  String get fontCatDownloaded;

  /// No description provided for @fontTapToDownload.
  ///
  /// In es, this message translates to:
  /// **'Toca para descargar'**
  String get fontTapToDownload;

  /// No description provided for @fontDownloadFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo descargar la fuente. Revisa la conexión.'**
  String get fontDownloadFailed;

  /// No description provided for @commonMore.
  ///
  /// In es, this message translates to:
  /// **'Más opciones'**
  String get commonMore;

  /// No description provided for @kindMath.
  ///
  /// In es, this message translates to:
  /// **'Hoja matemática'**
  String get kindMath;

  /// No description provided for @kindMathHint.
  ///
  /// In es, this message translates to:
  /// **'Calcula, resuelve ecuaciones, deriva e integra línea a línea'**
  String get kindMathHint;

  /// No description provided for @mathCopied.
  ///
  /// In es, this message translates to:
  /// **'Copiado'**
  String get mathCopied;

  /// No description provided for @mathCopyAll.
  ///
  /// In es, this message translates to:
  /// **'Copiar todo'**
  String get mathCopyAll;

  /// No description provided for @mathErrParse.
  ///
  /// In es, this message translates to:
  /// **'No entiendo esta línea'**
  String get mathErrParse;

  /// No description provided for @mathErrUnsupported.
  ///
  /// In es, this message translates to:
  /// **'Todavía no sé hacer esto'**
  String get mathErrUnsupported;

  /// No description provided for @mathErrNoClosedForm.
  ///
  /// In es, this message translates to:
  /// **'No tiene una primitiva elemental conocida (prueba con límites: int(f, a, b))'**
  String get mathErrNoClosedForm;

  /// No description provided for @mathErrUndefined.
  ///
  /// In es, this message translates to:
  /// **'No está definido (división por cero, raíz de un negativo…)'**
  String get mathErrUndefined;

  /// No description provided for @mathErrUnknowns.
  ///
  /// In es, this message translates to:
  /// **'Hay varias incógnitas: usa resolver(ecuación, x) o un sistema'**
  String get mathErrUnknowns;

  /// No description provided for @mathErrNoSolution.
  ///
  /// In es, this message translates to:
  /// **'No tiene solución'**
  String get mathErrNoSolution;

  /// No description provided for @mathErrIdentity.
  ///
  /// In es, this message translates to:
  /// **'Se cumple para cualquier valor'**
  String get mathErrIdentity;

  /// No description provided for @mathExBasic.
  ///
  /// In es, this message translates to:
  /// **'Operaciones'**
  String get mathExBasic;

  /// No description provided for @mathExAlgebra.
  ///
  /// In es, this message translates to:
  /// **'Ecuaciones y álgebra'**
  String get mathExAlgebra;

  /// No description provided for @mathExFunctions.
  ///
  /// In es, this message translates to:
  /// **'Variables y funciones'**
  String get mathExFunctions;

  /// No description provided for @mathExCalculus.
  ///
  /// In es, this message translates to:
  /// **'Cálculo'**
  String get mathExCalculus;

  /// No description provided for @mathTrue.
  ///
  /// In es, this message translates to:
  /// **'Verdadero'**
  String get mathTrue;

  /// No description provided for @mathFalse.
  ///
  /// In es, this message translates to:
  /// **'Falso'**
  String get mathFalse;

  /// No description provided for @mathGraph.
  ///
  /// In es, this message translates to:
  /// **'Graficar'**
  String get mathGraph;

  /// No description provided for @mathRemoveGraph.
  ///
  /// In es, this message translates to:
  /// **'Quitar gráfica'**
  String get mathRemoveGraph;

  /// No description provided for @mathLineBelow.
  ///
  /// In es, this message translates to:
  /// **'Línea debajo'**
  String get mathLineBelow;

  /// No description provided for @mathLineHint.
  ///
  /// In es, this message translates to:
  /// **'Escribe una operación: 2+2, x^2=9, integrar(x·sin x)…'**
  String get mathLineHint;

  /// No description provided for @mathNumericRange.
  ///
  /// In es, this message translates to:
  /// **'Soluciones numéricas entre −100 y 100'**
  String get mathNumericRange;

  /// No description provided for @mathHelpTitle.
  ///
  /// In es, this message translates to:
  /// **'Qué puedo escribir'**
  String get mathHelpTitle;

  /// No description provided for @mathHelpBody.
  ///
  /// In es, this message translates to:
  /// **'Una operación por línea; cada línea ve las variables y funciones de las anteriores. Las líneas que empiezan por # son notas. Toca un resultado para copiarlo y ⋮ para graficarlo.'**
  String get mathHelpBody;

  /// No description provided for @selCalculate.
  ///
  /// In es, this message translates to:
  /// **'Calcular'**
  String get selCalculate;

  /// No description provided for @commonEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get commonEdit;

  /// No description provided for @docColumns.
  ///
  /// In es, this message translates to:
  /// **'Columnas (al exportar a Word)'**
  String get docColumns;

  /// No description provided for @docComment.
  ///
  /// In es, this message translates to:
  /// **'Comentario'**
  String get docComment;

  /// No description provided for @docFootnote.
  ///
  /// In es, this message translates to:
  /// **'Nota al pie'**
  String get docFootnote;

  /// No description provided for @docHeader.
  ///
  /// In es, this message translates to:
  /// **'Encabezado'**
  String get docHeader;

  /// No description provided for @docFooter.
  ///
  /// In es, this message translates to:
  /// **'Pie de página'**
  String get docFooter;

  /// No description provided for @docLandscape.
  ///
  /// In es, this message translates to:
  /// **'Horizontal'**
  String get docLandscape;

  /// No description provided for @docPageNumbers.
  ///
  /// In es, this message translates to:
  /// **'Números de página'**
  String get docPageNumbers;

  /// No description provided for @docPageSetup.
  ///
  /// In es, this message translates to:
  /// **'Página (al exportar e imprimir)'**
  String get docPageSetup;

  /// No description provided for @docPrint.
  ///
  /// In es, this message translates to:
  /// **'Imprimir'**
  String get docPrint;

  /// No description provided for @docReview.
  ///
  /// In es, this message translates to:
  /// **'Comentarios y notas'**
  String get docReview;

  /// No description provided for @docReviewEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay comentarios ni notas al pie. Selecciona texto y usa 💬 o 📝.'**
  String get docReviewEmpty;

  /// No description provided for @docSelectTextFirst.
  ///
  /// In es, this message translates to:
  /// **'Selecciona antes el texto'**
  String get docSelectTextFirst;

  /// No description provided for @docToc.
  ///
  /// In es, this message translates to:
  /// **'Índice'**
  String get docToc;

  /// No description provided for @docTocEmpty.
  ///
  /// In es, this message translates to:
  /// **'Añade títulos y aparecerán aquí'**
  String get docTocEmpty;

  /// No description provided for @docUnderlineStyle.
  ///
  /// In es, this message translates to:
  /// **'Estilo de subrayado'**
  String get docUnderlineStyle;

  /// No description provided for @docMargins.
  ///
  /// In es, this message translates to:
  /// **'Márgenes: {mm} mm'**
  String docMargins(int mm);

  /// No description provided for @menuScribbleErase.
  ///
  /// In es, this message translates to:
  /// **'Tachar para borrar'**
  String get menuScribbleErase;

  /// No description provided for @popLineStyle.
  ///
  /// In es, this message translates to:
  /// **'Línea'**
  String get popLineStyle;

  /// No description provided for @popLineSolid.
  ///
  /// In es, this message translates to:
  /// **'Continua'**
  String get popLineSolid;

  /// No description provided for @popLineDashed.
  ///
  /// In es, this message translates to:
  /// **'Discontinua'**
  String get popLineDashed;

  /// No description provided for @popLineDotted.
  ///
  /// In es, this message translates to:
  /// **'Punteada'**
  String get popLineDotted;

  /// No description provided for @settingsSectionPen.
  ///
  /// In es, this message translates to:
  /// **'Lápiz'**
  String get settingsSectionPen;

  /// No description provided for @penTitle.
  ///
  /// In es, this message translates to:
  /// **'Lápiz y botones'**
  String get penTitle;

  /// No description provided for @penSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Prueba tu lápiz y elige qué hace cada botón'**
  String get penSubtitle;

  /// No description provided for @penNone.
  ///
  /// In es, this message translates to:
  /// **'Acerca el lápiz a la pantalla'**
  String get penNone;

  /// No description provided for @penGeneric.
  ///
  /// In es, this message translates to:
  /// **'Lápiz detectado'**
  String get penGeneric;

  /// No description provided for @penOf.
  ///
  /// In es, this message translates to:
  /// **'Lápiz detectado en tu {brand}'**
  String penOf(String brand);

  /// No description provided for @penTry.
  ///
  /// In es, this message translates to:
  /// **'Escribe aquí y pulsa los botones para probarlos'**
  String get penTry;

  /// No description provided for @penPressure.
  ///
  /// In es, this message translates to:
  /// **'Presión {percent} %'**
  String penPressure(int percent);

  /// No description provided for @penTail.
  ///
  /// In es, this message translates to:
  /// **'Goma del lápiz'**
  String get penTail;

  /// No description provided for @penButtonPrimary.
  ///
  /// In es, this message translates to:
  /// **'Botón principal'**
  String get penButtonPrimary;

  /// No description provided for @penButtonSecondary.
  ///
  /// In es, this message translates to:
  /// **'Segundo botón'**
  String get penButtonSecondary;

  /// No description provided for @penButtonTail.
  ///
  /// In es, this message translates to:
  /// **'Botón del extremo'**
  String get penButtonTail;

  /// No description provided for @penHold.
  ///
  /// In es, this message translates to:
  /// **'Mantener y escribir'**
  String get penHold;

  /// No description provided for @penClick.
  ///
  /// In es, this message translates to:
  /// **'Pulsar una vez'**
  String get penClick;

  /// No description provided for @penDouble.
  ///
  /// In es, this message translates to:
  /// **'Pulsar o tocar dos veces'**
  String get penDouble;

  /// No description provided for @penActNone.
  ///
  /// In es, this message translates to:
  /// **'Nada'**
  String get penActNone;

  /// No description provided for @penActPrevious.
  ///
  /// In es, this message translates to:
  /// **'Herramienta anterior'**
  String get penActPrevious;

  /// No description provided for @penActNextPen.
  ///
  /// In es, this message translates to:
  /// **'Siguiente pluma'**
  String get penActNextPen;

  /// No description provided for @penTeach.
  ///
  /// In es, this message translates to:
  /// **'¿Un botón no responde?'**
  String get penTeach;

  /// No description provided for @penTeachHint.
  ///
  /// In es, this message translates to:
  /// **'Toca aquí y pulsa el botón: Inklus lo aprenderá'**
  String get penTeachHint;

  /// No description provided for @penLearning.
  ///
  /// In es, this message translates to:
  /// **'Pulsa ahora el botón del lápiz…'**
  String get penLearning;

  /// No description provided for @penDiagnostics.
  ///
  /// In es, this message translates to:
  /// **'Copiar diagnóstico'**
  String get penDiagnostics;

  /// No description provided for @penDiagnosticsHint.
  ///
  /// In es, this message translates to:
  /// **'Modelo del lápiz y lo que envía, para informar de un problema'**
  String get penDiagnosticsHint;

  /// No description provided for @penDiagnosticsCopied.
  ///
  /// In es, this message translates to:
  /// **'Diagnóstico copiado'**
  String get penDiagnosticsCopied;

  /// No description provided for @penReset.
  ///
  /// In es, this message translates to:
  /// **'Restablecer los botones'**
  String get penReset;

  /// No description provided for @penWriting.
  ///
  /// In es, this message translates to:
  /// **'Escritura'**
  String get penWriting;

  /// No description provided for @penFinger.
  ///
  /// In es, this message translates to:
  /// **'Escribir también con el dedo'**
  String get penFinger;

  /// No description provided for @penFingerHint.
  ///
  /// In es, this message translates to:
  /// **'Apagado: el dedo desplaza la página y la palma no raya'**
  String get penFingerHint;

  /// No description provided for @penHaptics.
  ///
  /// In es, this message translates to:
  /// **'Vibración al escribir'**
  String get penHaptics;

  /// No description provided for @errPdfLocked.
  ///
  /// In es, this message translates to:
  /// **'El PDF tiene contraseña. Quítasela y vuelve a intentarlo'**
  String get errPdfLocked;

  /// No description provided for @pdfNotPdf.
  ///
  /// In es, this message translates to:
  /// **'Ese archivo no es un PDF'**
  String get pdfNotPdf;

  /// No description provided for @pdfReading.
  ///
  /// In es, this message translates to:
  /// **'Abriendo el PDF…'**
  String get pdfReading;

  /// No description provided for @pdfProgress.
  ///
  /// In es, this message translates to:
  /// **'Página {done}…'**
  String pdfProgress(int done);

  /// No description provided for @pdfProgressOf.
  ///
  /// In es, this message translates to:
  /// **'Página {done} de {total}'**
  String pdfProgressOf(int done, int total);

  /// No description provided for @tplPdfTitle.
  ///
  /// In es, this message translates to:
  /// **'El PDF tiene {count} páginas'**
  String tplPdfTitle(int count);

  /// No description provided for @tplPdfBody.
  ///
  /// In es, this message translates to:
  /// **'Usa la primera como papel de esta página o añade todas para escribir encima.'**
  String get tplPdfBody;

  /// No description provided for @tplPdfFirst.
  ///
  /// In es, this message translates to:
  /// **'Solo la primera'**
  String get tplPdfFirst;

  /// No description provided for @tplPdfAll.
  ///
  /// In es, this message translates to:
  /// **'Añadir todas'**
  String get tplPdfAll;

  /// No description provided for @tplNotImageOrPdf.
  ///
  /// In es, this message translates to:
  /// **'Ese archivo no es una imagen ni un PDF'**
  String get tplNotImageOrPdf;

  /// No description provided for @updateFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo comprobar. Revisa la conexión e inténtalo otra vez.'**
  String get updateFailed;

  /// No description provided for @folderNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva carpeta'**
  String get folderNew;

  /// No description provided for @folderEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar carpeta'**
  String get folderEdit;

  /// No description provided for @folderNameHint.
  ///
  /// In es, this message translates to:
  /// **'Universidad, trabajo, recetas…'**
  String get folderNameHint;

  /// No description provided for @folderNone.
  ///
  /// In es, this message translates to:
  /// **'Sin carpeta'**
  String get folderNone;

  /// No description provided for @folderMove.
  ///
  /// In es, this message translates to:
  /// **'Mover a una carpeta'**
  String get folderMove;

  /// No description provided for @folderMoved.
  ///
  /// In es, this message translates to:
  /// **'Movido a {name}'**
  String folderMoved(String name);

  /// No description provided for @folderTakenOut.
  ///
  /// In es, this message translates to:
  /// **'Fuera de la carpeta'**
  String get folderTakenOut;

  /// No description provided for @folderDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar carpeta'**
  String get folderDelete;

  /// No description provided for @folderDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Sus cuadernos no se borran: vuelven a Mis cuadernos.'**
  String get folderDeleteBody;

  /// No description provided for @folderCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Sin cuadernos} =1{1 cuaderno} other{{count} cuadernos}}'**
  String folderCount(int count);

  /// No description provided for @folderOptions.
  ///
  /// In es, this message translates to:
  /// **'Opciones de la carpeta'**
  String get folderOptions;

  /// No description provided for @folderEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Esta carpeta está vacía'**
  String get folderEmptyTitle;

  /// No description provided for @folderEmptyHint.
  ///
  /// In es, this message translates to:
  /// **'Crea un cuaderno aquí, o mantén pulsado uno y arrástralo a la carpeta.'**
  String get folderEmptyHint;

  /// No description provided for @folderAllFiled.
  ///
  /// In es, this message translates to:
  /// **'Todos tus cuadernos están en carpetas'**
  String get folderAllFiled;

  /// No description provided for @libNotebooks.
  ///
  /// In es, this message translates to:
  /// **'Cuadernos'**
  String get libNotebooks;

  /// No description provided for @libFilter.
  ///
  /// In es, this message translates to:
  /// **'Filtrar'**
  String get libFilter;

  /// No description provided for @libEditNotebook.
  ///
  /// In es, this message translates to:
  /// **'Nombre y portada'**
  String get libEditNotebook;

  /// No description provided for @createWhat.
  ///
  /// In es, this message translates to:
  /// **'¿Con qué empiezas?'**
  String get createWhat;

  /// No description provided for @createPaper.
  ///
  /// In es, this message translates to:
  /// **'Papel'**
  String get createPaper;

  /// No description provided for @createSticker.
  ///
  /// In es, this message translates to:
  /// **'Sticker'**
  String get createSticker;

  /// No description provided for @createStickerNone.
  ///
  /// In es, this message translates to:
  /// **'Sin sticker'**
  String get createStickerNone;

  /// No description provided for @createStickerN.
  ///
  /// In es, this message translates to:
  /// **'Sticker {n}'**
  String createStickerN(int n);

  /// No description provided for @createPdfHint.
  ///
  /// In es, this message translates to:
  /// **'Escribe sobre cada hoja'**
  String get createPdfHint;

  /// No description provided for @createImagesHint.
  ///
  /// In es, this message translates to:
  /// **'Una página por foto'**
  String get createImagesHint;

  /// No description provided for @popLassoShape.
  ///
  /// In es, this message translates to:
  /// **'Forma'**
  String get popLassoShape;

  /// No description provided for @popLassoFree.
  ///
  /// In es, this message translates to:
  /// **'Libre'**
  String get popLassoFree;

  /// No description provided for @popLassoRect.
  ///
  /// In es, this message translates to:
  /// **'Rectángulo'**
  String get popLassoRect;

  /// No description provided for @popLassoPicks.
  ///
  /// In es, this message translates to:
  /// **'Selecciona'**
  String get popLassoPicks;

  /// No description provided for @popLassoInk.
  ///
  /// In es, this message translates to:
  /// **'Escritura'**
  String get popLassoInk;

  /// No description provided for @popLassoHint.
  ///
  /// In es, this message translates to:
  /// **'Rodea algo o tócalo para seleccionarlo; arrástralo para moverlo. Fuera, empiezas otro lazo.'**
  String get popLassoHint;

  /// No description provided for @selCut.
  ///
  /// In es, this message translates to:
  /// **'Cortar'**
  String get selCut;

  /// No description provided for @selMore.
  ///
  /// In es, this message translates to:
  /// **'Más acciones'**
  String get selMore;

  /// No description provided for @selStraighten.
  ///
  /// In es, this message translates to:
  /// **'Convertir en figura'**
  String get selStraighten;

  /// No description provided for @selStraightenNone.
  ///
  /// In es, this message translates to:
  /// **'No se parece a ninguna figura'**
  String get selStraightenNone;

  /// No description provided for @settingsLicenses.
  ///
  /// In es, this message translates to:
  /// **'Créditos y licencias'**
  String get settingsLicenses;

  /// No description provided for @popLassoImages.
  ///
  /// In es, this message translates to:
  /// **'Imágenes'**
  String get popLassoImages;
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
      <String>['de', 'en', 'es', 'fr', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
