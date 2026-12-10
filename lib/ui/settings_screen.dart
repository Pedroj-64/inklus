// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/update_service.dart';

import '../constants.dart';
import '../models/note.dart';
import '../services/low_power_mode.dart';
import '../services/drive_sync_service.dart';
import '../services/app_errors.dart';
import '../services/error_log.dart';
import '../services/import_service.dart';
import '../services/storage_service.dart';
import '../services/study_modules.dart';
import '../l10n/l10n.dart';
import '../theme_controller.dart';
import 'pen_screen.dart';
import 'reminder_screen.dart';
import 'study/migrate_screen.dart';
import 'theme/inklus_colors.dart';
import 'theme/tokens.dart';
import 'trash_screen.dart';
import 'widgets/dialogs.dart';
import 'widgets/page_scaffold.dart';
import 'writing_stats_screen.dart';

/// Configuración de la app: Google Drive, apariencia, copias/archivos,
/// herramientas y "acerca de".
class SettingsScreen extends StatefulWidget {
  /// Se conserva por compatibilidad; el tema se elige ahora con un selector
  /// Claro / Oscuro / Sistema ([ThemeModeController]).
  final VoidCallback? onToggleTheme;

  const SettingsScreen({super.key, this.onToggleTheme});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _sync = DriveSyncService.instance;
  final _storage = StorageService.instance;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _sync.restoreSession();
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return InklusPage(
      title: context.l10n.settingsTitle,
      subtitle: context.l10n.settingsSubtitle(kAppVersion),
      maxWidth: 820,
      slivers: [
        SliverList.list(
          children: [
            SectionLabel(context.l10n.settingsSectionDrive),
            ListenableBuilder(listenable: _sync, builder: (context, _) => _driveCard()),
            ListenableBuilder(
              listenable: _sync,
              builder: (context, _) => _sync.isSignedIn
                  ? _SyncNotebooksCard(storage: _storage, sync: _sync)
                  : const SizedBox.shrink(),
            ),
            SectionLabel(context.l10n.settingsSectionAppearance),
            SectionCard(children: [
              _themeTile(),
              ValueListenableBuilder<bool>(
                valueListenable: LowPowerMode.enabled,
                builder: (context, on, _) => SwitchListTile(
                  secondary: const IconBadge(icon: Icons.battery_saver_outlined),
                  title: Text(context.l10n.settingsLowPowerTitle),
                  subtitle: Text(context.l10n.settingsLowPowerSubtitle),
                  value: on,
                  onChanged: LowPowerMode.set,
                ),
              ),
            ]),
            SectionLabel(context.l10n.settingsSectionPen),
            SectionCard(children: [
              SettingsTile(
                icon: Icons.draw_outlined,
                title: context.l10n.penTitle,
                subtitle: context.l10n.penSubtitle,
                onTap: () => _push(const PenScreen()),
              ),
            ]),
            SectionLabel(context.l10n.settingsSectionModules),
            ValueListenableBuilder<Set<StudyModule>>(
              valueListenable: StudyModules.enabled,
              builder: (context, on, _) {
                final l = context.l10n;
                Widget tile(StudyModule m, IconData icon, String title, String subtitle) => SwitchListTile(
                      secondary: IconBadge(icon: icon),
                      title: Text(title),
                      subtitle: Text(subtitle),
                      value: on.contains(m),
                      onChanged: (v) => StudyModules.set(m, v),
                    );
                return SectionCard(children: [
                  tile(StudyModule.document, Icons.description_outlined, l.kindDocument, l.moduleDocumentHint),
                  tile(StudyModule.sheet, Icons.table_chart_outlined, l.kindSheet, l.moduleSheetHint),
                  tile(StudyModule.book, Icons.menu_book_outlined, l.kindBook, l.moduleBookHint),
                  tile(StudyModule.math, Icons.functions, l.moduleMath, l.moduleMathHint),
                ]);
              },
            ),
            SectionLabel(context.l10n.settingsSectionFiles),
            SectionCard(
              children: [
                SettingsTile(
                  icon: Icons.move_down_outlined,
                  title: context.l10n.migrateTitle,
                  subtitle: context.l10n.migrateSubtitle,
                  onTap: () => _push(MigrateScreen(storage: _storage)),
                ),
                SettingsTile(
                  icon: Icons.file_download_outlined,
                  title: context.l10n.settingsImportTitle,
                  subtitle: context.l10n.settingsImportSubtitle,
                  onTap: _busy ? null : _import,
                ),
                SettingsTile(
                  icon: Icons.inventory_2_outlined,
                  title: context.l10n.settingsExportTitle,
                  subtitle: context.l10n.settingsExportSubtitle,
                  onTap: _busy ? null : _exportAll,
                ),
                SettingsTile(
                  icon: Icons.save_outlined,
                  title: context.l10n.settingsAutosaveTitle,
                  subtitle: context.l10n.settingsAutosaveSubtitle,
                ),
              ],
            ),
            SectionLabel(context.l10n.settingsSectionTools),
            SectionCard(
              children: [
                SettingsTile(
                  icon: Icons.insights_outlined,
                  title: context.l10n.settingsStatsTitle,
                  subtitle: context.l10n.settingsStatsSubtitle,
                  onTap: () => _push(const WritingStatsScreen()),
                ),
                SettingsTile(
                  icon: Icons.alarm_outlined,
                  title: context.l10n.settingsRemindersTitle,
                  subtitle: context.l10n.settingsRemindersSubtitle,
                  onTap: () => _push(const ReminderScreen()),
                ),
                SettingsTile(
                  icon: Icons.delete_outline,
                  title: context.l10n.settingsTrashTitle,
                  subtitle: context.l10n.settingsTrashSubtitle,
                  onTap: () => _push(TrashScreen(storage: _storage)),
                ),
              ],
            ),
            SectionLabel(context.l10n.settingsSectionAbout),
            SectionCard(
              children: [
                SettingsTile(
                  icon: Icons.edit_outlined,
                  title: 'Inklus $kAppVersion',
                  subtitle: context.l10n.settingsAppTagline,
                ),
                if (UpdateService.available) ...[
                  FutureBuilder<bool>(
                    future: UpdateService.isEnabled(),
                    builder: (context, snap) => SwitchListTile(
                      secondary: const IconBadge(icon: Icons.system_update_outlined),
                      title: Text(context.l10n.updateAutoTitle),
                      subtitle: Text(context.l10n.updateAutoSubtitle),
                      value: snap.data ?? true,
                      onChanged: (v) async {
                        await UpdateService.setEnabled(v);
                        setState(() {});
                      },
                    ),
                  ),
                  SettingsTile(
                    icon: Icons.refresh,
                    title: context.l10n.updateCheckNow,
                    onTap: _busy ? null : _checkUpdatesNow,
                  ),
                ],
                SettingsTile(
                  icon: Icons.favorite_outline,
                  accent: context.inklus.danger,
                  title: context.l10n.settingsFreeTitle,
                  subtitle: context.l10n.settingsFreeSubtitle,
                ),
                SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  title: context.l10n.settingsPrivacyTitle,
                  subtitle: context.l10n.settingsPrivacySubtitle,
                  onTap: () => _open(kPrivacyPolicyUrl),
                ),
                SettingsTile(
                  icon: Icons.code,
                  title: context.l10n.settingsSourceTitle,
                  subtitle: context.l10n.settingsSourceSubtitle,
                  onTap: () => _open(kSourceCodeUrl),
                ),
                SettingsTile(
                  icon: Icons.attribution_outlined,
                  title: context.l10n.settingsLicenses,
                  onTap: () => showLicensePage(context: context, applicationName: 'Inklus', applicationVersion: kAppVersion),
                ),
                SettingsTile(
                  icon: Icons.bug_report_outlined,
                  title: context.l10n.settingsErrorLogTitle,
                  subtitle: context.l10n.settingsErrorLogSubtitle,
                  onTap: _showErrorLog,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _driveCard() {
    final signedIn = _sync.isSignedIn;
    return SectionCard(
      children: [
        SettingsTile(
          icon: signedIn ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
          accent: signedIn ? context.inklus.success : context.colors.onSurfaceVariant,
          title: signedIn ? context.l10n.driveConnected : context.l10n.driveCloudCopy,
          subtitle: signedIn
              ? (_sync.email ?? context.l10n.driveGoogleAccount)
              : context.l10n.driveOptionalPitch,
          trailing: _busy
              ? const SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              : signedIn
                  ? _accountMenu()
                  : FilledButton.icon(
                      onPressed: _signIn,
                      icon: const Icon(Icons.login),
                      label: Text(context.l10n.driveConnect),
                    ),
        ),
        if (signedIn) ...[
          SettingsTile(
            icon: Icons.cloud_upload_outlined,
            title: context.l10n.driveUploadNow,
            subtitle: context.l10n.driveUploadNowSubtitle,
            onTap: _busy ? null : _backupNow,
          ),
          SettingsTile(
            icon: Icons.cloud_download_outlined,
            title: context.l10n.driveRestore,
            subtitle: context.l10n.driveRestoreSubtitle,
            onTap: _busy ? null : _restoreFromDrive,
          ),
          SettingsTile(
            icon: Icons.history,
            title: context.l10n.driveNoteVersions,
            subtitle: context.l10n.driveNoteVersionsSubtitle,
            accent: context.colors.onSurfaceVariant,
          ),
        ],
      ],
    );
  }

  Widget _accountMenu() => MenuAnchor(
        menuChildren: [
          MenuItemButton(
            leadingIcon: const Icon(Icons.switch_account_outlined),
            onPressed: _switchAccount,
            child: Text(context.l10n.driveSwitchAccount),
          ),
          MenuItemButton(
            leadingIcon: const Icon(Icons.logout),
            onPressed: _signOut,
            child: Text(context.l10n.driveSignOut),
          ),
        ],
        builder: (context, menu, _) => IconButton(
          tooltip: context.l10n.driveAccount,
          icon: const Icon(Icons.more_vert),
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        ),
      );

  Widget _themeTile() => ValueListenableBuilder<ThemeMode>(
        valueListenable: ThemeModeController.mode,
        builder: (context, mode, _) => Padding(
          padding: const EdgeInsets.all(Spacing.lg),
          // Wrap: con texto grande el selector baja a otra línea en vez de salirse.
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Spacing.lg,
            runSpacing: Spacing.md,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconBadge(icon: context.isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined),
                  const SizedBox(width: Spacing.lg),
                  Text(context.l10n.settingsTheme, style: context.text.titleMedium),
                ],
              ),
              SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                      value: ThemeMode.light, icon: const Icon(Icons.light_mode_outlined), label: Text(context.l10n.settingsThemeLight)),
                  ButtonSegment(
                      value: ThemeMode.dark, icon: const Icon(Icons.dark_mode_outlined), label: Text(context.l10n.settingsThemeDark)),
                  ButtonSegment(
                      value: ThemeMode.system,
                      icon: const Icon(Icons.brightness_auto_outlined),
                      label: Text(context.l10n.settingsThemeSystem)),
                ],
                selected: {mode},
                onSelectionChanged: (v) => ThemeModeController.set(v.first),
              ),
            ],
          ),
        ),
      );

  // ---------------------------------------------------------------------------
  // Acciones
  // ---------------------------------------------------------------------------

  void _push(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  /// Ejecuta [task] marcando la tarjeta como ocupada y avisa del error.
  Future<void> _run(Future<void> Function() task) async {
    setState(() => _busy = true);
    try {
      await task();
    } on GoogleConfigException catch (e) {
      if (mounted) _showConfigErrorDialog(context.l10n.driveConfigBody(e.message));
    } catch (e) {
      if (mounted) _snack(userError(context.l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signIn() => _run(() async {
        _afterSignIn(await _sync.signIn());
      });

  Future<void> _switchAccount() => _run(() async {
        _afterSignIn(await _sync.switchAccount());
      });

  /// Avisa del resultado. Si no se conectó, ofrece el detalle técnico: Android
  /// informa "cancelado" aunque el fallo sea de configuración (SHA-1).
  void _afterSignIn(bool ok) {
    if (!mounted) return;
    final l10n = context.l10n;
    if (ok) {
      _snack(l10n.driveConnectedAs(_sync.email ?? ''));
      return;
    }
    showSnack(
      context,
      l10n.driveSignInIncomplete,
      action: SnackBarAction(
          label: l10n.driveDetails,
          onPressed: () => showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              icon: Icon(Icons.error_outline, color: context.inklus.warning, size: 40),
              title: Text(l10n.driveSignInHelpTitle),
              content: SingleChildScrollView(
                child: SelectableText(
                    l10n.driveSignInHelpBody(_sync.lastSignInIssue ?? '—')),
              ),
              actions: [
                FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l10n.commonGotIt)),
              ],
            ),
          ),
        ),
    );
  }

  void _showConfigErrorDialog(String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.error_outline, color: context.inklus.warning, size: 40),
        title: Text(context.l10n.driveNotConfigured),
        content: SingleChildScrollView(child: SelectableText(message)),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.commonGotIt)),
        ],
      ),
    );
  }

  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.driveSignOutQuestion),
        content: Text(
          context.l10n.driveSignOutBody,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.l10n.driveSignOut)),
        ],
      ),
    );
    if (ok != true) return;
    await _sync.signOut();
    if (mounted) _snack(context.l10n.driveSignedOut);
  }

  Future<void> _backupNow() => _run(() async {
        final l10n = context.l10n;
        var count = 0;
        for (final meta in await _storage.loadIndex()) {
          if (!meta.isSyncEnabled) continue;
          final nb = await _storage.loadNotebook(meta.id);
          for (final note in nb?.notes ?? const <Note>[]) {
            await _sync.backupNote(
              note,
              notebookId: meta.id,
              notebookTitle: meta.title,
              promptForConsent: true,
            );
            count++;
          }
        }
        _snack(l10n.driveUploaded(count));
      });

  Future<void> _restoreFromDrive() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.cloud_download_outlined),
        title: Text(context.l10n.driveRestore),
        content: Text(
          context.l10n.driveRestoreBody,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.l10n.commonRestore)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final l10n = context.l10n;
    await _run(() async {
      final result = await _sync.restoreLibrary(_storage, fallbackTitle: l10n.driveRecovered);
      _snack(result.message(l10n));
    });
  }

  Future<void> _import() async {
    final bytes = await ImportService.pickFile();
    if (bytes == null || !mounted) return;
    final l10n = context.l10n;
    await _run(() async {
      final result = await runWithLoading(context, () => ImportService.importBytes(bytes));
      _snack(result.message(l10n));
    });
  }

  Future<void> _exportAll() => _run(() async {
        final l10n = context.l10n;
        final bytes = await _storage.exportFullBackup();
        final stamp = DateTime.now().toIso8601String().substring(0, 10);
        final saved = await FilePicker.saveFile(
          dialogTitle: l10n.backupSaveTitle,
          fileName: 'inklus_respaldo_$stamp.zip',
          bytes: bytes,
        );
        if (saved != null) _snack(l10n.backupSaved);
      });

  Future<void> _checkUpdatesNow() async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    final UpdateInfo? info;
    try {
      info = await UpdateService.check(force: true);
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      _snack(l10n.updateFailed);
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (info == null) {
      _snack(l10n.updateNone(kAppVersion));
      return;
    }
    final go = await showConfirmDialog(
      context,
      title: l10n.updateAvailable(info.version),
      message: l10n.updateBody,
      confirmLabel: l10n.updateDownload,
    );
    if (go) await _open(info.downloadUrl);
  }

  Future<void> _open(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) _snack(context.l10n.settingsOpenFailed(url));
  }

  Future<void> _showErrorLog() async {
    final count = await ErrorLog.count();
    if (!mounted) return;
    if (count == 0) {
      _snack(context.l10n.settingsErrorLogEmpty);
      return;
    }
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetHeader(
              icon: Icons.bug_report_outlined,
              title: context.l10n.settingsErrorLogTitle,
              subtitle: context.l10n.settingsErrorLogCount(count),
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: Text(context.l10n.commonShare),
              subtitle: Text(context.l10n.settingsErrorLogShareSubtitle),
              onTap: () => Navigator.pop(context, 'share'),
            ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: context.inklus.danger),
              title: Text(context.l10n.settingsErrorLogClear),
              onTap: () => Navigator.pop(context, 'clear'),
            ),
            const SizedBox(height: Spacing.sm),
          ],
        ),
      ),
    );
    if (!mounted) return;
    final l10n = context.l10n;
    switch (action) {
      case 'share':
        await SharePlus.instance.share(ShareParams(
          text: await ErrorLog.read(),
          subject: l10n.settingsErrorLogSubject(kAppVersion),
        ));
      case 'clear':
        await ErrorLog.clear();
        _snack(l10n.settingsErrorLogCleared);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    showSnack(context, msg);
  }
}

