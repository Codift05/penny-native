import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/storage/master_repository.dart';
import '../../core/storage/penny_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/util/kategori.dart';
import '../../core/util/rupiah.dart';
import '../../core/widgets/pressable.dart';

/// Input kilat: nominal, kategori, simpan. Tiga hal, selesai.
///
/// Sakelar Keluar/Masuk di atas: pemasukan (gaji, transferan) dicatat ke
/// dompet bank dengan kategori "Pemasukan", tanpa baris kategori.
///
/// Metode bayar, kebutuhan/keinginan, dan nama merchant **tidak** ada di sini.
/// Semuanya punya nilai bawaan yang masuk akal (QRIS, kebutuhan, tanpa nama)
/// dan bisa diubah lewat sheet detail setelah tersimpan. Menaruhnya di jalur
/// cepat membuat pencatatan lima detik jadi enam baris pilihan.
class QuickAddSheet extends StatefulWidget {
  final int? nominalAwal;
  final String? merchantAwal;
  final String? sumber;

  const QuickAddSheet({
    super.key,
    this.nominalAwal,
    this.merchantAwal,
    this.sumber,
  });

  static Future<bool?> buka(
    BuildContext context, {
    int? nominalAwal,
    String? merchantAwal,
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
  List<Kategori> _kategori = const [];
  String? _pilih;
  bool _menyimpan = false;
  bool _masuk = false;

  int get _nominal => int.tryParse(_angka) ?? 0;

  @override
  void initState() {
    super.initState();
    MasterRepository.instance.kategori().then((v) {
      if (!mounted) return;
      setState(() {
        _kategori = v;
        _pilih ??= v.isEmpty ? null : v.first.nama;
      });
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
    final metode = _masuk ? 'transfer' : 'qris';
    await PennyDatabase.instance.catatTransaksi({
      'id': 'tx-${DateTime.now().microsecondsSinceEpoch}',
      'nominal': _nominal,
      'tipe': _masuk ? 'income' : 'expense',
      'kategori': _masuk ? kKategoriPemasukan : _pilih,
      'metode': metode,
      'account_id': PennyDatabase.akunUntuk(metode),
      'is_want': 0,
      'catatan': '',
      'merchant': widget.merchantAwal?.trim() ?? '',
      'sumber': widget.sumber ?? 'manual',
      'created_at': DateTime.now().toIso8601String(),
    });
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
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
          Text(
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
          const SizedBox(height: 18),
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
        childAspectRatio: 2.4,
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
            onTap: () => setState(() => _masuk = masuk),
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
