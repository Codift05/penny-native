import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/budget/penny_engine.dart';
import '../../core/storage/penny_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/util/rupiah.dart';
import '../../core/widgets/angka_bergerak.dart';
import '../../core/widgets/pressable.dart';

/// Ke mana uangnya pergi. Tata letak mengikuti `docs/Referensi/Refrensi
/// Analytic bar.png`: satu kartu hero terang dengan grafik batang, dua kotak
/// angka, lalu kategori sebagai bar horizontal. Semua angka dari SQLite.
class AnalitikScreen extends StatefulWidget {
  const AnalitikScreen({super.key});

  @override
  State<AnalitikScreen> createState() => _AnalitikScreenState();
}

class _AnalitikScreenState extends State<AnalitikScreen>
    with SingleTickerProviderStateMixin {
  final _db = PennyDatabase.instance;
  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month);
  int _arahBulan = 1;
  bool _sudahMasuk = false;

  late final AnimationController _masukCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void initState() {
    super.initState();
    _db.changeTick.addListener(_segarkan);
  }

  @override
  void dispose() {
    _masukCtrl.dispose();
    _db.changeTick.removeListener(_segarkan);
    super.dispose();
  }

  /// Data disimpan, bukan dibuat di `build`. Dulu `future: _muat()` ada di
  /// dalam build sehingga setiap gambar ulang (animasi tekan, ketikan)
  /// menjalankan semua query lagi. Sekarang query hanya jalan saat data
  /// berubah (`changeTick`) atau bulan diganti.
  late Future<RekapBulan> _data = _muat();

  void _segarkan() => setState(() {
    _data = _muat();
  });

  Future<RekapBulan> _muat() => PennyEngine.instance.rekapBulan(_bulan);

  void _mulaiMasukJikaPerlu() {
    if (_sudahMasuk) return;
    _sudahMasuk = true;
    final kurangi = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (kurangi) {
      _masukCtrl.value = 1.0;
    } else {
      _masukCtrl.forward();
    }
  }

  Widget _masukBagian(double mulai, double selesai, Widget child) {
    final anim = CurvedAnimation(
      parent: _masukCtrl,
      curve: Interval(mulai, selesai, curve: kEaseOut),
    );
    return AnimatedBuilder(
      animation: anim,
      child: child,
      builder: (_, anak) {
        final v = anim.value;
        return Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 12 * (1 - v)),
            child: anak,
          ),
        );
      },
    );
  }

  bool get _bisaBulanDepan {
    final kini = DateTime.now();
    return _bulan.year < kini.year ||
        (_bulan.year == kini.year && _bulan.month < kini.month);
  }

  void _geserBulan(int delta) {
    final baru = DateTime(_bulan.year, _bulan.month + delta);
    final kini = DateTime.now();
    if (baru.year > kini.year ||
        (baru.year == kini.year && baru.month > kini.month)) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _arahBulan = delta >= 0 ? 1 : -1;
      _bulan = baru;
      _data = _muat();
    });
  }

  static String _namaBulan(DateTime b) {
    const nama = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${nama[b.month - 1]} ${b.year}';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<RekapBulan>(
      future: _data,
      builder: (context, snap) {
        final d = snap.data;
        if (d == null) {
          return const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: AppColors.ink,
              ),
            ),
          );
        }
        _mulaiMasukJikaPerlu();
        final totalBulan = d.totalKeluar;
        final totalNw = d.nw.kebutuhan + d.nw.keinginan;
        final labelBulan = _namaBulan(_bulan);
        final kunciBulan = '${_bulan.year}-${_bulan.month}';

        // Judul, pemilih bulan, dan ringkasan dikunci di atas; kartu di bawahnya menggulir.
        return SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Pressable(
                          semanticLabel: 'Kembali',
                          onTap: () => Navigator.of(context).maybePop(),
                          child: const Padding(
                            padding: EdgeInsets.only(right: 10, top: 2),
                            child: Icon(
                              IconsaxPlusLinear.arrow_left,
                              size: 20,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text('Analitik', style: numStyle(size: 20)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Row(
                        children: [
                          Pressable(
                            semanticLabel: 'Bulan sebelumnya',
                            onTap: () => _geserBulan(-1),
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(
                                IconsaxPlusLinear.arrow_left_2,
                                size: 16,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          Expanded(
                            child: ClipRect(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                switchInCurve: kEaseOut,
                                switchOutCurve: kEaseOut,
                                transitionBuilder: (child, anim) =>
                                    FadeTransition(
                                      opacity: anim,
                                      child: SlideTransition(
                                        position: Tween<Offset>(
                                          begin: Offset(_arahBulan * 0.16, 0),
                                          end: Offset.zero,
                                        ).animate(anim),
                                        child: child,
                                      ),
                                    ),
                                child: Text(
                                  labelBulan,
                                  key: ValueKey(labelBulan),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.ink,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Pressable(
                            semanticLabel: 'Bulan berikutnya',
                            onTap: _bisaBulanDepan
                                ? () => _geserBulan(1)
                                : () {},
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(
                                IconsaxPlusLinear.arrow_right_3,
                                size: 16,
                                color: _bisaBulanDepan
                                    ? AppColors.ink
                                    : AppColors.line,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      switchInCurve: kEaseOut,
                      layoutBuilder: (currentChild, previousChildren) => Stack(
                        alignment: Alignment.centerLeft,
                        children: [...previousChildren, ?currentChild],
                      ),
                      child: Text(
                        d.jumlahTransaksi == 0
                            ? '$labelBulan belum ada transaksi'
                            : '${rupiah(totalBulan)} keluar · '
                                  '${d.jumlahTransaksi} transaksi · '
                                  'rata-rata ${rupiah(d.rataRataHarian, ringkas: true)}/hari',
                        key: ValueKey('$kunciBulan-${d.jumlahTransaksi}-$totalBulan'),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                  children: [
                    _masukBagian(
                      0.0,
                      0.55,
                      _KartuMingguan(
                        harian: d.harian14,
                        kunciBulan: kunciBulan,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _masukBagian(
                      0.14,
                      0.70,
                      Row(
                        children: [
                          Expanded(
                            child: _KotakAngka(
                              persen: _persen(d.qris.nominal, totalBulan),
                              label: 'pengeluaran\nlewat QRIS',
                              catatan: '${d.qris.jumlah} transaksi',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _KotakAngka(
                              persen: _persen(d.nw.keinginan, totalNw),
                              label: 'masuk\nkeinginan',
                              catatan: rupiah(d.nw.keinginan, ringkas: true),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _masukBagian(
                      0.26,
                      0.85,
                      _KartuKategori(kategori: d.kategori, total: totalBulan),
                    ),
                    const SizedBox(height: 12),
                    _masukBagian(
                      0.38,
                      1.0,
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: kEaseOut,
                        child: _KartuRincianHarian(
                          key: ValueKey('$kunciBulan-${d.rincianHarian.length}'),
                          rincian: d.rincianHarian,
                          rataRata: d.rataRataHarian,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static int _persen(int bagian, int total) =>
      total <= 0 ? 0 : (bagian * 100 / total).round();
}

/// Rincian total pengeluaran per hari untuk bulan yang sedang dipilih.
class _KartuRincianHarian extends StatelessWidget {
  final List<({DateTime tanggal, int total, int jumlah})> rincian;
  final int rataRata;

  const _KartuRincianHarian({
    super.key,
    required this.rincian,
    required this.rataRata,
  });

  static String _labelTanggal(DateTime d) {
    const bulan = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final kini = DateTime.now();
    final hari = DateTime(d.year, d.month, d.day);
    final ini = DateTime(kini.year, kini.month, kini.day);
    if (hari == ini) return 'Hari ini';
    if (hari == ini.subtract(const Duration(days: 1))) return 'Kemarin';
    return '${d.day} ${bulan[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Rincian per hari', style: numStyle(size: 16)),
              ),
              if (rincian.isNotEmpty)
                Text(
                  'Rata-rata ${rupiah(rataRata, ringkas: true)}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (rincian.isEmpty)
            const Text(
              'Belum ada pengeluaran di bulan ini.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            )
          else
            for (var i = 0; i < rincian.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: AppColors.line),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _labelTanggal(rincian[i].tanggal),
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${rincian[i].jumlah} transaksi',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      rupiah(rincian[i].total),
                      style: numStyle(size: 13.5),
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

/// Kartu hero: total 7 hari terakhir, perbandingan dengan 7 hari
/// sebelumnya, dan batang per hari yang tumbuh halus & bisa diketuk untuk
/// melihat nominal harian. Gradasi lime adalah satu-satunya bidang berwarna
/// di layar (permintaan user mengikuti referensi).
class _KartuMingguan extends StatefulWidget {
  final List<int> harian;
  final String kunciBulan;

  const _KartuMingguan({required this.harian, required this.kunciBulan});

  @override
  State<_KartuMingguan> createState() => _KartuMingguanState();
}

class _KartuMingguanState extends State<_KartuMingguan>
    with SingleTickerProviderStateMixin {
  static const _hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  int? _pilih;

  late final AnimationController _tumbuhCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tumbuhCtrl.status == AnimationStatus.dismissed) {
      final kurangi = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (kurangi) {
        _tumbuhCtrl.value = 1.0;
      } else {
        _tumbuhCtrl.forward();
      }
    }
  }

  @override
  void didUpdateWidget(covariant _KartuMingguan oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kunciBulan != widget.kunciBulan) {
      _pilih = null;
    }
  }

  @override
  void dispose() {
    _tumbuhCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ini = widget.harian.sublist(widget.harian.length - 7);
    final lalu = widget.harian.sublist(0, widget.harian.length - 7);
    final total = ini.fold<int>(0, (s, v) => s + v);
    final totalLalu = lalu.fold<int>(0, (s, v) => s + v);
    final maks = ini.fold<int>(0, math.max);
    final kini = DateTime.now();

    String? banding;
    if (totalLalu > 0) {
      final p = ((total - totalLalu) * 100 / totalLalu).round();
      // Di atas 200% persen sulit dibayangkan ("naik 2204%"), jadi pakai
      // kelipatan: "23x lipat dari 7 hari sebelumnya".
      banding = p == 0
          ? 'sama dengan 7 hari sebelumnya'
          : p >= 200
          ? '${(total / totalLalu).round()}x lipat dari 7 hari sebelumnya'
          : '${p > 0 ? 'naik' : 'turun'} ${p.abs()}% dari 7 hari sebelumnya';
    }

    final tanggalTerpilih = _pilih == null
        ? null
        : DateTime(kini.year, kini.month, kini.day - (6 - _pilih!));

    return Semantics(
      container: true,
      label:
          'Pengeluaran 7 hari terakhir ${rupiah(total)}${banding == null ? '' : ', $banding'}',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(AppColors.lime, Colors.white, 0.55)!,
                AppColors.lime,
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pengeluaran 7 hari',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    switchInCurve: kEaseOut,
                    switchOutCurve: kEaseOut,
                    child: _pilih == null
                        ? const SizedBox.shrink(key: ValueKey('kosong'))
                        : Container(
                            key: ValueKey('pil-$_pilih-${ini[_pilih!]}'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.ink,
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                            ),
                            child: Text(
                              '${_hari[tanggalTerpilih!.weekday - 1]} · ${rupiah(ini[_pilih!], ringkas: true)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              AngkaBergerak(
                nilai: total,
                format: rupiah,
                style: numStyle(size: 30),
              ),
              if (banding != null) ...[
                const SizedBox(height: 2),
                Text(
                  banding,
                  style: const TextStyle(
                    color: AppColors.inkSoft,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                height: 118,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: _batang(
                          indeks: i,
                          nilai: ini[i],
                          maks: maks,
                          hari: DateTime(
                            kini.year,
                            kini.month,
                            kini.day - (6 - i),
                          ),
                          hariIni: i == 6,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _batang({
    required int indeks,
    required int nilai,
    required int maks,
    required DateTime hari,
    required bool hariIni,
  }) {
    const tinggiMaks = 88.0;
    final tinggi = maks <= 0 ? 8.0 : math.max(8.0, tinggiMaks * nilai / maks);
    final terpilih = _pilih == indeks;
    final redup = _pilih != null && !terpilih;
    final mulai = indeks * 0.055;
    final anim = CurvedAnimation(
      parent: _tumbuhCtrl,
      curve: Interval(mulai, (mulai + 0.62).clamp(0.0, 1.0), curve: kEaseOut),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _pilih = terpilih ? null : indeks);
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AnimatedBuilder(
            animation: anim,
            builder: (_, child) => Transform.scale(
              scaleY: anim.value.clamp(0.0, 1.0),
              alignment: Alignment.bottomCenter,
              child: child,
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: kEaseOut,
              height: tinggi,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                color: terpilih
                    ? AppColors.ink
                    : Colors.white.withValues(
                        alpha: redup ? 0.35 : (hariIni ? 0.95 : 0.55),
                      ),
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _hari[hari.weekday - 1],
            style: TextStyle(
              color: terpilih || hariIni ? AppColors.ink : AppColors.inkSoft,
              fontSize: 11.5,
              fontWeight: terpilih || hariIni
                  ? FontWeight.w700
                  : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kotak angka kecil: persen besar, label dua baris, catatan redup.
class _KotakAngka extends StatelessWidget {
  final int persen;
  final String label;
  final String catatan;
  const _KotakAngka({
    required this.persen,
    required this.label,
    required this.catatan,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$persen% ${label.replaceAll('\n', ' ')}, $catatan',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AngkaBergerak(
                nilai: persen,
                format: (v) => '$v%',
                style: numStyle(size: 22),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 13,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                catatan,
                style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kategori sebagai bar horizontal, terbesar di atas, dengan animasi isi bar
/// yang halus saat dibuka maupun saat berpindah bulan.
class _KartuKategori extends StatelessWidget {
  final List<({String kategori, int total})> kategori;
  final int total;
  const _KartuKategori({required this.kategori, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Kategori teratas', style: numStyle(size: 15)),
          const SizedBox(height: 12),
          if (kategori.isEmpty || total <= 0)
            const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Text(
                'Belum ada pengeluaran di siklus ini.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            )
          else
            for (var i = 0; i < kategori.length; i++) _baris(context, kategori[i], i),
        ],
      ),
    );
  }

  Widget _baris(
    BuildContext context,
    ({String kategori, int total}) k,
    int indeks,
  ) {
    final porsi = k.total / total;
    final kurangi = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final durasi = kurangi
        ? Duration.zero
        : Duration(milliseconds: 380 + (indeks * 45).clamp(0, 220));
    return Semantics(
      label:
          '${k.kategori}, ${rupiah(k.total)}, ${(porsi * 100).round()} persen',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      k.kategori,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  Text(
                    '${(porsi * 100).round()}%',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    rupiah(k.total, ringkas: true),
                    style: numStyle(size: 13.5),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, c) => Stack(
                  children: [
                    Container(
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: porsi),
                      duration: durasi,
                      curve: kEaseOut,
                      builder: (_, v, _) => Container(
                        height: 10,
                        width: math.max(10, c.maxWidth * v),
                        decoration: BoxDecoration(
                          color: AppColors.forestCard,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
