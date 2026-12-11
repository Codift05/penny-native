import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;

import 'dart:io';

import 'package:open_filex/open_filex.dart';

import '../../core/budget/penny_engine.dart';
import '../../core/export/penny_exporter.dart';
import '../../core/storage/penny_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/util/rupiah.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/pressable.dart';

/// Tab 4: saldo dompet, target anggaran, preset, export, dan cadangan.
class DompetScreen extends StatefulWidget {
  const DompetScreen({super.key});

  @override
  State<DompetScreen> createState() => _DompetScreenState();
}

class _DompetScreenState extends State<DompetScreen> {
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

  Future<_DataDompet> _muat() async => _DataDompet(
        akun: await _db.db.query('accounts', orderBy: 'urutan'),
        preset: await _db.db.query('presets', orderBy: 'urutan'),
        siklus: (await _db.db.query('budget_cycles',
                where: 'aktif = 1', limit: 1))
            .firstOrNull,
        ringkasan: await PennyEngine.instance.ringkasanHariIni(),
      );

  Future<void> _aturAnggaran(Map<String, Object?>? siklus) async {
    final target = TextEditingController(
        text: '${(siklus?['target'] as num?)?.toInt() ?? 0}');
    final tanggal = TextEditingController(
        text: '${(siklus?['tanggal_mulai'] as num?)?.toInt() ?? 1}');
    final simpan = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Target anggaran', style: numStyle(size: 16)),
                const SizedBox(height: 6),
                const Text(
                    'Jatah harian dihitung dari target ini dibagi sisa hari siklus.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
                const SizedBox(height: 16),
                _isian('Target per siklus (Rp)', target),
                const SizedBox(height: 12),
                _isian('Siklus dimulai tanggal (1-28)', tanggal),
                const SizedBox(height: 18),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.lime,
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill)),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Simpan',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (simpan == true) {
      final t = int.tryParse(target.text.trim()) ?? 0;
      final tgl = (int.tryParse(tanggal.text.trim()) ?? 1).clamp(1, 28);
      final kini = DateTime.now();
      await _db.db.insert(
        'budget_cycles',
        {
          'id': siklus?['id'] ?? 'cycle-aktif',
          'target': t,
          'tanggal_mulai': tgl,
          'mulai_pada': PennyEngine.awalSiklus(kini, tgl).toIso8601String(),
          'aktif': 1,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      _db.notifyChanged();
    }
    target.dispose();
    tanggal.dispose();
  }

