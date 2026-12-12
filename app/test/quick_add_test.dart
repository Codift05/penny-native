import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:penny/core/storage/master_repository.dart';
import 'package:penny/core/storage/penny_database.dart';
import 'package:penny/features/quick_add/quick_add_sheet.dart';

import '_bantu.dart';

/// Alur Catat: numpad, kategori, simpan ke SQLite dan saldo dompet QRIS.
void main() {
  final dbx = PennyDatabase.instance;
  setUpAll(siapkanDb);
  setUp(() async => dbx.db.delete('transactions'));

  Future<void> ketuk(WidgetTester t, String tombol) async {
    await t.tap(
      tombol == 'Hapus'
          ? find.bySemanticsLabel('Hapus')
          : find.text(tombol).last,
    );
    await t.pump();
  }

  testWidgets('numpad: angka, 000, dan hapus', (t) async {
    await pasang(t, const QuickAddSheet());
    expect(find.text('Rp 0'), findsOneWidget);
    await ketuk(t, '2');
    await ketuk(t, '5');
    await ketuk(t, '000');
    expect(find.text('Rp 25.000'), findsOneWidget);
    await ketuk(t, 'Hapus');
    expect(find.text('Rp 2.500'), findsOneWidget);
  });

  testWidgets('Simpan nonaktif saat nominal 0', (t) async {
    await pasang(t, const QuickAddSheet());
    final tombol = t.widget<FilledButton>(find.byType(FilledButton));
    expect(tombol.onPressed, isNull);
  });

  testWidgets('simpan menulis transaksi QRIS dan memotong saldo', (t) async {
    final awal = await t.runAsync(() => saldo('acc-qris'));
    await pasang(
      t,
      const QuickAddSheet(nominalAwal: 18000, merchantAwal: ' Kopi Kenangan '),
    );
    expect(find.text('Rp 18.000'), findsOneWidget);
    await t.tap(find.text('Simpan'));
    await segarkan(t);

    final rows = await t.runAsync(() => dbx.db.query('transactions'));
    expect(rows, hasLength(1));
    final r = rows!.first;
    expect(r['nominal'], 18000);
    expect(r['tipe'], 'expense');
    expect(r['metode'], 'qris');
    expect(r['merchant'], 'Kopi Kenangan', reason: 'spasi dipangkas');
    expect(r['sumber'], 'manual');
    expect(await t.runAsync(() => saldo('acc-qris')), awal! - 18000);
  });

  testWidgets('pemasukan: tercatat income ke bank, saldo bertambah', (t) async {
    final awal = await t.runAsync(() => saldo('acc-bank'));
    await pasang(t, const QuickAddSheet(nominalAwal: 500000));
    await t.tap(find.text('Masuk'));
    await t.pumpAndSettle();
    expect(find.text('+Rp 500.000'), findsOneWidget);
    await t.tap(find.text('Simpan'));
    await segarkan(t);

    final r = (await t.runAsync(() => dbx.db.query('transactions')))!.single;
    expect(r['tipe'], 'income');
    expect(r['kategori'], 'Pemasukan');
    expect(r['metode'], 'transfer');
    expect(await t.runAsync(() => saldo('acc-bank')), awal! + 500000);
  });

  testWidgets('ganti Masuk lalu Keluar lagi tetap pengeluaran', (t) async {
    await pasang(t, const QuickAddSheet(nominalAwal: 12000));
    await t.tap(find.text('Masuk'));
    await t.pumpAndSettle();
    await t.tap(find.text('Keluar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Simpan'));
    await segarkan(t);
    final r = (await t.runAsync(() => dbx.db.query('transactions')))!.single;
    expect(r['tipe'], 'expense');
    expect(r['kategori'], isNot('Pemasukan'));
  });

  testWidgets('pilih kategori lain sebelum simpan', (t) async {
    await pasang(t, const QuickAddSheet(nominalAwal: 9000));
    // Baris kategori bisa digeser; pastikan chip-nya terlihat dulu.
    await t.ensureVisible(find.text('Transportasi'));
    await t.pumpAndSettle();
    await t.tap(find.text('Transportasi'));
    await t.pump();
    await t.tap(find.text('Simpan'));
    await segarkan(t);
    final r = (await t.runAsync(() => dbx.db.query('transactions')))!.single;
    expect(r['kategori'], 'Transportasi');
  });

  testWidgets('batas 12 digit dan 000 tidak menempel ke angka kosong', (
    t,
  ) async {
    await pasang(t, const QuickAddSheet());
    await ketuk(t, '000');
    expect(find.text('Rp 0'), findsOneWidget, reason: '000 di awal diabaikan');
    for (var i = 0; i < 15; i++) {
      await ketuk(t, '9');
    }
    expect(find.text('Rp 999.999.999.999'), findsOneWidget);
  });

  testWidgets('opsi lengkap: merchant, metode, keinginan, dan dompet tambahan', (
    t,
  ) async {
    await t.runAsync(
      () => MasterRepository.instance.tambahDompet('Dana', 'ewallet', 250000),
    );
    final daftar = (await t.runAsync(() => MasterRepository.instance.dompet()))!;
    final idDana =
        daftar.firstWhere((d) => d['nama'] == 'Dana')['id'] as String;

    await pasang(t, const QuickAddSheet(nominalAwal: 35000));
    await t.enterText(find.byType(TextField), 'Indomaret');
    await t.pump();
    await t.tap(find.text('Kebutuhan'));
    await t.pump();
    expect(find.text('Keinginan'), findsOneWidget);

    // Buka lembar Dompet & metode lalu pilih dompet tambahan Dana.
    await t.tap(find.bySemanticsLabel(RegExp('^Pilih dompet dan metode')));
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel(RegExp('^Pilih dompet Dana')));
    await t.pumpAndSettle();
    expect(find.text('Dana · E-Wallet'), findsOneWidget);

    await t.tap(find.text('Simpan'));
    await segarkan(t);

    final r = (await t.runAsync(() => dbx.db.query('transactions')))!.single;
    expect(r['merchant'], 'Indomaret');
    expect(r['metode'], 'ewallet');
    expect(r['is_want'], 1);
    expect(r['account_id'], idDana);
    expect(await t.runAsync(() => saldo(idDana)), 250000 - 35000);
  });

  testWidgets('pra-isi preset membawa kategori, metode, dan keinginan', (
    t,
  ) async {
    await pasang(
      t,
      const QuickAddSheet(
        nominalAwal: 22000,
        merchantAwal: 'Fore Coffee',
        kategoriAwal: 'Kopi & Jajan',
        metodeAwal: 'ewallet',
        wantAwal: true,
      ),
    );
    await t.tap(find.text('Simpan'));
    await segarkan(t);

    final r = (await t.runAsync(() => dbx.db.query('transactions')))!.single;
    expect(r['nominal'], 22000);
    expect(r['merchant'], 'Fore Coffee');
    expect(r['kategori'], 'Kopi & Jajan');
    expect(r['metode'], 'ewallet');
    expect(r['is_want'], 1);
  });

  testWidgets('pilih logo merchant dari kisi 4 kolom dan sinkron metode-dompet', (
    t,
  ) async {
    await pasang(t, const QuickAddSheet(nominalAwal: 15000));
    // Ketuk Pilih -> buka kisi logo -> ketuk Indomaret.
    await t.tap(find.bySemanticsLabel(RegExp('^Pilih logo merchant')));
    await t.pumpAndSettle();
    expect(find.text('Pilih merchant'), findsOneWidget);
    await t.tap(find.text('Indomaret'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Indomaret'), findsOneWidget);

    // Buka lembar Dompet & metode -> pilih metode Tunai -> pilih dompet Tunai.
    await t.tap(find.bySemanticsLabel(RegExp('^Pilih dompet dan metode')));
    await t.pumpAndSettle();
    await t.tap(find.text('Tunai').first);
    await t.pump();
    await t.tap(find.bySemanticsLabel(RegExp('^Pilih dompet Tunai')));
    await t.pumpAndSettle();
    expect(find.text('Tunai · Tunai'), findsOneWidget);

    await t.tap(find.text('Simpan'));
    await segarkan(t);

    final r = (await t.runAsync(() => dbx.db.query('transactions')))!.single;
    expect(r['merchant'], 'Indomaret');
    expect(r['metode'], 'tunai');
    expect(r['account_id'], 'acc-tunai');
  });
}
