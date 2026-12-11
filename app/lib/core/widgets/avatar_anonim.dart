import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Avatar tanpa identitas: siluet kepala dan bahu yang terpotong tepi
/// lingkaran, gaya avatar bawaan aplikasi modern. Penny satu pengguna tanpa
/// akun, jadi tidak ada foto atau wajah karangan (user menolak ilustrasi
/// wajah). Dekoratif, tidak dibacakan pembaca layar.
class AvatarAnonim extends StatelessWidget {
  final double ukuran;
  const AvatarAnonim({super.key, this.ukuran = 40});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: ukuran,
      child: const CustomPaint(painter: _SiluetPainter()),
    ),
  );
}

class _SiluetPainter extends CustomPainter {
  const _SiluetPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final lingkaran = Rect.fromLTWH(0, 0, s, s);
    canvas.save();
    canvas.clipPath(Path()..addOval(lingkaran));

    // Latar putih ke abu sangat muda, siluet abu: kontras tinggi di atas
    // latar forest (permintaan user, versi hijau sebelumnya tenggelam).
    canvas.drawRect(
      lingkaran,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.surface, AppColors.line],
        ).createShader(lingkaran),
    );

    final siluet = Paint()..color = AppColors.onDark;
    // Kepala.
    canvas.drawCircle(Offset(s / 2, s * 0.40), s * 0.18, siluet);
    // Bahu: elips lebar yang sengaja keluar dari tepi bawah lingkaran.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s / 2, s * 0.98),
        width: s * 0.78,
        height: s * 0.62,
      ),
      siluet,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SiluetPainter oldDelegate) => false;
}
