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
import '../../core/widgets/pilih_logo_merchant_sheet.dart';
import '../../core/widgets/pressable.dart';

/// Input kilat yang bersih dan lengkap:
/// - Keluar / Masuk + nominal besar (format titik ribuan).
/// - 1 baris Merchant + tombol "Pilih" (membuka kisi 4 kolom 88 logo).
/// - 1 baris pil Kategori (paling sering diubah).
/// - 1 baris ringkas tanpa scroll: pil Dompet & Metode (tersinkron 2 arah,
///   membuka lembar pilih) + pil toggle Kebutuhan/Keinginan.
/// - Numpad lega + Simpan.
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
  bool _tersimpan = false;
  bool _masuk = false;

  int get _nominal => int.tryParse(_angka) ?? 0;

  Map<String, Object?>? get _dompetAktif {
    for (final d in _dompet) {
      if (d['id'] == _accountId) return d;
    }
    return _dompet.isEmpty ? null : _dompet.first;
  }

  String get _namaDompetAktif =>
      (_dompetAktif?['nama'] as String?) ?? labelMetode(_metode);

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

  void _setMetode(String m) {
    _metode = m;
    _accountId = PennyDatabase.akunUntuk(m);
  }

  void _setDompet(Map<String, Object?> d) {
    final id = d['id'] as String? ?? '';
    final jenis = d['jenis'] as String? ?? '';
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
  }

  Future<void> _bukaPilihMerchant() async {
    final terpilih = cariLogoMerchant(_merchant.text);
    final hasil = await PilihLogoMerchantSheet.buka(
      context,
      terpilihId: terpilih?.id,
      onLepas: () => setState(() => _merchant.clear()),
    );
    if (!mounted || hasil == null) return;
    setState(() {
      _merchant.text = hasil.nama;
      _merchant.selection = TextSelection.collapsed(offset: hasil.nama.length);
    });
  }

  Future<void> _bukaPilihDompetMetode() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLembar) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                Text('Dompet & metode', style: numStyle(size: 17)),
                const SizedBox(height: 16),
                const Text(
                  'Metode bayar',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (var i = 0; i < kMetode.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: Pressable(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _setMetode(kMetode[i]));
                            setLembar(() {});
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            curve: kEaseOut,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _metode == kMetode[i]
                                  ? AppColors.ink
                                  : AppColors.surfaceAlt,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              labelMetode(kMetode[i]),
                              style: TextStyle(
                                color: _metode == kMetode[i]
                                    ? Colors.white
                                    : AppColors.ink,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Dompet',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < _dompet.length; i++) ...[
                        if (i > 0)
                          const Divider(
                            height: 1,
                            indent: 14,
                            endIndent: 14,
                            color: AppColors.line,
                          ),
                        _barisDompetLembar(_dompet[i], () {
                          HapticFeedback.selectionClick();
                          setState(() => _setDompet(_dompet[i]));
                          Navigator.of(ctx).pop();
                        }),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _barisDompetLembar(Map<String, Object?> d, VoidCallback onTap) {
    final aktif = d['id'] == _accountId;
    final nama = d['nama'] as String? ?? '-';
    final saldo = (d['saldo'] as num?)?.toInt() ?? 0;
    return Pressable(
      semanticLabel: 'Pilih dompet $nama',
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: aktif ? AppColors.forest : AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _ikonDompet(d['jenis'] as String?),
                size: 16,
                color: aktif ? AppColors.lime : AppColors.ink,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                nama,
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 14,
                  fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            Text(
              rupiah(saldo, ringkas: true),
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              aktif
                  ? IconsaxPlusBold.tick_circle
                  : IconsaxPlusLinear.arrow_right_3,
              size: 18,
              color: aktif ? AppColors.forest : AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }

  static IconData _ikonDompet(String? jenis) => switch (jenis) {
    'bank' => IconsaxPlusLinear.bank,
    'ewallet' => IconsaxPlusLinear.wallet_3,
    _ => IconsaxPlusLinear.money_3,
  };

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
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    final kurangi = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!kurangi) {
      setState(() => _tersimpan = true);
      await Future<void>.delayed(const Duration(milliseconds: 220));
    }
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
              const SizedBox(height: 14),
              _sakelarTipe(),
              const SizedBox(height: 14),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    '${_masuk ? '+' : ''}${rupiah(_nominal)}',
                    style: numStyle(
                      size: 36,
                      color: _nominal <= 0
                          ? AppColors.muted
                          : _masuk
                          ? AppColors.green
                          : AppColors.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _kolomMerchant(),
              const SizedBox(height: 12),
              // Pemasukan tidak butuh kategori belanja; tingginya dijaga supaya
              // numpad tidak melompat saat sakelar diganti.
              Visibility(
                visible: !_masuk,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: _barisKategori(),
              ),
              const SizedBox(height: 10),
              _barisRingkas(),
              const SizedBox(height: 8),
              _numpad(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _tersimpan
                          ? AppColors.green
                          : _nominal > 0
                          ? AppColors.lime
                          : AppColors.line,
                      foregroundColor: _tersimpan
                          ? Colors.white
                          : _nominal > 0
                          ? AppColors.ink
                          : AppColors.muted,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                    onPressed: _nominal > 0 ? _simpan : null,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 160),
                      switchInCurve: kEaseOut,
                      child: _tersimpan
                          ? const Row(
                              key: ValueKey('ok'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(IconsaxPlusBold.tick_circle, size: 18),
                                SizedBox(width: 6),
                                Text(
                                  'Tersimpan',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              _menyimpan ? 'Menyimpan' : 'Simpan',
                              key: ValueKey(_menyimpan ? 'save' : 'idle'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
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
      padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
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
                    ? 'Sumber pemasukan (opsional)'
                    : 'Merchant / catatan (opsional)',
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
          if (!_masuk) ...[
            const SizedBox(width: 4),
            Pressable(
              semanticLabel: 'Pilih logo merchant',
              onTap: _bukaPilihMerchant,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  border: Border.all(color: AppColors.line),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      IconsaxPlusLinear.shop,
                      size: 13.5,
                      color: AppColors.ink,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Pilih',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );

  /// Satu baris kompak tanpa scroll: pil Dompet & Metode + pil Kebutuhan/Keinginan.
  Widget _barisRingkas() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Row(
      children: [
        Expanded(
          child: Pressable(
            semanticLabel: 'Pilih dompet dan metode',
            onTap: _bukaPilihDompetMetode,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppRadii.pill),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Icon(
                    _ikonDompet(_dompetAktif?['jenis'] as String?),
                    size: 15,
                    color: AppColors.forest,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      '$_namaDompetAktif · ${labelMetode(_metode)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.unfold_more_rounded,
                    size: 17,
                    color: AppColors.inkSoft,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!_masuk) ...[
          const SizedBox(width: 8),
          Pressable(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _want = !_want);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: kEaseOut,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: _want ? AppColors.warningSoft : AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Text(
                _want ? 'Keinginan' : 'Kebutuhan',
                style: TextStyle(
                  color: _want ? AppColors.warning : AppColors.inkSoft,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );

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
        childAspectRatio: 2.35,
        children: [
          for (final t in tombol)
            Pressable(
              scale: 0.93,
              semanticLabel: t == '<' ? 'Hapus' : t,
              onTap: () => _ketik(t),
              child: Container(
                margin: const EdgeInsets.all(4),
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
