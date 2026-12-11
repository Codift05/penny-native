import 'package:flutter/widgets.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

/// Kategori pengeluaran Penny (tetap, sesuai spesifikasi).
const kKategori = <String>[
  'Makanan & Minuman',
  'Kopi & Jajan',
  'Transportasi',
  'Belanja',
  'Tagihan',
  'Lainnya',
];

/// Metode bayar. QRIS didahulukan karena paling sering dipakai.
const kMetode = <String>['qris', 'transfer', 'ewallet', 'tunai'];

String labelMetode(String kode) => switch (kode) {
      'qris' => 'QRIS',
      'transfer' => 'Transfer',
      'ewallet' => 'E-Wallet',
      _ => 'Tunai',
    };

IconData ikonKategori(String kategori) => switch (kategori) {
      'Makanan & Minuman' => IconsaxPlusLinear.reserve,
      'Kopi & Jajan' => IconsaxPlusLinear.coffee,
      'Transportasi' => IconsaxPlusLinear.bus,
      'Belanja' => IconsaxPlusLinear.shopping_bag,
      'Tagihan' => IconsaxPlusLinear.receipt_item,
      _ => IconsaxPlusLinear.category,
    };
