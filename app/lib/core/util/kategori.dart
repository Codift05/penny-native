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

/// Label ringkas untuk chip saringan, supaya deretan chip muat tanpa
/// terpotong. Kategori buatan user tampil apa adanya.
String labelPendek(String kategori) => switch (kategori) {
  'Makanan & Minuman' => 'Makan',
  'Kopi & Jajan' => 'Kopi',
  'Transportasi' => 'Transport',
  _ => kategori,
};

/// Kategori untuk pemasukan dari lembar Catat. Tidak masuk daftar kategori
/// belanja dan tidak dihitung Analitik (yang hanya membaca pengeluaran).
const kKategoriPemasukan = 'Pemasukan';

/// Metode bayar. QRIS didahulukan karena paling sering dipakai.
const kMetode = <String>['qris', 'transfer', 'ewallet', 'tunai'];

String labelMetode(String kode) => switch (kode) {
  'qris' => 'QRIS',
  'transfer' => 'Transfer',
  'ewallet' => 'E-Wallet',
  _ => 'Tunai',
};

/// Ikon Iconsax Linear untuk kategori: satu-satunya sumber ikon kategori,
/// dipakai kartu preset, daftar transaksi, dan chip kategori. Gayanya sama
/// dengan tombol pintasan Beranda supaya semua ikon satu keluarga.
///
/// Urutan pencarian:
/// 1. Kata di [nama] (label preset atau merchant yang ditulis user), untuk
///    yang lebih spesifik dari kategorinya: "Bensin" dan "Parkir" sama-sama
///    Transportasi, "Token listrik" dan "Pulsa" sama-sama Tagihan.
/// 2. Nama kategori bawaan.
/// 3. [kunci] ikon yang tersimpan di tabel `categories` (kategori buatan
///    user tetap punya ikon walau namanya bebas).
/// 4. Ikon umum `category`, jadi tidak ada kategori tanpa ikon.
IconData ikonKategori(String kategori, {String nama = '', String? kunci}) {
  final kata = nama
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9]+'))
      .where((k) => k.isNotEmpty)
      .toSet();
  bool ada(List<String> daftar) => daftar.any(kata.contains);
  if (ada(const ['bensin', 'bbm', 'pertalite', 'pertamax', 'solar', 'spbu'])) {
    return IconsaxPlusLinear.gas_station;
  }
  if (ada(const ['parkir', 'parking'])) {
    return IconsaxPlusLinear.car;
  }
  if (ada(const ['listrik', 'token', 'pln'])) {
    return IconsaxPlusLinear.electricity;
  }
  if (ada(const ['pulsa', 'kuota', 'paket'])) {
    return IconsaxPlusLinear.mobile;
  }
  if (ada(const ['internet', 'wifi', 'indihome'])) {
    return IconsaxPlusLinear.wifi;
  }

  final dariNama = _ikonNama[kategori];
  if (dariNama != null) return dariNama;
  return _ikonKunci[kunci] ?? IconsaxPlusLinear.category;
}

const _ikonNama = <String, IconData>{
  'Makanan & Minuman': IconsaxPlusLinear.reserve,
  'Kopi & Jajan': IconsaxPlusLinear.coffee,
  'Transportasi': IconsaxPlusLinear.bus,
  'Belanja': IconsaxPlusLinear.shopping_bag,
  'Tagihan': IconsaxPlusLinear.receipt_item,
  'Lainnya': IconsaxPlusLinear.category,
};

/// Kunci di kolom `categories.ikon` (lihat `PennyDatabase.kategoriAwal`).
const _ikonKunci = <String, IconData>{
  'makan': IconsaxPlusLinear.reserve,
  'kopi': IconsaxPlusLinear.coffee,
  'transport': IconsaxPlusLinear.bus,
  'belanja': IconsaxPlusLinear.shopping_bag,
  'tagihan': IconsaxPlusLinear.receipt_item,
  'lainnya': IconsaxPlusLinear.category,
};
