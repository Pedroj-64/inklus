// SPDX-License-Identifier: GPL-3.0-or-later
import '../models/folder.dart';
import '../models/note.dart';
import '../models/page.dart' as models;

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../services/drive_sync_service.dart';
import '../services/import_service.dart';
import '../services/storage_service.dart';
import '../utils/date_utils.dart' as date_util;
import 'note_list_screen.dart';
import 'trash_screen.dart';
import 'widgets/page_scaffold.dart';
import 'widgets/pressable_scale.dart';
import 'widgets/smart_folders_sheet.dart';
import 'widgets/stickers.dart';
import 'widgets/tag_editor_sheet.dart';
import 'create_notebook_screen.dart';
import 'settings_screen.dart';
import 'widgets/notebook_covers.dart';
import 'widgets/dialogs.dart';
import '../theme_controller.dart';
import 'study/migrate_screen.dart';
import 'study/open_note.dart';
import '../services/study/study_import.dart';
import 'widgets/search_sheet.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'theme/inklus_colors.dart';
import 'theme/tokens.dart';
import 'widgets/folders.dart';
import 'widgets/hand_drawn.dart';
import 'widgets/inklus_logo.dart';
import 'marketplace_screen.dart';
import '../l10n/l10n.dart';
import '../services/app_errors.dart';
import '../services/update_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// Archivos `.inklus` recibidos como argumento al arrancar (escritorio).
List<String> launchFiles = const [];

/// Biblioteca de cuadernos (pantalla de inicio).
///
/// Muestra la lista de cuadernos guardados con una miniatura de su primera
/// página y permite crear, abrir, renombrar, duplicar, eliminar, buscar,
/// ordenar y asignar color de portada. Al tocar un cuaderno se navega al
/// editor ([HomeScreen]); al volver, se refresca la lista.
class NotebookLibraryScreen extends StatefulWidget {
  final VoidCallback? onToggleTheme;

  const NotebookLibraryScreen({super.key, this.onToggleTheme});

  @override
  State<NotebookLibraryScreen> createState() => _NotebookLibraryScreenState();
}

class _NotebookLibraryScreenState extends State<NotebookLibraryScreen> {
  final StorageService _storage = StorageService.instance;

  /// null mientras carga el índice por primera vez.
  List<NotebookMeta>? _metas;

  /// Texto de búsqueda.
  String _searchQuery = '';

  /// Criterio de ordenación.
  _SortBy _sortBy = _SortBy.updatedDesc;

  List<Folder> _folders = const [];

  /// Carpeta abierta (null = biblioteca).
  String? _folderId;
  Folder? get _folder => _folders.where((f) => f.id == _folderId).firstOrNull;

  String? _folderOf(String notebookId) =>
      _folders.where((f) => f.notebookIds.contains(notebookId)).firstOrNull?.id;

  /// Filtro activo (estado, etiqueta, color…; null = ver todos).
  SmartFolder? _activeFolder;

  /// Sección de la navegación lateral.
  _Section _section = _Section.all;

  /// Vista en cuadrícula (portadas) o lista (compacta). Se recuerda.
  bool _listView = false;
  static const _prefListView = 'library_list_view';

