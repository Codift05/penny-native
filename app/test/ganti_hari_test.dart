import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:penny/core/storage/penny_database.dart';
import 'package:penny/core/theme/app_theme.dart';
import 'package:penny/features/beranda/beranda_screen.dart';

import '_bantu.dart';

void main() {
  final dbx = PennyDatabase.instance;

  setUpAll(() => siapkanDb(contoh: false));

  Future<void> resetSiklusDanTransaksi(WidgetTester t) async {
    await t.runAsync(() async {
      await dbx.db.delete('transactions');
      await dbx.db.update(
        'budget_cycles',
        {'target': 1000000, 'tanggal_mulai': 1, 'aktif': 1},
        where: 'aktif = 1',
      );
      await dbx.db.insert('transactions', {
        'id': 'tx-ganti-hari-1',
        'tipe': 'expense',
        'nominal': 25000,
        'kategori': 'Kopi & Jajan',
        'merchant': 'Kopi Pagi',
        'metode': 'qris',
        'is_want': 1,
        'catatan': '',
        'account_id': 'acc-qris',
        'created_at': DateTime(2026, 12, 22, 9, 0).toIso8601String(),
      });
    });
  }

  testWidgets('Beranda otomatis refresh jatah saat resume di hari baru', (
    t,
  ) async {
    await resetSiklusDanTransaksi(t);
    var waktu = DateTime(2026, 12, 22, 10, 0);

    await t.binding.setSurfaceSize(const Size(390, 844));
    await t.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BerandaScreen(kini: () => waktu),
      ),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    await t.pump();

    // 22 Des: sisa 10 hari, target 1 jt -> jatah 100 rb, terpakai 25 rb -> sisa 75 rb.
    expect(find.text('Selasa, 22 Des'), findsOneWidget);
    expect(find.text('Rp 75.000'), findsOneWidget);
    expect(find.text('dari Rp 100 rb · 10 hari lagi'), findsOneWidget);
    expect(find.text('Kopi Pagi'), findsOneWidget);

    // Pindah ke besok pagi lalu resume aplikasi dari background.
    waktu = DateTime(2026, 12, 23, 8, 0);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 420));

    // 23 Des: sisa 9 hari, sisa anggaran 975 rb -> jatah baru 108 rb, transaksi hari ini kosong.
    expect(find.text('Rabu, 23 Des'), findsOneWidget);
    expect(find.text('Rp 108.000'), findsOneWidget);
    expect(find.text('dari Rp 108 rb · 9 hari lagi'), findsOneWidget);
    expect(find.text('Belum ada catatan hari ini.'), findsOneWidget);
    expect(find.text('Kopi Pagi'), findsNothing);
  });

  testWidgets('Beranda otomatis refresh jatah saat melewati tengah malam', (
    t,
  ) async {
    await resetSiklusDanTransaksi(t);
    var waktu = DateTime(2026, 12, 22, 23, 59, 58);

    await t.binding.setSurfaceSize(const Size(390, 844));
    await t.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BerandaScreen(kini: () => waktu),
      ),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    await t.pump();

    expect(find.text('Selasa, 22 Des'), findsOneWidget);
    expect(find.text('Rp 75.000'), findsOneWidget);

    // Lewati 00:00:01 supaya timer ganti hari menyala.
    waktu = DateTime(2026, 12, 23, 0, 0, 2);
    await t.pump(const Duration(seconds: 4));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 420));

    expect(find.text('Rabu, 23 Des'), findsOneWidget);
    expect(find.text('Rp 108.000'), findsOneWidget);
    expect(find.text('dari Rp 108 rb · 9 hari lagi'), findsOneWidget);
    expect(find.text('Belum ada catatan hari ini.'), findsOneWidget);
  });
}
