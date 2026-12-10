// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:material_ui/material_ui.dart';

import '../../constants.dart';
import '../../l10n/l10n.dart';
import '../../models/folder.dart';
import '../../models/id.dart';
import '../theme/app_theme.dart';
import '../theme/inklus_colors.dart';
import '../theme/tokens.dart';
import 'notebook_covers.dart';
import 'stickers.dart';

/// Carpeta de cartón dibujada, con hojas asomando si tiene cuadernos.
class FolderShape extends StatelessWidget {
  const FolderShape({super.key, this.color, this.sticker, this.filled = true, this.open = false});

  final Color? color;
  final String? sticker;
  final bool filled;

  /// Un cuaderno arrastrado está encima: se abre para recibirlo.
  final bool open;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => TweenAnimationBuilder<double>(
          tween: Tween(end: open ? 1 : 0),
          duration: Motion.normal,
          builder: (context, t, child) => CustomPaint(
            painter: _FolderPainter(color ?? AppTheme.seed, filled || open, t),
            child: child,
          ),
          child: Align(
            alignment: const Alignment(0, 0.55),
            child: sticker == null ? null : Sticker(sticker!, size: box.maxHeight * 0.56, tilt: -0.06),
          ),
        ),
      );
}

class _FolderPainter extends CustomPainter {
  const _FolderPainter(this.color, this.filled, this.open);

  final Color color;
  final bool filled;
  final double open;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, r = h * 0.09;
    final back = Paint()..color = Color.lerp(color, Colors.black, 0.28)!;
    // Trasera con pestaña.
    canvas.drawPath(
      Path()
        ..moveTo(0, r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..lineTo(w * 0.34, 0)
        ..quadraticBezierTo(w * 0.39, 0, w * 0.42, h * 0.07)
        ..quadraticBezierTo(w * 0.45, h * 0.13, w * 0.5, h * 0.13)
        ..lineTo(w - r, h * 0.13)
        ..quadraticBezierTo(w, h * 0.13, w, h * 0.13 + r)
        ..lineTo(w, h - r)
        ..quadraticBezierTo(w, h, w - r, h)
        ..lineTo(r, h)
        ..quadraticBezierTo(0, h, 0, h - r)
        ..close(),
      back,
    );
    if (filled) {
      for (final (angle, dx) in const [(-0.035, 0.03), (0.02, -0.01)]) {
        canvas
          ..save()
          ..translate(w * (0.5 + dx), h * (0.5 - open * 0.08))
          ..rotate(angle)
          ..drawRect(
              Rect.fromCenter(center: Offset.zero, width: w * 0.84, height: h * 0.66), Paint()..color = Colors.black12)
          ..drawRect(Rect.fromCenter(center: const Offset(0, 1), width: w * 0.83, height: h * 0.65),
              Paint()..color = const Color(0xFFFFFDF6))
          ..restore();
      }
    }
    // Tapa: al abrirse cae hacia delante.
    final top = h * (0.27 + open * 0.14);
    final lean = w * 0.03 * open;
    final front = Path()
      ..moveTo(-lean, top + r)
      ..quadraticBezierTo(-lean, top, r - lean, top)
      ..lineTo(w - r + lean, top)
      ..quadraticBezierTo(w + lean, top, w + lean, top + r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
    canvas
      ..drawPath(front, Paint()..color = color)
      ..drawLine(Offset(r, top + 1.5), Offset(w - r, top + 1.5), Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(_FolderPainter old) => old.color != color || old.filled != filled || old.open != open;
}

/// Crear o editar una carpeta: nombre, color y sticker, viéndola al momento.
Future<Folder?> showFolderEditor(BuildContext context, {Folder? folder}) =>
    showDialog<Folder>(context: context, builder: (_) => _FolderEditor(folder));

class _FolderEditor extends StatefulWidget {
  const _FolderEditor(this.folder);
  final Folder? folder;

  @override
  State<_FolderEditor> createState() => _FolderEditorState();
}

class _FolderEditorState extends State<_FolderEditor> {
  late final _name = TextEditingController(text: widget.folder?.name);
  late int? _color = widget.folder?.colorValue ?? kCoverColors[1].$2;
  late String? _sticker = widget.folder == null ? 'book' : widget.folder!.sticker;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(
      context,
      Folder(
        id: widget.folder?.id ?? newId('folder'),
        name: name,
        colorValue: _color,
        sticker: _sticker,
        notebookIds: widget.folder?.notebookIds ?? const [],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.folder == null ? context.l10n.folderNew : context.l10n.folderEdit),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: SizedBox(
                    width: 150,
                    height: 112,
                    child: FolderShape(color: _color == null ? null : Color(_color!), sticker: _sticker),
                  ),
                ),
                const SizedBox(height: Spacing.lg),
                TextField(
                  controller: _name,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: context.l10n.createName, hintText: context.l10n.folderNameHint),
                  onSubmitted: (_) => _save(),
                ),
                const SizedBox(height: Spacing.lg),
                Text(context.l10n.createColor, style: context.text.titleSmall),
                CoverColorPicker(selected: _color, onSelect: (c) => setState(() => _color = c)),
                const SizedBox(height: Spacing.md),
                Text(context.l10n.createSticker, style: context.text.titleSmall),
                const SizedBox(height: Spacing.xs),
                StickerPicker(selected: _sticker, onSelect: (s) => setState(() => _sticker = s)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.commonCancel)),
          ListenableBuilder(
            listenable: _name,
            builder: (context, _) => FilledButton(
              onPressed: _name.text.trim().isEmpty ? null : _save,
              child: Text(context.l10n.commonSave),
            ),
          ),
        ],
      );
}

/// Elegir carpeta: los chips de «crear cuaderno» y de «mover a una carpeta».
class FolderPicker extends StatelessWidget {
  const FolderPicker({super.key, required this.folders, required this.selected, required this.onSelect, required this.onCreate});

  final List<Folder> folders;
  final String? selected;
  final ValueChanged<String?> onSelect;

  /// Se creó una carpeta aquí mismo (hay que guardarla).
  final ValueChanged<Folder> onCreate;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: Spacing.sm,
        runSpacing: Spacing.xs,
        children: [
          ChoiceChip(
            label: Text(context.l10n.folderNone),
            selected: selected == null,
            onSelected: (_) => onSelect(null),
          ),
          for (final f in folders)
            ChoiceChip(
              showCheckmark: false,
              avatar: f.sticker == null ? const Icon(Icons.folder_outlined) : Sticker(f.sticker!, size: 24),
              label: Text(f.name),
              selected: f.id == selected,
              onSelected: (_) => onSelect(f.id),
            ),
          ActionChip(
            avatar: const Icon(Icons.create_new_folder_outlined, size: 18),
            label: Text(context.l10n.folderNew),
            onPressed: () async {
              final folder = await showFolderEditor(context);
              if (folder != null) onCreate(folder);
            },
          ),
        ],
      );
}
