import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;

import '../../core/budget/penny_engine.dart';
import '../../core/storage/penny_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/util/rupiah.dart';

/// Lembar atur target anggaran dan tanggal mulai siklus (1–28).
///
/// Bisa dibuka dari ketuk blok **Sisa jatah hari ini** di Beranda maupun dari
/// bagian **Anggaran** di Dompet & atur. Menampilkan pratinjau perkiraan jatah
/// harian secara langsung saat pengguna mengetik target.
class AnggaranSheet extends StatefulWidget {
  final Map<String, Object?>? siklus;

  const AnggaranSheet({super.key, this.siklus});

  static Future<void> buka(
    BuildContext context, {
    Map<String, Object?>? siklus,
  }) async {
    final aktif =
        siklus ??
        (await PennyDatabase.instance.db.query(
          'budget_cycles',
          where: 'aktif = 1',
          limit: 1,
        )).firstOrNull;
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => AnggaranSheet(siklus: aktif),
    );
  }

  @override
  State<AnggaranSheet> createState() => _AnggaranSheetState();
}

class _AnggaranSheetState extends State<AnggaranSheet> {
  late final _target = TextEditingController(
    text: formatRibuan((widget.siklus?['target'] as num?)?.toInt() ?? 0),
  );
  late final _tanggal = TextEditingController(
    text: '${(widget.siklus?['tanggal_mulai'] as num?)?.toInt() ?? 1}',
  );

  @override
  void dispose() {
    _target.dispose();
    _tanggal.dispose();
    super.dispose();
  }

  int _sisaHari(int tglMulai) {
    final kini = DateTime.now();
    final awal = PennyEngine.awalSiklus(kini, tglMulai);
    final akhir = DateTime(awal.year, awal.month + 1, awal.day);
    final hariIni = DateTime(kini.year, kini.month, kini.day);
    return akhir.difference(hariIni).inDays.clamp(1, 31);
  }

  Future<void> _simpan() async {
    final t = parseRupiah(_target.text);
    final tgl = (int.tryParse(_tanggal.text.trim()) ?? 1).clamp(1, 28);
    final kini = DateTime.now();
    await PennyDatabase.instance.db.insert('budget_cycles', {
      'id': widget.siklus?['id'] ?? 'cycle-aktif',
      'target': t,
      'tanggal_mulai': tgl,
      'mulai_pada': PennyEngine.awalSiklus(kini, tgl).toIso8601String(),
      'aktif': 1,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    PennyDatabase.instance.notifyChanged();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final nilai = parseRupiah(_target.text);
    final tgl = (int.tryParse(_tanggal.text.trim()) ?? 1).clamp(1, 28);
    final sisa = _sisaHari(tgl);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Target anggaran', style: numStyle(size: 16)),
              const SizedBox(height: 6),
              const Text(
                'Jatah harian dihitung otomatis dari sisa anggaran dibagi sisa hari siklus.',
                style: TextStyle(color: AppColors.muted, fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              _isian('Target per siklus (Rp)', _target, ribuan: true),
              const SizedBox(height: 12),
              _isian('Siklus dimulai tanggal (1-28)', _tanggal),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  nilai > 0
                      ? 'Perkiraan jatah: ${rupiah(nilai ~/ sisa)} / hari ($sisa hari tersisa)'
                      : 'Isi target anggaran untuk menghitung jatah harian otomatis.',
                  style: TextStyle(
                    color: nilai > 0 ? AppColors.greenInk : AppColors.muted,
                    fontSize: 12.5,
                    fontWeight: nilai > 0 ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.lime,
                  foregroundColor: AppColors.ink,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                onPressed: _simpan,
                child: const Text(
                  'Simpan',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _isian(
    String label,
    TextEditingController c, {
    bool ribuan = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
      ),
      const SizedBox(height: 6),
      TextField(
        controller: c,
        onChanged: (_) => setState(() {}),
        keyboardType: TextInputType.number,
        inputFormatters: ribuan
            ? const [RupiahInputFormatter()]
            : [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(color: AppColors.ink, fontSize: 15),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: AppColors.surfaceAlt,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadii.input),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    ],
  );
}
