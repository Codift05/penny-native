import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/budget/penny_engine.dart';
import '../../core/storage/penny_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/util/rupiah.dart';
import '../../core/widgets/pressable.dart';

/// Ke mana uangnya pergi. Tata letak mengikuti `docs/Referensi/Refrensi
/// Analytic bar.png`: satu kartu hero terang dengan grafik batang, dua kotak
/// angka, lalu kategori sebagai bar horizontal. Semua angka dari SQLite.
class AnalitikScreen extends StatefulWidget {
  const AnalitikScreen({super.key});

  @override
  State<AnalitikScreen> createState() => _AnalitikScreenState();
}

class _AnalitikScreenState extends State<AnalitikScreen> {
  final _db = PennyDatabase.instance;
  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void initState() {
    super.initState();
    _db.changeTick.addListener(_segarkan);
  }

  @override
  void dispose() {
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
    setState(() {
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
        final totalBulan = d.totalKeluar;
        final totalNw = d.nw.kebutuhan + d.nw.keinginan;
        final labelBulan = _namaBulan(_bulan);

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
                            child: Text(
                              labelBulan,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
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
                    Text(
                      d.jumlahTransaksi == 0
                          ? '$labelBulan belum ada transaksi'
                          : '${rupiah(totalBulan)} keluar · '
                                '${d.jumlahTransaksi} transaksi · '
                                'rata-rata ${rupiah(d.rataRataHarian, ringkas: true)}/hari',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                  children: [
                    _KartuMingguan(harian: d.harian14),
                    const SizedBox(height: 12),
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
                    const SizedBox(height: 12),
                    _KartuKategori(kategori: d.kategori, total: totalBulan),
                    const SizedBox(height: 12),
                    _KartuRincianHarian(
                      rincian: d.rincianHarian,
                      rataRata: d.rataRataHarian,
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

  const _KartuRincianHarian({required this.rincian, required this.rataRata});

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
/// sebelumnya, dan batang per hari. Gradasi lime adalah satu-satunya bidang
/// berwarna di layar (permintaan user mengikuti referensi).
class _KartuMingguan extends StatelessWidget {
  final List<int> harian;
  const _KartuMingguan({required this.harian});

  static const _hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  @override
  Widget build(BuildContext context) {
    final ini = harian.sublist(harian.length - 7);
    final lalu = harian.sublist(0, harian.length - 7);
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
              const Text(
                'Pengeluaran 7 hari',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Text(rupiah(total), style: numStyle(size: 30)),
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
    required int nilai,
    required int maks,
    required DateTime hari,
    required bool hariIni,
  }) {
    const tinggiMaks = 88.0;
    final tinggi = maks <= 0 ? 8.0 : math.max(8.0, tinggiMaks * nilai / maks);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          height: tinggi,
          margin: const EdgeInsets.symmetric(horizontal: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: hariIni ? 0.95 : 0.55),
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _hari[hari.weekday - 1],
          style: TextStyle(
            color: hariIni ? AppColors.ink : AppColors.inkSoft,
            fontSize: 11.5,
            fontWeight: hariIni ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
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
              Text('$persen%', style: numStyle(size: 22)),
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

/// Kategori sebagai bar horizontal, terbesar di atas.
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
            for (final k in kategori) _baris(k),
        ],
      ),
    );
  }

  Widget _baris(({String kategori, int total}) k) {
    final porsi = k.total / total;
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
                    Container(
                      height: 10,
                      width: math.max(10, c.maxWidth * porsi),
                      decoration: BoxDecoration(
                        color: AppColors.forestCard,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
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
