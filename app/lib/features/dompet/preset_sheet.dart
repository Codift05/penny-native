import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/storage/master_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/util/kategori.dart';
import '../../core/util/merchant_logo.dart';
import '../../core/util/rupiah.dart';
import '../../core/widgets/gambar_merchant.dart';
import '../../core/widgets/pressable.dart';

/// Membuat atau mengubah preset pengeluaran rutin, termasuk memilih
/// merchant. Merchant yang dikenal menampilkan logonya di kartu preset;
/// merchant lain atau kosong menampilkan ikon kategori.
///
/// Metode bayar dan kebutuhan/keinginan tidak diubah di sini (dipertahankan
/// dari preset lama, bawaan QRIS + kebutuhan untuk preset baru), mengikuti
/// prinsip input kilat: yang jarang diubah tidak ikut memenuhi layar.
class PresetSheet extends StatefulWidget {
  /// Baris `presets` yang diubah, atau null untuk preset baru.
  final Map<String, Object?>? preset;

  const PresetSheet({super.key, this.preset});

  static Future<void> buka(
    BuildContext context, {
    Map<String, Object?>? preset,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => PresetSheet(preset: preset),
  );

  @override
  State<PresetSheet> createState() => _PresetSheetState();
}

class _PresetSheetState extends State<PresetSheet> {
  late final _nama = TextEditingController(
    text: widget.preset?['label'] as String? ?? '',
  );
  late final _nominal = TextEditingController(
    text: widget.preset == null
        ? ''
        : formatRibuan((widget.preset!['nominal'] as num?)?.toInt() ?? 0),
  );
  late final _merchant = TextEditingController(
    text: widget.preset?['merchant'] as String? ?? '',
  );
  List<Kategori> _kategori = const [];
  late String? _kat = widget.preset?['kategori'] as String?;
  List<String> _riwayat = const [];
  bool _yakinHapus = false;

  bool get _baru => widget.preset == null;
  int get _angka => parseRupiah(_nominal.text);
  bool get _bisaSimpan =>
      _nama.text.trim().isNotEmpty && _angka > 0 && _kat != null;

  @override
  void initState() {
    super.initState();
    final repo = MasterRepository.instance;
    repo.kategori().then((v) {
      if (!mounted) return;
      setState(() {
        _kategori = v;
        _kat ??= v.isEmpty ? null : v.first.nama;
      });
    });
    // Merchant dari riwayat transaksi yang belum punya logo: tetap bisa
    // dipilih satu ketuk, hanya tampil dengan ikon kategori.
    repo.saranMerchant(batas: 10).then((v) {
      if (!mounted) return;
      setState(
        () => _riwayat = [
          for (final m in v)
            if (cariLogoMerchant(m.nama) == null) m.nama,
        ],
      );
    });
  }

