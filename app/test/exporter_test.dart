import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:penny/core/export/penny_exporter.dart';
import 'package:penny/core/storage/penny_database.dart';

import '_bantu.dart';

/// Export CSV/PDF, cadangkan, daftar cadangan, dan pulihkan, ditulis ke
/// folder sementara (path_provider dialihkan lewat channel tiruan).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dbx = PennyDatabase.instance;
  final ex = PennyExporter.instance;
  late Directory folder;

  setUpAll(() async {
    await siapkanDb();
    folder = await Directory.systemTemp.createTemp('penny-uji-');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => folder.path,
        );
  });

  tearDownAll(() => folder.delete(recursive: true));

  setUp(() async {
    await dbx.db.delete('transactions');
    await dbx.catatTransaksi({
      'id': 'tx-csv',
      'nominal': 15000,
      'tipe': 'expense',
      'kategori': 'Kopi & Jajan',
      'metode': 'qris',
      'account_id': PennyDatabase.akunUntuk('qris'),
      'is_want': 1,
      'catatan': 'pakai "gula", sedikit',
      'merchant': 'Kopi, Teh & Roti',
      'sumber': 'manual',
      'created_at': DateTime.now().toIso8601String(),
    });
  });

  test('CSV: header, satu baris, koma dan kutip dibungkus', () async {
    final f = await ex.exportCsv();
    expect(f.path, startsWith(folder.path));
    final baris = (await f.readAsLines()).where((l) => l.isNotEmpty).toList();
    expect(baris.first, startsWith('tanggal,nominal,tipe,kategori'));
    expect(baris, hasLength(2));
    expect(baris[1], contains(',15000,expense,Kopi & Jajan,qris,keinginan,'));
    expect(baris[1], contains('"Kopi, Teh & Roti"'));
    expect(baris[1], endsWith('"pakai ""gula"", sedikit"'));
  });

  test('PDF: berkas PDF sah dan tidak kosong', () async {
    final f = await ex.exportPdf();
    final b = await f.readAsBytes();
    expect(String.fromCharCodes(b.take(5)), '%PDF-');
    expect(b.length, greaterThan(1000));
  });

  test('cadangkan lalu pulihkan mengembalikan isi database', () async {
    final cadangan = await ex.cadangkan();
    expect(await ex.daftarCadangan(), contains(isA<File>()));

    await dbx.db.delete('transactions');
    expect(await dbx.db.query('transactions'), isEmpty);

    await ex.pulihkan(cadangan);
    final r = await dbx.db.query('transactions');
    expect(r, hasLength(1));
    expect(r.first['merchant'], 'Kopi, Teh & Roti');
  });

  test('pulihkan menolak berkas yang bukan cadangan Penny', () async {
    final palsu = File('${folder.path}/palsu.json')
      ..writeAsStringSync('{"schema":"lain"}');
    expect(() => ex.pulihkan(palsu), throwsFormatException);
  });
}
