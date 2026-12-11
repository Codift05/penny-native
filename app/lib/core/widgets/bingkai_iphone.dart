import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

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
/// **Foto layar** (bahan desain), disimpan ke `~/Pictures/Penny/`:
/// - F12 atau tombol kamera kiri: layar saja, 1170 x 2532 px (resolusi asli
///   iPhone 13, 3x), tanpa poni, persis seperti screenshot iPhone.
/// - Shift+F12 atau tombol kanan: HP lengkap dengan bingkai, latar
///   transparan, siap ditempel ke mockup.
///
/// Ukuran diambil dari spesifikasi iPhone 13: sudut layar 47,33 pt, poni
/// sekitar 162 x 32 pt, garis beranda 134 x 5 pt.
class BingkaiIphone extends StatefulWidget {
  final Widget child;

  /// Folder hasil foto. Kosong = `~/Pictures/Penny`. Diisi oleh tes.
  final Directory? folderFoto;

  const BingkaiIphone({super.key, required this.child, this.folderFoto});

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
  final _kunciFotoLayar = GlobalKey();
  final _kunciFotoBingkai = GlobalKey();
  String? _pesanFoto;
  bool _kilat = false;
  Timer? _tutupPesan;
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
    HardwareKeyboard.instance.addHandler(_tombolFoto);
  }

  @override
  void dispose() {
    _detak?.cancel();
    _tutupPesan?.cancel();
    HardwareKeyboard.instance.removeHandler(_tombolFoto);
    super.dispose();
  }

  /// F12 = foto layar, Shift+F12 = foto dengan bingkai. Tombol lain diteruskan.
  bool _tombolFoto(KeyEvent e) {
    if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.f12) {
      return false;
    }
    _foto(denganBingkai: HardwareKeyboard.instance.isShiftPressed);
    return true;
  }

  /// Folder gambar pengguna: `XDG_PICTURES_DIR` bila ada, kalau tidak
  /// `~/Pictures`, ditambah subfolder `Penny`.
  static Directory _folderFoto() {
    final env = Platform.environment;
    final rumah = env['HOME'] ?? Directory.systemTemp.path;
    var dasar = '$rumah/Pictures';
    try {
      final cfg = File('$rumah/.config/user-dirs.dirs');
      if (cfg.existsSync()) {
        final m = RegExp(
          r'XDG_PICTURES_DIR="([^"]+)"',
        ).firstMatch(cfg.readAsStringSync());
        if (m != null) dasar = m.group(1)!.replaceAll(r'$HOME', rumah);
      }
    } catch (_) {}
    return Directory('$dasar/Penny');
  }

  Future<void> _foto({required bool denganBingkai}) async {
    final kunci = denganBingkai ? _kunciFotoBingkai : _kunciFotoLayar;
    final ro = kunci.currentContext?.findRenderObject();
    if (ro is! RenderRepaintBoundary) return;
    // Rasio dihitung dari ukuran logis, bukan skala jendela: hasilnya selalu
    // 3x ukuran iPhone (layar 1170 x 2532) berapa pun besar jendelanya.
    const rasio = 3.0;
    try {
      final gambar = await ro.toImage(pixelRatio: rasio);
      final data = await gambar.toByteData(format: ui.ImageByteFormat.png);
      gambar.dispose();
      if (data == null) return;
      final folder = widget.folderFoto ?? _folderFoto();
      await folder.create(recursive: true);
      final t = DateTime.now();
      String d(int v) => v.toString().padLeft(2, '0');
      final nama =
          'penny-${denganBingkai ? 'bingkai' : 'layar'}-'
          '${t.year}${d(t.month)}${d(t.day)}-${d(t.hour)}${d(t.minute)}${d(t.second)}.png';
      final f = File('${folder.path}/$nama');
      await f.writeAsBytes(data.buffer.asUint8List());
      _kabari(
        'Tersimpan: ${f.path.replaceFirst(Platform.environment['HOME'] ?? '~', '~')}',
      );
    } catch (e) {
      _kabari('Gagal menyimpan foto: $e');
    }
  }

  void _kabari(String pesan) {
    if (!mounted) return;
    setState(() {
      _pesanFoto = pesan;
      _kilat = true;
    });
    Future<void>.delayed(const Duration(milliseconds: 140), () {
      if (mounted) setState(() => _kilat = false);
    });
    _tutupPesan?.cancel();
    _tutupPesan = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _pesanFoto = null);
    });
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

    // Transparan: jendela Linux dibuat tembus pandang di my_application.cc,
    // jadi di luar bingkai terlihat wallpaper yang diburamkan compositor.
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: FittedBox(
            child: RepaintBoundary(
              key: _kunciFotoBingkai,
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
                          borderRadius: BorderRadius.circular(
                            _sudutLayar + tebal,
                          ),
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
                          borderRadius: BorderRadius.circular(
                            _sudutLayar + _bezel,
                          ),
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
                              // Yang difoto F12: aplikasi + bilah status, tanpa
                              // poni (screenshot iPhone asli juga tanpa poni).
                              Positioned.fill(
                                child: RepaintBoundary(
                                  key: _kunciFotoLayar,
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
                                    ],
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
        ),
        // Kilat putih singkat di atas seluruh jendela saat memotret.
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: _kilat ? 0.35 : 0,
            duration: const Duration(milliseconds: 120),
            child: const ColoredBox(
              color: Colors.white,
              child: SizedBox.expand(),
            ),
          ),
        ),
        // Dua tombol kamera di pojok kanan atas jendela, di luar bingkai,
        // jadi tidak ikut terfoto.
        Positioned(
          top: 6,
          right: 6,
          child: Column(
            children: [
              _tombolKamera(
                IconsaxPlusLinear.camera,
                'Foto layar (F12)',
                () => _foto(denganBingkai: false),
              ),
              const SizedBox(height: 6),
              _tombolKamera(
                IconsaxPlusLinear.mobile,
                'Foto dengan bingkai (Shift+F12)',
                () => _foto(denganBingkai: true),
              ),
            ],
          ),
        ),
        if (_pesanFoto != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.inkDeep.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _pesanFoto!,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Tanpa Tooltip: bingkai berada di atas Navigator, jadi belum ada
  /// Overlay untuk tooltip. Labelnya lewat Semantics.
  Widget _tombolKamera(IconData ikon, String label, VoidCallback onTap) =>
      Semantics(
        button: true,
        label: label,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(ikon, size: 16, color: Colors.white),
            ),
          ),
        ),
      );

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
