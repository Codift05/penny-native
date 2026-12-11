import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/storage/penny_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/util/kategori.dart';
import '../../core/util/rupiah.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/pressable.dart';
import 'detail_transaksi_sheet.dart';
import 'transaksi_tile.dart';

/// Tab 2: riwayat lengkap, dikelompokkan per tanggal.
class TransaksiScreen extends StatefulWidget {
  const TransaksiScreen({super.key});

  @override
  State<TransaksiScreen> createState() => _TransaksiScreenState();
}

class _TransaksiScreenState extends State<TransaksiScreen> {
  final _db = PennyDatabase.instance;
  final _cari = TextEditingController();
  String _query = '';
  String? _kategori;
  bool _hanyaQris = false;

  @override
  void initState() {
    super.initState();
    _db.changeTick.addListener(_segarkan);
  }

  @override
  void dispose() {
    _db.changeTick.removeListener(_segarkan);
    _cari.dispose();
    super.dispose();
  }

  void _segarkan() => setState(() {});

  Future<List<Map<String, Object?>>> _muat() => _db.db.query(
        'transactions',
        orderBy: 'created_at DESC',
        limit: 400,
      );

  bool _cocok(Map<String, Object?> t) {
    if (_hanyaQris && t['metode'] != 'qris') return false;
    if (_kategori != null && t['kategori'] != _kategori) return false;
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return '${t['merchant']} ${t['kategori']} ${t['catatan']}'
        .toLowerCase()
        .contains(q);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, Object?>>>(
      future: _muat(),
      builder: (context, snap) {
        final semua = snap.data ?? const [];
        final rows = semua.where(_cocok).toList();
        final grup = <String, List<Map<String, Object?>>>{};
        for (final t in rows) {
          final d = DateTime.tryParse(t['created_at'] as String? ?? '');
          if (d == null) continue;
          grup.putIfAbsent(_tanggal(d), () => []).add(t);
        }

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
                  Expanded(child: Text('Transaksi', style: numStyle(size: 20))),
                ],
              ),
              const SizedBox(height: 2),
              Text('${rows.length} dari ${semua.length} catatan',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
              const SizedBox(height: 14),
              _kalender(semua),
              const SizedBox(height: 14),
              TextField(
                controller: _cari,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Cari merchant atau kategori',
                  hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13.5),
                  prefixIcon: const Icon(IconsaxPlusLinear.search_normal_1,
                      color: AppColors.ink, size: 19),
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _filter(),
              const SizedBox(height: 16),
              if (grup.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text('Tidak ada transaksi yang cocok.',
                        style: TextStyle(color: AppColors.muted, fontSize: 13)),
                  ),
                )
              else
                for (final g in grup.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, top: 6),
                    child: Row(
                      children: [
                        Expanded(child: Text(g.key, style: numStyle(size: 14))),
                        Text(
                            rupiah(
                                g.value.fold<int>(
                                    0,
                                    (s, t) => s +
                                        ((t['nominal'] as num?)?.toInt() ?? 0)),
                                ringkas: true),
                            style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  for (final t in g.value)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TransaksiTile(t, onTap: () => DetailTransaksiSheet.buka(context, t)),
                    ),
                ],
            ],
          ),
        );
      },
    );
  }

  static String _tanggal(DateTime d) {
    const bulan = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    final kini = DateTime.now();
    final hari = DateTime(d.year, d.month, d.day);
    final ini = DateTime(kini.year, kini.month, kini.day);
    if (hari == ini) return 'Hari ini';
    if (hari == ini.subtract(const Duration(days: 1))) return 'Kemarin';
    return '${d.day} ${bulan[d.month - 1]} ${d.year}';
  }

  Widget _filter() => SizedBox(
        height: 34,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            _chip('QRIS saja', _hanyaQris,
                () => setState(() => _hanyaQris = !_hanyaQris)),
            _chip('Semua kategori', _kategori == null,
                () => setState(() => _kategori = null)),
            for (final k in kKategori)
              _chip(k, _kategori == k, () => setState(() => _kategori = k)),
          ],
        ),
      );

  Widget _chip(String label, bool aktif, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Pressable(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: kEaseOut,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            decoration: BoxDecoration(
              color: aktif ? AppColors.ink : AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              boxShadow: aktif ? null : AppShadows.soft,
            ),
            child: Text(label,
                style: TextStyle(
                    color: aktif ? Colors.white : AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ),
        ),
      );

  /// Heatmap 5 minggu terakhir: makin gelap, makin besar pengeluarannya.
  Widget _kalender(List<Map<String, Object?>> semua) {
    final kini = DateTime.now();
    final perHari = <DateTime, int>{};
    for (final t in semua) {
      if (t['tipe'] != 'expense') continue;
      final d = DateTime.tryParse(t['created_at'] as String? ?? '');
      if (d == null) continue;
      final k = DateTime(d.year, d.month, d.day);
      perHari[k] = (perHari[k] ?? 0) + ((t['nominal'] as num?)?.toInt() ?? 0);
    }
    final maks = perHari.values.fold<int>(1, (m, v) => v > m ? v : m);
    final mulai = DateTime(kini.year, kini.month, kini.day)
        .subtract(Duration(days: 34 + (kini.weekday - 1)));

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Pola pengeluaran 5 minggu',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 10),
          Column(
            children: [
              for (var w = 0; w < 5; w++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    children: [
                      for (var h = 0; h < 7; h++)
                        Expanded(
                          child: _kotak(
                              mulai.add(Duration(days: w * 7 + h)), perHari, maks, kini),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kotak(DateTime hari, Map<DateTime, int> perHari, int maks, DateTime kini) {
    final depan = hari.isAfter(DateTime(kini.year, kini.month, kini.day));
    final total = perHari[hari] ?? 0;
    final intensitas = total == 0 ? 0.0 : (total / maks).clamp(0.12, 1.0);
    return Container(
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 2.5),
      decoration: BoxDecoration(
        color: depan
            ? AppColors.surfaceAlt.withValues(alpha: 0.4)
            : total == 0
                ? AppColors.surfaceAlt
                : AppColors.green.withValues(alpha: intensitas),
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }
}