  Future<void> _loadViewPref() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getBool(_prefListView) ?? false;
      if (mounted && v != _listView) setState(() => _listView = v);
    } catch (_) {}
  }

  void _setListView(bool list) {
    setState(() => _listView = list);
    SharedPreferences.getInstance()
        .then((p) => p.setBool(_prefListView, list))
        .catchError((_) => false);
  }

  Future<void> _toggleFavorite(NotebookMeta meta) async {
    await _storage.setFavorite(meta.id, !meta.favorite);
    await _reload();
  }

  Future<void> _toggleSync(NotebookMeta meta) async {
    final enable = !meta.isSyncEnabled;
    await _storage.setSyncEnabled(meta.id, enable);
    await _reload();
    if (!mounted) return;
    showSnack(
      context,
      enable
          ? context.l10n.libSyncWillSync(meta.title)
          : context.l10n.libSyncStopped(meta.title),
    );
    if (!enable || !DriveSyncService.instance.isSignedIn) return;
    // Primera subida (silenciosa) del cuaderno recién activado.
    final nb = await _storage.loadNotebook(meta.id);
    for (final note in nb?.notes ?? const <Note>[]) {
      try {
        await DriveSyncService.instance.backupNote(
          note,
          notebookId: meta.id,
          notebookTitle: meta.title,
        );
      } catch (_) {
        break;
      }
    }
  }

  /// Aviso de versión nueva (como mucho una vez al día; apagable en Configuración).
  Future<void> _checkUpdates() async {
    final info = await UpdateService.check();
    if (info == null || !mounted) return;
    showSnack(
      context,
      context.l10n.updateAvailable(info.version),
      duration: const Duration(seconds: 12),
      action: SnackBarAction(
        label: context.l10n.updateDownload,
        onPressed: () => launchUrl(Uri.parse(info.downloadUrl), mode: LaunchMode.externalApplication),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _reload();
    _loadViewPref();
    // Restaura la sesión de Google (silenciosa).
    DriveSyncService.instance.restoreSession();
    _checkUpdates();
    // Archivos .inklus abiertos desde fuera (Drive, Archivos…), Android.
    // Escritorio: archivos pasados como argumento (doble clic / «Abrir con»).
    for (final f in launchFiles) {
      _importIncoming(f);
    }
    launchFiles = const [];
    if (Platform.isAndroid) {
      _openChannel.setMethodCallHandler((call) async {
        if (call.method == 'file') {
          await _importIncoming(call.arguments as String);
        }
      });
      _openChannel.invokeMethod<String>('take').then((p) {
        if (p != null) _importIncoming(p);
      });
    }
  }

  static const _openChannel = MethodChannel('inklus/open');

  Future<void> _importIncoming(String path) async {
    if (!mounted) return;
    final l10n = context.l10n;
    try {
      final bytes = await File(path).readAsBytes();
      if (!mounted) return;
      final kind = StudyImport.detect(path, bytes);
      if (kind != null && kind != StudyFileKind.inklus) {
        // Word, Excel, EPUB, PDF, Xournal++…: una nota en un cuaderno nuevo.
        final nbId = await runWithLoading(context, () async {
          final nb = await _storage.createNotebook(title: l10n.migrateNotebookName, empty: true);
          await importOneFile(_storage, nb.id, path.split(RegExp(r'[\\/]')).last, bytes, path: path);
          return nb.id;
        });
        await _reload();
        if (mounted) await _openNotebookById(nbId);
        return;
      }
      final result = await runWithLoading(
        context,
        () => ImportService.importBytes(bytes),
      );
      await _reload();
      _snack(result.message(l10n));
    } catch (e) {
      _snack(
        e is FormatException ? userError(l10n, e) : l10n.libImportError('$e'),
      );
    }
  }

  Future<void> _reload() async {
    final metas = await _storage.loadIndex();
    final folders = await _storage.loadFolders();
    if (!mounted) return;
    setState(() {
      _metas = metas;
      _folders = folders;
      if (_folder == null) _folderId = null;
    });
  }

  /// Lista filtrada y ordenada de cuadernos.
  List<NotebookMeta> get _filteredMetas {
    var list = _metas ?? [];

    // Sección de la navegación lateral.
    // Buscar mira en todas partes: quien busca no sabe dónde lo dejó.
    final everywhere = _searchQuery.isNotEmpty || _activeFolder != null;
    switch (_section) {
      case _ when _searchQuery.isNotEmpty:
        break;
      case _Section.all when _folderId != null:
        list = list.where((m) => _folder!.notebookIds.contains(m.id)).toList();
      case _Section.all:
        if (!everywhere) list = list.where((m) => _folderOf(m.id) == null).toList();
      case _Section.recent:
        final since = DateTime.now().subtract(const Duration(days: 7));
        list = list.where((m) => m.updatedAt.isAfter(since)).toList();
      case _Section.favorites:
        list = list.where((m) => m.favorite).toList();
    }

    // Aplicar carpeta dinámica.
    if (_activeFolder != null) {
      list = _activeFolder!.apply(list);
    }

    // Aplicar búsqueda (título + tags).
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((m) {
        if (m.title.toLowerCase().contains(q)) return true;
        if (m.tags.any((t) => t.toLowerCase().contains(q))) return true;
        return false;
      }).toList();
    }

    switch (_sortBy) {
      case _SortBy.updatedDesc:
        list = List.of(list)
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      case _SortBy.updatedAsc:
        list = List.of(list)
          ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
      case _SortBy.titleAsc:
        list = List.of(list)
          ..sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          );
      case _SortBy.titleDesc:
        list = List.of(list)
          ..sort(
            (a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()),
          );
    }
    return list;
  }

  // -------------------------------------------------------------------------
  // Acciones de navegación
  // -------------------------------------------------------------------------

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(onToggleTheme: widget.onToggleTheme),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Acciones sobre cuadernos
  // -------------------------------------------------------------------------

  Future<void> _openNotebook(NotebookMeta meta) => _openNotebookById(meta.id);

  Future<void> _createNotebook() async {
    final count = (_metas?.length ?? 0) + 1;
    final result = await Navigator.of(context).push<CreateNotebookResult>(
      MaterialPageRoute(
        builder: (_) => CreateNotebookScreen(
          notebookCount: count,
          folders: _folders,
          folderId: _folderId,
          onFolderCreated: _storage.saveFolder,
        ),
      ),
    );
    if (result == null) return;
    final nb = await _storage.createNotebook(
      title: result.name,
      template: result.template,
      pages: [
        for (final (i, b) in result.backgrounds.indexed)
          models.Page.background(
            name: '${i + 1}',
            path: b.path,
            width: b.width,
            height: b.height,
          ),
      ],
      coverStyle: result.coverStyle.name,
      coverImagePath: result.coverImagePath,
      colorValue: result.coverColorValue,
      sticker: result.sticker,
      kind: result.kind,
    );
    if (result.folderId != null) await _storage.moveToFolder(nb.id, result.folderId);
    if (!mounted) return;
    await _reload();
    await _openNotebookById(nb.id, writeNow: true);
  }

  /// Nombre, portada, sticker y carpeta, en la misma pantalla que al crearlo.
  Future<void> _editNotebook(NotebookMeta meta) async {
    final folder = _folderOf(meta.id);
    final result = await Navigator.of(context).push<CreateNotebookResult>(
      MaterialPageRoute(
        builder: (_) => CreateNotebookScreen(
          notebookCount: 0,
          editing: meta,
          folders: _folders,
          folderId: folder,
          onFolderCreated: _storage.saveFolder,
        ),
      ),
    );
    if (result != null) {
      await _storage.updateNotebook(
        meta.id,
        title: result.name,
        coverStyle: result.coverStyle.name,
        colorValue: result.coverColorValue,
        coverImagePath: result.coverImagePath,
        sticker: result.sticker,
      );
      if (result.folderId != folder) await _storage.moveToFolder(meta.id, result.folderId);
    }
    await _reload();
  }

  // -------------------------------------------------------------------------
  // Carpetas
  // -------------------------------------------------------------------------

  Future<void> _editFolder([Folder? folder]) async {
    final edited = await showFolderEditor(context, folder: folder);
    if (edited == null) return;
    await _storage.saveFolder(edited);
    await _reload();
  }

  Future<void> _deleteFolder(Folder folder) async {
    final ok = await showConfirmDialog(
      context,
      title: context.l10n.folderDelete,
      message: context.l10n.folderDeleteBody,
      confirmLabel: context.l10n.libDelete,
    );
    if (!ok) return;
    await _storage.deleteFolder(folder.id);
    await _reload();
  }

  Future<void> _moveTo(String notebookId, String? folderId) async {
    if (_folderOf(notebookId) == folderId) return;
    await _storage.moveToFolder(notebookId, folderId);
    await _reload();
    if (!mounted) return;
    final name = _folders.where((f) => f.id == folderId).firstOrNull?.name;
    _snack(name == null ? context.l10n.folderTakenOut : context.l10n.folderMoved(name));
  }

  Future<void> _chooseFolder(NotebookMeta meta) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) {
        void pick(String? id) {
          Navigator.pop(sheet);
          _moveTo(meta.id, id);
        }

        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SheetHeader(
                  icon: Icons.drive_file_move_outlined,
                  title: context.l10n.folderMove,
                  subtitle: displayTitle(context.l10n, meta.title),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Spacing.xl, 0, Spacing.xl, Spacing.xl),
                  child: FolderPicker(
                    folders: _folders,
                    selected: _folderOf(meta.id),
                    onSelect: pick,
                    onCreate: (f) async {
                      await _storage.saveFolder(f);
                      if (sheet.mounted) pick(f.id);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _folderMenu(Folder folder) => MenuAnchor(
        menuChildren: [
          MenuItemButton(
            leadingIcon: const Icon(Icons.edit_outlined),
            onPressed: () => _editFolder(folder),
            child: Text(context.l10n.folderEdit),
          ),
          MenuItemButton(
            leadingIcon: Icon(Icons.folder_delete_outlined, color: context.inklus.danger),
            onPressed: () => _deleteFolder(folder),
            child: Text(context.l10n.folderDelete, style: TextStyle(color: context.inklus.danger)),
          ),
        ],
        builder: (context, menu, _) => IconButton(
          tooltip: context.l10n.folderOptions,
          icon: const Icon(Icons.more_vert),
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        ),
      );

  Future<void> _duplicateNotebook(NotebookMeta meta) async {
    final copy = await _storage.duplicateNotebook(meta.id);
    final folder = _folderOf(meta.id);
    if (folder != null) await _storage.moveToFolder(copy.id, folder);
    await _reload();
  }

  Future<void> _deleteNotebook(NotebookMeta meta) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.libDeleteTitle),
        content: Text(context.l10n.libDeleteBody(meta.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.libDelete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _storage.deleteNotebook(meta.id);
    await _reload();
  }

  /// Importa un cuaderno `.inklus` o un respaldo completo `.zip` (el tipo se
  /// detecta por el contenido, ver [ImportService]).
  Future<void> _importInklus() async {
    final l10n = context.l10n;
    try {
      final bytes = await ImportService.pickFile();
      if (bytes == null || !mounted) return;
      final result = await runWithLoading(
        context,
        () => ImportService.importBytes(bytes),
      );
      await _reload();
      _snack(result.message(l10n));
    } catch (e) {
      _snack(
        e is FormatException ? userError(l10n, e) : l10n.libImportError('$e'),
      );
    }
  }

  /// [writeNow]: recién creado, se abre directamente su primera nota.
  Future<void> _openNotebookById(String id, {bool writeNow = false}) async {
    final nb = await _storage.loadNotebook(id);
    if (!mounted || nb == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => NoteListScreen(notebook: nb, writeNow: writeNow)),
    );
    // No limpiar _thumbs: la caché versionada se invalida
    // automáticamente si el notebook fue modificado (updatedAt).
    await _reload();
  }

  /// Búsqueda global de contenido; abre la nota en la página encontrada.
  Future<void> _searchInContent() async {
    await showSearchSheet(
      context,
      initialQuery: _searchQuery,
      onOpen: (result, match) async {
        final note = await _storage.loadNote(result.noteId);
        if (note == null || !mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => noteEditor(note, result.notebookId,
                initialPage: match.pageIndex < 0 ? 0 : match.pageIndex),
          ),
        );
        await _reload();
      },
    );
  }

  Future<void> _openTrash() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TrashScreen(storage: _storage)),
    );
    await _reload();
  }

  void _snack(String message) {
    if (!mounted) return;
    showSnack(context, message);
  }

  Future<void> _showSmartFolders() async {
    final metas = _metas;
    if (metas == null || metas.isEmpty) return;
    final folder = await showSmartFoldersSheet(
      context: context,
      metas: metas,
      currentFolder: _activeFolder,
    );
    if (folder != null) {
      setState(() => _activeFolder = folder);
    }
  }

  /// Edita las etiquetas de un cuaderno.
  Future<void> _editTags(NotebookMeta meta) async {
    final allTags = await _storage.allTags();
    if (!mounted) return;
    final result = await showTagEditor(
      context: context,
      currentTags: meta.tags,
      allAvailableTags: allTags,
    );
    if (result != null) {
      await _storage.setNotebookTags(meta.id, result);
      await _reload();
    }
  }

  void _showSortSheet() {
    showModalBottomSheet<_SortBy>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetHeader(icon: Icons.sort, title: context.l10n.libSortTitle),
            _SortOption(
              icon: Icons.access_time,
              label: context.l10n.libSortNewestFirst,
              selected: _sortBy == _SortBy.updatedDesc,
              onTap: () => Navigator.pop(context, _SortBy.updatedDesc),
            ),
            _SortOption(
              icon: Icons.access_time_filled,
              label: context.l10n.libSortOldestFirst,
              selected: _sortBy == _SortBy.updatedAsc,
              onTap: () => Navigator.pop(context, _SortBy.updatedAsc),
            ),
            _SortOption(
              icon: Icons.sort_by_alpha,
              label: context.l10n.libSortTitleAZ,
              selected: _sortBy == _SortBy.titleAsc,
              onTap: () => Navigator.pop(context, _SortBy.titleAsc),
            ),
            _SortOption(
              icon: Icons.sort_by_alpha,
              label: context.l10n.libSortTitleZA,
              selected: _sortBy == _SortBy.titleDesc,
              onTap: () => Navigator.pop(context, _SortBy.titleDesc),
            ),
            const SizedBox(height: Spacing.sm),
          ],
        ),
      ),
    ).then((v) {
      if (v != null) setState(() => _sortBy = v);
    });
  }

  // -------------------------------------------------------------------------
  // UI
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final metas = _metas;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.compact + 240;
    final content = metas == null
        ? const Center(child: CircularProgressIndicator())
        : _MaxWidth(
            child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _buildHeader(metas.length)),
              ..._buildContentSlivers(),
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          ));
    return PopScope(
      // Atrás sale de la carpeta o la sección, no de la app.
      canPop: _folderId == null && _section == _Section.all && _activeFolder == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _go(_Section.all);
      },
      child: Scaffold(
      appBar: wide
          ? null
          : AppBar(title: const _Brand(), actions: [_moreMenu()]),
      drawer: wide
          ? null
          : Drawer(backgroundColor: context.inklus.cover, child: SafeArea(child: _navList(inDrawer: true))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createNotebook,
        icon: const Icon(Icons.add),
        label: Text(context.l10n.createTitle),
      ),
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  SizedBox(width: 248, child: _navList(inDrawer: false)),
                  Expanded(child: GraphPaper(child: content)),
                ],
              )
            : GraphPaper(child: content),
      ),
      ),
    );
  }

  void _go(_Section section, {String? folder}) => setState(() {
        _section = section;
        _folderId = folder;
        _activeFolder = null;
      });

  /// Navegación: secciones, carpetas, papelera y ajustes.
  Widget _navList({required bool inDrawer}) {
    final inklus = context.inklus;
    Widget tile(
      IconData icon,
      String label,
      bool selected,
      VoidCallback onTap, {
      int? count,
      Widget? leading,
    }) => Padding(
      // La sección abierta es un separador de libreta: llega hasta la hoja.
      padding: const EdgeInsets.only(left: Spacing.md, top: Spacing.xxs, bottom: Spacing.xxs),
      child: ListTile(
        leading: leading ?? Icon(icon),
        title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: count == null
            ? null
            : Text('$count',
                style: context.text.labelMedium?.copyWith(color: selected ? inklus.onMarker : inklus.onCover)),
        selected: selected,
        iconColor: inklus.onCover,
        textColor: inklus.onCover,
        selectedColor: inklus.onMarker,
        selectedTileColor: inklus.marker,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(left: Radius.circular(Radii.md)),
        ),
        onTap: () {
          if (inDrawer) Navigator.pop(context);
          onTap();
        },
      ),
    );
    final all = _metas ?? const <NotebookMeta>[];
    // Cada destino admite un cuaderno arrastrado desde la cuadrícula.
    Widget drop(String? folderId, Widget child) => DragTarget<String>(
          onAcceptWithDetails: (d) => _moveTo(d.data, folderId),
          builder: (context, over, _) => DecoratedBox(
            decoration: BoxDecoration(color: over.isEmpty ? null : inklus.onCover.withValues(alpha: 0.2)),
            child: child,
          ),
        );
    return Material(
      color: inklus.cover,
      child: ListView(
      padding: const EdgeInsets.symmetric(vertical: Spacing.lg),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(Spacing.xl, 0, Spacing.lg, Spacing.lg),
          child: _Brand(onCover: true),
        ),
        drop(null, tile(
          Icons.auto_stories_outlined,
          context.l10n.libNavAll,
          _section == _Section.all && _folderId == null,
          () => _go(_Section.all),
          count: all.length,
        )),
        tile(
          Icons.schedule,
          context.l10n.libNavRecent,
          _section == _Section.recent,
          () => _go(_Section.recent),
        ),
        tile(
          Icons.star_outline,
          context.l10n.libNavFavorites,
          _section == _Section.favorites,
          () => _go(_Section.favorites),
          count: all.where((m) => m.favorite).length,
        ),
        Divider(
          height: Spacing.xl,
          indent: Spacing.xl,
          endIndent: Spacing.xl,
          color: inklus.onCover.withValues(alpha: 0.25),
        ),
        for (final f in _folders)
          drop(f.id, tile(
            Icons.folder_outlined,
            f.name,
            _folderId == f.id,
            () => _go(_Section.all, folder: f.id),
            count: f.notebookIds.where((id) => all.any((m) => m.id == id)).length,
            leading: f.sticker == null ? null : Sticker(f.sticker!, size: 28),
          )),
        tile(Icons.create_new_folder_outlined, context.l10n.folderNew, false, _editFolder),
        Divider(
          height: Spacing.xl,
          indent: Spacing.xl,
          endIndent: Spacing.xl,
          color: inklus.onCover.withValues(alpha: 0.25),
        ),
        tile(Icons.storefront_outlined, context.l10n.marketTitle, false, () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const MarketplaceScreen()));
        }),
        Divider(
          height: Spacing.xl,
          indent: Spacing.xl,
          endIndent: Spacing.xl,
          color: inklus.onCover.withValues(alpha: 0.25),
        ),
        tile(
          Icons.file_download_outlined,
          context.l10n.libImport,
          false,
          _importInklus,
        ),
        tile(Icons.move_down_outlined, context.l10n.migrateTitle, false, () async {
          await Navigator.of(context).push(
            MaterialPageRoute<bool>(builder: (_) => MigrateScreen(storage: _storage)),
          );
          await _reload();
        }),
        tile(Icons.delete_outline, context.l10n.libTrash, false, _openTrash),
        tile(
          Icons.settings_outlined,
          context.l10n.settingsTitle,
          false,
          _openSettings,
        ),
      ],
      ),
    );
  }

  /// Menú ⋮ (solo en pantallas estrechas; en tablet todo está en el lateral).
  Widget _moreMenu() => MenuAnchor(
    menuChildren: [
      MenuItemButton(
        leadingIcon: Icon(context.isDark ? Icons.light_mode : Icons.dark_mode),
        onPressed: () =>
            (widget.onToggleTheme ??
            () => ThemeModeController.toggle(context))(),
        child: Text(
          context.isDark ? context.l10n.libLightMode : context.l10n.libDarkMode,
        ),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.settings_outlined),
        onPressed: _openSettings,
        child: Text(context.l10n.settingsTitle),
      ),
    ],
    builder: (context, menu, _) => IconButton(
      tooltip: context.l10n.libMoreOptions,
      icon: const Icon(Icons.more_vert),
      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
    ),
  );

  String get _sectionTitle =>
      _activeFolder?.displayName(context.l10n) ??
      switch (_section) {
        _Section.all => _folder?.name ?? context.l10n.libMyNotebooks,
        _Section.recent => context.l10n.libNavRecent,
        _Section.favorites => context.l10n.libNavFavorites,
      };

  /// Título, búsqueda y controles de orden/vista.
  Widget _buildHeader(int total) {
    final shown = _filteredMetas.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.xl,
        Spacing.xl,
        Spacing.xl,
        Spacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (_folder != null)
                IconButton(
                  tooltip: context.l10n.libMyNotebooks,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => _go(_Section.all),
                ),
              Expanded(
                child: Align(alignment: Alignment.centerLeft, child: HandTitle(_sectionTitle)),
              ),
              if (_folder case final folder?) _folderMenu(folder),
            ],
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            _section == _Section.all && _activeFolder == null && _searchQuery.isEmpty
                ? context.l10n.libCountAll(_folder == null ? total : shown)
                : context.l10n.libCountOf(shown, total),
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Spacing.lg),
          SearchBar(
            hintText: context.l10n.libSearchHint,
            leading: const Icon(Icons.search),
            elevation: const WidgetStatePropertyAll(0),
            backgroundColor: WidgetStatePropertyAll(
              context.colors.surfaceContainerHigh,
            ),
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: Spacing.lg),
            ),
            onChanged: (v) => setState(() => _searchQuery = v),
            trailing: [
              Tooltip(
                message: context.l10n.libSearchInNotes,
                child: TextButton.icon(
                  icon: const Icon(Icons.manage_search),
                  label: Text(context.l10n.libSearchContent),
                  onPressed: _searchInContent,
                ),
              ),
            ],
          ),
          const SizedBox(height: Spacing.md),
          Row(
            children: [
              Expanded(child: Wrap(spacing: Spacing.sm, runSpacing: Spacing.xs, children: [
              ActionChip(
                avatar: const Icon(Icons.sort, size: 18),
                label: Text(switch (_sortBy) {
                  _SortBy.updatedDesc => context.l10n.libSortNewest,
                  _SortBy.updatedAsc => context.l10n.libSortOldest,
                  _SortBy.titleAsc => context.l10n.libSortNameAZ,
                  _SortBy.titleDesc => context.l10n.libSortNameZA,
                }),
                onPressed: _showSortSheet,
              ),
              if (_activeFolder case final filter?)
                InputChip(
                  selected: true,
                  showCheckmark: false,
                  label: Text(filter.displayName(context.l10n)),
                  onPressed: _showSmartFolders,
                  onDeleted: () => setState(() => _activeFolder = null),
                  deleteButtonTooltipMessage: context.l10n.libClearFilter,
                )
              else if (total > 0)
                ActionChip(
                  avatar: const Icon(Icons.filter_list, size: 18),
                  label: Text(context.l10n.libFilter),
                  onPressed: _showSmartFolders,
                ),
              ])),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: false,
                    icon: const Icon(Icons.grid_view),
                    tooltip: context.l10n.libGrid,
                  ),
                  ButtonSegment(
                    value: true,
                    icon: const Icon(Icons.view_list),
                    tooltip: context.l10n.libList,
                  ),
                ],
                selected: {_listView},
                onSelectionChanged: (v) => _setListView(v.first),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildContentSlivers() {
    final metas = _filteredMetas;
    final query = _searchQuery.toLowerCase();
    final folders = [
      if (query.isNotEmpty || (_section == _Section.all && _folderId == null && _activeFolder == null))
        for (final f in _folders)
          if (f.name.toLowerCase().contains(query)) f,
    ];
    if (metas.isEmpty && folders.isEmpty) {
      return [
        SliverFillRemaining(hasScrollBody: false, child: _buildEmptyState()),
      ];
    }
    final text = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    final known = {for (final m in _metas!) m.id};
    return [
      if (folders.isNotEmpty) ...[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Spacing.xl, Spacing.md, Spacing.xl, Spacing.sm),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 190,
              mainAxisExtent: 124 + 48 * text,
              crossAxisSpacing: Spacing.xl,
              mainAxisSpacing: Spacing.lg,
            ),
            itemCount: folders.length,
            itemBuilder: (_, i) {
              final f = folders[i];
              return _FolderTile(
                folder: f,
                count: f.notebookIds.where(known.contains).length,
                onTap: () => _go(_Section.all, folder: f.id),
                onDrop: (id) => _moveTo(id, f.id),
                menu: _folderMenu(f),
              );
            },
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Spacing.xl, Spacing.md, Spacing.xl, 0),
          sliver: SliverToBoxAdapter(
            child: Text(
              metas.isEmpty && query.isEmpty ? context.l10n.folderAllFiled : context.l10n.libNotebooks,
              style: context.text.titleMedium,
            ),
          ),
        ),
      ],
      ..._notebookSlivers(metas, text),
    ];
  }

  List<Widget> _notebookSlivers(List<NotebookMeta> metas, double text) {
    Widget card(NotebookMeta meta) => _NotebookCard(
      meta: meta,
      compact: _listView,
      onTap: () => _openNotebook(meta),
      onEdit: () => _editNotebook(meta),
      onMove: () => _chooseFolder(meta),
      onDuplicate: () => _duplicateNotebook(meta),
      onDelete: () => _deleteNotebook(meta),
      onEditTags: () => _editTags(meta),
      onToggleFavorite: () => _toggleFavorite(meta),
      onToggleSync: () => _toggleSync(meta),
    );
    if (_listView) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
          sliver: SliverList.separated(
            itemCount: metas.length,
            separatorBuilder: (_, _) => const SizedBox(height: Spacing.xs),
            itemBuilder: (_, i) => card(metas[i]),
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.all(Spacing.xl),
        sliver: SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            // Portada (~220) + bloque de texto, que crece con textScaler.
            mainAxisExtent: 220 + 80 * text,
            crossAxisSpacing: Spacing.xl,
            mainAxisSpacing: Spacing.xl,
          ),
          itemCount: metas.length,
          itemBuilder: (_, i) => card(metas[i]),
        ),
      ),
    ];
  }

  Widget _buildEmptyState() {
    final l = context.l10n;
    final searching = _searchQuery.isNotEmpty || _activeFolder != null;
    if (searching) {
      return EmptyState(sticker: 'search', title: l.libNoResults, message: l.libNoResultsHint);
    }
    final folder = _folder;
    return EmptyState(
      sticker: folder?.sticker ?? (_section == _Section.favorites ? 'diamond' : 'library'),
      title: folder == null ? l.libEmptyTitle : l.folderEmptyTitle,
      message: folder == null ? l.libEmptyHint : l.folderEmptyHint,
      actions: [
        FilledButton.icon(
          onPressed: _createNotebook,
          icon: const Icon(Icons.add),
          label: Text(l.createAction),
        ),
        if (folder == null)
          OutlinedButton.icon(
            onPressed: _importInklus,
            icon: const Icon(Icons.file_download_outlined, size: 18),
            label: Text(l.libImport),
          ),
      ],
    );
  }
}

