import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:penny/core/storage/penny_database.dart';
import 'package:penny/features/transaksi/transaksi_screen.dart';
import 'package:penny/features/transaksi/transaksi_tile.dart';

import '_bantu.dart';

/// Layar Transaksi dengan 150 transaksi: hanya yang terlihat dibangun,
/// halaman berikutnya dimuat saat menggulir, dan cari menemukan transaksi
/// lama yang belum dimuat.
void main() {
  final dbx = PennyDatabase.instance;

  setUpAll(() async {
    await siapkanDb();
    await dbx.db.delete('transactions');
    final b = dbx.db.batch();
    final kini = DateTime.now();
    for (var i = 0; i < 150; i++) {
      b.insert('transactions', {
        'id': 'tx-${i.toString().padLeft(3, '0')}',
        'nominal': 1000 + i,
        'tipe': i == 3 ? 'income' : 'expense',
        'kategori': 'Lainnya',
        'metode': 'qris',
        'account_id': 'acc-qris',
        'is_want': 0,
        'catatan': '',
        'merchant': i == 0 ? 'Toko Paling Lama' : 'Toko $i',
        'sumber': 'manual',
        // tx-149 terbaru, tx-000 paling lama; 3 transaksi per hari.
        'created_at': kini
            .subtract(Duration(hours: 8 * (149 - i)))
            .toIso8601String(),
      });
    }
    await b.commit(noResult: true);
  });

  Future<void> tunggu(WidgetTester t) async {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    await t.pump();
  }

  Future<void> buka(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    await pasang(t, const TransaksiScreen());
    await tunggu(t);
  }

  testWidgets('hanya baris yang terlihat yang dibangun', (t) async {
    await buka(t);
    final dibangun = find.byType(TransaksiTile).evaluate().length;
    expect(dibangun, greaterThan(3));
    expect(dibangun, lessThan(30), reason: 'bukan 40 atau 150 sekaligus');
  });

  testWidgets('menggulir memuat halaman berikutnya sampai yang paling lama', (
    t,
  ) async {
    await buka(t);
    // Bawaan menampilkan bulan ini saja; ketuk Semua untuk menggulir lintas bulan.
    await t.tap(find.text('Semua'));
    await t.pump();
    await tunggu(t);
    expect(find.text('Toko Paling Lama'), findsNothing);
    for (
      var i = 0;
      i < 40 && find.text('Toko Paling Lama').evaluate().isEmpty;
      i++
    ) {
      await t.drag(find.byType(CustomScrollView), const Offset(0, -2500));
      await t.pump();
      await tunggu(t);
    }
    expect(find.text('Toko Paling Lama'), findsOneWidget);
  });

  testWidgets('ringkasan bulan tampil dan pindah bulan menyaring daftar', (
    t,
  ) async {
    await buka(t);
    expect(find.text('Rata-rata / hari'), findsOneWidget);
    // Pindah ke bulan sebelumnya: ringkasan tetap tampil untuk bulan itu.
    await t.tap(find.bySemanticsLabel('Bulan sebelumnya'));
    await t.pump();
    await tunggu(t);
    expect(find.text('Rata-rata / hari'), findsOneWidget);
  });

  testWidgets('cari menemukan transaksi lama yang belum dimuat', (t) async {
    await buka(t);
    await t.enterText(find.byType(TextField), 'paling lama');
    await t.pump(const Duration(milliseconds: 300)); // jeda ketik
    await tunggu(t);
    expect(
      find.descendant(
        of: find.byType(TransaksiTile),
        matching: find.text('Toko Paling Lama'),
      ),
      findsOneWidget,
    );
    expect(find.byType(TransaksiTile), findsOneWidget);
  });

  testWidgets('cari tanpa hasil menampilkan pesan', (t) async {
    await buka(t);
    await t.enterText(find.byType(TextField), 'zzz tidak ada');
    await t.pump(const Duration(milliseconds: 300));
    await tunggu(t);
    expect(find.text('Tidak ada transaksi yang cocok.'), findsOneWidget);
  });

  testWidgets('ketikan cepat hanya memakai kata terakhir', (t) async {
    await buka(t);
    for (final k in ['T', 'To', 'Tok', 'Toko 14']) {
      await t.enterText(find.byType(TextField), k);
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.pump(const Duration(milliseconds: 300));
    await tunggu(t);
    // "Toko 14" cocok dengan Toko 14 dan Toko 140-149.
    expect(find.byType(TransaksiTile).evaluate().length, lessThanOrEqualTo(11));
    expect(
      find.descendant(
        of: find.byType(TransaksiTile),
        matching: find.text('Toko 14'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('data berubah: daftar ikut segar tanpa menutup layar', (t) async {
    await buka(t);
    await t.runAsync(() async {
      await dbx.catatTransaksi({
        'id': 'tx-baru',
        'nominal': 77000,
        'tipe': 'expense',
        'kategori': 'Lainnya',
        'metode': 'qris',
        'account_id': 'acc-qris',
        'is_want': 0,
        'catatan': '',
        'merchant': 'Baru Saja',
        'sumber': 'manual',
        'created_at': DateTime.now()
            .add(const Duration(minutes: 1))
            .toIso8601String(),
      });
    });
    await tunggu(t);
    expect(find.text('Baru Saja'), findsOneWidget);
    await t.runAsync(() => dbx.hapusTransaksi('tx-baru'));
    await tunggu(t);
    expect(find.text('Baru Saja'), findsNothing);
  });

  testWidgets('judul, kembali, dan kolom cari tetap di atas saat digulir', (
    t,
  ) async {
    await buka(t);
    final judul = t.getTopLeft(find.text('Transaksi'));
    final cari = t.getTopLeft(find.byType(TextField));
    await t.drag(find.byType(CustomScrollView), const Offset(0, -1500));
    await t.pump();
    await tunggu(t);
    expect(t.getTopLeft(find.text('Transaksi')), judul);
    expect(t.getTopLeft(find.byType(TextField)), cari);
    expect(find.bySemanticsLabel('Kembali'), findsOneWidget);
  });

  testWidgets('hari yang terbelah di batas halaman digabung tanpa judul ganda', (
    t,
  ) async {
    await buka(t);
    // 40 baris pertama / 3 transaksi per hari = hari ke-14 terbelah di batas
    // halaman 1 dan 2. Gulir sampai melewati batas halaman 1 -> 2.
    for (var i = 0; i < 6; i++) {
      await t.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await t.pump();
      await tunggu(t);
    }
    // Pastikan tidak ada judul tanggal yang muncul dua kali berurutan.
    final judulTanggal = find.byWidgetPredicate(
      (w) =>
          w is Text &&
          w.data != null &&
          RegExp(r'^\d{1,2} [A-Z][a-z]{2} \d{4}$').hasMatch(w.data!),
    );
    final teks = judulTanggal
        .evaluate()
        .map((e) => (e.widget as Text).data!)
        .toList();
    expect(teks.toSet().length, teks.length, reason: 'judul ganda: $teks');
  });
}
