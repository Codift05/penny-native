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
  /// berubah (`changeTick`) dan data lama tetap tampil selama memuat.
  late Future<_DataAnalitik> _data = _muat();

  void _segarkan() => setState(() {
    _data = _muat();
  });

  Future<_DataAnalitik> _muat() async {
    final e = PennyEngine.instance;
    return _DataAnalitik(
      kategori: await e.perKategori(),
      nw: await e.needsVsWants(),
      qris: await e.qrisSiklus(),
      harian: await e.pengeluaranHarian(hari: 14),
      jumlahTransaksi: await e.jumlahTransaksiSiklus(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DataAnalitik>(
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
        final totalSiklus = d.kategori.fold<int>(0, (s, k) => s + k.total);
        final totalNw = d.nw.kebutuhan + d.nw.keinginan;

        // Judul dan ringkasan dikunci di atas; kartu di bawahnya menggulir.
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
                    const SizedBox(height: 2),
                    // Ringkasan siklus berjalan. Dulu ada di bawah judul Transaksi;
                    // dipindah ke sini atas permintaan user supaya layar Transaksi
                    // hanya berisi daftar.
                    Text(
                      d.jumlahTransaksi == 0
                          ? 'Siklus ini belum ada transaksi'
                          : 'Siklus ini · ${rupiah(totalSiklus, ringkas: true)} keluar · '
                                '${d.jumlahTransaksi} transaksi',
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
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  children: [
                    _KartuMingguan(harian: d.harian),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _KotakAngka(
                            persen: _persen(d.qris.nominal, totalSiklus),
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
                    _KartuKategori(kategori: d.kategori, total: totalSiklus),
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

class _DataAnalitik {
  final List<({String kategori, int total})> kategori;
  final ({int kebutuhan, int keinginan}) nw;
  final ({int jumlah, int nominal}) qris;

  /// 14 hari terakhir, hari ini paling akhir.
  final List<int> harian;

  /// Banyaknya transaksi dalam siklus berjalan.
  final int jumlahTransaksi;

  const _DataAnalitik({
    required this.jumlahTransaksi,
    required this.kategori,
    required this.nw,
    required this.qris,
    required this.harian,
  });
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
