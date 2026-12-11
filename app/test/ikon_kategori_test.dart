import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:penny/core/storage/penny_database.dart';
import 'package:penny/core/util/kategori.dart';

void main() {
  test('setiap kategori bawaan punya ikonnya sendiri, bukan ikon umum', () {
    final dipakai = <IconData>{};
    for (final k in kKategori.where((k) => k != 'Lainnya')) {
      final ikon = ikonKategori(k);
      expect(ikon, isNot(IconsaxPlusLinear.category), reason: k);
      dipakai.add(ikon);
    }
    expect(dipakai.length, kKategori.length - 1, reason: 'ikon kembar');
  });

  test('kunci ikon tiap kategori awal di database dikenali', () {
    for (final (_, nama, kunci) in PennyDatabase.kategoriAwal) {
      expect(
        ikonKategori('Nama bebas', kunci: kunci),
        ikonKategori(nama),
        reason: kunci,
      );
    }
  });

  test('kategori buatan user tanpa kunci dikenal tetap punya ikon', () {
    expect(ikonKategori('Hobi'), IconsaxPlusLinear.category);
    expect(
      ikonKategori('Hobi', kunci: 'tak-dikenal'),
      IconsaxPlusLinear.category,
    );
  });

  test('nama preset atau merchant memilih ikon yang lebih spesifik', () {
    expect(
      ikonKategori('Transportasi', nama: 'Bensin'),
      IconsaxPlusLinear.gas_station,
    );
    expect(
      ikonKategori('Transportasi', nama: 'SPBU Pertamina'),
      IconsaxPlusLinear.gas_station,
    );
    expect(
      ikonKategori('Transportasi', nama: 'Parkir mall'),
      IconsaxPlusLinear.car,
    );
    expect(
      ikonKategori('Tagihan', nama: 'Token listrik'),
      IconsaxPlusLinear.electricity,
    );
    expect(ikonKategori('Tagihan', nama: 'Pulsa'), IconsaxPlusLinear.mobile);
    expect(ikonKategori('Tagihan', nama: 'IndiHome'), IconsaxPlusLinear.wifi);
    expect(ikonKategori('Transportasi', nama: 'Ojek'), IconsaxPlusLinear.bus);
  });

  test('kata hanya cocok utuh: "Kopi" tidak memicu apa pun', () {
    expect(
      ikonKategori('Kopi & Jajan', nama: 'Kopi susu'),
      IconsaxPlusLinear.coffee,
    );
    expect(
      ikonKategori('Belanja', nama: 'Paketan'),
      IconsaxPlusLinear.shopping_bag,
    );
  });
}
