// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../models/book_body.dart';
import '../../../models/note.dart';
import '../../../models/text_item.dart' show TextRun;
import '../../../services/study/epub.dart';
import '../../theme/inklus_colors.dart';
import '../../theme/tokens.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/notebook_covers.dart' show displayTitle;
import '../study_session.dart';

const kHighlightColors = [0xFFFFE066, 0xFF8CE99A, 0xFF74C0FC, 0xFFFFA8A8, 0xFFD0BFFF];

/// Lector de EPUB: un capítulo por pantalla con desplazamiento vertical,
/// índice, búsqueda, subrayados con color y nota, marcadores y ajustes de
/// lectura (tamaño, interlineado, fuente y tema). Recuerda dónde se quedó.
class BookReaderScreen extends StatefulWidget {
  const BookReaderScreen({super.key, required this.note, required this.notebookId});

  final Note note;
  final String notebookId;

  @override
  State<BookReaderScreen> createState() => _BookReaderScreenState();
}

class _BookReaderScreenState extends State<BookReaderScreen> {
  late final BookBody _body = BookBody.fromJson(widget.note.body);
  late final StudyNoteSession _session;
  EpubBook? _book;
  Object? _error;

  final _scroll = ScrollController();
  List<GlobalKey> _keys = [];

  /// Selección actual (bloque, rango) para subrayar.
  (int, TextSelection)? _selection;

  AppLocalizations get _l10n => context.l10n;