  @override
  void dispose() {
    _nama.dispose();
    _nominal.dispose();
    _merchant.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_bisaSimpan) return;
    final p = widget.preset;
    await MasterRepository.instance.simpanPreset(
      id: p?['id'] as String?,
      label: _nama.text,
      nominal: _angka,
      kategori: _kat!,
      metode: p?['metode'] as String? ?? 'qris',
      want: (p?['is_want'] as num?) == 1,
      merchant: _merchant.text,
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _hapus() async {
    // Dua ketukan: yang pertama hanya mengubah tombol jadi konfirmasi.
    if (!_yakinHapus) {
      HapticFeedback.mediumImpact();
      setState(() => _yakinHapus = true);
      return;
    }
    await MasterRepository.instance.hapusPreset(widget.preset!['id'] as String);
    if (mounted) Navigator.of(context).pop();
  }

  void _pilihMerchant(String nama) => setState(() {
    // Ketuk merchant yang sedang terpilih = lepas pilihan.
    _merchant.text = _merchant.text.trim() == nama ? '' : nama;
  });

  @override
  Widget build(BuildContext context) {
    final terpilih = cariLogoMerchant(_merchant.text);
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
              Row(
                children: [
                  // Pratinjau langsung: berubah seketika saat nama,
                  // kategori, atau merchant diganti.
                  GambarMerchant(
                    kategori: _kat ?? '',
                    merchant: _merchant.text,
                    nama: _nama.text,
                    ukuran: 48,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      _baru ? 'Preset baru' : 'Ubah preset',
                      style: numStyle(size: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: _isian('Nama', _nama, hint: 'Kopi pagi'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: _isian(
                      'Nominal (Rp)',
                      _nominal,
                      hint: '22.000',
                      angka: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _label('Kategori'),
              _barisKategori(),
              const SizedBox(height: 16),
              _label('Merchant'),
              _isian(null, _merchant, hint: 'Opsional, misal Indomaret'),
              const SizedBox(height: 12),
              _barisLogo(terpilih),
              if (_riwayat.isNotEmpty) ...[
                const SizedBox(height: 10),
                _barisRiwayat(),
              ],
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _bisaSimpan
                      ? AppColors.lime
                      : AppColors.line,
                  foregroundColor: _bisaSimpan
                      ? AppColors.ink
                      : AppColors.muted,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                onPressed: _bisaSimpan ? _simpan : null,
                child: const Text(
                  'Simpan',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              if (!_baru)
                TextButton(
                  onPressed: _hapus,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.loss,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(
                    _yakinHapus ? 'Ketuk lagi untuk menghapus' : 'Hapus preset',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      t,
      style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
    ),
  );

  Widget _isian(
    String? label,
    TextEditingController c, {
    String? hint,
    bool angka = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (label != null) _label(label),
      TextField(
        controller: c,
        onChanged: (_) => setState(() {}),
        keyboardType: angka ? TextInputType.number : TextInputType.text,
        inputFormatters: angka ? const [RupiahInputFormatter()] : null,
        textCapitalization: angka
            ? TextCapitalization.none
            : TextCapitalization.sentences,
        style: const TextStyle(color: AppColors.ink, fontSize: 15),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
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

  Widget _barisKategori() => SizedBox(
    height: 36,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: _kategori.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, i) {
        final k = _kategori[i];
        final aktif = k.nama == _kat;
        return Pressable(
          semanticLabel: k.nama,
          onTap: () => setState(() => _kat = k.nama),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: kEaseOut,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: aktif ? AppColors.ink : AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  ikonKategori(k.nama, kunci: k.ikon),
                  size: 15,
                  color: aktif ? Colors.white : AppColors.muted,
                ),
                const SizedBox(width: 6),
                Text(
                  k.nama,
                  style: TextStyle(
                    color: aktif ? Colors.white : AppColors.muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  /// Deretan logo merchant yang dikenal, disaring oleh teks di kolom
  /// merchant (ketik "ban" untuk bank, "kop" untuk kopi) supaya daftar
  /// puluhan logo tetap cepat dicari. Logo terpilih selalu di depan.
  Widget _barisLogo(LogoMerchant? terpilih) {
    final tampil = saringLogoMerchant(_merchant.text);
    if (terpilih != null) {
      tampil
        ..remove(terpilih)
        ..insert(0, terpilih);
    }
    return SizedBox(
      height: 70,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tampil.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final l = tampil[i];
          final aktif = terpilih?.id == l.id;
          return Pressable(
            semanticLabel: l.nama,
            onTap: () => _pilihMerchant(l.nama),
            child: SizedBox(
              width: 58,
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    curve: kEaseOut,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: aktif ? AppColors.ink : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: GambarMerchant(
                      kategori: '',
                      merchant: l.nama,
                      ukuran: 38,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: aktif ? AppColors.ink : AppColors.muted,
                      fontSize: 10.5,
                      fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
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

  Widget _barisRiwayat() => SizedBox(
    height: 32,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: _riwayat.length,
      separatorBuilder: (_, _) => const SizedBox(width: 6),
      itemBuilder: (_, i) {
        final m = _riwayat[i];
        final aktif = _merchant.text.trim() == m;
        return Pressable(
          semanticLabel: m,
          onTap: () => _pilihMerchant(m),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: aktif ? AppColors.ink : AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: Text(
              m,
              style: TextStyle(
                color: aktif ? Colors.white : AppColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      },
    ),
  );
}
