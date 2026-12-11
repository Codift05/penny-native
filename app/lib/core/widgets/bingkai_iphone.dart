import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

/// Bingkai iPhone 13 untuk build Linux, supaya meninjau tampilan di desktop
/// terasa seperti di HP tanpa perlu emulator.
///
/// **Hanya dipasang di Linux** (lihat `main.dart`). Di Android dan iOS
/// widget ini tidak pernah dibangun.
///
/// Yang dilakukan, selain menggambar badan HP:
/// - Layar dikunci di **390 x 844 pt**, ukuran logis iPhone 13, berapa pun
///   ukuran jendela. Bingkai diskalakan utuh dengan [FittedBox], jadi jendela
///   boleh diubah ukurannya.
/// - [MediaQuery] di dalam layar diganti: ukuran 390 x 844, `padding` atas
///   47 (poni) dan bawah 34 (garis beranda), sama seperti iPhone 13 asli.
///   Jadi `SafeArea` di aplikasi berperilaku seperti di HP sungguhan.
/// - Dipasang lewat `MaterialApp.builder`, sehingga bottom sheet, dialog,
///   dan snackbar ikut terpotong di dalam layar, bukan melebar ke jendela.
///
/// Bilah status (jam, sinyal, Wi-Fi, baterai):
/// - **Warnanya dibaca dari layar**, bukan ditebak: tiap layar mendeklarasikan
///   `AnnotatedRegion<SystemUiOverlayStyle>` seperti untuk iPhone sungguhan
///   (Beranda: terang), dan bingkai mencari deklarasi di titik bilah status
///   setiap frame, sama seperti cara Flutter memberi tahu iOS. Tanpa
///   deklarasi, teks gelap, sama dengan bawaan iOS.
/// - **Jam** waktu laptop, format Indonesia (13.05), diperbarui tiap menit.
/// - **Baterai** dibaca dari baterai laptop (`/sys/class/power_supply/BAT*`):
///   persentase sungguhan, hijau saat mengisi, merah di 20% ke bawah seperti
///   iOS. Kalau tidak ada baterai (PC), ikon baterai disembunyikan.
/// - **Sinyal dan Wi-Fi** gambar penuh statis: laptop tidak punya sinyal
///   seluler, jadi tidak ada angka sungguhan untuk ditampilkan.
///
/// Ukuran diambil dari spesifikasi iPhone 13: sudut layar 47,33 pt, poni
/// sekitar 162 x 32 pt, garis beranda 134 x 5 pt.
class BingkaiIphone extends StatefulWidget {
  final Widget child;

  const BingkaiIphone({super.key, required this.child});

  static const Size layar = Size(390, 844);
  static const double _sudutLayar = 47.33;
  static const double _bezel = 12; // tepi hitam di sekeliling layar
  static const double _logam = 3.5; // pita bingkai luar
  static const double _tombol = 3; // tonjolan tombol samping
  static const EdgeInsets _amanLayar = EdgeInsets.only(top: 47, bottom: 34);

  @override
  State<BingkaiIphone> createState() => _BingkaiIphoneState();
}

class _BingkaiIphoneState extends State<BingkaiIphone> {
  static const Size layar = BingkaiIphone.layar;
  static const double _sudutLayar = BingkaiIphone._sudutLayar;
  static const double _bezel = BingkaiIphone._bezel;
  static const double _logam = BingkaiIphone._logam;
  static const double _tombol = BingkaiIphone._tombol;
  static const EdgeInsets _amanLayar = BingkaiIphone._amanLayar;

  final _kunciLayar = GlobalKey();
  Timer? _detak;
  String _jam = '';
  int? _baterai; // null = tidak ada baterai, ikon disembunyikan
  bool _mengisi = false;
  bool _teksTerang = false;

