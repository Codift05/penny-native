import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:penny/core/storage/penny_database.dart';

/// Memastikan instalasi bersih (rilis produksi) dimulai tanpa uang atau
/// transaksi palsu: semua dompet Rp 0, target anggaran Rp 0, 0 transaksi.
void main() {
  test('instalasi baru dimulai dari saldo Rp 0, anggaran Rp 0, 0 transaksi', () async {
    sqfliteFfiInit();
    await PennyDatabase.instance.init(
      pathOverride: inMemoryDatabasePath,
      factoryOverride: databaseFactoryFfi,
    );
    final db = PennyDatabase.instance.db;

    final akun = await db.query('accounts');
    expect(akun, hasLength(4));
    for (final a in akun) {
      expect(a['saldo'], 0, reason: '${a['nama']} harus mulai dari Rp 0');
    }

    final siklus = (await db.query('budget_cycles', where: 'aktif = 1')).single;
    expect(siklus['target'], 0);

    final tx = await db.query('transactions');
    expect(tx, isEmpty);

    final kategori = await db.query('categories');
    expect(kategori, hasLength(6));
  });
}
