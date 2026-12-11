import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/util/kategori.dart';
import '../../core/util/rupiah.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/gambar_merchant.dart';

/// Satu baris transaksi di layar Transaksi (tanpa kartu; lihat pemanggil).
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
    final waktu = DateTime.tryParse(t['created_at'] as String? ?? '');

    // Baris polos tanpa kartu sendiri: layar Transaksi menumpuk baris satu
    // hari di dalam satu kartu bergaris pemisah, sama dengan Beranda.
    return Pressable(
      onTap: onTap ?? () {},
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            // Logo resmi bila merchant yang ditulis user dikenal (Shopee, Gojek,
            // PLN, ...), selain itu ikon kategori. Sama dengan kartu preset.
            GambarMerchant(kategori: kategori, merchant: merchant, ukuran: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    merchant.isEmpty ? kategori : merchant,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      labelMetode(metode),
                      if (waktu != null)
                        '${waktu.hour.toString().padLeft(2, '0')}.${waktu.minute.toString().padLeft(2, '0')}',
                    ].join(' · '),
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              // Semua baris pengeluaran, jadi tanda minus hanya bising;
              // pemasukan tetap ditandai "+" hijau.
              '${masuk ? '+' : ''}${rupiah(nominal, ringkas: true)}',
              style: numStyle(
                size: 14,
                color: masuk ? AppColors.green : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