/// Carpeta de la biblioteca: se abre al tocarla y recibe los cuadernos que se
/// arrastren encima.
class _FolderTile extends StatelessWidget {
  const _FolderTile({required this.folder, required this.count, required this.onTap, required this.onDrop, required this.menu});

  final Folder folder;
  final int count;
  final VoidCallback onTap;
  final ValueChanged<String> onDrop;
  final Widget menu;

  @override
  Widget build(BuildContext context) => DragTarget<String>(
        onAcceptWithDetails: (d) => onDrop(d.data),
        builder: (context, over, _) => Semantics(
          button: true,
          label: '${folder.name}, ${context.l10n.folderCount(count)}',
          child: PressableScale(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: FolderShape(
                    color: folder.colorValue == null ? null : Color(folder.colorValue!),
                    sticker: folder.sticker,
                    filled: count > 0,
                    open: over.isNotEmpty,
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: ExcludeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(folder.name,
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.titleSmall),
                            Text(context.l10n.folderCount(count), style: context.text.bodySmall),
                          ],
                        ),
                      ),
                    ),
                    SizedBox.square(dimension: Sizes.minTouch, child: menu),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}

/// Criterios de ordenación.
enum _SortBy { updatedDesc, updatedAsc, titleAsc, titleDesc }

/// Secciones de la navegación lateral.
enum _Section { all, recent, favorites }

