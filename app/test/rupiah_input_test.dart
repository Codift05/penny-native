import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:penny/core/util/rupiah.dart';

void main() {
  const fmt = RupiahInputFormatter();

  TextEditingValue ketik(String teks, {int? kursor}) => fmt.formatEditUpdate(
    TextEditingValue.empty,
    TextEditingValue(
      text: teks,
      selection: TextSelection.collapsed(offset: kursor ?? teks.length),
    ),
  );

  test('formatRibuan dan parseRupiah untuk ratusan, jutaan, hingga miliaran', () {
    expect(formatRibuan(0), '0');
    expect(formatRibuan(500), '500');
    expect(formatRibuan(100000), '100.000');
    expect(formatRibuan(1500000), '1.500.000');
    expect(formatRibuan(1250000000), '1.250.000.000');

    expect(parseRupiah(''), 0);
    expect(parseRupiah('100.000'), 100000);
    expect(parseRupiah('1.500.000'), 1500000);
    expect(parseRupiah('Rp 1.250.000.000'), 1250000000);
  });

  test('RupiahInputFormatter memberi titik ribuan otomatis saat mengetik', () {
    expect(ketik('100000').text, '100.000');
    expect(ketik('1500000').text, '1.500.000');
    expect(ketik('1250000000').text, '1.250.000.000');
  });

  test('membuang huruf/simbol, nol depan berlebih, dan membatasi 12 digit', () {
    expect(ketik('abc12.500xyz').text, '12.500');
    expect(ketik('001500').text, '1.500');
    expect(ketik('0').text, '0');
    expect(ketik('').text, '');
    expect(ketik('123456789012345').text, '123.456.789.012');
  });

  test('posisi kursor terjaga saat menyunting di tengah angka', () {
    // "1.500.000" -> sisipkan "2" setelah "1." (teks mentah "1.2500.000", kursor 3)
    // Digit di kiri kursor = 2 ("12") -> di "12.500.000" posisi setelah "12" = 2.
    final v = ketik('1.2500.000', kursor: 3);
    expect(v.text, '12.500.000');
    expect(v.selection.baseOffset, 2);
  });

  test('rupiah ringkas membulatkan setengah ke atas tanpa galat float', () {
    expect(rupiah(4850000, ringkas: true), 'Rp 4,9 jt');
    expect(rupiah(5450000, ringkas: true), 'Rp 5,5 jt');
    expect(rupiah(5550000, ringkas: true), 'Rp 5,6 jt');
    expect(rupiah(12500000, ringkas: true), 'Rp 13 jt');
  });
}
