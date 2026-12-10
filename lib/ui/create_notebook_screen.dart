// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:io';
import 'dart:math' show min;

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../constants.dart';
import '../l10n/l10n.dart';
import '../models/folder.dart';
import '../models/note.dart';
import '../models/template.dart';
import '../services/image_service.dart';
import '../services/storage_service.dart';
import '../services/study_modules.dart';
import 'study/open_note.dart' show noteKindLabel;
import 'theme/inklus_colors.dart';
import 'theme/tokens.dart';
import 'widgets/dialogs.dart';
import 'widgets/folders.dart';
import 'widgets/hand_drawn.dart';
import 'widgets/notebook_covers.dart';
import 'widgets/paper_picker.dart';
import 'widgets/pdf_pages.dart';
import 'widgets/stickers.dart';

/// Lo elegido en [CreateNotebookScreen].
class CreateNotebookResult {
  const CreateNotebookResult({
    required this.name,
    required this.template,
    required this.coverStyle,
    this.kind = NoteKind.ink,
    this.coverColorValue,
    this.coverImagePath,
    this.sticker,
    this.folderId,
    this.backgrounds = const [],
  });

  final String name;
  final PageTemplate template;
  final CoverStyle coverStyle;

  /// Tipo de la primera nota.
  final NoteKind kind;
  final int? coverColorValue;
  final String? coverImagePath;
  final String? sticker;
  final String? folderId;

  /// Páginas de fondo (PDF o imágenes) para crear el cuaderno ya con ellas.
  final List<({String path, int width, int height})> backgrounds;
}

/// Con qué empieza el cuaderno.
enum _Start {
  ink('pencil', NoteKind.ink),
  document('document', NoteKind.document),
  sheet('sheet', NoteKind.sheet),
  math('calculator', NoteKind.math),
  pdf('notepad', NoteKind.ink),
  images('pictures', NoteKind.ink);

  const _Start(this.sticker, this.kind);
  final String sticker;
  final NoteKind kind;
}

/// Crear un cuaderno (o editar nombre y portada de [editing]) en una sola
/// pantalla: todo a la vista, con valores listos para pulsar «Crear» sin
/// tocar nada y la vista previa siempre al lado.
class CreateNotebookScreen extends StatefulWidget {
  const CreateNotebookScreen({
    super.key,
    required this.notebookCount,
    this.folders = const [],
    this.folderId,
    this.editing,
    this.onFolderCreated,
  });

  final int notebookCount;
  final List<Folder> folders;

  /// Carpeta abierta al pulsar «Nuevo cuaderno»: ya viene elegida.
  final String? folderId;
  final NotebookMeta? editing;

  /// Guarda una carpeta creada desde aquí.
  final Future<void> Function(Folder folder)? onFolderCreated;

  @override
  State<CreateNotebookScreen> createState() => _CreateNotebookScreenState();
}

class _CreateNotebookScreenState extends State<CreateNotebookScreen> {
  final _name = TextEditingController();
  late final List<Folder> _folders = [...widget.folders];
  late String? _folderId = widget.folderId;

  late CoverStyle _coverStyle = CoverStyle.values.asNameMap()[widget.editing?.coverStyle] ?? CoverStyle.simple;
  late int? _color = widget.editing == null
      // Cada cuaderno nuevo sale de un color distinto: se reconocen de un vistazo.
      ? kCoverColors[1 + widget.notebookCount % (kCoverColors.length - 1)].$2
      : widget.editing!.colorValue;
  late String? _coverImage = widget.editing?.coverImagePath;
  late String? _sticker = widget.editing?.sticker;

  _Start _start = _Start.ink;
  TemplateType _paper = TemplateType.ruled;
  bool _infinite = true;
  List<({String path, int width, int height})> _backgrounds = [];
  String _fileName = '';

