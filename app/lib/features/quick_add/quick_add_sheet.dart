import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/storage/master_repository.dart';
import '../../core/storage/penny_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/util/kategori.dart';
import '../../core/util/merchant_logo.dart';
import '../../core/util/rupiah.dart';
import '../../core/widgets/gambar_merchant.dart';
import '../../core/widgets/pressable.dart';

/// Input kilat lengkap: nominal (numpad), keterangan/merchant, kategori,
/// metode bayar, kebutuhan/keinginan, dan dompet.
///
/// Semuanya punya nilai bawaan yang masuk akal (Keluar, kategori pertama,
/// QRIS, dompet inti sesuai metode, Kebutuhan, merchant opsional), jadi
/// mencatat cepat tetap cukup ketik angka lalu Simpan — sambil memberi akses
/// langsung ke seluruh opsi tanpa harus membuat preset dulu atau membuka
/// lembar detail sesudahnya.
class QuickAddSheet extends StatefulWidget {
  final int? nominalAwal;
  final String? merchantAwal;
  final String? kategoriAwal;
  final String? metodeAwal;
  final bool? wantAwal;
  final String? sumber;

  const QuickAddSheet({
    super.key,
    this.nominalAwal,
    this.merchantAwal,
    this.kategoriAwal,
    this.metodeAwal,
    this.wantAwal,
    this.sumber,
  });