  static Widget _isian(String label, TextEditingController c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
          const SizedBox(height: 6),
          TextField(
            controller: c,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: AppColors.ink, fontSize: 15),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: AppColors.surfaceAlt,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.input),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DataDompet>(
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
        final totalSaldo = d.akun.fold<int>(
            0, (s, a) => s + ((a['saldo'] as num?)?.toInt() ?? 0));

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
                  Expanded(child: Text('Dompet & atur', style: numStyle(size: 20))),
                ],
              ),
              const SizedBox(height: 2),
              const Text('Saldo, anggaran, dan cadangan data',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.inkDeep,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total saldo semua dompet',
                        style: TextStyle(color: AppColors.onDark, fontSize: 12.5)),
                    const SizedBox(height: 8),
                    Text(rupiah(totalSaldo),
                        style: numStyle(size: 28, color: Colors.white)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text('Dompet', style: numStyle(size: 15)),
              const SizedBox(height: 10),
              for (final a in d.akun)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    child: Row(
                      children: [
                        Container(
                          width: 38, height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                              switch (a['jenis']) {
                                'bank' => IconsaxPlusLinear.bank,
                                'ewallet' => IconsaxPlusLinear.wallet_3,
                                _ => IconsaxPlusLinear.money_3,
                              },
                              size: 18, color: AppColors.ink),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(a['nama'] as String? ?? '-',
                              style: const TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600)),
                        ),
                        Text(rupiah((a['saldo'] as num?)?.toInt() ?? 0, ringkas: true),
                            style: numStyle(size: 14)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              Text('Anggaran', style: numStyle(size: 15)),
              const SizedBox(height: 10),
              AppCard(
                onTap: () => _aturAnggaran(d.siklus),
                child: Row(
                  children: [
                    const Icon(IconsaxPlusLinear.wallet_check,
                        size: 20, color: AppColors.ink),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              rupiah((d.siklus?['target'] as num?)?.toInt() ?? 0),
                              style: numStyle(size: 15)),
                          const SizedBox(height: 2),
                          Text(
                              'Mulai tanggal ${(d.siklus?['tanggal_mulai'] as num?)?.toInt() ?? 1} · sisa ${d.ringkasan.sisaHariSiklus} hari',
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    const Icon(IconsaxPlusLinear.arrow_right_3,
                        size: 16, color: AppColors.muted),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text('Preset pengeluaran rutin', style: numStyle(size: 15)),
              const SizedBox(height: 10),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < d.preset.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: AppColors.line),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(d.preset[i]['label'] as String? ?? '-',
                                  style: const TextStyle(
                                      color: AppColors.ink,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600)),
                            ),
                            Text(
                                rupiah(
                                    (d.preset[i]['nominal'] as num?)?.toInt() ?? 0,
                                    ringkas: true),
                                style: numStyle(size: 13)),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text('Data', style: numStyle(size: 15)),
              const SizedBox(height: 10),
              _aksiData(),
              const SizedBox(height: 16),
              const Text(
                  'Seluruh data tersimpan di perangkat ini saja. Tidak ada server, tidak ada akun.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.4)),
            ],
          ),
        );
      },
    );
  }

  Widget _aksiData() => AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _baris(IconsaxPlusLinear.document_text, 'Export PDF',
                'Ringkasan siklus siap cetak',
                () => _kerjakan('Membuat PDF', PennyExporter.instance.exportPdf)),
            const Divider(height: 1, color: AppColors.line),
            _baris(IconsaxPlusLinear.document_download, 'Export CSV',
                'Satu baris per transaksi',
                () => _kerjakan('Membuat CSV', PennyExporter.instance.exportCsv)),
            const Divider(height: 1, color: AppColors.line),
            _baris(IconsaxPlusLinear.archive_book, 'Cadangkan data',
                'Simpan seluruh catatan jadi berkas JSON',
                () => _kerjakan('Mencadangkan', PennyExporter.instance.cadangkan)),
            const Divider(height: 1, color: AppColors.line),
            _baris(IconsaxPlusLinear.refresh_left_square, 'Pulihkan data',
                'Ganti isi aplikasi dari berkas cadangan', _pulihkan),
          ],
        ),
      );

  /// Jalankan [kerja], lalu beri tahu hasilnya. Semua berkas ditulis ke
  /// folder dokumen aplikasi; tidak ada yang dikirim ke mana pun.
  Future<void> _kerjakan(String judul, Future<File> Function() kerja) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(SnackBar(content: Text('$judul...')));
    try {
      final f = await kerja();
      if (!mounted) return;
      final hasil = await OpenFilex.open(f.path);
      if (!mounted) return;
      if (hasil.type != ResultType.done) {
        messenger.showSnackBar(
          SnackBar(content: Text('Tersimpan di ${f.path}')),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('$judul gagal: $e')));
      }
    }
  }

  Future<void> _pulihkan() async {
    final messenger = ScaffoldMessenger.of(context);
    final berkas = await PennyExporter.instance.daftarCadangan();
    if (!mounted) return;
    if (berkas.isEmpty) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Belum ada berkas cadangan. Cadangkan data dulu.')));
      return;
    }
    final pilih = await showModalBottomSheet<File>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Pulihkan dari cadangan', style: numStyle(size: 16)),
              const SizedBox(height: 6),
              const Text(
                  'Seluruh catatan saat ini akan diganti. Tidak bisa dibatalkan.',
                  style: TextStyle(color: AppColors.loss, fontSize: 12.5)),
              const SizedBox(height: 14),
              for (final f in berkas.take(8))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Pressable(
                    onTap: () => Navigator.of(ctx).pop(f),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 13),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(AppRadii.tile),
                      ),
                      child: Text(f.uri.pathSegments.last,
                          style: const TextStyle(
                              color: AppColors.ink, fontSize: 12.5)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (pilih == null || !mounted) return;
    try {
      await PennyExporter.instance.pulihkan(pilih);
      if (mounted) {
        messenger.showSnackBar(
            const SnackBar(content: Text('Data dipulihkan dari cadangan.')));
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('Gagal memulihkan: $e')));
      }
    }
  }

  Widget _baris(IconData ikon, String judul, String sub, VoidCallback onTap) => Pressable(
        semanticLabel: judul,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Icon(ikon, size: 20, color: AppColors.ink),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(judul,
                        style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(sub,
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12)),
                  ],
                ),
              ),
              const Icon(IconsaxPlusLinear.arrow_right_3,
                  size: 16, color: AppColors.muted),
            ],
          ),
        ),
      );
}

class _DataDompet {
  final List<Map<String, Object?>> akun;
  final List<Map<String, Object?>> preset;
  final Map<String, Object?>? siklus;
  final RingkasanHarian ringkasan;
  const _DataDompet({
    required this.akun,
    required this.preset,
    required this.siklus,
    required this.ringkasan,
  });
}
