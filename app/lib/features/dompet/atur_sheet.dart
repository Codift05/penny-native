import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/storage/master_repository.dart';
import '../../core/storage/penny_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/util/kategori.dart';
import '../../core/util/rupiah.dart';
import '../../core/widgets/pressable.dart';

/// Lembar tambah/ubah/hapus dompet.
///
/// Saldo yang diisi di sini adalah **koreksi langsung** (misal menyamakan
/// dengan aplikasi bank), bukan transaksi, jadi tidak tercatat di riwayat.
/// Dompet inti dan dompet yang masih dipakai transaksi tidak bisa dihapus.
class DompetSheet extends StatefulWidget {
  final Map<String, Object?>? dompet;
  const DompetSheet({super.key, this.dompet});

  static Future<void> buka(
    BuildContext context, {
    Map<String, Object?>? dompet,
  }) => _bukaLembar(context, DompetSheet(dompet: dompet));

  @override
  State<DompetSheet> createState() => _DompetSheetState();
}

class _DompetSheetState extends State<DompetSheet> {
  late final _nama = TextEditingController(
    text: widget.dompet?['nama'] as String? ?? '',
  );
  late final _saldo = TextEditingController(
    text: widget.dompet == null
        ? ''
        : formatRibuan((widget.dompet!['saldo'] as num?)?.toInt() ?? 0),
  );
  late String _jenis = widget.dompet?['jenis'] as String? ?? 'bank';
  bool _yakinHapus = false;
  String? _galat;

  bool get _baru => widget.dompet == null;
  String get _id => widget.dompet?['id'] as String? ?? '';
  bool get _bisaSimpan => _nama.text.trim().isNotEmpty;

