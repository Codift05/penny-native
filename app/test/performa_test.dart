import 'package:flutter_test/flutter_test.dart';

import 'package:penny/core/budget/penny_engine.dart';
import 'package:penny/core/storage/penny_database.dart';
import 'package:penny/core/storage/transaksi_repository.dart';
import 'package:penny/core/util/merchant_logo.dart';

import '_bantu.dart';

/// Laju respon dengan 20.000 transaksi (kira-kira 5 tahun pemakaian berat).
///
/// Batas waktunya longgar untuk mesin uji (mode debug, FFI), jauh di atas
/// angka sebenarnya, tapi cukup ketat untuk menangkap regresi seperti query
/// tanpa indeks atau memuat seluruh tabel. Satu frame 60 Hz = 16 ms; query
/// berjalan di isolate sqflite, jadi tidak memblokir frame.
void main() {
  final dbx = PennyDatabase.instance;
  final repo = TransaksiRepository.instance;
  const jumlah = 20000;
  const kategori = [
    'Makanan & Minuman',
    'Kopi & Jajan',
    'Transportasi',
    'Belanja',
    'Tagihan',
  ];

  setUpAll(() async {
    await siapkanDb();
    await dbx.db.delete('transactions');
    final kini = DateTime.now();
    final b = dbx.db.batch();
    for (var i = 0; i < jumlah; i++) {
      b.insert('transactions', {
        'id': 'tx-$i',
        'nominal': 5000 + (i % 97) * 1000,
        'tipe': i % 25 == 0 ? 'income' : 'expense',
        'kategori': kategori[i % kategori.length],
        'metode': i % 3 == 0 ? 'tunai' : 'qris',
        'account_id': 'acc-qris',
        'is_want': i % 4 == 0 ? 1 : 0,
        'catatan': '',
        'merchant': 'Merchant ${i % 500}',
        'sumber': 'manual',
        // Mundur 2 jam per transaksi: tersebar ~4,5 tahun ke belakang.
        'created_at': kini.subtract(Duration(hours: 2 * i)).toIso8601String(),
      });
    }
    await b.commit(noResult: true);
  });

  Future<int> ukur(Future<void> Function() kerja) async {
    await kerja(); // pemanasan: cache halaman SQLite
    final sw = Stopwatch()..start();
    for (var i = 0; i < 5; i++) {
      await kerja();
    }
    final ms = sw.elapsedMicroseconds / 5000;
    // ignore: avoid_print
    print('  waktu rata-rata: ${ms.toStringAsFixed(1)} ms');
    return ms.ceil();
  }

  test('data uji terisi', () async {
    final n = await dbx.db.rawQuery('SELECT COUNT(*) AS n FROM transactions');
    expect(n.first['n'], jumlah);
  });

  test('halaman pertama < 40 ms', () async {
    final ms = await ukur(() => repo.halaman());
    expect(ms, lessThan(40), reason: '$ms ms');
  });

  test(
    'halaman jauh (setelah baris ke-19.000) sama cepatnya, < 40 ms',
    () async {
      final kursor = (await dbx.db.query(
        'transactions',
        orderBy: 'created_at DESC, id DESC',
        limit: 1,
        offset: 19000,
      )).first;
      final ms = await ukur(() => repo.halaman(setelah: kursor));
      expect(ms, lessThan(40), reason: '$ms ms');
    },
  );

  test('saring kategori + QRIS < 40 ms', () async {
    final ms = await ukur(
      () => repo.halaman(kategori: 'Belanja', hanyaQris: true),
    );
    expect(ms, lessThan(40), reason: '$ms ms');
  });

  test('cari teks (memindai tabel) < 150 ms', () async {
    final ms = await ukur(() => repo.halaman(cari: 'merchant 42'));
    expect(ms, lessThan(150), reason: '$ms ms');
  });

  test('menggulir sampai habis: 500 halaman, tiap halaman < 40 ms', () async {
    var h = await repo.halaman();
    var halaman = 1, terlama = 0, total = h.baris.length;
    while (h.masihAda) {
      final sw = Stopwatch()..start();
      h = await repo.halaman(setelah: h.kursor);
      terlama = sw.elapsedMilliseconds > terlama
          ? sw.elapsedMilliseconds
          : terlama;
      total += h.baris.length;
      halaman++;
    }
    expect(total, jumlah);
    expect(halaman, (jumlah / TransaksiRepository.ukuranHalaman).ceil());
    expect(terlama, lessThan(40), reason: 'halaman terlama $terlama ms');
  });

  test('angka Beranda (ringkasanHariIni) < 60 ms', () async {
    final ms = await ukur(() => PennyEngine.instance.ringkasanHariIni());
    expect(ms, lessThan(60), reason: '$ms ms');
  });

  test(
    'angka Analitik (kategori, QRIS, keinginan, 14 hari) < 100 ms',
    () async {
      final e = PennyEngine.instance;
      final ms = await ukur(() async {
        await e.perKategori();
        await e.qrisSiklus();
        await e.needsVsWants();
        await e.pengeluaranHarian();
        await e.jumlahTransaksiSiklus();
      });
      expect(ms, lessThan(100), reason: '$ms ms');
    },
  );

  test('query daftar memakai indeks, tanpa pengurutan sementara', () async {
    final rencana = await dbx.db.rawQuery(
      'EXPLAIN QUERY PLAN SELECT * FROM transactions '
      'ORDER BY created_at DESC, id DESC LIMIT 41',
    );
    final teks = rencana.map((r) => r['detail']).join(' | ');
    expect(teks, contains('idx_tx_waktu_id'), reason: teks);
    expect(teks, isNot(contains('TEMP B-TREE')), reason: teks);
  });

  test('cache cariLogoMerchant: 10.000 panggilan berulang < 25 ms', () {
    const contoh = [
      'Kopi Kenangan Sudirman',
      'Warung Bu Siti',
      'Listrik PLN',
      'GoFood',
      'Shella Bakery',
    ];
    // Pemanasan cache.
    for (final s in contoh) {
      cariLogoMerchant(s);
    }
    final sw = Stopwatch()..start();
    for (var i = 0; i < 2000; i++) {
      for (final s in contoh) {
        cariLogoMerchant(s);
      }
    }
    sw.stop();
    expect(
      sw.elapsedMilliseconds,
      lessThan(25),
      reason: '${sw.elapsedMilliseconds} ms',
    );
    expect(cariLogoMerchant('Kopi Kenangan Sudirman')?.id, 'kopikenangan');
    expect(cariLogoMerchant('Warung Bu Siti'), isNull);
  });
}
