import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../util/rupiah.dart';

/// Satu kartu dompet bergaya kartu fisik, mengikuti `docs/Referensi/Refrensi 1.png`.
///
/// Dua hal yang membuat kartu referensi terasa kartu, dan ditiru di sini:
/// proporsi badan kartu 2,05 hasil ukuran dari gambar referensi, dan strip
/// bawah tinggi berisi dua kolom berlabel.
///
/// Yang **tidak** ditiru: deretan `**** 8934`. Penny tidak menyimpan nomor
/// rekening, jadi menampilkannya berarti mengarang. Barisnya diisi saldo
/// dompet dengan jarak huruf lebar, meniru irama baris nomor kartu.
///
/// Kartu ini tidak mengatur tingginya sendiri dan tidak menggambar tepi
/// tumpukan di atasnya. Keduanya tugas [TumpukanDompet], supaya semua kartu
/// dalam satu tumpukan setinggi sama.
class KartuDompet extends StatelessWidget {
  final String nama;
  final int saldo;
  final int totalSemua;

  /// Seberapa gelap kartu ini, 0 sampai 1. Kartu yang masih tertindih kartu
  /// depan sedikit gelap seperti berada di bawah bayangannya, lalu terang
  /// penuh saat sampai di depan. Warnanya sendiri tidak pernah berubah, jadi
  /// teks putih selalu berada di atas forest.
  final double redup;

  const KartuDompet({
    super.key,
    required this.nama,
    required this.saldo,
    required this.totalSemua,
    this.redup = 0,
  });

  /// Perkiraan tinggi strip lime, ikut skala teks setelan aksesibilitas.
  /// Dibuat sedikit longgar: kelonggarannya diserap badan kartu, jadi strip
  /// tidak pernah meluber walau teks sistem diperbesar.
  static double tinggiStrip(BuildContext context) {
    final skala = MediaQuery.textScalerOf(context);
    return 32 + skala.scale(12.5) * 1.55 + skala.scale(18) * 1.55;
  }

  /// Tinggi kartu utuh pada lebar [lebar].
  static double tinggi(BuildContext context, double lebar) =>
      lebar / 2.05 + tinggiStrip(context);

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 24,
            offset: Offset(0, 12),
            spreadRadius: -10,
          ),
        ],
      ),
      foregroundDecoration: redup > 0
          ? BoxDecoration(
              color: Colors.black.withValues(alpha: 0.28 * redup),
              borderRadius: BorderRadius.circular(20),
            )
          : null,
      child: Column(
        // Wajib stretch: `Expanded` hanya mengetatkan tinggi, lebarnya tetap
        // longgar, sehingga badan kartu akan menyusut selebar teks saldo dan
        // strip lime jadi lebih lebar daripada badannya.
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Badan kartu mengisi sisa tinggi. Perbandingan 2,05 dijaga oleh
          // tinggi yang dihitung [tinggi], bukan oleh AspectRatio, supaya
          // kelonggaran tinggi jatuh ke badan dan bukan jadi luberan.
          Expanded(
            child: ColoredBox(
              color: AppColors.forestCard,
              child: CustomPaint(
                painter: const _GelombangPainter(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Dua lingkaran bertumpuk di pojok kiri atas,
                      // menempati posisi dan bobot yang sama dengan logo
                      // jaringan kartu pada referensi. Warnanya warna
                      // Penny sendiri: memakai logo jaringan pembayaran
                      // sungguhan akan menyesatkan, karena dompet ini
                      // tidak terhubung ke jaringan mana pun.
                      const _TandaDompet(),
                      const Spacer(),
                      // Saldo menggantikan baris nomor kartu: ukurannya
                      // besar dan jarak hurufnya lebar supaya mengisi
                      // lebar kartu seperti deretan nomor di referensi.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          rupiah(saldo),
                          style: numStyle(
                            size: 25,
                            color: Colors.white,
                          ).copyWith(letterSpacing: 3.2),
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Strip lime: dua kolom berlabel, seperti Card holder / Exp.
          Container(
            width: double.infinity,
            color: AppColors.lime,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _kolom('Dompet', nama)),
                const SizedBox(width: 16),
                // Total semua dompet, bukan milik kartu ini. Sengaja tidak
                // ikut berganti saat tumpukan digeser: satu angka yang diam
                // jadi jangkar supaya geser tidak terasa mengubah data.
                _kolom('Total', rupiah(totalSemua, ringkas: true), kanan: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kolom(String label, String nilai, {bool kanan = false}) => Column(
    crossAxisAlignment: kanan
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        style: TextStyle(
          color: AppColors.ink.withValues(alpha: 0.55),
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        nilai,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: numStyle(size: 18),
      ),
    ],
  );
}

/// Dua lingkaran pekat sama besar yang bertumpuk, sepadan dengan logo
/// jaringan pada kartu referensi tetapi memakai warna Penny sendiri. Tanpa
/// ikon di dalamnya: logo di referensi pun polos, dan ikon kecil di dalam
/// lingkaran terbaca sebagai kesalahan, bukan tanda.
class _TandaDompet extends StatelessWidget {
  const _TandaDompet();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 50,
      height: 32,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            child: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: AppColors.lime,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: 18,
            child: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: AppColors.sand,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bentuk organik pada badan kartu, meniru sapuan di kartu referensi.
///
/// Dilukis **di atas** warna dasar dan **di bawah** isi kartu. Versi
/// sebelumnya tidak pernah terlihat karena `CustomPaint` melukis di belakang
/// anaknya, sedangkan anaknya berwarna solid.
class _GelombangPainter extends CustomPainter {
  const _GelombangPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    // Sapuan terang besar dari kiri bawah ke kanan atas.
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.70)
        ..cubicTo(w * 0.26, h * 0.30, w * 0.40, h * 0.86, w * 0.68, h * 0.40)
        ..cubicTo(w * 0.82, h * 0.17, w * 0.92, h * 0.30, w, h * 0.12)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.085),
    );

    // Lapis kedua lebih gelap di sudut kanan bawah, memberi kedalaman.
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.30, h)
        ..cubicTo(w * 0.52, h * 0.70, w * 0.70, h * 0.92, w, h * 0.54)
        ..lineTo(w, h)
        ..close(),
      Paint()..color = Colors.black.withValues(alpha: 0.10),
    );

    // Busur tipis di pojok kanan atas, aksen halus.
    canvas.drawCircle(
      Offset(w * 0.92, h * 0.1),
      h * 0.42,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..color = Colors.white.withValues(alpha: 0.05),
    );
  }

  @override
  bool shouldRepaint(_GelombangPainter oldDelegate) => false;
}
