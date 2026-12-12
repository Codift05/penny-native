import 'package:flutter/material.dart';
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

/// Detail satu transaksi: ubah nominal/kategori/metode, atau hapus.
///
/// Tanpa layar ini, satu salah ketik merusak Jatah Aman seharian tanpa jalan
/// keluar. Perubahan memanggil `ubahTransaksi`/`hapusTransaksi` supaya saldo
/// dompet ikut dikoreksi.
class DetailTransaksiSheet extends StatefulWidget {
  final Map<String, Object?> t;
  const DetailTransaksiSheet(this.t, {super.key});

  static Future<void> buka(BuildContext context, Map<String, Object?> t) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        builder: (_) => DetailTransaksiSheet(t),
      );

  @override
  State<DetailTransaksiSheet> createState() => _DetailTransaksiSheetState();
}

class _DetailTransaksiSheetState extends State<DetailTransaksiSheet> {
  late final _nominal = TextEditingController(
    text: formatRibuan((widget.t['nominal'] as num?)?.toInt() ?? 0),
  );
  late final _merchant = TextEditingController(
    text: widget.t['merchant'] as String? ?? '',
  );
  late String _kategori = widget.t['kategori'] as String? ?? kKategori.first;
  late String _metode = widget.t['metode'] as String? ?? 'qris';
  late String _accountId =
      (widget.t['account_id'] as String?) ?? PennyDatabase.akunUntuk(_metode);
  late bool _want = ((widget.t['is_want'] as num?)?.toInt() ?? 0) == 1;
  List<Kategori> _daftarKategori = const [];
  List<Map<String, Object?>> _daftarDompet = const [];

  String get _id => widget.t['id'] as String? ?? '';
  bool get _masuk => (widget.t['tipe'] as String? ?? 'expense') == 'income';

  @override
  void initState() {
    super.initState();
    final repo = MasterRepository.instance;
    repo.kategori().then((v) {
      if (mounted) setState(() => _daftarKategori = v);
    });
    repo.dompet().then((v) {
      if (mounted) setState(() => _daftarDompet = v);
    });
  }

  @override
  void dispose() {
    _nominal.dispose();
    _merchant.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final n = parseRupiah(_nominal.text);
    if (n <= 0) return;
    await PennyDatabase.instance.ubahTransaksi(_id, {
      'nominal': n,
      'kategori': _masuk ? kKategoriPemasukan : _kategori,
      'metode': _metode,
      'account_id': _accountId,
      'is_want': _masuk ? 0 : (_want ? 1 : 0),
      'merchant': _merchant.text.trim(),
    });
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _hapus() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.tile),
        ),
        title: Text('Hapus transaksi?', style: numStyle(size: 16)),
        content: const Text(
          'Catatan ini dihapus dan saldo dompet dikembalikan seperti semula.',
          style: TextStyle(
            color: AppColors.inkSoft,
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Hapus',
              style: TextStyle(
                color: AppColors.loss,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (yakin != true) return;
    await PennyDatabase.instance.hapusTransaksi(_id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final waktu = DateTime.tryParse(widget.t['created_at'] as String? ?? '');
    final sumber = widget.t['sumber'] as String? ?? 'manual';

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Ubah transaksi', style: numStyle(size: 16)),
                  ),
                  Pressable(
                    semanticLabel: 'Hapus transaksi',
                    onTap: _hapus,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lossSoft,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            IconsaxPlusLinear.trash,
                            size: 14,
                            color: AppColors.loss,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Hapus',
                            style: TextStyle(
                              color: AppColors.loss,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (waktu != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Dicatat ${waktu.day}/${waktu.month}/${waktu.year} ${waktu.hour.toString().padLeft(2, '0')}.${waktu.minute.toString().padLeft(2, '0')}'
                  '${sumber == 'manual' ? '' : ' · dari $sumber'}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
              const SizedBox(height: 16),
              _isian('Nominal (Rp)', _nominal, angka: true),
              const SizedBox(height: 12),
              _isianMerchant(),
              if (!_masuk) ...[
                const SizedBox(height: 16),
                const Text(
                  'Kategori',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final k
                        in _daftarKategori.isEmpty
                            ? [
                                for (final n in kKategori)
                                  Kategori(
                                    id: n,
                                    nama: n,
                                    ikon: '',
                                    urutan: 0,
                                    bawaan: true,
                                  ),
                              ]
                            : _daftarKategori)
                      Pressable(
                        onTap: () => setState(() => _kategori = k.nama),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _kategori == k.nama
                                ? AppColors.ink
                                : AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                ikonKategori(k.nama, kunci: k.ikon),
                                size: 14,
                                color: _kategori == k.nama
                                    ? Colors.white
                                    : AppColors.muted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                k.nama,
                                style: TextStyle(
                                  color: _kategori == k.nama
                                      ? Colors.white
                                      : AppColors.muted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  for (final m in kMetode)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Pressable(
                          onTap: () => setState(() {
                            _metode = m;
                            _accountId = PennyDatabase.akunUntuk(m);
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _metode == m
                                  ? AppColors.greenSoft
                                  : AppColors.surfaceAlt,
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                            ),
                            child: Text(
                              labelMetode(m),
                              style: TextStyle(
                                color: _metode == m
                                    ? AppColors.greenInk
                                    : AppColors.muted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (!_masuk)
                    Pressable(
                      onTap: () => setState(() => _want = !_want),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: _want
                              ? AppColors.warningSoft
                              : AppColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          _want ? 'Keinginan' : 'Kebutuhan',
                          style: TextStyle(
                            color: _want ? AppColors.warning : AppColors.muted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (_daftarDompet.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text(
                  'Dompet',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final d in _daftarDompet)
                      Pressable(
                        onTap: () => setState(() {
                          final id = d['id'] as String? ?? _accountId;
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
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _accountId == d['id']
                                ? AppColors.forest
                                : AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Text(
                            d['nama'] as String? ?? '-',
                            style: TextStyle(
                              color: _accountId == d['id']
                                  ? Colors.white
                                  : AppColors.muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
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
                  'Simpan perubahan',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Mengubah nominal ikut mengoreksi saldo ${labelMetode(_metode)} dan jatah harian.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _isianMerchant() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Merchant',
        style: TextStyle(color: AppColors.muted, fontSize: 12.5),
      ),
      const SizedBox(height: 6),
      Container(
        padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppRadii.input),
        ),
        child: Row(
          children: [
            GambarMerchant(
              kategori: _masuk ? kKategoriPemasukan : _kategori,
              merchant: _merchant.text.trim(),
              ukuran: 28,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _merchant,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(color: AppColors.ink, fontSize: 15),
                decoration: const InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 9),
                ),
              ),
            ),
            if (!_masuk)
              Pressable(
                semanticLabel: 'Pilih logo merchant',
                onTap: () async {
                  final terpilih = cariLogoMerchant(_merchant.text);
                  final hasil = await PilihLogoMerchantSheet.buka(
                    context,
                    terpilihId: terpilih?.id,
                    onLepas: () => setState(() => _merchant.clear()),
                  );
                  if (!mounted || hasil == null) return;
                  setState(() {
                    _merchant.text = hasil.nama;
                    _merchant.selection = TextSelection.collapsed(
                      offset: hasil.nama.length,
                    );
                  });
                },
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
        ),
      ),
    ],
  );

  static Widget _isian(
    String label,
    TextEditingController c, {
    bool angka = false,
    ValueChanged<String>? onChanged,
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
        onChanged: onChanged,
        keyboardType: angka ? TextInputType.number : TextInputType.text,
        inputFormatters: angka ? const [RupiahInputFormatter()] : null,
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