/// Lista de cuadernos con un interruptor de sincronización cada uno
/// (`NotebookMeta.syncEnabled`). Al activar uno, se sube en segundo plano.
class _SyncNotebooksCard extends StatefulWidget {
  const _SyncNotebooksCard({required this.storage, required this.sync});

  final StorageService storage;
  final DriveSyncService sync;

  @override
  State<_SyncNotebooksCard> createState() => _SyncNotebooksCardState();
}

class _SyncNotebooksCardState extends State<_SyncNotebooksCard> {
  List<NotebookMeta>? _metas;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final metas = await widget.storage.loadIndex();
    if (mounted) setState(() => _metas = metas);
  }

  Future<void> _toggle(NotebookMeta meta, bool enabled) async {
    await widget.storage.setSyncEnabled(meta.id, enabled);
    await _load();
    if (!enabled) return;
    // Primera subida del cuaderno recién activado (silenciosa: si falta
    // consentimiento no hace nada; ya hay copia local).
    final nb = await widget.storage.loadNotebook(meta.id);
    for (final note in nb?.notes ?? const <Note>[]) {
      try {
        await widget.sync.backupNote(note, notebookId: meta.id, notebookTitle: meta.title);
      } catch (e) {
        debugPrint('Sync del cuaderno ${meta.id}: $e');
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final metas = _metas;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(l10n.driveNotebooksTitle),
        Padding(
          padding: const EdgeInsets.only(bottom: Spacing.sm, left: Spacing.xs, right: Spacing.xs),
          child: Text(l10n.driveNotebooksSubtitle, style: context.text.bodySmall),
        ),
        SectionCard(
          children: [
            if (metas == null)
              const Padding(
                padding: EdgeInsets.all(Spacing.lg),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (metas.isEmpty)
              ListTile(title: Text(l10n.driveNotebooksEmpty))
            else
              for (final meta in metas)
                SwitchListTile(
                  secondary: ListenableBuilder(
                    listenable: widget.sync,
                    builder: (context, _) => _syncStatusIcon(
                        context, meta.isSyncEnabled, widget.sync.statusFor(meta.id)),
                  ),
                  title: Text(meta.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(meta.isSyncEnabled ? l10n.driveSyncEnabled : l10n.driveSyncDisabled),
                  value: meta.isSyncEnabled,
                  onChanged: (v) => _toggle(meta, v),
                ),
          ],
        ),
      ],
    );
  }

  Widget _syncStatusIcon(BuildContext context, bool enabled, SyncStatus status) {
    if (!enabled) return Icon(Icons.cloud_off_outlined, color: context.colors.outline);
    return switch (status) {
      SyncStatus.synced => Icon(Icons.cloud_done, color: context.inklus.success),
      SyncStatus.syncing => const SizedBox.square(
          dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)),
      SyncStatus.error => Icon(Icons.sync_problem, color: context.inklus.danger),
      _ => Icon(Icons.cloud_upload_outlined, color: context.colors.onSurfaceVariant),
    };
  }
}
