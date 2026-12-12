import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:penny/core/storage/master_repository.dart';
import 'package:penny/core/storage/penny_database.dart';
import 'package:penny/features/dompet/atur_sheet.dart';

import '_bantu.dart';

/// Tambah, ubah, hapus dompet dan kategori lewat lembarnya, termasuk
/// penolakan yang menjaga data tetap konsisten.
void main() {
  final dbx = PennyDatabase.instance;
  final repo = MasterRepository.instance;
  setUpAll(siapkanDb);

  Future<List<Map<String, Object?>>> dompet(WidgetTester t) async =>
      (await t.runAsync(() => repo.dompet()))!;
  Future<List<Kategori>> kategori(WidgetTester t) async =>
      (await t.runAsync(() => repo.kategori()))!;

  group('dompet', () {
    testWidgets('tambah dompet baru dengan jenis dan saldo', (t) async {
      final awal = (await dompet(t)).length;
      await pasang(t, const DompetSheet());
      expect(find.text('Dompet baru'), findsOneWidget);
      final isian = find.byType(TextField);
      await t.enterText(isian.at(0), 'Tabungan');
      await t.tap(find.text('Tunai'));
      await t.enterText(isian.at(1), '250000');
      await t.pump();
      await t.tap(find.text('Simpan'));
      await segarkan(t);

      final semua = await dompet(t);
      expect(semua, hasLength(awal + 1));
      final baru = semua.firstWhere((d) => d['nama'] == 'Tabungan');
      expect(baru['jenis'], 'tunai');
      expect(baru['saldo'], 250000);
    });

    testWidgets('nama kosong: Simpan nonaktif', (t) async {
      await pasang(t, const DompetSheet());
      expect(
        t.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
    });

    testWidgets('saldo hanya menerima angka dan memakai titik ribuan', (t) async {
      await pasang(t, const DompetSheet());
      await t.enterText(find.byType(TextField).at(1), '12a.3-4');
      expect(find.text('1.234'), findsOneWidget);
    });

    testWidgets('ubah nama dan koreksi saldo', (t) async {
      final bank = (await dompet(t)).firstWhere((d) => d['id'] == 'acc-bank');
      await pasang(t, DompetSheet(dompet: bank));
      final isian = find.byType(TextField);
      await t.enterText(isian.at(0), 'BCA');
      await t.enterText(isian.at(1), '1000000');
      await t.tap(find.text('Simpan'));
      await segarkan(t);
      final r = (await dompet(t)).firstWhere((d) => d['id'] == 'acc-bank');
      expect(r['nama'], 'BCA');
      expect(r['saldo'], 1000000);
    });

    testWidgets('dompet inti tidak bisa dihapus, pesan tampil', (t) async {
      final qris = (await dompet(t)).firstWhere((d) => d['id'] == 'acc-qris');
      await pasang(t, DompetSheet(dompet: qris));
      await t.tap(find.text('Hapus dompet'));
      await t.pump();
      await t.tap(find.text('Ketuk lagi untuk menghapus'));
      await segarkan(t);
      expect(find.textContaining('dipakai untuk metode bayar'), findsOneWidget);
      expect((await dompet(t)).any((d) => d['id'] == 'acc-qris'), isTrue);
    });

    testWidgets('dompet tambahan yang masih punya transaksi ditolak', (
      t,
    ) async {
      await t.runAsync(() async {
        await repo.tambahDompet('Dipakai', 'bank', 0);
      });
      final d = (await dompet(t)).firstWhere((x) => x['nama'] == 'Dipakai');
      await t.runAsync(
        () => dbx.db.insert('transactions', {
          'id': 'tx-dipakai',
          'nominal': 1000,
          'tipe': 'expense',
          'kategori': 'Lainnya',
          'metode': 'transfer',
          'account_id': d['id'],
          'is_want': 0,
          'catatan': '',
          'merchant': '',
          'sumber': 'manual',
          'created_at': DateTime.now().toIso8601String(),
        }),
      );
      await pasang(t, DompetSheet(dompet: d));
      await t.tap(find.text('Hapus dompet'));
      await t.pump();
      await t.tap(find.text('Ketuk lagi untuk menghapus'));
      await segarkan(t);
      expect(find.textContaining('masih punya transaksi'), findsOneWidget);
    });

    testWidgets('dompet tambahan tanpa transaksi bisa dihapus', (t) async {
      await t.runAsync(() => repo.tambahDompet('Sementara', 'ewallet', 0));
      final d = (await dompet(t)).firstWhere((x) => x['nama'] == 'Sementara');
      await pasang(t, DompetSheet(dompet: d));
      await t.tap(find.text('Hapus dompet'));
      await t.pump();
      expect(
        (await dompet(t)).any((x) => x['nama'] == 'Sementara'),
        isTrue,
        reason: 'ketukan pertama hanya konfirmasi',
      );
      await t.tap(find.text('Ketuk lagi untuk menghapus'));
      await segarkan(t);
      expect((await dompet(t)).any((x) => x['nama'] == 'Sementara'), isFalse);
      expect(find.text('dasar'), findsOneWidget, reason: 'lembar tertutup');
    });
  });

  group('kategori', () {
    testWidgets('tambah kategori baru', (t) async {
      final semua = await kategori(t);
      await pasang(t, KategoriSheet(semua: semua));
      await t.enterText(find.byType(TextField), 'Hiburan');
      await t.pump();
      await t.tap(find.text('Simpan'));
      await segarkan(t);
      expect((await kategori(t)).map((k) => k.nama), contains('Hiburan'));
    });

    testWidgets('nama yang sudah ada atau "Pemasukan" ditolak', (t) async {
      final semua = await kategori(t);
      await pasang(t, KategoriSheet(semua: semua));
      FilledButton simpan() =>
          t.widget<FilledButton>(find.byType(FilledButton));
      await t.enterText(find.byType(TextField), 'belanja');
      await t.pump();
      expect(find.text('Nama kategori sudah dipakai.'), findsOneWidget);
      expect(simpan().onPressed, isNull);
      await t.enterText(find.byType(TextField), 'Pemasukan');
      await t.pump();
      expect(simpan().onPressed, isNull);
      await t.enterText(find.byType(TextField), 'Olahraga');
      await t.pump();
      expect(find.text('Nama kategori sudah dipakai.'), findsNothing);
      expect(simpan().onPressed, isNotNull);
    });

    testWidgets('ganti nama memindahkan transaksi lama', (t) async {
      await t.runAsync(
        () => dbx.db.insert('transactions', {
          'id': 'tx-kat',
          'nominal': 5000,
          'tipe': 'expense',
          'kategori': 'Tagihan',
          'metode': 'qris',
          'account_id': 'acc-qris',
          'is_want': 0,
          'catatan': '',
          'merchant': '',
          'sumber': 'manual',
          'created_at': DateTime.now().toIso8601String(),
        }),
      );
      final semua = await kategori(t);
      final tagihan = semua.firstWhere((k) => k.nama == 'Tagihan');
      await pasang(t, KategoriSheet(kategori: tagihan, semua: semua));
      await t.enterText(find.byType(TextField), 'Tagihan Rumah');
      await t.pump();
      await t.tap(find.text('Simpan'));
      await segarkan(t);
      final r = (await t.runAsync(
        () => dbx.db.query('transactions', where: "id = 'tx-kat'"),
      ))!;
      expect(r.single['kategori'], 'Tagihan Rumah');
    });

    testWidgets('hapus memindahkan transaksi ke Lainnya', (t) async {
      final semua = await kategori(t);
      final target = semua.firstWhere((k) => k.nama == 'Tagihan Rumah');
      await pasang(t, KategoriSheet(kategori: target, semua: semua));
      await t.tap(find.text('Hapus kategori'));
      await t.pump();
      await t.tap(find.text('Ketuk lagi untuk menghapus'));
      await segarkan(t);
      expect(
        (await kategori(t)).map((k) => k.nama),
        isNot(contains('Tagihan Rumah')),
      );
      final r = (await t.runAsync(
        () => dbx.db.query('transactions', where: "id = 'tx-kat'"),
      ))!;
      expect(r.single['kategori'], 'Lainnya');
    });
  });
}
