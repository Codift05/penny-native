import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:penny/core/storage/master_repository.dart';
import 'package:penny/core/storage/penny_database.dart';

void main() {
  sqfliteFfiInit();
  final dbx = PennyDatabase.instance;
  final master = MasterRepository.instance;

  setUpAll(() async {
    await dbx.init(
      pathOverride: inMemoryDatabasePath,
      factoryOverride: databaseFactoryFfi,
    );
  });

  Future<void> catat(String merchant, String kategori, {int nominal = 10000}) =>
      dbx.catatTransaksi({
        'id': 'tx-${DateTime.now().microsecondsSinceEpoch}-$merchant',
        'nominal': nominal,
        'tipe': 'expense',
        'kategori': kategori,
        'metode': 'qris',
        'account_id': 'acc-qris',
        'is_want': 0,
        'catatan': '',
        'merchant': merchant,
        'sumber': 'manual',
        'created_at': DateTime.now().toIso8601String(),
      });

  group('Kategori sebagai data master', () {
    test('enam kategori awal tersedia', () async {
      final k = await master.kategori();
      expect(k.length, greaterThanOrEqualTo(6));
      expect(k.map((e) => e.nama), contains('Makanan & Minuman'));
    });

    test('bisa ditambah sendiri', () async {
      await master.tambahKategori('Rokok');
      final k = await master.kategori();
      expect(k.map((e) => e.nama), contains('Rokok'));
    });

    test('ganti nama ikut memindahkan transaksi lama', () async {
      await master.tambahKategori('Les Anak');
      await catat('SD Harapan', 'Les Anak');
      final id = (await master.kategori())
          .firstWhere((e) => e.nama == 'Les Anak')
          .id;
      await master.ubahKategori(id, nama: 'Pendidikan');

      final sisa = await dbx.db.query(
        'transactions',
        where: 'kategori = ?',
        whereArgs: ['Les Anak'],
      );
      expect(sisa, isEmpty, reason: 'tidak boleh ada transaksi yatim');
      final pindah = await dbx.db.query(
        'transactions',
        where: 'kategori = ?',
        whereArgs: ['Pendidikan'],
      );
      expect(pindah.length, 1);
    });

    test('hapus memindahkan transaksinya, bukan menghilangkannya', () async {
      await master.tambahKategori('Sementara');
      await catat('Toko A', 'Sementara');
      final id = (await master.kategori())
          .firstWhere((e) => e.nama == 'Sementara')
          .id;
      final ok = await master.hapusKategori(id);
      expect(ok, isTrue);

      final yatim = await dbx.db.query(
        'transactions',
        where: 'kategori = ?',
        whereArgs: ['Sementara'],
      );
      expect(yatim, isEmpty);
      final pindah = await dbx.db.query(
        'transactions',
        where: 'kategori = ? AND merchant = ?',
        whereArgs: ['Lainnya', 'Toko A'],
      );
      expect(pindah.length, 1);
    });
  });

  group('Merchant dipelajari dari riwayat', () {
    test('ejaan berbeda dihitung satu merchant', () async {
      await dbx.db.delete('transactions');
      await catat('Kopi Kenangan', 'Kopi & Jajan');
      await catat('kopi kenangan', 'Kopi & Jajan');
      await catat('KOPI KENANGAN', 'Kopi & Jajan');
      final saran = await master.saranMerchant();
      final kopi = saran.where((s) => s.nama.toLowerCase() == 'kopi kenangan');
      expect(kopi.length, 1, reason: 'harus dikelompokkan jadi satu');
      expect(kopi.first.jumlah, 3);
    });

    test('pencarian tidak membedakan huruf besar/kecil', () async {
      await dbx.db.delete('transactions');
      await catat('Warteg Bahari', 'Makanan & Minuman');
      await catat('Shopee', 'Belanja');
      expect(
        (await master.saranMerchant(query: 'war')).first.nama,
        'Warteg Bahari',
      );
      expect((await master.saranMerchant(query: 'SHOP')).first.nama, 'Shopee');
    });

    test('merchant yang paling sering muncul lebih dulu', () async {
      await dbx.db.delete('transactions');
      await catat('Jarang', 'Lainnya');
      await catat('Sering', 'Lainnya');
      await catat('Sering', 'Lainnya');
      expect((await master.saranMerchant()).first.nama, 'Sering');
    });

    test('samakan ejaan merapikan seluruh riwayat', () async {
      await dbx.db.delete('transactions');
      await catat('kopi kenangan', 'Kopi & Jajan');
      await catat('KOPI KENANGAN', 'Kopi & Jajan');
      final n = await master.samakanMerchant('kopi kenangan', 'Kopi Kenangan');
      expect(n, 2);
      final r = await dbx.db.query(
        'transactions',
        where: 'merchant = ?',
        whereArgs: ['Kopi Kenangan'],
      );
      expect(r.length, 2);
    });
  });

  group('Dompet & preset', () {
    test('dompet bisa ditambah dan saldonya diubah', () async {
      await master.tambahDompet('Dompet Istri', 'ewallet', 75000);
      final d = await master.dompet();
      final baru = d.firstWhere((e) => e['nama'] == 'Dompet Istri');
      expect((baru['saldo'] as num).toInt(), 75000);
      await master.ubahDompet(baru['id'] as String, saldo: 120000);
      final lagi = (await master.dompet()).firstWhere(
        (e) => e['id'] == baru['id'],
      );
      expect((lagi['saldo'] as num).toInt(), 120000);
    });

    test('dompet yang masih dipakai transaksi tidak bisa dihapus', () async {
      await dbx.db.delete('transactions');
      await catat('Uji', 'Lainnya'); // memakai acc-qris
      expect(await master.hapusDompet('acc-qris'), isFalse);
    });

    test('preset bisa disimpan lalu dihapus', () async {
      await master.simpanPreset(
        label: 'Parkir Motor',
        nominal: 2000,
        kategori: 'Transportasi',
        metode: 'tunai',
        want: false,
      );
      final p = await master.preset();
      final baru = p.firstWhere((e) => e['label'] == 'Parkir Motor');
      await master.hapusPreset(baru['id'] as String);
      expect(
        (await master.preset()).where((e) => e['label'] == 'Parkir Motor'),
        isEmpty,
      );
    });
  });

  group('Preset dengan merchant', () {
    test('merchant tersimpan dan bisa dikosongkan lagi', () async {
      await master.simpanPreset(
        label: 'Belanja bulanan',
        nominal: 300000,
        kategori: 'Belanja',
        metode: 'qris',
        want: false,
        merchant: 'Indomaret',
      );
      var p = (await master.preset()).firstWhere(
        (e) => e['label'] == 'Belanja bulanan',
      );
      expect(p['merchant'], 'Indomaret');

      await master.simpanPreset(
        id: p['id'] as String,
        label: 'Belanja bulanan',
        nominal: 300000,
        kategori: 'Belanja',
        metode: 'qris',
        want: false,
      );
      p = (await master.preset()).firstWhere(
        (e) => e['label'] == 'Belanja bulanan',
      );
      expect(p['merchant'], '');
    });

    test('cadangan v2 (tanpa kolom merchant) tetap bisa dipulihkan', () async {
      final cadangan =
          jsonDecode(await dbx.exportJson()) as Map<String, dynamic>;
      final jumlahTx = (cadangan['transactions'] as List).length;
      // Tiru berkas v2: id skema lama, preset tanpa kolom merchant.
      // Transaksi tetap punya merchant karena kolom itu sudah ada sejak v1.
      cadangan['schema'] = 'penny-local-v2';
      for (final b in cadangan['presets'] as List) {
        (b as Map).remove('merchant');
      }
      final v2 = jsonEncode(cadangan);
      await dbx.importJson(v2);
      final preset = await master.preset();
      expect(preset, isNotEmpty);
      expect(preset.every((e) => e['merchant'] == ''), isTrue);
      final tx = await dbx.db.query('transactions');
      expect(tx, hasLength(jumlahTx));
    });

    test('berkas yang bukan cadangan Penny ditolak', () async {
      expect(
        () => dbx.importJson('{"schema": "lain"}'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
