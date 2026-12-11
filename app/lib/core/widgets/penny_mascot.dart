import 'package:flutter/material.dart';

import '../budget/penny_engine.dart';
import '../theme/app_theme.dart';

/// Maskot Penny: satu koin bermuka dengan empat ekspresi mengikuti [MoodState].
///
/// Digambar dengan `CustomPainter` (bukan aset) supaya tajam di ukuran mana
/// pun dan bisa dipakai ulang di widget iOS tanpa menambah berkas gambar.
class PennyMascot extends StatelessWidget {
  final MoodState mood;
  final double size;

  /// Di atas kartu gelap, garis wajah dibuat terang.
  final bool onDark;

  const PennyMascot(
    this.mood, {
    super.key,
    this.size = 56,
    this.onDark = false,
  });

  static Color warna(MoodState m) => switch (m) {
    MoodState.chill => AppColors.green,
    MoodState.alert => AppColors.warning,
    MoodState.panic => AppColors.loss,
    MoodState.broken => AppColors.loss,
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PennyPainter(mood, onDark)),
    );
  }
}

class _PennyPainter extends CustomPainter {
  final MoodState mood;
  final bool onDark;
  const _PennyPainter(this.mood, this.onDark);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s / 2, s / 2);
    final isi = PennyMascot.warna(mood);

    // Badan koin.
    canvas.drawCircle(
      c,
      s * 0.46,
      Paint()..color = isi.withValues(alpha: 0.18),
    );
    canvas.drawCircle(
      c,
      s * 0.46,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.055
        ..color = isi,
    );

    final garis = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.055
      ..color = onDark ? Colors.white : AppColors.ink;
    final mataIsi = Paint()..color = onDark ? Colors.white : AppColors.ink;

    final mataY = c.dy - s * 0.09;
    final dx = s * 0.15;

    switch (mood) {
      case MoodState.chill:
        // Mata lengkung ke atas, senyum lebar.
        for (final x in [c.dx - dx, c.dx + dx]) {
          canvas.drawArc(
            Rect.fromCenter(
              center: Offset(x, mataY),
              width: s * 0.17,
              height: s * 0.14,
            ),
            3.6,
            2.1,
            false,
            garis,
          );
        }
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(c.dx, c.dy + s * 0.08),
            width: s * 0.34,
            height: s * 0.26,
          ),
          0.5,
          2.1,
          false,
          garis,
        );
      case MoodState.alert:
        // Mata bulat, mulut datar.
        for (final x in [c.dx - dx, c.dx + dx]) {
          canvas.drawCircle(Offset(x, mataY), s * 0.055, mataIsi);
        }
        canvas.drawLine(
          Offset(c.dx - s * 0.13, c.dy + s * 0.16),
          Offset(c.dx + s * 0.13, c.dy + s * 0.16),
          garis,
        );
      case MoodState.panic:
        // Mata besar, mulut kecil terbuka (cemas).
        for (final x in [c.dx - dx, c.dx + dx]) {
          canvas.drawCircle(Offset(x, mataY), s * 0.075, mataIsi);
        }
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(c.dx, c.dy + s * 0.17),
            width: s * 0.15,
            height: s * 0.17,
          ),
          garis,
        );
      case MoodState.broken:
        // Mata silang, mulut melengkung ke bawah.
        for (final x in [c.dx - dx, c.dx + dx]) {
          final r = s * 0.06;
          canvas.drawLine(
            Offset(x - r, mataY - r),
            Offset(x + r, mataY + r),
            garis,
          );
          canvas.drawLine(
            Offset(x + r, mataY - r),
            Offset(x - r, mataY + r),
            garis,
          );
        }
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(c.dx, c.dy + s * 0.26),
            width: s * 0.34,
            height: s * 0.24,
          ),
          3.6,
          2.1,
          false,
          garis,
        );
    }
  }

  @override
  bool shouldRepaint(_PennyPainter old) =>
      old.mood != mood || old.onDark != onDark;
}
