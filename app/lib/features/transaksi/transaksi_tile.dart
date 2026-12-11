import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/util/kategori.dart';
import '../../core/util/rupiah.dart';
import '../../core/widgets/app_card.dart';

/// Satu baris transaksi, dipakai di Beranda dan tab Transaksi.
class TransaksiTile extends StatelessWidget {
  final Map<String, Object?> t;
  final VoidCallback? onTap;
  const TransaksiTile(this.t, {super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tipe = t['tipe'] as String? ?? 'expense';
    final masuk = tipe == 'income';
    final nominal = (t['nominal'] as num?)?.toInt() ?? 0;
    final kategori = t['kategori'] as String? ?? 'Lainnya';
    final merchant = (t['merchant'] as String? ?? '').trim();
    final metode = t['metode'] as String? ?? 'tunai';
    final want = ((t['is_want'] as num?)?.toInt() ?? 0) == 1;
    final waktu = DateTime.tryParse(t['created_at'] as String? ?? '');

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(ikonKategori(kategori), size: 18, color: AppColors.ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(merchant.isEmpty ? kategori : merchant,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  [
                    labelMetode(metode),
                    if (waktu != null)
                      '${waktu.hour.toString().padLeft(2, '0')}.${waktu.minute.toString().padLeft(2, '0')}',
                    if (want) 'keinginan',
                  ].join(' · '),
                  style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
                ),
              ],
            ),
          ),
          Text(
            '${masuk ? '+' : '-'}${rupiah(nominal, ringkas: true)}',
            style: numStyle(
                size: 14, color: masuk ? AppColors.green : AppColors.ink),
          ),
        ],
      ),
    );
  }
}