  @override
  void dispose() {
    _nama.dispose();
    _saldo.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_bisaSimpan) return;
    final saldo = parseRupiah(_saldo.text);
    final repo = MasterRepository.instance;
    if (_baru) {
      await repo.tambahDompet(_nama.text, _jenis, saldo);
    } else {
      await repo.ubahDompet(_id, nama: _nama.text, jenis: _jenis, saldo: saldo);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _hapus() async {
    if (!_yakinHapus) {
      HapticFeedback.mediumImpact();
      setState(() => _yakinHapus = true);
      return;
    }
    final ok = await MasterRepository.instance.hapusDompet(_id);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _yakinHapus = false;
        _galat = PennyDatabase.dompetInti.contains(_id)
            ? 'Dompet ini dipakai untuk metode bayar, jadi tidak bisa dihapus.'
            : 'Dompet ini masih punya transaksi, jadi tidak bisa dihapus.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _KerangkaLembar(
      judul: _baru ? 'Dompet baru' : 'Ubah dompet',
      anak: [
        _isian('Nama', _nama, hint: 'Tabungan', onChanged: _ulang),
        const SizedBox(height: 14),
        _label('Jenis'),
        Wrap(
          spacing: 8,
          children: [
            for (final j in const ['bank', 'ewallet', 'tunai'])
              _chip(
                switch (j) {
                  'bank' => 'Bank',
                  'ewallet' => 'E-wallet',
                  _ => 'Tunai',
                },
                _jenis == j,
                () => setState(() => _jenis = j),
              ),
          ],
        ),
        const SizedBox(height: 14),
        _isian('Saldo sekarang (Rp)', _saldo, hint: '0', angka: true),
        const SizedBox(height: 6),
        const Text(
          'Mengubah saldo di sini tidak membuat transaksi baru.',
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
      galat: _galat,
      bisaSimpan: _bisaSimpan,
      onSimpan: _simpan,
      labelHapus: _baru
          ? null
          : (_yakinHapus ? 'Ketuk lagi untuk menghapus' : 'Hapus dompet'),
      onHapus: _hapus,
    );
  }

  void _ulang(String _) => setState(() => _galat = null);
}

/// Lembar tambah/ubah/hapus kategori belanja.
///
/// Mengganti nama ikut memindahkan transaksi dan preset lama ke nama baru;
/// menghapus memindahkannya ke "Lainnya" (lihat [MasterRepository]).
class KategoriSheet extends StatefulWidget {
  final Kategori? kategori;
  final List<Kategori> semua;
  const KategoriSheet({super.key, this.kategori, required this.semua});

  static Future<void> buka(
    BuildContext context, {
    Kategori? kategori,
    required List<Kategori> semua,
  }) => _bukaLembar(context, KategoriSheet(kategori: kategori, semua: semua));

  @override
  State<KategoriSheet> createState() => _KategoriSheetState();
}

class _KategoriSheetState extends State<KategoriSheet> {
  late final _nama = TextEditingController(text: widget.kategori?.nama ?? '');
  bool _yakinHapus = false;
  String? _galat;

  bool get _baru => widget.kategori == null;

  /// Nama kosong, nama yang sudah dipakai kategori lain, atau nama khusus
  /// pemasukan tidak boleh: dua kategori bernama sama akan menggabungkan
  /// riwayatnya tanpa sengaja.
  String? get _masalah {
    final n = _nama.text.trim();
    if (n.isEmpty) return '';
    final bentrok = widget.semua.any(
      (k) =>
          k.id != widget.kategori?.id &&
          k.nama.toLowerCase() == n.toLowerCase(),
    );
    if (bentrok || n.toLowerCase() == kKategoriPemasukan.toLowerCase()) {
      return 'Nama kategori sudah dipakai.';
    }
    return null;
  }

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_masalah != null) return;
    final repo = MasterRepository.instance;
    if (_baru) {
      await repo.tambahKategori(_nama.text);
    } else {
      await repo.ubahKategori(widget.kategori!.id, nama: _nama.text);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _hapus() async {
    if (!_yakinHapus) {
      HapticFeedback.mediumImpact();
      setState(() => _yakinHapus = true);
      return;
    }
    final ok = await MasterRepository.instance.hapusKategori(
      widget.kategori!.id,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _yakinHapus = false;
        _galat = 'Minimal harus ada satu kategori.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final masalah = _masalah;
    return _KerangkaLembar(
      judul: _baru ? 'Kategori baru' : 'Ubah kategori',
      anak: [
        _isian(
          'Nama',
          _nama,
          hint: 'Hiburan',
          onChanged: (_) => setState(() => _galat = null),
        ),
        if (!_baru) ...[
          const SizedBox(height: 6),
          const Text(
            'Transaksi lama ikut pindah ke nama baru. Kalau dihapus, '
            'transaksinya pindah ke Lainnya.',
            style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.4),
          ),
        ],
      ],
      galat: _galat ?? (masalah != null && masalah.isNotEmpty ? masalah : null),
      bisaSimpan: masalah == null,
      onSimpan: _simpan,
      labelHapus: _baru
          ? null
          : (_yakinHapus ? 'Ketuk lagi untuk menghapus' : 'Hapus kategori'),
      onHapus: _hapus,
    );
  }
}

// ------------------------------------------------------------ bersama ---

Future<void> _bukaLembar(BuildContext context, Widget lembar) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => lembar,
    );

class _KerangkaLembar extends StatelessWidget {
  final String judul;
  final List<Widget> anak;
  final String? galat;
  final bool bisaSimpan;
  final VoidCallback onSimpan;
  final String? labelHapus;
  final VoidCallback onHapus;

  const _KerangkaLembar({
    required this.judul,
    required this.anak,
    required this.galat,
    required this.bisaSimpan,
    required this.onSimpan,
    required this.labelHapus,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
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
              const SizedBox(height: 18),
              Text(judul, style: numStyle(size: 18)),
              const SizedBox(height: 18),
              ...anak,
              if (galat != null) ...[
                const SizedBox(height: 10),
                Text(
                  galat!,
                  style: const TextStyle(color: AppColors.loss, fontSize: 12.5),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: bisaSimpan ? AppColors.lime : AppColors.line,
                  foregroundColor: bisaSimpan ? AppColors.ink : AppColors.muted,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                onPressed: bisaSimpan ? onSimpan : null,
                child: const Text(
                  'Simpan',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              if (labelHapus != null)
                TextButton(
                  onPressed: onHapus,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.loss,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(
                    labelHapus!,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _label(String t) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: Text(
    t,
    style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
  ),
);

Widget _isian(
  String label,
  TextEditingController c, {
  required String hint,
  bool angka = false,
  ValueChanged<String>? onChanged,
}) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    _label(label),
    TextField(
      controller: c,
      onChanged: onChanged,
      keyboardType: angka ? TextInputType.number : TextInputType.text,
      inputFormatters: angka ? const [RupiahInputFormatter()] : null,
      style: const TextStyle(color: AppColors.ink, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.muted),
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

Widget _chip(String label, bool aktif, VoidCallback onTap) => Pressable(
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
    child: Text(
      label,
      style: TextStyle(
        color: aktif ? Colors.white : AppColors.ink,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
  ),
);
