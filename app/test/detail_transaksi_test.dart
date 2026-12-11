import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:penny/core/storage/penny_database.dart';
import 'package:penny/features/transaksi/detail_transaksi_sheet.dart';

import '_bantu.dart';

/// Ubah dan hapus transaksi lewat lembar detail, termasuk koreksi saldo.
void main() {
  final dbx = PennyDatabase.instance;
  setUpAll(siapkanDb);

  final tx = <String, Object?>{
    'id': 'tx-uji',
    'nominal': 30000,
    'tipe': 'expense',
    'kategori': 'Makanan & Minuman',
    'metode': 'qris',
    'account_id': PennyDatabase.akunUntuk('qris'),
    'is_want': 0,
    'catatan': '',
    'merchant': 'Warteg',
    'sumber': 'manual',
    'created_at': DateTime(2026, 12, 11, 12).toIso8601String(),
  };

  setUp(() async {
    await dbx.db.delete('transactions');
    await dbx.db.update(
      'accounts',
      {'saldo': 100000},
      where: 'id = ?',
      whereArgs: ['acc-qris'],
    );
    await dbx.catatTransaksi(tx); // saldo QRIS jadi 70.000
  });

  Future<Map<String, Object?>?> baris(WidgetTester t) async {
    final r = await t.runAsync(
      () =>
          dbx.db.query('transactions', where: 'id = ?', whereArgs: ['tx-uji']),
    );
    return r!.isEmpty ? null : r.first;
  }

  testWidgets('ubah nominal dan merchant, saldo ikut dikoreksi', (t) async {
    await pasang(t, DetailTransaksiSheet(tx));
    final isian = find.byType(TextField);
    await t.enterText(isian.first, '45000');
    await t.enterText(isian.last, 'Warteg Bahari');
    await t.tap(find.text('Simpan perubahan'));
    await segarkan(t);

    final r = await baris(t);
    expect(r!['nominal'], 45000);
    expect(r['merchant'], 'Warteg Bahari');
    expect(await t.runAsync(() => saldo('acc-qris')), 55000);
  });

  testWidgets('nominal 0 tidak disimpan', (t) async {
    await pasang(t, DetailTransaksiSheet(tx));
    await t.enterText(find.byType(TextField).first, '0');
    await t.tap(find.text('Simpan perubahan'));
    await segarkan(t);
    expect((await baris(t))!['nominal'], 30000);
  });

  testWidgets('hapus: Batal mempertahankan, Hapus mengembalikan saldo', (
    t,
  ) async {
    await pasang(t, DetailTransaksiSheet(tx));
    await t.tap(find.bySemanticsLabel(RegExp('^Hapus transaksi')));
    await t.pumpAndSettle();
    expect(find.text('Hapus transaksi?'), findsOneWidget);
    await t.tap(find.text('Batal'));
    await segarkan(t);
    expect(await baris(t), isNotNull);

    await t.tap(find.bySemanticsLabel(RegExp('^Hapus transaksi')));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(TextButton, 'Hapus'));
    await segarkan(t);
    expect(await baris(t), isNull);
    expect(await t.runAsync(() => saldo('acc-qris')), 100000);
  });
}
