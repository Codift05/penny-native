import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../core/widgets/gambar_merchant.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/tumpukan_dompet.dart';
import '../../core/storage/master_repository.dart';
import '../../core/util/kategori.dart';
import 'atur_sheet.dart';
import 'preset_sheet.dart';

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

  /// Data disimpan, bukan dibuat di `build`. Dulu `future: _muat()` ada di
  /// dalam build sehingga setiap gambar ulang (animasi tekan, ketikan)
  /// menjalankan semua query lagi. Sekarang query hanya jalan saat data
  /// berubah (`changeTick`) dan data lama tetap tampil selama memuat.
  late Future<_DataDompet> _data = _muat();

  void _segarkan() => setState(() {
    _data = _muat();
  });

  Future<_DataDompet> _muat() async => _DataDompet(
    akun: await _db.db.query('accounts', orderBy: 'urutan'),
    preset: await _db.db.query('presets', orderBy: 'urutan'),
    siklus: (await _db.db.query(
      'budget_cycles',
      where: 'aktif = 1',
      limit: 1,
    )).firstOrNull,
    ringkasan: await PennyEngine.instance.ringkasanHariIni(),
    kategori: await MasterRepository.instance.kategori(),
  );

  Future<void> _aturAnggaran(Map<String, Object?>? siklus) async {
    final target = TextEditingController(
      text: formatRibuan((siklus?['target'] as num?)?.toInt() ?? 0),
    );
    final tanggal = TextEditingController(
      text: '${(siklus?['tanggal_mulai'] as num?)?.toInt() ?? 1}',
    );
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
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
                const SizedBox(height: 16),
                _isian('Target per siklus (Rp)', target, ribuan: true),
                const SizedBox(height: 12),
                _isian('Siklus dimulai tanggal (1-28)', tanggal),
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
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text(
                    'Simpan',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (simpan == true) {
      final t = parseRupiah(target.text);
      final tgl = (int.tryParse(tanggal.text.trim()) ?? 1).clamp(1, 28);
      final kini = DateTime.now();
      await _db.db.insert('budget_cycles', {
        'id': siklus?['id'] ?? 'cycle-aktif',
        'target': t,
        'tanggal_mulai': tgl,
        'mulai_pada': PennyEngine.awalSiklus(kini, tgl).toIso8601String(),
        'aktif': 1,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      _db.notifyChanged();
    }
    target.dispose();
    tanggal.dispose();
  }

  static Widget _isian(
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

  Widget _barisAkun(Map<String, Object?> a) => Pressable(
    semanticLabel: 'Ubah dompet ${a['nama']}',
    onTap: () => DompetSheet.buka(context, dompet: a),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.surfaceAlt,
              shape: BoxShape.circle,
            ),
            child: Icon(
              switch (a['jenis']) {
                'bank' => IconsaxPlusLinear.bank,
                'ewallet' => IconsaxPlusLinear.wallet_3,
                _ => IconsaxPlusLinear.money_3,
              },
              size: 16,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              a['nama'] as String? ?? '-',
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            rupiah((a['saldo'] as num?)?.toInt() ?? 0, ringkas: true),
            style: numStyle(size: 14),
          ),
        ],
      ),
    ),
  );

  /// Baris terakhir daftar: lingkaran lime + label, untuk menambah item.
  Widget _barisTambah(String label, VoidCallback onTap) => Pressable(
    semanticLabel: label,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: AppColors.lime,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              IconsaxPlusLinear.add,
              size: 18,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _barisKategori(Kategori k, List<Kategori> semua) => Pressable(
    semanticLabel: 'Ubah kategori ${k.nama}',
    onTap: () => KategoriSheet.buka(context, kategori: k, semua: semua),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.surfaceAlt,
              shape: BoxShape.circle,
            ),
            child: Icon(
              ikonKategori(k.nama, kunci: k.ikon),
              size: 16,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              k.nama,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Icon(
            IconsaxPlusLinear.arrow_right_3,
            size: 16,
            color: AppColors.muted,
          ),
        ],
      ),
    ),
  );

  /// Satu baris preset: gambar (logo merchant atau ikon kategori), nama,
  /// merchant bila ada, dan nominal. Ketuk untuk mengubah.
  Widget _barisPreset(Map<String, Object?> p) {
    final label = p['label'] as String? ?? '-';
    final merchant = (p['merchant'] as String? ?? '').trim();
    return Pressable(
      semanticLabel: 'Ubah preset $label',
      onTap: () => PresetSheet.buka(context, preset: p),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            GambarMerchant(
              kategori: p['kategori'] as String? ?? '',
              merchant: merchant,
              nama: label,
              ukuran: 34,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (merchant.isNotEmpty)
                    Text(
                      merchant,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            Text(
              rupiah((p['nominal'] as num?)?.toInt() ?? 0, ringkas: true),
              style: numStyle(size: 13),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DataDompet>(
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
        final totalSaldo = d.akun.fold<int>(
          0,
          (s, a) => s + ((a['saldo'] as num?)?.toInt() ?? 0),
        );

        // Kebalikan Beranda: latar terang, kartu dompet hijau yang sama
        // (bisa digeser) jadi satu-satunya elemen gelap dan langsung menonjol.
        // Total saldo ada di strip lime kartu, jadi tidak diulang.
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: ColoredBox(
            color: AppColors.bg,
            // Judul dan tombol kembali dikunci di atas; kartu dompet dan
            // bagian lain menggulir di bawahnya.
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
                    child: Row(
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
                          child: Text(
                            'Dompet & atur',
                            style: numStyle(size: 20),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                            child: TumpukanDompet(
                              dompet: d.akun,
                              totalSemua: totalSaldo,
                            ),
                          ),
                        ),
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: 20),
                                Text('Dompet', style: numStyle(size: 15)),
                                const SizedBox(height: 10),
                                // Satu kartu bergaris pemisah, sama dengan daftar preset di
                                // bawahnya dan daftar transaksi di Beranda.
                                AppCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 4,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (
                                        var i = 0;
                                        i < d.akun.length;
                                        i++
                                      ) ...[
                                        if (i > 0)
                                          const Divider(
                                            height: 1,
                                            color: AppColors.line,
                                          ),
                                        _barisAkun(d.akun[i]),
                                      ],
                                      const Divider(
                                        height: 1,
                                        color: AppColors.line,
                                      ),
                                      _barisTambah(
                                        'Tambah dompet',
                                        () => DompetSheet.buka(context),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text('Anggaran', style: numStyle(size: 15)),
                                const SizedBox(height: 10),
                                AppCard(
                                  onTap: () => _aturAnggaran(d.siklus),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        IconsaxPlusLinear.wallet_check,
                                        size: 20,
                                        color: AppColors.ink,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              rupiah(
                                                (d.siklus?['target'] as num?)
                                                        ?.toInt() ??
                                                    0,
                                              ),
                                              style: numStyle(size: 15),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Mulai tanggal ${(d.siklus?['tanggal_mulai'] as num?)?.toInt() ?? 1} · sisa ${d.ringkasan.sisaHariSiklus} hari',
                                              style: const TextStyle(
                                                color: AppColors.muted,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        IconsaxPlusLinear.arrow_right_3,
                                        size: 16,
                                        color: AppColors.muted,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'Preset pengeluaran rutin',
                                  style: numStyle(size: 15),
                                ),
                                const SizedBox(height: 10),
                                AppCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 4,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (
                                        var i = 0;
                                        i < d.preset.length;
                                        i++
                                      ) ...[
                                        if (i > 0)
                                          const Divider(
                                            height: 1,
                                            color: AppColors.line,
                                          ),
                                        _barisPreset(d.preset[i]),
                                      ],
                                      if (d.preset.isNotEmpty)
                                        const Divider(
                                          height: 1,
                                          color: AppColors.line,
                                        ),
                                      _barisTambah(
                                        'Tambah preset',
                                        () => PresetSheet.buka(context),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text('Kategori', style: numStyle(size: 15)),
                                const SizedBox(height: 10),
                                AppCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 4,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (
                                        var i = 0;
                                        i < d.kategori.length;
                                        i++
                                      ) ...[
                                        if (i > 0)
                                          const Divider(
                                            height: 1,
                                            color: AppColors.line,
                                          ),
                                        _barisKategori(
                                          d.kategori[i],
                                          d.kategori,
                                        ),
                                      ],
                                      const Divider(
                                        height: 1,
                                        color: AppColors.line,
                                      ),
                                      _barisTambah(
                                        'Tambah kategori',
                                        () => KategoriSheet.buka(
                                          context,
                                          semua: d.kategori,
                                        ),
                                      ),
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
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12,
                                    height: 1.4,
                                  ),
                                ),
                              ],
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
      },
    );
  }

  Widget _aksiData() => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _baris(
          IconsaxPlusLinear.document_text,
          'Export PDF',
          'Ringkasan siklus siap cetak',
          () => _kerjakan('Membuat PDF', PennyExporter.instance.exportPdf),
        ),
        const Divider(height: 1, color: AppColors.line),
        _baris(
          IconsaxPlusLinear.document_download,
          'Export CSV',
          'Satu baris per transaksi',
          () => _kerjakan('Membuat CSV', PennyExporter.instance.exportCsv),
        ),
        const Divider(height: 1, color: AppColors.line),
        _baris(
          IconsaxPlusLinear.archive_book,
          'Cadangkan data',
          'Simpan seluruh catatan jadi berkas JSON',
          () => _kerjakan('Mencadangkan', PennyExporter.instance.cadangkan),
        ),
        const Divider(height: 1, color: AppColors.line),
        _baris(
          IconsaxPlusLinear.refresh_left_square,
          'Pulihkan data',
          'Ganti isi aplikasi dari berkas cadangan',
          _pulihkan,
        ),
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
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Belum ada berkas cadangan. Cadangkan data dulu.'),
        ),
      );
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
                style: TextStyle(color: AppColors.loss, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              for (final f in berkas.take(8))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Pressable(
                    onTap: () => Navigator.of(ctx).pop(f),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(AppRadii.tile),
                      ),
                      child: Text(
                        f.uri.pathSegments.last,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 12.5,
                        ),
                      ),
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
          const SnackBar(content: Text('Data dipulihkan dari cadangan.')),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('Gagal memulihkan: $e')));
      }
    }
  }

  Widget _baris(IconData ikon, String judul, String sub, VoidCallback onTap) =>
      Pressable(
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
                    Text(
                      judul,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                IconsaxPlusLinear.arrow_right_3,
                size: 16,
                color: AppColors.muted,
              ),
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
  final List<Kategori> kategori;
  const _DataDompet({
    required this.kategori,
    required this.akun,
    required this.preset,
    required this.siklus,
    required this.ringkasan,
  });
}
