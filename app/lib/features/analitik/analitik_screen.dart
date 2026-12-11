import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/budget/penny_engine.dart';
import '../../core/storage/penny_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';
import '../../core/util/rupiah.dart';
import '../../core/widgets/app_card.dart';

/// Tab 3: ke mana uangnya pergi.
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

  void _segarkan() => setState(() {});

  Future<_DataAnalitik> _muat() async {
    final e = PennyEngine.instance;
    return _DataAnalitik(
      kategori: await e.perKategori(),
      nw: await e.needsVsWants(),
      qris: await e.qrisSiklus(),
      ringkasan: await e.ringkasanHariIni(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DataAnalitik>(
      future: _muat(),
      builder: (context, snap) {
        final d = snap.data;
        if (d == null) {
          return const Center(
            child: SizedBox(
              width: 24, height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.ink),
            ),
          );
        }
        final totalKategori =
            d.kategori.fold<int>(0, (s, k) => s + k.total);
        final totalNw = d.nw.kebutuhan + d.nw.keinginan;

        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            children: [
              Row(
                children: [
                  Pressable(
                    semanticLabel: 'Kembali',
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const Padding(
                      padding: EdgeInsets.only(right: 10, top: 2),
                      child: Icon(IconsaxPlusLinear.arrow_left,
                          size: 20, color: AppColors.ink),
                    ),
                  ),
                  Expanded(child: Text('Analitik', style: numStyle(size: 20))),
                ],
              ),
              const SizedBox(height: 2),
              const Text('Siklus anggaran berjalan',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
              const SizedBox(height: 16),
              _kebocoranQris(d, totalKategori),
              const SizedBox(height: 24),
              Text('Distribusi kategori', style: numStyle(size: 15)),
              const SizedBox(height: 10),
              if (totalKategori == 0)
                const AppCard(
                  child: Text('Belum ada pengeluaran di siklus ini.',
                      style: TextStyle(color: AppColors.muted, fontSize: 13)),
                )
              else
                AppCard(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 168,
                        child: CustomPaint(
                          painter: _DonutPainter(d.kategori, totalKategori),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(rupiah(totalKategori, ringkas: true),
                                    style: numStyle(size: 19)),
                                const Text('total keluar',
                                    style: TextStyle(
                                        color: AppColors.muted, fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      for (var i = 0; i < d.kategori.length; i++)
                        _barisKategori(d.kategori[i], i, totalKategori),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
              Text('Kebutuhan vs Keinginan', style: numStyle(size: 15)),
              const SizedBox(height: 10),
              _needsWants(d.nw, totalNw),
              const SizedBox(height: 16),
              const Text(
                  'Angka dihitung dari transaksi yang tersimpan di perangkat ini.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.4)),
            ],
          ),
        );
      },
    );
  }

  /// Evaluasi kebocoran QRIS: porsi QRIS terhadap seluruh pengeluaran siklus.
  Widget _kebocoranQris(_DataAnalitik d, int total) {
    final porsi = total == 0 ? 0.0 : d.qris.nominal / total * 100;
    final rataPerTransaksi =
        d.qris.jumlah == 0 ? 0 : (d.qris.nominal / d.qris.jumlah).round();
    final tinggi = porsi >= 60;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.inkDeep,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Kebocoran QRIS',
              style: TextStyle(color: AppColors.onDark, fontSize: 12.5)),
          const SizedBox(height: 8),
          Text('${porsi.toStringAsFixed(0)}% pengeluaranmu lewat QRIS',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  height: 1.35)),
          const SizedBox(height: 8),
          Text(
            d.qris.jumlah == 0
                ? 'Belum ada transaksi QRIS di siklus ini.'
                : '${d.qris.jumlah} transaksi, rata-rata ${rupiah(rataPerTransaksi, ringkas: true)} sekali bayar. '
                    '${tinggi ? 'Nominal kecil yang sering biasanya paling tidak terasa.' : 'Porsinya masih wajar.'}',
            style: const TextStyle(
                color: AppColors.onDark, fontSize: 12.5, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _barisKategori(({String kategori, int total}) k, int i, int total) {
    final persen = total == 0 ? 0.0 : k.total / total;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 10, height: 10,
            decoration: BoxDecoration(
                color: _DonutPainter.warna(i), shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(k.kategori,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
          Text('${(persen * 100).toStringAsFixed(0)}%',
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(width: 12),
          SizedBox(
            width: 76,
            child: Text(rupiah(k.total, ringkas: true),
                textAlign: TextAlign.end, style: numStyle(size: 13)),
          ),
        ],
      ),
    );
  }

  Widget _needsWants(({int kebutuhan, int keinginan}) nw, int total) {
    final pIngin = total == 0 ? 0.0 : nw.keinginan / total;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Kebutuhan',
                        style: TextStyle(color: AppColors.muted, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(rupiah(nw.kebutuhan, ringkas: true),
                        style: numStyle(size: 18, color: AppColors.green)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Keinginan',
                      style: TextStyle(color: AppColors.muted, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(rupiah(nw.keinginan, ringkas: true),
                      style: numStyle(size: 18, color: AppColors.warning)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  Expanded(
                    flex: ((1 - pIngin) * 1000).round().clamp(1, 1000),
                    child: Container(color: AppColors.green),
                  ),
                  Expanded(
                    flex: (pIngin * 1000).round().clamp(1, 1000),
                    child: Container(color: AppColors.warning),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            total == 0
                ? 'Belum ada data di siklus ini.'
                : '${(pIngin * 100).toStringAsFixed(0)}% pengeluaran masuk kategori keinginan.',
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _DataAnalitik {
  final List<({String kategori, int total})> kategori;
  final ({int kebutuhan, int keinginan}) nw;
  final ({int jumlah, int nominal}) qris;
  final RingkasanHarian ringkasan;
  const _DataAnalitik({
    required this.kategori,
    required this.nw,
    required this.qris,
    required this.ringkasan,
  });
}

class _DonutPainter extends CustomPainter {
  final List<({String kategori, int total})> data;
  final int total;
  const _DonutPainter(this.data, this.total);

  /// Satu rangkaian warna tetap supaya legenda dan donat selalu cocok.
  static Color warna(int i) => const [
        AppColors.green,
        AppColors.ink,
        AppColors.warning,
        AppColors.greenBright,
        AppColors.loss,
        AppColors.muted,
      ][i % 6];

  @override
  void paint(Canvas canvas, Size size) {
    if (total <= 0) return;
    final r = math.min(size.width, size.height) / 2 - 8;
    final c = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: c, radius: r);
    var mulai = -math.pi / 2;
    for (var i = 0; i < data.length; i++) {
      final sapu = data[i].total / total * math.pi * 2;
      canvas.drawArc(
        rect,
        mulai + 0.015,
        math.max(sapu - 0.03, 0.01),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22
          ..strokeCap = StrokeCap.butt
          ..color = warna(i),
      );
      mulai += sapu;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.total != total || old.data.length != data.length;
}
