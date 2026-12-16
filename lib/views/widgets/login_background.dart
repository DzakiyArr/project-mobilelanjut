import 'package:material_ui/material_ui.dart';

class LoginBackground extends StatelessWidget {
  const LoginBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.expand(
      child: CustomPaint(painter: _LoginBackgroundPainter()),
    );
  }
}

class _LoginBackgroundPainter extends CustomPainter {
  const _LoginBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Warna dasar
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF4F9F4),
    );

    void circle(
      Offset center,
      double radius,
      Color from,
      Color to, {
      bool outline = false,
    }) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [from, to],
          ).createShader(rect),
      );
      if (outline) {
        canvas.drawCircle(
          center,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = const Color(0x66A5E8D6),
        );
      }
    }


    circle(Offset(w * 1.17, h * 0.49), w * 0.42,
        const Color(0x99DDF5EA), const Color(0x66CDEFE0));
    circle(Offset(w * 1.127, h * 0.601), w * 0.252,
        const Color(0xCCCDEFE0), const Color(0xCCB8EBDC),
        outline: true);

    // Lingkaran kanan atas
    circle(Offset(w * 1.033, -h * 0.089), w * 0.516,
        const Color(0xB3DDF5EA), const Color(0xB3DDF5EA),
        outline: true);
    circle(Offset(w * 1.056, -h * 0.038), w * 0.387,
        const Color(0xFFC9F0E4), const Color(0xFF8FE3D2));

    // Gelombang bawah (paling terang, kiri)
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.853)
        ..cubicTo(w * 0.22, h * 0.853, w * 0.38, h * 0.90, w * 0.52, h * 0.95)
        ..lineTo(w * 0.52, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = const Color(0x99C6EFE1),
    );

    // Gelombang bawah naik ke kanan
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.38, h)
        ..cubicTo(w * 0.55, h * 0.97, w * 0.78, h * 0.965, w, h * 0.865)
        ..lineTo(w, h)
        ..close(),
      Paint()..color = const Color(0xCCD3F0E5),
    );

    // Pita hijau muda di tengah bawah
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.28, h * 0.925)
        ..cubicTo(w * 0.50, h * 0.93, w * 0.65, h * 0.985, w * 0.85, h)
        ..lineTo(w * 0.30, h)
        ..close(),
      Paint()..color = const Color(0xB38EE5D0),
    );

    // Blok hijau tua di kiri bawah
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.91)
        ..cubicTo(w * 0.08, h * 0.905, w * 0.30, h * 0.915, w * 0.50, h)
        ..lineTo(0, h)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF0F4F47), Color(0xFF2A8176)],
        ).createShader(Rect.fromLTWH(0, h * 0.9, w * 0.5, h * 0.1)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}