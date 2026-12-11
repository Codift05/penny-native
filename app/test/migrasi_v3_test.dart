import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:penny/core/storage/master_repository.dart';
import 'package:penny/core/storage/penny_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Database pengguna lama (skema v2, preset tanpa kolom merchant) harus naik
/// ke v3 tanpa kehilangan preset.
void main() {
  sqfliteFfiInit();

  test('v2 -> v3 menambah presets.merchant dan menjaga preset lama', () async {
    final dir = await Directory.systemTemp.createTemp('penny_migrasi');
    final path = '${dir.path}/penny_v2.db';
    final lama = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, _) async {
          await db.execute('''
              CREATE TABLE presets (
                id TEXT PRIMARY KEY, label TEXT NOT NULL,
                nominal INTEGER NOT NULL, kategori TEXT NOT NULL,
                metode TEXT NOT NULL, is_want INTEGER NOT NULL DEFAULT 0,
                urutan INTEGER NOT NULL DEFAULT 0)''');
          // Tabel transaksi versi v2 (tanpa indeks v4), wajib ada di DB
          // sungguhan; migrasi v4 menambah indeks ke tabel ini.
          await db.execute('''
              CREATE TABLE transactions (
                id TEXT PRIMARY KEY, nominal INTEGER NOT NULL,
                tipe TEXT NOT NULL, kategori TEXT NOT NULL,
                metode TEXT NOT NULL, created_at TEXT NOT NULL)''');
          await db.execute(
            'CREATE TABLE app_meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
          );
          await db.insert('app_meta', {'key': 'seeded', 'value': '1'});
          await db.insert('presets', {
            'id': 'pre-kopi',
            'label': 'Kopi',
            'nominal': 22000,
            'kategori': 'Kopi & Jajan',
            'metode': 'qris',
          });
        },
      ),
    );
    await lama.close();

    final p = PennyDatabase.instance;
    await p.init(pathOverride: path, factoryOverride: databaseFactoryFfi);

    expect(await p.db.getVersion(), PennyDatabase.schemaVersion);
    final indeks = await p.db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'index' "
      "AND tbl_name = 'transactions'",
    );
    expect(
      indeks.map((r) => r['name']),
      containsAll(['idx_tx_waktu_id', 'idx_tx_kategori', 'idx_tx_metode']),
      reason: 'migrasi v4 menambah indeks daftar Transaksi',
    );
    final baris = await p.db.query('presets');
    expect(baris, hasLength(1));
    expect(baris.first['label'], 'Kopi');
    expect(baris.first['merchant'], '');

    // Setelah migrasi, merchant bisa disimpan lewat repository.
    await MasterRepository.instance.simpanPreset(
      id: 'pre-kopi',
      label: 'Kopi',
      nominal: 22000,
      kategori: 'Kopi & Jajan',
      metode: 'qris',
      want: false,
      merchant: '  Kopi Kenangan  ',
    );
    final sesudah = await p.db.query('presets');
    expect(sesudah.first['merchant'], 'Kopi Kenangan', reason: 'dipangkas');

    await dir.delete(recursive: true);
  });
}
