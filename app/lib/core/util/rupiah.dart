import 'package:flutter/services.dart';

/// Format rupiah tanpa paket tambahan: pemisah ribuan titik, tanpa desimal.
///
/// [ringkas] memendekkan angka besar (1,2 jt / 3,4 M) untuk kartu sempit.
String rupiah(int nilai, {bool ringkas = false}) {
  final negatif = nilai < 0;
  final v = nilai.abs();
  String isi;
  if (ringkas && v >= 1000000000) {
    isi = '${_ringkasSatuan(v, 1000000000)} M';
  } else if (ringkas && v >= 1000000) {
    isi = '${_ringkasSatuan(v, 1000000)} jt';
  } else if (ringkas && v >= 1000) {
    isi = '${_ringkasSatuan(v, 1000)} rb';
  } else {
    isi = formatRibuan(v);
  }
  return '${negatif ? '-' : ''}Rp $isi';
}

/// Format angka bulat dengan pemisah ribuan titik (mis. 100000 -> "100.000").
String formatRibuan(int nilai) => _formatDigit(nilai.abs().toString());

/// Mengambil angka rupiah dari teks berformat titik (mis. "1.500.000" -> 1500000).
int parseRupiah(String teks) {
  final digit = teks.replaceAll(_bukanDigit, '');
  if (digit.isEmpty) return 0;
  return int.tryParse(digit) ?? 0;
}

final _bukanDigit = RegExp(r'[^0-9]');

/// Pembulatan setengah-ke-atas dengan bilangan bulat murni, supaya angka
/// seperti 5.550.000 tidak jatuh jadi "5,5 jt" akibat representasi float
/// IEEE-754 (5.5499999999999998).
String _ringkasSatuan(int v, int pembagi) {
  if (v >= pembagi * 10) {
    return '${(v + pembagi ~/ 2) ~/ pembagi}';
  }
  final persepuluh = (v * 10 + pembagi ~/ 2) ~/ pembagi;
  if (persepuluh >= 100) return '${persepuluh ~/ 10}';
  return '${persepuluh ~/ 10},${persepuluh % 10}';
}

String _formatDigit(String s) {
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// Memformat input angka rupiah secara langsung dengan pemisah ribuan titik
/// (100000 -> 100.000, 1500000 -> 1.500.000) sambil menjaga posisi kursor.
///
/// Hanya menerima digit 0-9 (maksimal 12 digit, hingga ratusan miliar).
class RupiahInputFormatter extends TextInputFormatter {
  static const int maksDigit = 12;

  const RupiahInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final mentah = newValue.text;
    final batasKursor = newValue.selection.end.clamp(0, mentah.length);

    // Hitung berapa banyak digit yang berada di kiri kursor sebelum diformat.
    var digitSebelumKursor = 0;
    for (var i = 0; i < batasKursor; i++) {
      final c = mentah.codeUnitAt(i);
      if (c >= 48 && c <= 57) digitSebelumKursor++;
    }

    var digit = mentah.replaceAll(_bukanDigit, '');
    if (digit.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Buang nol berlebih di depan ("00150" -> "150", tapi "0" tetap "0").
    var nolDibuang = 0;
    while (digit.length > 1 && digit.startsWith('0')) {
      digit = digit.substring(1);
      nolDibuang++;
    }
    digitSebelumKursor = (digitSebelumKursor - nolDibuang).clamp(0, digit.length);

    if (digit.length > maksDigit) {
      digit = digit.substring(0, maksDigit);
      digitSebelumKursor = digitSebelumKursor.clamp(0, maksDigit);
    }

    final hasil = _formatDigit(digit);

    // Petakan kembali jumlah digit di kiri kursor ke indeks teks berformat.
    var posisi = 0;
    var hitung = 0;
    while (posisi < hasil.length && hitung < digitSebelumKursor) {
      if (hasil.codeUnitAt(posisi) != 46) hitung++; // 46 = '.'
      posisi++;
    }

    return TextEditingValue(
      text: hasil,
      selection: TextSelection.collapsed(offset: posisi),
    );
  }
}
