// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/inklus_colors.dart';

/// Marca de Inklus: una plumilla estilizada sobre una gota de tinta.
/// Vectorial (CustomPainter): nítida a cualquier tamaño y sin dependencias.
class InklusLogo extends StatelessWidget {
  const InklusLogo({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Inklus',
      child: CustomPaint(
        size: Size.square(size),
        painter: _LogoPainter(ink: AppTheme.seed, nib: context.inklus.paper, marker: context.inklus.marker),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({required this.ink, required this.nib, required this.marker});

  final Color ink;
  final Color nib;
  final Color marker;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    // Fondo: squircle con la tinta de marca.
    final bg = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(s * 0.28));
    canvas.drawRRect(bg, Paint()..color = ink);

    // El trazo de marcatextos del icono de la app.
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.50, s * 0.80)
        ..cubicTo(s * 0.20, s * 0.98, s * 0.42, s * 0.72, s * 0.62, s * 0.84)
        ..quadraticBezierTo(s * 0.74, s * 0.90, s * 0.84, s * 0.76),
      Paint()
        ..color = marker
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.08
        ..strokeCap = StrokeCap.round,
    );

    // Plumilla: rombo alargado con ranura y respiradero.
    final nibPath = Path()
      ..moveTo(s * 0.50, s * 0.16)
      ..lineTo(s * 0.72, s * 0.50)
      ..lineTo(s * 0.50, s * 0.84)
      ..lineTo(s * 0.28, s * 0.50)
      ..close();
    canvas.drawPath(nibPath, Paint()..color = nib);
    final slit = Paint()
      ..color = ink
      ..strokeWidth = s * 0.045
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(s * 0.50, s * 0.46), Offset(s * 0.50, s * 0.80), slit);
    canvas.drawCircle(Offset(s * 0.50, s * 0.43), s * 0.055, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.ink != ink || old.nib != nib;
}