  bool get _editing => widget.editing != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_name.text.isEmpty) {
      final editing = widget.editing;
      _name.text = editing == null
          ? context.l10n.createDefaultName(widget.notebookCount)
          : displayTitle(context.l10n, editing.title);
      // Seleccionado: al tocar el campo se escribe encima, sin borrar antes.
      _name.selection = TextSelection(baseOffset: 0, extentOffset: _name.text.length);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickCoverImage() async {
    final file = await FilePicker.pickFile(type: FileType.image);
    if (file?.path == null || !mounted) return;
    try {
      // Copia propia: la del selector está en la caché y Android la borra.
      final local = await ImageService().importToApp(file!.path!);
      if (mounted) {
        setState(() {
          _coverStyle = CoverStyle.custom;
          _coverImage = local;
        });
      }
    } catch (e) {
      if (mounted) showSnack(context, context.l10n.edInsertImageFailed('$e'));
    }
  }

  Future<void> _choose(_Start start) async {
    if (start != _Start.pdf && start != _Start.images) {
      setState(() {
        _start = start;
        _backgrounds = [];
      });
      return;
    }
    final picked = start == _Start.pdf ? await pickPdfPages(context) : await _pickImages();
    if (picked == null || picked.pages.isEmpty || !mounted) return;
    final dot = picked.name.lastIndexOf('.');
    setState(() {
      // El nombre del archivo, si el usuario no ha escrito otro.
      if (_name.text.trim() == context.l10n.createDefaultName(widget.notebookCount)) {
        _name.text = dot > 0 ? picked.name.substring(0, dot) : picked.name;
      }
      _start = start;
      _backgrounds = picked.pages;
      _fileName = picked.name;
    });
  }

  Future<({List<({String path, int width, int height})> pages, String name})?> _pickImages() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty || !mounted) return null;
    final service = ImageService();
    try {
      final pages = await runWithLoading(context, () async {
        final list = <({String path, int width, int height})>[];
        for (final f in files) {
          if (f.path == null) continue;
          final local = await service.importToApp(f.path!);
          final img = await service.decode(local);
          list.add((path: local, width: img.width, height: img.height));
          img.dispose();
        }
        return list;
      });
      return (pages: pages, name: files.first.name);
    } catch (e) {
      if (mounted) showSnack(context, context.l10n.edInsertImageFailed('$e'));
      return null;
    }
  }

  void _done() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(
      context,
      CreateNotebookResult(
        name: name,
        kind: _start.kind,
        template: paperTemplate(_paper, infinite: _infinite),
        coverStyle: _coverStyle,
        coverColorValue: _color,
        coverImagePath: _coverStyle == CoverStyle.custom ? _coverImage : null,
        sticker: _sticker,
        folderId: _folderId,
        backgrounds: _backgrounds,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final l = context.l10n;
    final preview = ListenableBuilder(listenable: _name, builder: (context, _) => _preview(wide ? 212 : 128));
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l.commonClose,
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: HandTitle(_editing ? l.libEditNotebook : l.createTitle),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              SizedBox(
                width: 340,
                child: GraphPaper(child: Center(child: SingleChildScrollView(child: preview))),
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Spacing.xl, Spacing.md, Spacing.xl, Spacing.xxl),
                children: [
                  if (!wide) Center(child: preview),
                  for (final section in [
                    _nameField(),
                    if (!_editing) ...[
                      _section(l.createWhat, _starts()),
                      if (_start == _Start.ink) _section(l.createPaper, _papers()),
                    ],
                    _section(l.createCover, _cover()),
                    _section(l.createSticker, StickerPicker(selected: _sticker, onSelect: (s) => setState(() => _sticker = s))),
                  ])
                    Align(
                      alignment: Alignment.topLeft,
                      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: section),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      // Siempre a mano: no hay que bajar hasta el final para crear.
      bottomNavigationBar: Material(
        color: context.colors.surfaceContainer,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.xl, vertical: Spacing.md),
            child: Align(
              alignment: Alignment.centerRight,
              heightFactor: 1,
              child: ListenableBuilder(
                listenable: _name,
                builder: (context, _) => FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(200, 52)),
                  onPressed: _name.text.trim().isEmpty ? null : _done,
                  icon: Icon(_editing ? Icons.check : Icons.auto_stories_outlined),
                  label: Text(_editing ? l.commonSave : l.createAction),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// El cuaderno, con su primera hoja asomando por detrás.
  Widget _preview(double width) {
    final height = width * 1.36;
    Widget paper;
    if (_backgrounds.isNotEmpty) {
      paper = Image.file(File(_backgrounds.first.path), fit: BoxFit.cover, alignment: Alignment.topCenter);
    } else if (_start == _Start.ink) {
      paper = PaperPreview(_paper);
    } else {
      paper = ColoredBox(
        color: context.inklus.paper,
        child: Align(alignment: const Alignment(0.9, 0.9), child: Sticker(_start.sticker, size: width * 0.3)),
      );
    }
    return ExcludeSemantics(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: width * 0.14),
        child: SizedBox(
          width: width * 1.3,
          height: height * 1.04,
          child: Stack(
            children: [
              if (!_editing)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Transform.rotate(
                    angle: 0.07,
                    child: Container(
                      width: width * 0.94,
                      height: height * 0.94,
                      decoration: BoxDecoration(boxShadow: context.shadowSoft),
                      child: paper,
                    ),
                  ),
                ),
              Positioned(
                left: _editing ? width * 0.15 : 0,
                bottom: 0,
                child: Transform.rotate(
                  angle: -0.03,
                  child: Container(
                    width: width,
                    height: height,
                    decoration: BoxDecoration(borderRadius: Radii.mdAll, boxShadow: context.shadowRaised),
                    child: NotebookCover(
                      title: _name.text.trim(),
                      color: _color == null ? null : Color(_color!),
                      style: _coverStyle.name,
                      imagePath: _coverImage,
                      sticker: _sticker,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, Widget child) => Padding(
        padding: const EdgeInsets.only(top: Spacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: context.text.titleMedium),
            const SizedBox(height: Spacing.md),
            child,
          ],
        ),
      );

  Widget _nameField() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: Spacing.sm),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: context.l10n.createName, hintText: context.l10n.createNameHint),
            onSubmitted: (_) => _done(),
          ),
          const SizedBox(height: Spacing.md),
          FolderPicker(
            folders: _folders,
            selected: _folderId,
            onSelect: (id) => setState(() => _folderId = id),
            onCreate: (f) async {
              await widget.onFolderCreated?.call(f);
              if (mounted) {
                setState(() {
                  _folders.add(f);
                  _folderId = f.id;
                });
              }
            },
          ),
        ],
      );

  Widget _starts() {
    final l = context.l10n;
    final kinds = StudyModules.creatableKinds;
    (String, String) text(_Start s) => switch (s) {
          _Start.ink => (noteKindLabel(l, s.kind), l.kindInkHint),
          _Start.document => (noteKindLabel(l, s.kind), l.kindDocumentHint),
          _Start.sheet => (noteKindLabel(l, s.kind), l.kindSheetHint),
          _Start.math => (noteKindLabel(l, s.kind), l.kindMathHint),
          _Start.pdf => (l.createFromPdf, _start == s ? _fileLine : l.createPdfHint),
          _Start.images => (l.createFromImages, _start == s ? _fileLine : l.createImagesHint),
        };
    return LayoutBuilder(builder: (context, box) {
      final columns = (box.maxWidth / 230).floor().clamp(1, 3);
      final width = (box.maxWidth - Spacing.md * (columns - 1)) / columns;
      return Wrap(
        spacing: Spacing.md,
        runSpacing: Spacing.md,
        children: [
          for (final s in _Start.values)
            if (kinds.contains(s.kind))
              SizedBox(
                width: width,
                child: _StartCard(
                  sticker: s.sticker,
                  title: text(s).$1,
                  subtitle: text(s).$2,
                  selected: s == _start,
                  onTap: () => _choose(s),
                ),
              ),
        ],
      );
    });
  }

  String get _fileLine => '$_fileName (${context.l10n.createFromFilePages(_backgrounds.length)})';

  Widget _papers() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PaperPicker(selected: _paper, onSelect: (t) => setState(() => _paper = t)),
          if (PageTemplate.supportsInfiniteToggle(_paper))
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.l10n.createInfinite),
              subtitle: Text(_infinite ? context.l10n.createInfiniteOn : context.l10n.createInfiniteOff),
              value: _infinite,
              onChanged: (v) => setState(() => _infinite = v),
            ),
        ],
      );

  Widget _cover() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CoverColorPicker(selected: _color, onSelect: (c) => setState(() => _color = c)),
          const SizedBox(height: Spacing.md),
          Wrap(
            spacing: Spacing.md,
            runSpacing: Spacing.md,
            children: [
              for (final style in kPaintedCoverStyles)
                PickTile(
                  label: coverStyleName(context.l10n, style),
                  selected: style == _coverStyle,
                  onTap: () => setState(() => _coverStyle = style),
                  child: CustomPaint(
                    painter: NotebookCoverPainter(
                      style: style,
                      color: _color == null ? context.colors.primary : Color(_color!),
                      isDark: context.isDark,
                    ),
                  ),
                ),
              PickTile(
                label: _coverImage == null ? context.l10n.createYourImage : context.l10n.createChangeImage,
                selected: _coverStyle == CoverStyle.custom && _coverImage != null,
                onTap: _pickCoverImage,
                child: _coverImage == null
                    ? ColoredBox(
                        color: context.colors.surfaceContainerHighest,
                        child: const Center(child: Sticker('pictures', size: 56)),
                      )
                    : Image.file(
                        File(_coverImage!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Center(child: Sticker('pictures', size: 56)),
                      ),
              ),
            ],
          ),
        ],
      );
}

class _StartCard extends StatelessWidget {
  const _StartCard({
    required this.sticker,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String sticker;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = selected ? context.inklus.onMarker : context.colors.onSurface;
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? context.inklus.marker : context.colors.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.lgAll,
          side: BorderSide(color: selected ? context.inklus.onMarker : context.colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 76),
            child: Padding(
              padding: const EdgeInsets.all(Spacing.md),
              child: Row(
                children: [
                  Sticker(sticker, size: min(48, MediaQuery.sizeOf(context).width * 0.12)),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(title, style: context.text.titleSmall?.copyWith(color: ink)),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodySmall?.copyWith(color: ink),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
