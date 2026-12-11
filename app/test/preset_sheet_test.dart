import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:penny/core/storage/penny_database.dart';
import 'package:penny/features/dompet/preset_sheet.dart';

import '_bantu.dart';

/// Buat, ubah, dan hapus preset pengeluaran rutin lewat lembarnya.
void main() {
  final dbx = PennyDatabase.instance;
  setUpAll(siapkanDb);
  setUp(() async => dbx.db.delete('presets'));

  Future<List<Map<String, Object?>>> semua(WidgetTester t) async =>
      (await t.runAsync(() => dbx.db.query('presets')))!;

  testWidgets('preset baru: Simpan aktif setelah nama dan nominal', (t) async {
    await pasang(t, const PresetSheet());
    expect(find.text('Preset baru'), findsOneWidget);
    FilledButton tombol() => t.widget<FilledButton>(find.byType(FilledButton));
    expect(tombol().onPressed, isNull);

    final isian = find.byType(TextField);
    await t.enterText(isian.at(0), 'Kopi pagi');
    await t.enterText(isian.at(1), '22000');
    await t.enterText(isian.at(2), 'Starbucks');
    await t.pump();
    expect(tombol().onPressed, isNotNull);

    await t.tap(find.text('Simpan'));
    await segarkan(t);
    final r = await semua(t);
    expect(r, hasLength(1));
    expect(r.first['label'], 'Kopi pagi');
    expect(r.first['nominal'], 22000);
    expect(r.first['merchant'], 'Starbucks');
    expect(r.first['metode'], 'qris');
  });

  testWidgets('ubah lalu hapus dengan dua ketukan', (t) async {
    await t.runAsync(
      () => dbx.db.insert('presets', {
        'id': 'pre-uji',
        'label': 'Makan siang',
        'nominal': 25000,
        'kategori': 'Makanan & Minuman',
        'metode': 'tunai',
        'is_want': 0,
        'merchant': '',
        'urutan': 1,
      }),
    );
    final p = (await semua(t)).first;
    await pasang(t, PresetSheet(preset: p));
    expect(find.text('Ubah preset'), findsOneWidget);
    await t.enterText(find.byType(TextField).at(1), '30000');
    await t.tap(find.text('Simpan'));
    await segarkan(t);
    final r = (await semua(t)).first;
    expect(r['nominal'], 30000);
    expect(r['metode'], 'tunai', reason: 'metode lama dipertahankan');

    await pasang(t, PresetSheet(preset: r));
    await t.tap(find.text('Hapus preset'));
    await t.pump();
    expect(find.text('Ketuk lagi untuk menghapus'), findsOneWidget);
    expect(await semua(t), hasLength(1), reason: 'ketukan pertama aman');
    await t.tap(find.text('Ketuk lagi untuk menghapus'));
    await segarkan(t);
    expect(await semua(t), isEmpty);
  });
}
