import 'package:flutter_test/flutter_test.dart';

import 'package:penny/core/storage/penny_database.dart';
import 'package:penny/core/storage/transaksi_repository.dart';

import '_bantu.dart';

/// Pagination keyset + cari/saring di SQL untuk daftar Transaksi.
void main() {
  final dbx = PennyDatabase.instance;
  final repo = TransaksiRepository.instance;
  setUpAll(siapkanDb);

  Map<String, Object?> tx(
    int i, {
    String kategori = 'Lainnya',
    String metode = 'qris',
    String merchant = '',
    String catatan = '',
    DateTime? waktu,
  }) => {
    'id': 'tx-${i.toString().padLeft(4, '0')}',
    'nominal': 1000 + i,
    'tipe': 'expense',
    'kategori': kategori,
    'metode': metode,
    'account_id': PennyDatabase.akunUntuk(metode),
    'is_want': 0,
    'catatan': catatan,
    'merchant': merchant.isEmpty ? 'Toko $i' : merchant,
    'sumber': 'manual',
    'created_at': (waktu ?? DateTime(2026, 1, 1).add(Duration(minutes: i)))
        .toIso8601String(),
  };

  Future<void> isi(Iterable<Map<String, Object?>> baris) async {
    final b = dbx.db.batch();
    for (final t in baris) {
      b.insert('transactions', t);
    }
    await b.commit(noResult: true);
  }

  setUp(() async => dbx.db.delete('transactions'));

  test('kosong: halaman kosong, tidak ada halaman berikutnya', () async {
    final h = await repo.halaman();
    expect(h.baris, isEmpty);
    expect(h.masihAda, isFalse);
    expect(h.kursor, isNull);
  });

  test('100 baris dibagi 40/40/20 tanpa duplikat atau terlewat', () async {
    await isi([for (var i = 0; i < 100; i++) tx(i)]);
    final id = <Object?>[];
    var h = await repo.halaman(batas: 40);
    final ukuran = <int>[];
    while (true) {
      ukuran.add(h.baris.length);
      id.addAll(h.baris.map((r) => r['id']));
      if (!h.masihAda) break;
      h = await repo.halaman(batas: 40, setelah: h.kursor);
    }
    expect(ukuran, [40, 40, 20]);
    expect(id.toSet(), hasLength(100));
    expect(id.first, 'tx-0099', reason: 'terbaru dulu');
    expect(id.last, 'tx-0000');
  });

  test(
    'jumlah pas kelipatan halaman: masihAda false di halaman terakhir',
    () async {
      await isi([for (var i = 0; i < 80; i++) tx(i)]);
      final h1 = await repo.halaman(batas: 40);
      expect(h1.masihAda, isTrue);
      final h2 = await repo.halaman(batas: 40, setelah: h1.kursor);
      expect(h2.baris, hasLength(40));
      expect(h2.masihAda, isFalse);
    },
  );

  test('waktu sama persis: urutan id menjaga kursor tetap utuh', () async {
    final sama = DateTime(2026, 5, 5, 12);
    await isi([for (var i = 0; i < 25; i++) tx(i, waktu: sama)]);
    final semua = <Object?>[];
    var h = await repo.halaman(batas: 10);
    semua.addAll(h.baris.map((r) => r['id']));
    while (h.masihAda) {
      h = await repo.halaman(batas: 10, setelah: h.kursor);
      semua.addAll(h.baris.map((r) => r['id']));
    }
    expect(semua.toSet(), hasLength(25));
  });

  test(
    'transaksi baru masuk saat menggulir tidak membuat baris ganda',
    () async {
      await isi([for (var i = 0; i < 50; i++) tx(i)]);
      final h1 = await repo.halaman(batas: 20);
      await isi([tx(999, waktu: DateTime(2030))]); // lebih baru dari semua
      final h2 = await repo.halaman(batas: 20, setelah: h1.kursor);
      final irisan = h1.baris.map((r) => r['id']).toSet()
        ..retainAll(h2.baris.map((r) => r['id']));
      expect(irisan, isEmpty);
      expect(h2.baris.first['id'], 'tx-0029');
    },
  );

  group('cari', () {
    setUp(() async {
      await isi([
        tx(1, merchant: 'Kopi Kenangan', kategori: 'Kopi & Jajan'),
        tx(2, merchant: 'Indomaret', catatan: 'beli SABUN'),
        tx(3, merchant: 'Diskon 50%'),
        tx(4, merchant: 'kode_promo'),
        tx(5, merchant: 'Grab', kategori: 'Transportasi'),
      ]);
    });

    Future<List<Object?>> cari(String q) async =>
        (await repo.halaman(cari: q)).baris.map((r) => r['merchant']).toList();

    test('tidak peka huruf besar/kecil, di merchant', () async {
      expect(await cari('KOPI'), ['Kopi Kenangan']);
    });
    test('di catatan', () async {
      expect(await cari('sabun'), ['Indomaret']);
    });
    test('di kategori', () async {
      expect(await cari('transport'), ['Grab']);
    });
    test('% dan _ dicari apa adanya, bukan wildcard', () async {
      expect(await cari('50%'), ['Diskon 50%']);
      expect(await cari('e_p'), ['kode_promo']);
      expect(await cari('%'), ['Diskon 50%']);
    });
    test('spasi di tepi diabaikan, tidak ada hasil = kosong', () async {
      expect(await cari('  grab  '), ['Grab']);
      expect(await cari('tidakada'), isEmpty);
    });
  });

  test('saring kategori, QRIS, dan gabungan dengan cari', () async {
    await isi([
      tx(1, kategori: 'Kopi & Jajan', metode: 'qris', merchant: 'Kopi A'),
      tx(2, kategori: 'Kopi & Jajan', metode: 'tunai', merchant: 'Kopi B'),
      tx(3, kategori: 'Belanja', metode: 'qris', merchant: 'Kopi Sachet'),
    ]);
    List<Object?> m(HalamanTransaksi h) =>
        h.baris.map((r) => r['merchant']).toList();
    expect(m(await repo.halaman(kategori: 'Kopi & Jajan')), [
      'Kopi B',
      'Kopi A',
    ]);
    expect(m(await repo.halaman(hanyaQris: true)), ['Kopi Sachet', 'Kopi A']);
    expect(m(await repo.halaman(kategori: 'Kopi & Jajan', hanyaQris: true)), [
      'Kopi A',
    ]);
    expect(m(await repo.halaman(cari: 'kopi', hanyaQris: true)), [
      'Kopi Sachet',
      'Kopi A',
    ]);
  });

  test('saringan tetap berlaku di halaman berikutnya', () async {
    await isi([
      for (var i = 0; i < 90; i++) tx(i, metode: i.isEven ? 'qris' : 'tunai'),
    ]);
    var h = await repo.halaman(hanyaQris: true, batas: 20);
    final semua = [...h.baris];
    while (h.masihAda) {
      h = await repo.halaman(hanyaQris: true, batas: 20, setelah: h.kursor);
      semua.addAll(h.baris);
    }
    expect(semua, hasLength(45));
    expect(semua.every((r) => r['metode'] == 'qris'), isTrue);
  });
}
