/// Format rupiah tanpa paket tambahan: pemisah ribuan titik, tanpa desimal.
///
/// [ringkas] memendekkan angka besar (1,2 jt / 3,4 M) untuk kartu sempit.
String rupiah(int nilai, {bool ringkas = false}) {
  final negatif = nilai < 0;
  final v = nilai.abs();
  String isi;
  if (ringkas && v >= 1000000000) {
    isi = '${_desimal(v / 1000000000)} M';
  } else if (ringkas && v >= 1000000) {
    isi = '${_desimal(v / 1000000)} jt';
  } else if (ringkas && v >= 1000) {
    isi = '${_desimal(v / 1000)} rb';
  } else {
    isi = _ribuan(v);
  }
  return '${negatif ? '-' : ''}Rp $isi';
}

String _desimal(double v) =>
    v.toStringAsFixed(v >= 10 ? 0 : 1).replaceAll('.', ',');

String _ribuan(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}