  @override
  void initState() {
    super.initState();
    _perbarui();
    // Sejajarkan ke awal menit berikutnya, lalu tiap menit.
    final sisa = 60 - DateTime.now().second;
    _detak = Timer(Duration(seconds: sisa), () {
      _perbarui();
      _detak = Timer.periodic(const Duration(minutes: 1), (_) => _perbarui());
    });
    // Setelah tiap frame tergambar, baca gaya bilah status dari layar.
    // Callback persisten tidak bisa dicabut, jadi dijaga dengan `mounted`.
    SchedulerBinding.instance.addPersistentFrameCallback((_) => _bacaGaya());
  }

  @override
  void dispose() {
    _detak?.cancel();
    super.dispose();
  }

  void _perbarui() {
    final t = DateTime.now();
    final jam =
        '${t.hour.toString().padLeft(2, '0')}.'
        '${t.minute.toString().padLeft(2, '0')}';
    final (persen, isi) = _bacaBaterai();
    if (!mounted) return;
    setState(() {
      _jam = jam;
      _baterai = persen;
      _mengisi = isi;
    });
  }

  static (int?, bool) _bacaBaterai() {
    try {
      final dir = Directory('/sys/class/power_supply');
      for (final e in dir.listSync()) {
        final nama = e.path.split('/').last;
        if (!nama.startsWith('BAT')) continue;
        final cap = int.tryParse(
          File('${e.path}/capacity').readAsStringSync().trim(),
        );
        final status = File('${e.path}/status').readAsStringSync().trim();
        if (cap != null) return (cap.clamp(0, 100), status == 'Charging');
      }
    } catch (_) {
      // Bukan Linux dengan sysfs, atau tidak ada baterai: sembunyikan ikon.
    }
    return (null, false);
  }