  @override
  void initState() {
    super.initState();
    _session = StudyNoteSession(widget.note, widget.notebookId)
      ..beforeSave = () {
        widget.note.body = _body.toJson();
      };
    _scroll.addListener(_trackProgress);
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final book = await EpubReader.parse(await File(_body.file).readAsBytes());
      if (!mounted) return;
      setState(() => _book = book);
      _openChapter(_body.chapter.clamp(0, book.chapters.length - 1), offset: _body.offset);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    unawaited(_session.close());
    _scroll.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- navegación

  void _openChapter(int i, {double offset = 0, int? block}) {
    final book = _book!;
    setState(() {
      _body.chapter = i;
      _keys = List.generate(book.chapters[i].blocks.length, (_) => GlobalKey());
      _selection = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      if (block != null && block < _keys.length && _keys[block].currentContext != null) {
        Scrollable.ensureVisible(_keys[block].currentContext!, alignment: 0.2);
      } else {
        _scroll.jumpTo(offset * _scroll.position.maxScrollExtent);
      }
    });
    _session.changed();
  }

  void _trackProgress() {
    final book = _book;
    if (book == null || !_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    final o = max <= 0 ? 0.0 : (_scroll.offset / max).clamp(0.0, 1.0);
    final p = (_body.chapter + o) / book.chapters.length;
    if ((o - _body.offset).abs() > 0.01) {
      _body
        ..offset = o
        ..progress = p;
      _session.changed();
      setState(() {});
    }
  }

  // ---------------------------------------------------------------- subrayados

  void _highlight(int color) {
    final s = _selection;
    if (s == null || s.$2.isCollapsed) return;
    final (block, sel) = s;
    final text = _book!.chapters[_body.chapter].blocks[block].text;
    setState(() {
      _body.highlights.add(BookHighlight(
        chapter: _body.chapter,
        block: block,
        start: sel.start,
        end: sel.end,
        text: text.substring(sel.start, sel.end),
        color: color,
      ));
      _selection = null;
    });
    _session.changed();
  }

  Future<void> _editHighlight(BookHighlight h) async {
    final l = _l10n;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, Spacing.lg),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('“${h.text}”', maxLines: 4, overflow: TextOverflow.ellipsis, style: context.text.bodyLarge),
            if (h.note.isNotEmpty) ...[
              const SizedBox(height: Spacing.sm),
              Text(h.note, style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
            ],
            const SizedBox(height: Spacing.md),
            Row(children: [
              for (final c in kHighlightColors)
                Padding(
                  padding: const EdgeInsets.only(right: Spacing.sm),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.pop(context, 'c$c'),
                    child: Container(
                      width: Sizes.minTouch,
                      height: Sizes.minTouch,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: c == h.color ? Border.all(color: context.colors.onSurface, width: 2) : null,
                      ),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: Spacing.sm),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.sticky_note_2_outlined),
              title: Text(h.note.isEmpty ? l.bookAddNote : l.bookEditNote),
              onTap: () => Navigator.pop(context, 'note'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.copy),
              title: Text(l.sheetCopyAction),
              onTap: () => Navigator.pop(context, 'copy'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.delete_outline),
              title: Text(l.bookRemoveHighlight),
              onTap: () => Navigator.pop(context, 'del'),
            ),
          ]),
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action.startsWith('c')) {
      h.color = int.parse(action.substring(1));
    } else if (action == 'note') {
      final n = await showTextPrompt(context, title: l.bookNoteTitle, initialValue: h.note, multiline: true);
      if (n == null) return;
      h.note = n.trim();
    } else if (action == 'copy') {
      await Clipboard.setData(ClipboardData(text: h.text));
      return;
    } else if (action == 'del') {
      _body.highlights.remove(h);
    }
    setState(() {});
    _session.changed();
  }

  // ---------------------------------------------------------------- hojas

  void _toc() {
    final book = _book!;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (context, scroll) => ListView.builder(
          controller: scroll,
          itemCount: book.chapters.length,
          itemBuilder: (context, i) {
            final title = book.chapters[i].title;
            return ListTile(
              selected: i == _body.chapter,
              leading: Text('${i + 1}', style: context.text.labelLarge),
              title: Text(title.isEmpty ? context.l10n.bookChapterN(i + 1) : title, maxLines: 2),
              onTap: () {
                Navigator.pop(context);
                _openChapter(i);
              },
            );
          },
        ),
      ),
    );
  }

  void _notesSheet() {
    final book = _book!;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (context, scroll) {
          final l = context.l10n;
          final items = [..._body.highlights]..sort((a, b) =>
              a.chapter != b.chapter ? a.chapter.compareTo(b.chapter) : a.block.compareTo(b.block));
          if (items.isEmpty && _body.bookmarks.isEmpty) {
            return Center(child: Text(l.bookNoNotes, textAlign: TextAlign.center));
          }
          return ListView(controller: scroll, children: [
            for (final b in _body.bookmarks)
              ListTile(
                leading: const Icon(Icons.bookmark),
                title: Text(b.label.isEmpty ? _chapterTitle(book, b.chapter) : b.label),
                subtitle: Text('${(b.offset * 100).round()}%'),
                onTap: () {
                  Navigator.pop(context);
                  _openChapter(b.chapter, offset: b.offset);
                },
              ),
            for (final h in items)
              ListTile(
                leading: Container(width: 8, height: 40, color: Color(h.color)),
                title: Text(h.text, maxLines: 3, overflow: TextOverflow.ellipsis),
                subtitle: Text([_chapterTitle(book, h.chapter), if (h.note.isNotEmpty) h.note].join(' · '),
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                onTap: () {
                  Navigator.pop(context);
                  _openChapter(h.chapter, block: h.block);
                },
              ),
          ]);
        },
      ),
    );
  }

  String _chapterTitle(EpubBook book, int i) {
    final t = i < book.chapters.length ? book.chapters[i].title : '';
    return t.isEmpty ? _l10n.bookChapterN(i + 1) : t;
  }

  void _toggleBookmark() {
    final existing = _body.bookmarks.where((b) => b.chapter == _body.chapter && (b.offset - _body.offset).abs() < 0.03);
    setState(() {
      if (existing.isNotEmpty) {
        _body.bookmarks.remove(existing.first);
      } else {
        _body.bookmarks.add(BookBookmark(
            chapter: _body.chapter, offset: _body.offset, label: _chapterTitle(_book!, _body.chapter)));
      }
    });
    _session.changed();
  }

  Future<void> _search() async {
    final book = _book!;
    final q = await showTextPrompt(context, title: _l10n.bookSearch);
    if (q == null || q.trim().isEmpty || !mounted) return;
    final needle = q.trim().toLowerCase();
    final hits = <(int, int, String)>[];
    for (var c = 0; c < book.chapters.length && hits.length < 200; c++) {
      final blocks = book.chapters[c].blocks;
      for (var b = 0; b < blocks.length; b++) {
        final t = blocks[b].text;
        final i = t.toLowerCase().indexOf(needle);
        if (i < 0) continue;
        final from = (i - 40).clamp(0, t.length), to = (i + needle.length + 60).clamp(0, t.length);
        hits.add((c, b, '${from > 0 ? '…' : ''}${t.substring(from, to)}${to < t.length ? '…' : ''}'));
      }
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (context, scroll) => hits.isEmpty
            ? Center(child: Text(context.l10n.bookNoResults))
            : ListView(controller: scroll, children: [
                for (final (c, b, snippet) in hits)
                  ListTile(
                    title: Text(snippet, maxLines: 3, overflow: TextOverflow.ellipsis),
                    subtitle: Text(_chapterTitle(book, c)),
                    onTap: () {
                      Navigator.pop(context);
                      _openChapter(c, block: b);
                    },
                  ),
              ]),
      ),
    );
  }

  void _settings() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(builder: (context, set) {
        final l = context.l10n;
        void apply(void Function() f) {
          f();
          set(() {});
          setState(() {});
          _session.changed();
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, Spacing.lg),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.bookTextSize, style: context.text.titleSmall),
              Row(children: [
                const Icon(Icons.text_decrease),
                Expanded(
                  child: Slider(
                    value: _body.fontScale,
                    min: 0.6,
                    max: 2.5,
                    divisions: 19,
                    onChanged: (v) => apply(() => _body.fontScale = v),
                  ),
                ),
                const Icon(Icons.text_increase),
              ]),
              Text(l.bookLineHeight, style: context.text.titleSmall),
              Slider(
                value: _body.lineHeight,
                min: 1.0,
                max: 2.4,
                divisions: 14,
                onChanged: (v) => apply(() => _body.lineHeight = v),
              ),
              const SizedBox(height: Spacing.sm),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'serif', label: Text('Lora', style: TextStyle(fontFamily: 'Lora'))),
                  ButtonSegment(value: 'sans', label: Text('Lato', style: TextStyle(fontFamily: 'Lato'))),
                ],
                selected: {_body.font},
                onSelectionChanged: (s) => apply(() => _body.font = s.first),
              ),
              const SizedBox(height: Spacing.md),
              SegmentedButton<ReaderTheme>(
                segments: [
                  ButtonSegment(value: ReaderTheme.paper, label: Text(l.bookThemePaper)),
                  ButtonSegment(value: ReaderTheme.sepia, label: Text(l.bookThemeSepia)),
                  ButtonSegment(value: ReaderTheme.night, label: Text(l.bookThemeNight)),
                ],
                selected: {_body.theme},
                onSelectionChanged: (s) => apply(() => _body.theme = s.first),
              ),
            ]),
          ),
        );
      }),
    );
  }

  // ---------------------------------------------------------------- UI

  (Color, Color) get _palette => switch (_body.theme) {
        // Colores de la página: contenido, como el papel del lienzo.
        ReaderTheme.paper => (const Color(0xFFFFFFFF), const Color(0xFF1F1F1F)),
        ReaderTheme.sepia => (const Color(0xFFF5ECD7), const Color(0xFF4A3B2A)),
        ReaderTheme.night => (const Color(0xFF121212), const Color(0xFFD8D8D8)),
      };

  @override
  Widget build(BuildContext context) {
    final l = _l10n;
    final book = _book;
    final (bg, fg) = _palette;
    final marked = _body.bookmarks.any((b) => b.chapter == _body.chapter && (b.offset - _body.offset).abs() < 0.03);
    return PopScope(
      onPopInvokedWithResult: (_, _) => _session.flush(),
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          title: Text(displayTitle(l, widget.note.title), overflow: TextOverflow.ellipsis),
          actions: book == null
              ? null
              : [
                  IconButton(tooltip: l.bookContents, icon: const Icon(Icons.toc), onPressed: _toc),
                  IconButton(tooltip: l.bookSearch, icon: const Icon(Icons.search), onPressed: _search),
                  IconButton(
                    tooltip: l.bookBookmark,
                    icon: Icon(marked ? Icons.bookmark : Icons.bookmark_border),
                    onPressed: _toggleBookmark,
                  ),
                  IconButton(tooltip: l.bookNotes, icon: const Icon(Icons.format_quote_outlined), onPressed: _notesSheet),
                  IconButton(tooltip: l.bookReadingSettings, icon: const Icon(Icons.text_format), onPressed: _settings),
                ],
        ),
        body: _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.xl),
                  child: Text(l.bookOpenFailed, textAlign: TextAlign.center),
                ),
              )
            : book == null
                ? const Center(child: CircularProgressIndicator())
                : Column(children: [
                    Expanded(child: _chapterView(book, bg, fg)),
                    _footer(book, fg),
                  ]),
      ),
    );
  }

  Widget _footer(EpubBook book, Color fg) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.xs),
          child: Row(children: [
            IconButton(
              tooltip: _l10n.bookPrevChapter,
              color: fg,
              icon: const Icon(Icons.chevron_left),
              onPressed: _body.chapter > 0 ? () => _openChapter(_body.chapter - 1) : null,
            ),
            Expanded(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(_chapterTitle(book, _body.chapter),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.labelMedium?.copyWith(color: fg)),
                const SizedBox(height: Spacing.xxs),
                LinearProgressIndicator(value: _body.progress, borderRadius: Radii.smAll),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.only(left: Spacing.sm),
              child: Text('${(_body.progress * 100).round()}%', style: context.text.labelMedium?.copyWith(color: fg)),
            ),
            IconButton(
              tooltip: _l10n.bookNextChapter,
              color: fg,
              icon: const Icon(Icons.chevron_right),
              onPressed: _body.chapter < book.chapters.length - 1 ? () => _openChapter(_body.chapter + 1) : null,
            ),
          ]),
        ),
      );

  Widget _chapterView(EpubBook book, Color bg, Color fg) {
    final chapter = book.chapters[_body.chapter];
    final base = TextStyle(
      fontFamily: _body.font == 'sans' ? 'Lato' : 'Lora',
      fontSize: 18 * _body.fontScale,
      height: _body.lineHeight,
      color: fg,
    );
    final highlights = _body.highlights.where((h) => h.chapter == _body.chapter).toList();
    return Scrollbar(
      controller: _scroll,
      child: SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.symmetric(vertical: Spacing.xl),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < chapter.blocks.length; i++)
                    KeyedSubtree(
                      key: _keys.length > i ? _keys[i] : null,
                      child: _block(book, chapter.blocks[i], i, base, fg,
                          highlights.where((h) => h.block == i).toList()),
                    ),
                  const SizedBox(height: Spacing.xl),
                  if (_body.chapter < book.chapters.length - 1)
                    Center(
                      child: FilledButton.tonalIcon(
                        onPressed: () => _openChapter(_body.chapter + 1),
                        icon: const Icon(Icons.arrow_forward),
                        label: Text(_l10n.bookNextChapter),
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

  Widget _block(EpubBook book, ReaderBlock b, int index, TextStyle base, Color fg, List<BookHighlight> hl) {
    switch (b.type) {
      case ReaderBlockType.image:
        final data = book.resources[b.image];
        if (data == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: Spacing.md),
          child: Image.memory(data, fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox.shrink()),
        );
      case ReaderBlockType.divider:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: Spacing.lg),
          child: Divider(color: fg.withValues(alpha: 0.3)),
        );
      default:
    }
    var style = base;
    var pad = const EdgeInsets.only(bottom: Spacing.md);
    if (b.type == ReaderBlockType.heading) {
      style = base.copyWith(fontSize: base.fontSize! * switch (b.level) { 1 => 1.6, 2 => 1.35, _ => 1.15 }, height: 1.25);
      pad = const EdgeInsets.only(top: Spacing.lg, bottom: Spacing.md);
    } else if (b.type == ReaderBlockType.pre) {
      style = base.copyWith(fontFamily: 'SourceCodePro', fontSize: base.fontSize! * 0.8);
    }
    Widget text = SelectableText.rich(
      _spans(b, style, hl),
      onSelectionChanged: (sel, _) => _selection = (index, sel),
      contextMenuBuilder: (context, state) => AdaptiveTextSelectionToolbar.buttonItems(
        anchors: state.contextMenuAnchors,
        buttonItems: [
          ...state.contextMenuButtonItems,
          ContextMenuButtonItem(
            label: _l10n.bookHighlight,
            onPressed: () {
              state.hideToolbar();
              _highlight(kHighlightColors.first);
            },
          ),
        ],
      ),
    );
    if (b.type == ReaderBlockType.quote) {
      text = Container(
        padding: const EdgeInsets.only(left: Spacing.md),
        decoration: BoxDecoration(border: Border(left: BorderSide(color: fg.withValues(alpha: 0.4), width: 3))),
        child: text,
      );
    } else if (b.type == ReaderBlockType.listItem) {
      text = Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('•  ', style: style),
        Expanded(child: text),
      ]);
    }
    return Padding(padding: pad, child: text);
  }

  /// Texto con su formato y los subrayados (tocar uno abre sus opciones).
  TextSpan _spans(ReaderBlock b, TextStyle style, List<BookHighlight> hl) {
    final text = b.text;
    final cuts = <int>{0, text.length};
    for (final r in b.runs) {
      cuts
        ..add(r.start)
        ..add(r.end);
    }
    for (final h in hl) {
      cuts
        ..add(h.start.clamp(0, text.length))
        ..add(h.end.clamp(0, text.length));
    }
    final points = cuts.toList()..sort();
    final children = <InlineSpan>[];
    for (var i = 0; i + 1 < points.length; i++) {
      final a = points[i], z = points[i + 1];
      if (z <= a) continue;
      TextRun? run;
      for (final r in b.runs) {
        if (r.start <= a && r.end >= z) run = r;
      }
      BookHighlight? h;
      for (final x in hl) {
        if (x.start <= a && x.end >= z) h = x;
      }
      children.add(TextSpan(
        text: text.substring(a, z),
        style: TextStyle(
          fontWeight: run?.bold == true ? FontWeight.w700 : null,
          fontStyle: run?.italic == true ? FontStyle.italic : null,
          decoration: run?.underline == true ? TextDecoration.underline : null,
          backgroundColor: h == null ? null : Color(h.color).withValues(alpha: 0.75),
          color: h != null && _body.theme == ReaderTheme.night ? const Color(0xFF1F1F1F) : null,
        ),
        recognizer: h == null ? null : (TapGestureRecognizer()..onTap = () => _editHighlight(h!)),
      ));
    }
    return TextSpan(style: style, children: children);
  }
}
