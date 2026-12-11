import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../util/kategori.dart';
import '../util/merchant_logo.dart';

/// Lingkaran gambar untuk preset atau transaksi: logo merchant bila user
/// memilih merchant yang dikenal, selain itu ikon kategori Iconsax (`ikonKategori`).
///
/// Gambar bersifat dekoratif (dikecualikan dari semantik): nama preset dan
/// merchant selalu tertulis di sebelahnya.
class GambarMerchant extends StatelessWidget {
  final String kategori;
  final String merchant;

  /// Nama yang ditulis user (label preset), dipakai memilih ikon yang lebih
  /// spesifik seperti pom bensin untuk "Bensin".
  final String nama;
  final double ukuran;

  const GambarMerchant({
    super.key,
    required this.kategori,
    this.merchant = '',
    this.nama = '',
    this.ukuran = 36,
  });

  @override
  Widget build(BuildContext context) {
    final piksel = (ukuran * MediaQuery.devicePixelRatioOf(context)).round();
    final logo = cariLogoMerchant(merchant);
    if (logo != null) {
      // Garis tepi tipis untuk semua logo: beberapa lencana berlatar putih
      // (OVO, Pertamina, Tokopedia) dan tanpa tepi akan menyatu dengan
      // kartu putih. Diberikan ke semua supaya seragam.
      return Container(
        width: ukuran,
        height: ukuran,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.line),
        ),
        child: ClipOval(
          child: Image.asset(
            logo.aset,
            fit: BoxFit.cover,
            cacheWidth: piksel,
            excludeFromSemantics: true,
          ),
        ),
      );
    }
    // Sama dengan tombol pintasan Beranda: lingkaran surfaceAlt, ikon
    // Iconsax Linear warna ink. Satu keluarga ikon di seluruh layar.
    return Container(
      width: ukuran,
      height: ukuran,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.surfaceAlt,
        shape: BoxShape.circle,
      ),
      child: Icon(
        ikonKategori(kategori, nama: '$nama $merchant'),
        size: ukuran * 0.47,
        color: AppColors.ink,
      ),
    );
  }
}
