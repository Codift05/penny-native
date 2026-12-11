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

  Future<List<Map<String, Object?>>> _muat() =>
      _db.db.query('transactions', orderBy: 'created_at DESC', limit: 400);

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
                      child: Icon(
                        IconsaxPlusLinear.arrow_left,
                        size: 20,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  Expanded(child: Text('Transaksi', style: numStyle(size: 20))),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _cari,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: 'Cari merchant atau kategori',
                        hintStyle: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13.5,
                        ),
                        prefixIcon: const Icon(
                          IconsaxPlusLinear.search_normal_1,
                          color: AppColors.ink,
                          size: 19,
                        ),
                        isDense: true,
                        filled: true,
                        fillColor: AppColors.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _tombolSaring(),
                ],
              ),
              if (_kategori != null || _hanyaQris) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (_kategori != null)
                      _chipAktif(
                        labelPendek(_kategori!),
                        () => setState(() => _kategori = null),
                      ),
                    if (_hanyaQris)
                      _chipAktif(
                        'Hanya QRIS',
                        () => setState(() => _hanyaQris = false),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              if (grup.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      'Tidak ada transaksi yang cocok.',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                  ),
                )
              else
                for (final g in grup.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            g.key,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        // Satu transaksi: totalnya sama dengan barisnya.
                        if (g.value.length > 1)
                          Text(
                            rupiah(
                              g.value.fold<int>(
                                0,
                                (s, t) =>
                                    s + ((t['nominal'] as num?)?.toInt() ?? 0),
                              ),
                              ringkas: true,
                            ),
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Satu kartu per hari, baris dipisah garis tipis (pola
                  // yang sama dengan daftar di Beranda).
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 2,
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < g.value.length; i++) ...[
                          if (i > 0)
                            const Divider(height: 1, color: AppColors.line),
                          TransaksiTile(
                            g.value[i],
                            onTap: () =>
                                DetailTransaksiSheet.buka(context, g.value[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          ),
        );
      },
    );
  }

  static String _tanggal(DateTime d) {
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
    return '${d.day} ${bulan[d.month - 1]} ${d.year}';
  }

  /// Tombol saring di samping kolom cari. Pilihan kategori dan QRIS jarang
  /// dipakai, jadi disimpan di lembar bawah alih-alih deretan chip yang
  /// selalu tampil. Titik lime menandai ada saringan aktif.
  Widget _tombolSaring() {
    final aktif = _kategori != null || _hanyaQris;
    return Pressable(
      semanticLabel: aktif ? 'Saring, ada saringan aktif' : 'Saring',
      onTap: _bukaSaring,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: aktif ? AppColors.ink : AppColors.surface,
          shape: BoxShape.circle,
        ),
        child: Icon(
          IconsaxPlusLinear.setting_4,
          size: 19,
          color: aktif ? Colors.white : AppColors.ink,
        ),
      ),
    );
  }

  /// Chip saringan aktif; diketuk untuk melepas.
  Widget _chipAktif(String label, VoidCallback lepas) => Pressable(
    semanticLabel: 'Lepas saringan $label',
    onTap: lepas,
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 7, 9, 7),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 6),
          const Icon(
            IconsaxPlusLinear.close_circle,
            size: 15,
            color: Colors.white,
          ),
        ],
      ),
    ),
  );

  Future<void> _bukaSaring() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLembar) {
          void ubah(VoidCallback f) {
            setState(f);
            setLembar(() {});
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.line,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Saring', style: numStyle(size: 17)),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _pilihan(
                        'Semua',
                        null,
                        _kategori == null,
                        () => ubah(() => _kategori = null),
                      ),
                      for (final k in kKategori)
                        _pilihan(
                          labelPendek(k),
                          ikonKategori(k),
                          _kategori == k,
                          () =>
                              ubah(() => _kategori = _kategori == k ? null : k),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1, color: AppColors.line),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _hanyaQris,
                    onChanged: (v) => ubah(() => _hanyaQris = v),
                    activeTrackColor: AppColors.lime,
                    activeThumbColor: AppColors.ink,
                    title: const Text(
                      'Hanya QRIS',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _pilihan(
    String label,
    IconData? ikon,
    bool aktif,
    VoidCallback onTap,
  ) => Pressable(
    semanticLabel: label,
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: kEaseOut,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: aktif ? AppColors.ink : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ikon != null) ...[
            Icon(ikon, size: 15, color: aktif ? Colors.white : AppColors.ink),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              color: aktif ? Colors.white : AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}