/// Logo + nombre de la app.
class _Brand extends StatelessWidget {
  const _Brand({this.onCover = false});

  final bool onCover;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const InklusLogo(size: 32),
      const SizedBox(width: Spacing.md),
      Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Inklus',
            style: context.text.headlineSmall
                ?.copyWith(color: onCover ? context.inklus.onCover : null),
          ),
        ),
      ),
    ],
  );
}

/// Tarjeta de un cuaderno. En cuadrícula: portada grande + título, fecha,
/// etiquetas y estrella de favorito. En lista ([compact]): fila compacta.
class _NotebookCard extends StatelessWidget {
  const _NotebookCard({
    required this.meta,
    required this.compact,
    required this.onTap,
    required this.onEdit,
    required this.onMove,
    required this.onDuplicate,
    required this.onDelete,
    required this.onEditTags,
    required this.onToggleFavorite,
    required this.onToggleSync,
  });

  final NotebookMeta meta;
  final bool compact;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onMove;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;
  final VoidCallback onEditTags;
  final VoidCallback onToggleFavorite;
  final VoidCallback onToggleSync;

  Widget _menu(BuildContext context) => MenuAnchor(
    menuChildren: [
      MenuItemButton(
        leadingIcon: Icon(meta.favorite ? Icons.star : Icons.star_outline),
        onPressed: onToggleFavorite,
        child: Text(
          meta.favorite ? context.l10n.libUnfavorite : context.l10n.libFavorite,
        ),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.edit_outlined),
        onPressed: onEdit,
        child: Text(context.l10n.libEditNotebook),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.drive_file_move_outlined),
        onPressed: onMove,
        child: Text(context.l10n.folderMove),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.copy_outlined),
        onPressed: onDuplicate,
        child: Text(context.l10n.libDuplicate),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.label_outline),
        onPressed: onEditTags,
        child: Text(context.l10n.libTags),
      ),
      MenuItemButton(
        leadingIcon: Icon(
          meta.isSyncEnabled
              ? Icons.cloud_done_outlined
              : Icons.cloud_off_outlined,
        ),
        onPressed: onToggleSync,
        child: Text(
          meta.isSyncEnabled
              ? context.l10n.libSyncOff
              : context.l10n.driveSyncMenu,
        ),
      ),
      const Divider(),
      MenuItemButton(
        leadingIcon: Icon(Icons.delete_outline, color: context.inklus.danger),
        onPressed: onDelete,
        child: Text(
          context.l10n.libMoveToTrash,
          style: TextStyle(color: context.inklus.danger),
        ),
      ),
    ],
    builder: (context, menu, _) => IconButton(
      tooltip: context.l10n.libNotebookOptions,
      icon: const Icon(Icons.more_vert),
      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
    ),
  );

  Widget _cover(BuildContext context, [BorderRadius radius = Radii.mdAll]) =>
      NotebookCover(
        radius: radius,
        color: meta.colorValue != null ? Color(meta.colorValue!) : null,
        title: displayTitle(context.l10n, meta.title),
        style: meta.coverStyle,
        imagePath: meta.coverImagePath,
        sticker: meta.sticker,
      );

  /// Mantener pulsado levanta el cuaderno para dejarlo en una carpeta.
  Widget _draggable(BuildContext context, Widget child) => LongPressDraggable<String>(
        data: meta.id,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: FractionalTranslation(
          translation: const Offset(-0.5, -0.5),
          child: Transform.rotate(
            angle: -0.06,
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                width: 108,
                height: 140,
                decoration: BoxDecoration(borderRadius: Radii.mdAll, boxShadow: context.shadowRaised),
                child: _cover(context),
              ),
            ),
          ),
        ),
        childWhenDragging: Opacity(opacity: 0.35, child: child),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final subtitle = date_util.relativeTime(context.l10n, meta.updatedAt);
    if (compact) {
      return _draggable(context, Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: Spacing.md,
            vertical: Spacing.xs,
          ),
          leading: ClipRRect(
            borderRadius: Radii.smAll,
            child: SizedBox(
              width: 40,
              height: 52,
              child: _cover(context, Radii.smAll),
            ),
          ),
          title: Text(
            displayTitle(context.l10n, meta.title),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text([subtitle, ...meta.tags.take(3)].join(' · ')),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (meta.favorite)
                Icon(Icons.star, color: context.inklus.warning),
              _SyncIcon(notebookId: meta.id, syncEnabled: meta.isSyncEnabled),
              _menu(context),
            ],
          ),
        ),
      ));
    }
    return _draggable(context, Semantics(
      button: true,
      label: context.l10n.libNotebookSemantics(meta.title, subtitle),
      child: PressableScale(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Portada con sombra suave, como un cuaderno físico.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: Radii.mdAll,
                      boxShadow: context.shadowSoft,
                    ),
                    child: ClipRRect(
                      borderRadius: Radii.mdAll,
                      child: _cover(context),
                    ),
                  ),
                  if (meta.favorite)
                    Positioned(
                      top: Spacing.sm,
                      left: Spacing.sm,
                      child: Icon(
                        Icons.star,
                        color: context.inklus.warning,
                        shadows: const [
                          Shadow(color: Colors.black38, blurRadius: 4),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Spacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    displayTitle(context.l10n, meta.title),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleSmall,
                  ),
                ),
                _SyncIcon(notebookId: meta.id, syncEnabled: meta.isSyncEnabled),
                SizedBox(
                  width: Sizes.minTouch,
                  height: Sizes.minTouch,
                  child: _menu(context),
                ),
              ],
            ),
            Text(subtitle, style: context.text.bodySmall),
            if (meta.tags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: Spacing.xs),
                child: Text(
                  meta.tags.take(3).map((t) => '#$t').join('  '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelSmall?.copyWith(
                    color: context.colors.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    ));
  }
}