  void _bacaGaya() {
    if (!mounted) return;
    final ro = _kunciLayar.currentContext?.findRenderObject();
    if (ro is! _RenderPembacaGaya || !ro.attached) return;
    final gaya = ro.gayaDi(Offset(layar.width / 2, _amanLayar.top / 2));
    final terang =
        gaya != null &&
        (gaya.statusBarIconBrightness == Brightness.light ||
            gaya.statusBarBrightness == Brightness.dark);
    if (terang == _teksTerang) return;
    // setState di tengah frame (fase callback persisten) tidak menjadwalkan
    // frame baru, jadi warnanya baru berubah kalau ada pemicu lain. Ditunda ke
    // setelah frame, saat setState memang menjadwalkan frame.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && _teksTerang != terang) {
        setState(() => _teksTerang = terang);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const tebal = _bezel + _logam;
    final badan = Size(layar.width + tebal * 2, layar.height + tebal * 2);
    final total = Size(badan.width + _tombol * 2, badan.height);
    final host = MediaQuery.of(context);

    return ColoredBox(
      color: AppColors.bg,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: FittedBox(
          child: SizedBox.fromSize(
            size: total,
            child: Stack(
              children: [
                // Tombol samping: hening + volume di kiri, daya di kanan.
                _tonjolan(kiri: true, atas: 168, tinggi: 30),
                _tonjolan(kiri: true, atas: 226, tinggi: 62),
                _tonjolan(kiri: true, atas: 300, tinggi: 62),
                _tonjolan(kiri: false, atas: 250, tinggi: 98),
                // Pita logam luar.
                Positioned(
                  left: _tombol,
                  top: 0,
                  width: badan.width,
                  height: badan.height,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.inkSoft,
                      borderRadius: BorderRadius.circular(_sudutLayar + tebal),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 30,
                          offset: Offset(0, 14),
                        ),
                      ],
                    ),
                  ),
                ),
                // Bezel hitam.
                Positioned(
                  left: _tombol + _logam,
                  top: _logam,
                  width: badan.width - _logam * 2,
                  height: badan.height - _logam * 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.inkDeep,
                      borderRadius: BorderRadius.circular(_sudutLayar + _bezel),
                    ),
                  ),
                ),
                // Layar: aplikasi sungguhan dengan MediaQuery iPhone 13.
                Positioned(
                  left: _tombol + tebal,
                  top: tebal,
                  width: layar.width,
                  height: layar.height,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(_sudutLayar),
                    child: MediaQuery(
                      data: host.copyWith(
                        size: layar,
                        padding: _amanLayar,
                        viewPadding: _amanLayar,
                        viewInsets: EdgeInsets.zero,
                      ),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: _PembacaGaya(
                              key: _kunciLayar,
                              child: widget.child,
                            ),
                          ),
                          // Bilah status di atas aplikasi, tidak menangkap
                          // sentuhan, di luar pembaca gaya supaya tidak
                          // membaca dirinya sendiri.
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 0,
                            height: _amanLayar.top,
                            child: IgnorePointer(
                              child: _BilahStatus(
                                jam: _jam,
                                baterai: _baterai,
                                mengisi: _mengisi,
                                warna: _teksTerang
                                    ? Colors.white
                                    : AppColors.ink,
                              ),
                            ),
                          ),
                          // Poni dan garis beranda digambar di atas
                          // aplikasi dan tidak menangkap sentuhan.
                          const Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(painter: _PoniPainter()),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _tonjolan({
    required bool kiri,
    required double atas,
    required double tinggi,
  }) => Positioned(
    left: kiri ? 0 : null,
    right: kiri ? null : 0,
    top: atas,
    width: _tombol + 4, // 4 pt tersembunyi di balik pita logam
    height: tinggi,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.inkSoft,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}

/// Repaint boundary yang bisa ditanya: gaya bilah status apa yang dideklarasikan
/// aplikasi di titik tertentu. `layer` bersifat protected, jadi hanya bisa
/// dibaca dari dalam render object sendiri, persis seperti `RenderView`
/// melakukannya untuk iOS dan Android.
class _PembacaGaya extends SingleChildRenderObjectWidget {
  const _PembacaGaya({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPembacaGaya();
}

class _RenderPembacaGaya extends RenderProxyBox {
  @override
  bool get isRepaintBoundary => true;

  SystemUiOverlayStyle? gayaDi(Offset titik) {
    final l = layer;
    if (l is! OffsetLayer) return null;
    // Lapisan ini menyimpan posisinya terhadap induk; tambahkan supaya titik
    // dibaca dalam koordinat layar.
    return l.find<SystemUiOverlayStyle>(titik + l.offset);
  }
}

/// Jam di "telinga" kiri poni, sinyal + Wi-Fi + baterai di telinga kanan,
/// dengan pusat yang sama seperti iPhone 13.
class _BilahStatus extends StatelessWidget {
  final String jam;
  final int? baterai;
  final bool mengisi;
  final Color warna;

  const _BilahStatus({
    required this.jam,
    required this.baterai,
    required this.mengisi,
    required this.warna,
  });

  @override
  Widget build(BuildContext context) {
    // Lebar tiap telinga: (390 - 162 poni) / 2 = 114 pt.
    const telinga = (390 - 162) / 2;
    return Row(
      children: [
        SizedBox(
          width: telinga,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                jam,
                style: GoogleFonts.poppins(
                  color: warna,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  height: 1,
                  // Bilah status berada di luar Material aplikasi; tanpa ini
                  // Flutter memberi garis bawah kuning penanda debug.
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
        ),
        const Spacer(),
        SizedBox(
          width: telinga,
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CustomPaint(
                  size: const Size(17, 11),
                  painter: _SinyalPainter(warna),
                ),
                const SizedBox(width: 5),
                CustomPaint(
                  size: const Size(15, 11),
                  painter: _WifiPainter(warna),
                ),
                if (baterai != null) ...[
                  const SizedBox(width: 5),
                  CustomPaint(
                    size: const Size(26, 12),
                    painter: _BateraiPainter(
                      persen: baterai!,
                      mengisi: mengisi,
                      warna: warna,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SinyalPainter extends CustomPainter {
  final Color warna;
  const _SinyalPainter(this.warna);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = warna;
    const lebar = 3.0, jarak = 1.7;
    const tinggi = [4.0, 6.3, 8.6, 11.0];
    for (var i = 0; i < 4; i++) {
      final x = i * (lebar + jarak);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, size.height - tinggi[i], lebar, tinggi[i]),
          const Radius.circular(1),
        ),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_SinyalPainter old) => old.warna != warna;
}

class _WifiPainter extends CustomPainter {
  final Color warna;
  const _WifiPainter(this.warna);

  @override
  void paint(Canvas canvas, Size size) {
    // Tiga irisan kipas dari satu titik di bawah tengah, seperti ikon iOS.
    final pusat = Offset(size.width / 2, size.height);
    final p = Paint()..color = warna;
    const sudut = 0.78; // setengah bukaan kipas, radian
    for (final (luar, dalam) in [(11.0, 8.2), (6.9, 4.2)]) {
      final path = Path()
        ..addArc(
          Rect.fromCircle(center: pusat, radius: luar),
          -1.5708 - sudut,
          sudut * 2,
        )
        ..arcTo(
          Rect.fromCircle(center: pusat, radius: dalam),
          -1.5708 + sudut,
          -sudut * 2,
          false,
        )
        ..close();
      canvas.drawPath(path, p);
    }
    // Irisan terdalam berupa kipas penuh sampai titik pusat.
    canvas.drawPath(
      Path()
        ..moveTo(pusat.dx, pusat.dy)
        ..arcTo(
          Rect.fromCircle(center: pusat, radius: 2.9),
          -1.5708 - sudut,
          sudut * 2,
          false,
        )
        ..close(),
      p,
    );
  }

  @override
  bool shouldRepaint(_WifiPainter old) => old.warna != warna;
}

class _BateraiPainter extends CustomPainter {
  final int persen;
  final bool mengisi;
  final Color warna;
  const _BateraiPainter({
    required this.persen,
    required this.mengisi,
    required this.warna,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const lebarBadan = 23.5;
    final badan = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.5, 0.5, lebarBadan - 1, size.height - 1),
      const Radius.circular(3.6),
    );
    // Garis luar dan tutup samar, isi pekat: seperti baterai iOS.
    canvas.drawRRect(
      badan,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = warna.withValues(alpha: 0.4),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(lebarBadan + 0.8, size.height / 2 - 2, 1.6, 4),
        const Radius.circular(1),
      ),
      Paint()..color = warna.withValues(alpha: 0.4),
    );
    // Hijau saat mengisi dan merah di 20% ke bawah, aturan iOS sendiri.
    final isi = mengisi
        ? AppColors.green
        : persen <= 20
        ? AppColors.loss
        : warna;
    const sela = 2.0;
    final lebarIsi = (lebarBadan - sela * 2) * (persen / 100);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(sela, sela, lebarIsi, size.height - sela * 2),
        const Radius.circular(2),
      ),
      Paint()..color = isi,
    );
  }

  @override
  bool shouldRepaint(_BateraiPainter old) =>
      old.persen != persen || old.mengisi != mengisi || old.warna != warna;
}

/// Poni di tengah atas dan garis beranda di bawah.
class _PoniPainter extends CustomPainter {
  const _PoniPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;

    // Poni: kotak bersudut bawah bulat dengan "telinga" cekung di kedua
    // sisi atas, seperti potongan layar iPhone 13.
    const lebar = 162.0, tinggi = 32.0, r = 20.0, telinga = 6.0;
    final kiri = cx - lebar / 2, kanan = cx + lebar / 2;
    final poni = Path()
      ..moveTo(kiri - telinga, 0)
      ..quadraticBezierTo(kiri, 0, kiri, telinga)
      ..lineTo(kiri, tinggi - r)
      ..quadraticBezierTo(kiri, tinggi, kiri + r, tinggi)
      ..lineTo(kanan - r, tinggi)
      ..quadraticBezierTo(kanan, tinggi, kanan, tinggi - r)
      ..lineTo(kanan, telinga)
      ..quadraticBezierTo(kanan, 0, kanan + telinga, 0)
      ..close();
    canvas.drawPath(poni, Paint()..color = AppColors.inkDeep);

    // Garis beranda. Gelap, karena bagian bawah layar Penny selalu terang.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, size.height - 8 - 2.5),
          width: 134,
          height: 5,
        ),
        const Radius.circular(2.5),
      ),
      Paint()..color = AppColors.ink.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(_PoniPainter oldDelegate) => false;
}
