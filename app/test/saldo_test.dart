import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:penny/core/storage/penny_database.dart';

void main() {
  sqfliteFfiInit();
  final dbx = PennyDatabase.instance;

  setUpAll(() async {
    await dbx.init(
      pathOverride: inMemoryDatabasePath,
      factoryOverride: databaseFactoryFfi,
    );
  });

  Future<int> saldo(String id) async {
    final r = await dbx.db.query('accounts', where: 'id = ?', whereArgs: [id]);
    return (r.first['saldo'] as num).toInt();
  }

  Future<void> setSaldo(String id, int v) =>
      dbx.db.update('accounts', {'saldo': v}, where: 'id = ?', whereArgs: [id]);

  Map<String, Object?> tx(String id, int nominal,
          {String tipe = 'expense', String metode = 'qris', String? tujuan}) =>
      {
        'id': id,
        'nominal': nominal,
        'tipe': tipe,
        'kategori': 'Lainnya',
        'metode': metode,
        'account_id': PennyDatabase.akunUntuk(metode),
        'account_tujuan_id': tujuan,
        'is_want': 0,
        'catatan': '',
        'merchant': 'Uji',
        'sumber': 'manual',
        'created_at': DateTime.now().toIso8601String(),
      };

  setUp(() async {
    await dbx.db.delete('transactions');
    await setSaldo('acc-qris', 100000);
    await setSaldo('acc-bank', 500000);
  });

  test('pengeluaran mengurangi saldo dompet yang dipakai', () async {
    await dbx.catatTransaksi(tx('t1', 17000));
    expect(await saldo('acc-qris'), 83000);
    expect(await saldo('acc-bank'), 500000); // dompet lain tidak tersentuh
  });

  test('pemasukan menambah saldo', () async {
    await dbx.catatTransaksi(tx('t2', 250000, tipe: 'income', metode: 'transfer'));
    expect(await saldo('acc-bank'), 750000);
  });

  test('transfer memindahkan saldo antar dompet', () async {
    await dbx.catatTransaksi(
        tx('t3', 50000, tipe: 'transfer', metode: 'transfer', tujuan: 'acc-qris'));
    expect(await saldo('acc-bank'), 450000);
    expect(await saldo('acc-qris'), 150000);
  });

  test('hapus mengembalikan saldo seperti semula', () async {
    await dbx.catatTransaksi(tx('t4', 30000));
    expect(await saldo('acc-qris'), 70000);
    await dbx.hapusTransaksi('t4');
    expect(await saldo('acc-qris'), 100000);
    expect((await dbx.db.query('transactions')).length, 0);
  });

  test('ubah nominal mengoreksi selisihnya saja', () async {
    await dbx.catatTransaksi(tx('t5', 20000));
    expect(await saldo('acc-qris'), 80000);
    await dbx.ubahTransaksi('t5', {'nominal': 35000});
    expect(await saldo('acc-qris'), 65000); // 100.000 - 35.000
  });

  test('ubah metode memindahkan dampak ke dompet yang benar', () async {
    await dbx.catatTransaksi(tx('t6', 40000));
    expect(await saldo('acc-qris'), 60000);
    await dbx.ubahTransaksi('t6', {
      'metode': 'transfer',
      'account_id': PennyDatabase.akunUntuk('transfer'),
    });
    expect(await saldo('acc-qris'), 100000); // dikembalikan utuh
    expect(await saldo('acc-bank'), 460000); // dibebankan ke sini
  });

  test('hapus transaksi yang tidak ada tidak mengubah apa pun', () async {
    await dbx.hapusTransaksi('tidak-ada');
    expect(await saldo('acc-qris'), 100000);
  });
}