/// Icono que muestra el estado de sincronización de un cuaderno.
/// Se auto-suscribe a DriveSyncService para actualizarse solo cuando
/// cambia el estado de ESTE cuaderno, sin reconstruir toda la grilla.
class _SyncIcon extends StatelessWidget {
  final String notebookId;
  final bool syncEnabled;
  const _SyncIcon({required this.notebookId, required this.syncEnabled});

  @override
  Widget build(BuildContext context) {
    if (!syncEnabled) {
      return Icon(Icons.cloud_off, size: 16, color: context.colors.outline);
    }
    return ListenableBuilder(
      listenable: DriveSyncService.instance,
      builder: (context, _) {
        final status = DriveSyncService.instance.statusFor(notebookId);
        return _buildIcon(context, status);
      },
    );
  }

  Widget _buildIcon(BuildContext context, SyncStatus status) {
    switch (status) {
      case SyncStatus.synced:
        return Icon(Icons.cloud_done, size: 16, color: context.colors.primary);
      case SyncStatus.syncing:
        return const SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 1.5),
        );
      case SyncStatus.error:
        return Icon(Icons.sync_problem, size: 16, color: context.inklus.danger);
      case SyncStatus.disabled:
        return Icon(Icons.cloud_off, size: 16, color: context.colors.outline);
      case SyncStatus.pending:
        return Icon(
          Icons.cloud_upload_outlined,
          size: 16,
          color: context.colors.onSurfaceVariant,
        );
    }
  }
}

/// Opción de ordenación en el bottom sheet.
class _SortOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SortOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        icon,
        color: selected
            ? context.colors.primary
            : context.colors.onSurfaceVariant,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          color: selected ? context.colors.primary : null,
        ),
      ),
      trailing: selected
          ? Icon(Icons.check, color: context.colors.primary, size: 20)
          : null,
      onTap: onTap,
    );
  }
}

/// Limita el ancho del contenido en pantallas muy anchas (la rejilla de
/// cuadernos no se estira indefinidamente) y lo centra.
class _MaxWidth extends StatelessWidget {
  const _MaxWidth({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Sizes.contentMaxWidth),
          child: child,
        ),
      );
}
