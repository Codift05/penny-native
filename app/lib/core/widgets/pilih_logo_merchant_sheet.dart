import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../theme/app_theme.dart';
import '../util/merchant_logo.dart';
import 'pressable.dart';

/// Lembar pemilih 88 logo merchant dalam kisi 4 kolom + kolom cari.
///
/// Mengembalikan [LogoMerchant] yang dipilih, atau `null` bila ditutup tanpa
/// memilih. Bila user menekan "Lepas", mengembalikan string kosong lewat
/// [onLepas].
class PilihLogoMerchantSheet extends StatefulWidget {
  final String? terpilihId;
  final VoidCallback? onLepas;

  const PilihLogoMerchantSheet({super.key, this.terpilihId, this.onLepas});

  static Future<LogoMerchant?> buka(
    BuildContext context, {
    String? terpilihId,
    VoidCallback? onLepas,
  }) => showModalBottomSheet<LogoMerchant>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) =>
        PilihLogoMerchantSheet(terpilihId: terpilihId, onLepas: onLepas),
  );

  @override
  State<PilihLogoMerchantSheet> createState() => _PilihLogoMerchantSheetState();
}

class _PilihLogoMerchantSheetState extends State<PilihLogoMerchantSheet> {
  final _cari = TextEditingController();

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final daftar = saringLogoMerchant(_cari.text);
    if (widget.terpilihId != null) {
      final idx = daftar.indexWhere((l) => l.id == widget.terpilihId);
      if (idx > 0) {
        final item = daftar.removeAt(idx);
        daftar.insert(0, item);
      }
    }
    final tinggiMaks = MediaQuery.sizeOf(context).height * 0.72;
    final piksel = (44 * MediaQuery.devicePixelRatioOf(context)).round();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SizedBox(
          height: tinggiMaks,
          child: Column(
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Pilih merchant', style: numStyle(size: 17)),
                    ),
                    if (widget.terpilihId != null && widget.onLepas != null)
                      Pressable(
                        semanticLabel: 'Lepas merchant',
                        onTap: () {
                          HapticFeedback.selectionClick();
                          widget.onLepas!();
                          Navigator.of(context).pop();
                        },
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Text(
                            'Lepas',
                            style: TextStyle(
                              color: AppColors.loss,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _cari,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Cari merchant (mis. kopi, bank, pln)',
                    hintStyle: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13.5,
                    ),
                    prefixIcon: const Icon(
                      IconsaxPlusLinear.search_normal_1,
                      size: 18,
                      color: AppColors.ink,
                    ),
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.surfaceAlt,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.86,
                  ),
                  itemCount: daftar.length,
                  itemBuilder: (_, i) {
                    final l = daftar[i];
                    final aktif = l.id == widget.terpilihId;
                    return Pressable(
                      semanticLabel: l.nama,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).pop(l);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: aktif
                              ? AppColors.surfaceAlt
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: aktif ? AppColors.ink : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.surface,
                                border: Border.all(color: AppColors.line),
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
                            const SizedBox(height: 6),
                            Text(
                              l.nama,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: aktif
                                    ? AppColors.ink
                                    : AppColors.inkSoft,
                                fontSize: 11,
                                fontWeight: aktif
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
