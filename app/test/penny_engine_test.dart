import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:penny/core/budget/penny_engine.dart';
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

  /// Kosongkan transaksi lalu pasang anggaran yang diketahui, supaya tiap
  /// pengujian berangkat dari keadaan yang sama.
  Future<void> siapkan({required int target, required int tanggalMulai}) async {
    await dbx.db.delete('transactions');
    await dbx.db.delete('budget_cycles');
    await dbx.db.insert('budget_cycles', {
      'id': 'c1',
      'target': target,
      'tanggal_mulai': tanggalMulai,
      'mulai_pada': DateTime(2026, 12, 1).toIso8601String(),
      'aktif': 1,
    });
  }

  Future<void> belanja(DateTime kapan, int nominal, {String metode = 'qris'}) =>
      dbx.db.insert('transactions', {
        'id': 'tx-${kapan.microsecondsSinceEpoch}-$nominal',
        'nominal': nominal,
        'tipe': 'expense',
        'kategori': 'Makanan & Minuman',
        'metode': metode,
        'is_want': 0,
        'catatan': '',
        'merchant': 'Uji',
        'sumber': 'manual',
        'created_at': kapan.toIso8601String(),
      });

  group('Jatah Aman Hari Ini', () {
    test('membagi rata sisa anggaran ke sisa hari siklus', () async {
      await siapkan(target: 3100000, tanggalMulai: 1);
      // 10 Des: siklus 1-31 Des, sisa hari termasuk hari ini = 22.
      final r = await PennyEngine.instance.ringkasanHariIni(
        DateTime(2026, 12, 10, 9),
      );
      expect(r.sisaHariSiklus, 22);
      expect(
        r.jatahHarian,
        PennyEngine.bulatkanKeBawah((3100000 / 22).floor()),
      );
      expect(r.jatahHarian % 1000, 0); // selalu kelipatan seribu
      expect(r.terpakaiHariIni, 0);
      expect(r.mood, MoodState.chill);
    });

    test('belanja hari ini mengurangi sisa, bukan jatahnya', () async {
      await siapkan(target: 2200000, tanggalMulai: 1);
      await belanja(DateTime(2026, 12, 10, 8), 50000);
      final r = await PennyEngine.instance.ringkasanHariIni(
        DateTime(2026, 12, 10, 12),
      );
      // Jatah tetap dihitung dari anggaran sebelum belanja hari ini.
      expect(
        r.jatahHarian,
        PennyEngine.bulatkanKeBawah((2200000 / 22).floor()),
      );
      expect(r.terpakaiHariIni, 50000);
      expect(r.sisaHariIni, r.jatahHarian - 50000);
    });

    test('belanja kemarin memperkecil jatah hari ini', () async {
      await siapkan(target: 2200000, tanggalMulai: 1);
      await belanja(DateTime(2026, 12, 9, 20), 1000000);
      final r = await PennyEngine.instance.ringkasanHariIni(
        DateTime(2026, 12, 10, 12),
      );
      expect(r.sisaAnggaranBulan, 1200000);
      expect(
        r.jatahHarian,
        PennyEngine.bulatkanKeBawah((1200000 / 22).floor()),
      );
    });

    test('anggaran terlampaui: jatah 0 dan mood broken', () async {
      await siapkan(target: 500000, tanggalMulai: 1);
      await belanja(DateTime(2026, 12, 5, 10), 600000);
      await belanja(DateTime(2026, 12, 10, 10), 10000);
      final r = await PennyEngine.instance.ringkasanHariIni(
        DateTime(2026, 12, 10, 12),
      );
      expect(r.sisaAnggaranBulan, lessThan(0));
      expect(r.jatahHarian, 0);
      expect(r.mood, MoodState.broken);
    });

    test('siklus tanggal gajian: 10 Des dengan mulai tanggal 25', () async {
      await siapkan(target: 3000000, tanggalMulai: 25);
      // Hari ini 10 Des < 25, jadi siklus mulai 25 Nov dan berakhir 25 Des.
      final r = await PennyEngine.instance.ringkasanHariIni(
        DateTime(2026, 12, 10, 9),
      );
      expect(r.sisaHariSiklus, 15);
      expect(
        r.jatahHarian,
        PennyEngine.bulatkanKeBawah((3000000 / 15).floor()),
      );
    });

    test('jatah dibulatkan ke bawah, dan nilai kecil tidak jadi nol', () async {
      expect(PennyEngine.bulatkanKeBawah(140909), 140000);
      expect(PennyEngine.bulatkanKeBawah(100000), 100000);
      expect(PennyEngine.bulatkanKeBawah(999), 999);
      expect(PennyEngine.bulatkanKeBawah(0), 0);
    });

    test('ambang mood mengikuti persentase pemakaian', () async {
      expect(MoodStateInfo.dariPersen(0), MoodState.chill);
      expect(MoodStateInfo.dariPersen(50), MoodState.chill);
      expect(MoodStateInfo.dariPersen(51), MoodState.alert);
      expect(MoodStateInfo.dariPersen(85), MoodState.alert);
      expect(MoodStateInfo.dariPersen(86), MoodState.panic);
      expect(MoodStateInfo.dariPersen(100), MoodState.panic);
      expect(MoodStateInfo.dariPersen(101), MoodState.broken);
    });
  });

  group('Ringkasan lain', () {
    test('tren 7 hari berisi 7 titik berurutan', () async {
      await siapkan(target: 2000000, tanggalMulai: 1);
      await belanja(DateTime(2026, 12, 8, 10), 30000);
      final t = await PennyEngine.instance.tren7Hari(
        DateTime(2026, 12, 10, 12),
      );
      expect(t.length, 7);
      expect(t.first.hari, DateTime(2026, 12, 4));
      expect(t.last.hari, DateTime(2026, 12, 10));
      expect(t[4].total, 30000); // 8 Des
    });

    test('QRIS dihitung terpisah dari metode lain', () async {
      await siapkan(target: 2000000, tanggalMulai: 1);
      await belanja(DateTime(2026, 12, 3, 10), 20000);
      await belanja(DateTime(2026, 12, 4, 10), 35000);
      await belanja(DateTime(2026, 12, 5, 10), 90000, metode: 'tunai');
      final q = await PennyEngine.instance.qrisSiklus(DateTime(2026, 12, 10));
      expect(q.jumlah, 2);
      expect(q.nominal, 55000);
    });

    test(
      'rata-rata harian memakai hari berjalan, bukan panjang bulan',
      () async {
        await siapkan(target: 2000000, tanggalMulai: 1);
        await belanja(DateTime(2026, 12, 2, 10), 100000);
        // 1-10 Des = 10 hari berjalan.
        final rata = await PennyEngine.instance.rataRataHarian(
          DateTime(2026, 12, 10, 12),
        );
        expect(rata, 10000);
      },
    );
  });

  group('pengeluaranHarian', () {
    test('14 hari, hari ini terakhir, hari kosong bernilai 0', () async {
      await siapkan(target: 3000000, tanggalMulai: 1);
      final kini = DateTime(2026, 12, 11, 15);
      await belanja(DateTime(2026, 12, 11, 9), 20000);
      await belanja(DateTime(2026, 12, 11, 12), 5000);
      await belanja(DateTime(2026, 12, 5, 8), 30000);
      await belanja(DateTime(2026, 11, 28, 8), 99000, metode: 'tunai');
      await belanja(DateTime(2026, 11, 27, 8), 77000, metode: 'tunai');

      final h = await PennyEngine.instance.pengeluaranHarian(
        hari: 14,
        sekarang: kini,
      );
      expect(h.length, 14);
      expect(h.last, 25000, reason: 'dua transaksi hari ini dijumlah');
      expect(h[13 - 6], 30000, reason: '5 Des = 6 hari lalu');
      expect(h.first, 99000, reason: '28 Nov = hari pertama jendela');
      expect(
        h.fold<int>(0, (a, b) => a + b),
        154000,
        reason: '27 Nov di luar jendela 14 hari',
      );
    });

    test('pemasukan tidak dihitung', () async {
      await siapkan(target: 3000000, tanggalMulai: 1);
      final kini = DateTime(2026, 12, 11, 15);
      await dbx.db.insert('transactions', {
        'id': 'tx-masuk',
        'nominal': 500000,
        'tipe': 'income',
        'kategori': 'Lainnya',
        'metode': 'transfer',
        'is_want': 0,
        'catatan': '',
        'created_at': DateTime(2026, 12, 11, 10).toIso8601String(),
      });
      final h = await PennyEngine.instance.pengeluaranHarian(sekarang: kini);
      expect(h.every((v) => v == 0), isTrue);
    });
  });

  test('jumlahTransaksiSiklus hanya menghitung siklus berjalan', () async {
    await siapkan(target: 3000000, tanggalMulai: 1);
    await belanja(DateTime(2026, 12, 2, 9), 20000);
    await belanja(DateTime(2026, 12, 9, 9), 15000, metode: 'tunai');
    await belanja(DateTime(2026, 11, 30, 9), 50000, metode: 'tunai');
    final n = await PennyEngine.instance.jumlahTransaksiSiklus(
      DateTime(2026, 12, 11, 12),
    );
    expect(n, 2, reason: '30 Nov di siklus sebelumnya');
  });
}