  static Future<bool?> buka(
    BuildContext context, {
    int? nominalAwal,
    String? merchantAwal,
    String? kategoriAwal,
    String? metodeAwal,
    bool? wantAwal,
    String? sumber,
  }) => showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => QuickAddSheet(
      nominalAwal: nominalAwal,
      merchantAwal: merchantAwal,
      kategoriAwal: kategoriAwal,
      metodeAwal: metodeAwal,
      wantAwal: wantAwal,
      sumber: sumber,
    ),
  );

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  late String _angka = (widget.nominalAwal ?? 0) > 0
      ? '${widget.nominalAwal}'
      : '';
  late final _merchant = TextEditingController(
    text: widget.merchantAwal?.trim() ?? '',
  );
  List<Kategori> _kategori = const [];
  List<Map<String, Object?>> _dompet = const [];
  late String? _pilih = widget.kategoriAwal;
  late String _metode = widget.metodeAwal ?? 'qris';
  late String _accountId = PennyDatabase.akunUntuk(_metode);
  late bool _want = widget.wantAwal ?? false;
  bool _menyimpan = false;
  bool _masuk = false;

  int get _nominal => int.tryParse(_angka) ?? 0;

  @override
  void initState() {
    super.initState();
    final repo = MasterRepository.instance;
    repo.kategori().then((v) {
      if (!mounted) return;
      setState(() {
        _kategori = v;
        if (_pilih == null || !v.any((k) => k.nama == _pilih)) {
          _pilih = v.isEmpty ? null : v.first.nama;
        }
      });
    });
    repo.dompet().then((v) {
      if (!mounted) return;
      setState(() {
        _dompet = v;
        if (v.isNotEmpty && !v.any((d) => d['id'] == _accountId)) {
          _accountId = v.first['id'] as String;
        }
      });
    });
  }

  @override
  void dispose() {
    _merchant.dispose();
    super.dispose();
  }

  void _gantiTipe(bool masuk) {
    if (_masuk == masuk) return;
    HapticFeedback.selectionClick();
    setState(() {
      _masuk = masuk;
      _metode = masuk ? 'transfer' : (widget.metodeAwal ?? 'qris');
      _accountId = PennyDatabase.akunUntuk(_metode);
    });
  }

  /// Memilih metode selalu menyelaraskan dompet bawaannya supaya metode dan
  /// dompet tidak pernah bertabrakan (mis. Tunai tapi dompet E-Wallet).
  void _pilihMetode(String m) {
    HapticFeedback.selectionClick();
    setState(() {
      _metode = m;
      _accountId = PennyDatabase.akunUntuk(m);
    });
  }

  /// Memilih dompet (termasuk dompet tambahan seperti Dana) sekaligus
  /// menyelaraskan metode bayar sesuai jenis dompetnya.
  void _pilihDompet(Map<String, Object?> d) {
    HapticFeedback.selectionClick();
    final id = d['id'] as String? ?? '';
    final jenis = d['jenis'] as String? ?? '';
    setState(() {
      _accountId = id;
      _metode = switch (id) {
        'acc-qris' => 'qris',
        'acc-bank' => 'transfer',
        'acc-ewallet' => 'ewallet',
        'acc-tunai' => 'tunai',
        _ => switch (jenis) {
          'bank' => 'transfer',
          'ewallet' => 'ewallet',
          _ => 'tunai',
        },
      };
    });
  }

  void _pilihLogoMerchant(LogoMerchant logo) {
    HapticFeedback.selectionClick();
    final terpilih = cariLogoMerchant(_merchant.text)?.id == logo.id;
    setState(() {
      if (terpilih) {
        _merchant.clear();
      } else {
        _merchant.text = logo.nama;
        _merchant.selection = TextSelection.collapsed(offset: logo.nama.length);
      }
    });
  }

  void _ketik(String d) {
    HapticFeedback.selectionClick();
    setState(() {
      if (d == '<') {
        if (_angka.isNotEmpty) _angka = _angka.substring(0, _angka.length - 1);
      } else if (d == '000') {
        if (_angka.isNotEmpty && _angka.length <= 9) _angka += '000';
      } else if (_angka.length < 12) {
        _angka = _angka == '0' ? d : _angka + d;
      }
    });
  }

  Future<void> _simpan() async {
    if (_nominal <= 0 || _menyimpan || (!_masuk && _pilih == null)) return;
    setState(() => _menyimpan = true);
    await PennyDatabase.instance.catatTransaksi({
      'id': 'tx-${DateTime.now().microsecondsSinceEpoch}',
      'nominal': _nominal,
      'tipe': _masuk ? 'income' : 'expense',
      'kategori': _masuk ? kKategoriPemasukan : _pilih,
      'metode': _metode,
      'account_id': _accountId,
      'is_want': _masuk ? 0 : (_want ? 1 : 0),
      'catatan': '',
      'merchant': _merchant.text.trim(),
      'sumber': widget.sumber ?? 'manual',
      'created_at': DateTime.now().toIso8601String(),
    });
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 12),
              _sakelarTipe(),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    '${_masuk ? '+' : ''}${rupiah(_nominal)}',
                    style: numStyle(
                      size: 34,
                      color: _nominal <= 0
                          ? AppColors.muted
                          : _masuk
                          ? AppColors.green
                          : AppColors.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _kolomMerchant(),
              if (!_masuk) ...[
                const SizedBox(height: 8),
                _barisLogoMerchant(),
              ],
              const SizedBox(height: 8),
              // Pemasukan tidak butuh kategori belanja; tingginya dijaga supaya
              // numpad tidak melompat saat sakelar diganti.
              Visibility(
                visible: !_masuk,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: _barisKategori(),
              ),
              const SizedBox(height: 8),
              _barisMetode(),
              if (_dompet.isNotEmpty) ...[
                const SizedBox(height: 8),
                _barisDompet(),
              ],
              const SizedBox(height: 6),
              _numpad(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _nominal > 0
                          ? AppColors.lime
                          : AppColors.line,
                      foregroundColor: _nominal > 0
                          ? AppColors.ink
                          : AppColors.muted,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                    onPressed: _nominal > 0 ? _simpan : null,
                    child: Text(
                      _menyimpan ? 'Menyimpan' : 'Simpan',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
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
  }

  Widget _kolomMerchant() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadii.input),
      ),
      child: Row(
        children: [
          GambarMerchant(
            kategori: _masuk ? kKategoriPemasukan : (_pilih ?? 'Lainnya'),
            merchant: _merchant.text.trim(),
            ukuran: 28,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _merchant,
              onChanged: (_) => setState(() {}),
              textCapitalization: TextCapitalization.words,
              style: const TextStyle(color: AppColors.ink, fontSize: 13.5),
              decoration: InputDecoration(
                hintText: _masuk
                    ? 'Sumber pemasukan (opsional, mis. Gaji)'
                    : 'Merchant / catatan (opsional, mis. Kopi Kenangan)',
                hintStyle: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 13,
                ),
                isDense: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),
          if (_merchant.text.isNotEmpty)
            Pressable(
              semanticLabel: 'Bersihkan merchant',
              onTap: () => setState(() => _merchant.clear()),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  IconsaxPlusLinear.close_circle,
                  size: 16,
                  color: AppColors.muted,
                ),
              ),
            ),
        ],
      ),
    ),
  );

  /// Pilihan cepat 88 logo merchant (tersaring oleh teks di kolom merchant).
  /// Terpilih selalu di depan; ketuk untuk mengisi, ketuk lagi untuk melepas.
  Widget _barisLogoMerchant() {
    final terpilih = cariLogoMerchant(_merchant.text);
    final daftar = saringLogoMerchant(_merchant.text);
    if (terpilih != null) {
      daftar
        ..removeWhere((l) => l.id == terpilih.id)
        ..insert(0, terpilih);
    }
    final piksel = (22 * MediaQuery.devicePixelRatioOf(context)).round();
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: daftar.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final l = daftar[i];
          final aktif = terpilih?.id == l.id;
          return Pressable(
            semanticLabel: 'Merchant ${l.nama}',
            onTap: () => _pilihLogoMerchant(l),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: kEaseOut,
              padding: const EdgeInsets.fromLTRB(6, 0, 11, 0),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: aktif ? AppColors.ink : AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surface,
                      border: Border.all(color: AppColors.line, width: 0.8),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        l.aset,
                        fit: BoxFit.cover,
                        cacheWidth: piksel,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l.nama,
                    style: TextStyle(
                      color: aktif ? Colors.white : AppColors.ink,
                      fontSize: 12,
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
  }

  Widget _barisKategori() => SizedBox(
    height: 36,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: _kategori.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, i) {
        final k = _kategori[i];
        final aktif = _pilih == k.nama;
        return Pressable(
          onTap: () => setState(() => _pilih = k.nama),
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

  Widget _barisMetode() => SizedBox(
    height: 34,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        for (final m in kMetode) ...[
          Pressable(
            onTap: () => _pilihMetode(m),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: kEaseOut,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _metode == m
                    ? AppColors.greenSoft
                    : AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Text(
                labelMetode(m),
                style: TextStyle(
                  color: _metode == m ? AppColors.greenInk : AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
        if (!_masuk)
          Pressable(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _want = !_want);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: kEaseOut,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _want ? AppColors.warningSoft : AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Text(
                _want ? 'Keinginan' : 'Kebutuhan',
                style: TextStyle(
                  color: _want ? AppColors.warning : AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _barisDompet() => SizedBox(
    height: 34,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: _dompet.length,
      separatorBuilder: (_, _) => const SizedBox(width: 6),
      itemBuilder: (_, i) {
        final d = _dompet[i];
        final id = d['id'] as String? ?? '';
        final nama = d['nama'] as String? ?? '-';
        final aktif = _accountId == id;
        return Pressable(
          semanticLabel: 'Dompet $nama',
          onTap: () => _pilihDompet(d),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: kEaseOut,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: aktif ? AppColors.forest : AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  switch (d['jenis']) {
                    'bank' => IconsaxPlusLinear.bank,
                    'ewallet' => IconsaxPlusLinear.wallet_3,
                    _ => IconsaxPlusLinear.money_3,
                  },
                  size: 13.5,
                  color: aktif ? AppColors.lime : AppColors.muted,
                ),
                const SizedBox(width: 6),
                Text(
                  nama,
                  style: TextStyle(
                    color: aktif ? Colors.white : AppColors.muted,
                    fontSize: 12,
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

  Widget _numpad() {
    const tombol = [
      '1',
      '2',
      '3',
      '4',
      '5',
      '6',
      '7',
      '8',
      '9',
      '000',
      '0',
      '<',
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 3,
        childAspectRatio: 2.55,
        children: [
          for (final t in tombol)
            Pressable(
              scale: 0.93,
              semanticLabel: t == '<' ? 'Hapus' : t,
              onTap: () => _ketik(t),
              child: Container(
                margin: const EdgeInsets.all(3),
                alignment: Alignment.center,
                child: t == '<'
                    ? const Icon(
                        IconsaxPlusLinear.arrow_left_3,
                        size: 21,
                        color: AppColors.ink,
                      )
                    : Text(t, style: numStyle(size: 22)),
              ),
            ),
        ],
      ),
    );
  }

  /// Dua pilihan, Keluar dan Masuk, dalam satu kapsul.
  Widget _sakelarTipe() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(AppRadii.pill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final masuk in const [false, true])
          Pressable(
            semanticLabel: masuk ? 'Pemasukan' : 'Pengeluaran',
            onTap: () => _gantiTipe(masuk),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: kEaseOut,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: _masuk == masuk ? AppColors.ink : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Text(
                masuk ? 'Masuk' : 'Keluar',
                style: TextStyle(
                  color: _masuk == masuk ? Colors.white : AppColors.inkSoft,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
