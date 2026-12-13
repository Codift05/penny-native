import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:penny/core/storage/penny_database.dart';
import 'package:penny/core/util/rupiah.dart';
import 'package:penny/core/widgets/pressable.dart';
import 'package:penny/features/analitik/analitik_screen.dart';
import 'package:penny/features/beranda/beranda_screen.dart';
import 'package:penny/features/beranda/support_developer_screen.dart';
import 'package:penny/features/dompet/anggaran_sheet.dart';
import 'package:penny/features/dompet/atur_sheet.dart';
import 'package:penny/features/dompet/dompet_screen.dart';
import 'package:penny/features/dompet/preset_sheet.dart';
import 'package:penny/features/quick_add/quick_add_sheet.dart';
import 'package:penny/features/transaksi/transaksi_screen.dart';

import '_bantu.dart';

/// Uji tiap layar: tampil tanpa galat dengan data contoh maupun kosong, dan
/// setiap tombol membuka tujuan yang benar.
void main() {
  final dbx = PennyDatabase.instance;
  setUpAll(siapkanDb);

  Future<void> buka(WidgetTester t, Widget layar) async {
    await t.binding.setSurfaceSize(const Size(390, 1600));
    await pasang(t, layar);
    await segarkan(t);
    expect(t.takeException(), isNull);
  }

  Future<void> ketuk(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await segarkan(t);
  }

  group('Beranda', () {
    testWidgets('tampil: jatah, Catat, tiga pintasan, preset', (t) async {
      await buka(t, const BerandaScreen());
      expect(find.textContaining('jatah hari ini'), findsOneWidget);
      expect(find.text('Catat'), findsOneWidget);
      for (final p in ['Transaksi', 'Analitik', 'Dompet']) {
        expect(find.text(p), findsWidgets);
      }
      expect(find.text('Pengeluaran rutin'), findsOneWidget);
    });

    testWidgets('Catat membuka lembar Catat', (t) async {
      await buka(t, const BerandaScreen());
      await ketuk(t, find.text('Catat'));
      expect(find.byType(QuickAddSheet), findsOneWidget);
    });

    testWidgets('ketuk Sisa jatah hari ini membuka lembar Target anggaran', (
      t,
    ) async {
      await buka(t, const BerandaScreen());
      await ketuk(t, find.bySemanticsLabel(RegExp('^Atur target anggaran')));
      expect(find.byType(AnggaranSheet), findsOneWidget);
      expect(find.textContaining('Perkiraan jatah:'), findsOneWidget);
    });

    testWidgets('avatar profil membuka halaman Dukung developer', (t) async {
      await buka(t, const BerandaScreen());
      await ketuk(t, find.bySemanticsLabel(RegExp('^Dukung developer')));
      expect(find.byType(SupportDeveloperScreen), findsOneWidget);
      expect(find.text('Codift05'), findsOneWidget);
      expect(find.text('saweria.co/mippp'), findsOneWidget);
      expect(find.text('ko-fi.com/mipmipp'), findsOneWidget);
      expect(find.text('github.com/Codift05'), findsOneWidget);
      expect(find.text('github.com/Codift05/penny-native'), findsOneWidget);
    });

    testWidgets('preset membuka Catat yang sudah terisi nominalnya', (t) async {
      await buka(t, const BerandaScreen());
      await ketuk(t, find.bySemanticsLabel(RegExp(r'^Catat Kopi')));
      expect(find.byType(QuickAddSheet), findsOneWidget);
      expect(find.text('Rp 22.000'), findsOneWidget);
    });

    for (final (label, tipe) in [
      ('Transaksi', TransaksiScreen),
      ('Analitik', AnalitikScreen),
      ('Dompet', DompetScreen),
    ]) {
      testWidgets('pintasan $label membuka layarnya', (t) async {
        await buka(t, const BerandaScreen());
        // Layar tujuan menampilkan spinner sampai query selesai, jadi
        // pakai frame tetap, bukan pumpAndSettle.
        await t.tap(
          find
              .descendant(
                of: find.byType(Pressable),
                matching: find.text(label),
              )
              .first,
        );
        for (var i = 0; i < 3; i++) {
          await t.pump(const Duration(milliseconds: 300));
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 150)),
          );
        }
        await t.pump(const Duration(milliseconds: 300));
        expect(find.byType(tipe), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('transaksi baru langsung muncul di Transaksi hari ini', (
      t,
    ) async {
      await buka(t, const BerandaScreen());
      await t.runAsync(
        () => dbx.catatTransaksi({
          'id': 'tx-beranda',
          'nominal': 13000,
          'tipe': 'expense',
          'kategori': 'Lainnya',
          'metode': 'qris',
          'account_id': 'acc-qris',
          'is_want': 0,
          'catatan': '',
          'merchant': 'Warung Baru',
          'sumber': 'manual',
          'created_at': DateTime.now().toIso8601String(),
        }),
      );
      await segarkan(t);
      expect(find.text('Warung Baru'), findsOneWidget);
    });
  });

  group('Dompet & atur', () {
    testWidgets('tampil semua bagian', (t) async {
      await buka(t, const DompetScreen());
      for (final j in [
        'Dompet',
        'Anggaran',
        'Preset pengeluaran rutin',
        'Kategori',
        'Data',
      ]) {
        expect(find.text(j), findsWidgets, reason: j);
      }
    });

    for (final (label, tipe) in [
      ('Tambah dompet', DompetSheet),
      ('Tambah kategori', KategoriSheet),
      ('Tambah preset', PresetSheet),
    ]) {
      testWidgets('$label membuka lembarnya', (t) async {
        await buka(t, const DompetScreen());
        await ketuk(t, find.text(label));
        expect(find.byType(tipe), findsOneWidget);
      });
    }

    testWidgets('ketuk dompet membuka lembar ubah', (t) async {
      await buka(t, const DompetScreen());
      await ketuk(t, find.bySemanticsLabel(RegExp('^Ubah dompet Tunai')));
      expect(find.text('Ubah dompet'), findsOneWidget);
    });

    testWidgets('ketuk kategori membuka lembar ubah', (t) async {
      await buka(t, const DompetScreen());
      await ketuk(t, find.bySemanticsLabel(RegExp('^Ubah kategori Belanja')));
      expect(find.text('Ubah kategori'), findsOneWidget);
    });

    testWidgets('anggaran: ubah target dan tanggal mulai tersimpan', (t) async {
      await buka(t, const DompetScreen());
      await ketuk(t, find.textContaining('Mulai tanggal'));
      expect(find.text('Target anggaran'), findsOneWidget);
      final isian = find.byType(TextField);
      await t.enterText(isian.at(0), '4500000');
      await t.enterText(isian.at(1), '40'); // dibatasi ke 28
      await t.tap(find.text('Simpan'));
      await segarkan(t);
      final r = (await t.runAsync(
        () => dbx.db.query('budget_cycles', where: 'aktif = 1'),
      ))!.single;
      expect(r['target'], 4500000);
      expect(r['tanggal_mulai'], 28);
    });

    testWidgets('tambah dompet 100 rb langsung tampil dan menaikkan total', (
      t,
    ) async {
      await t.runAsync(
        () => dbx.db.update(
          'accounts',
          {'saldo': 4850000},
          where: 'id = ?',
          whereArgs: ['acc-bank'],
        ),
      );
      final semua = (await t.runAsync(() => dbx.db.query('accounts')))!;
      final totalAwal = semua.fold<int>(
        0,
        (s, a) => s + ((a['saldo'] as num?)?.toInt() ?? 0),
      );
      await buka(t, const DompetScreen());
      expect(find.text(rupiah(totalAwal, ringkas: true)), findsWidgets);
      await ketuk(t, find.text('Tambah dompet'));
      final isian = find.byType(TextField);
      await t.enterText(isian.at(0), 'Dana');
      await t.enterText(isian.at(1), '100000');
      await t.pump();
      expect(find.text('100.000'), findsOneWidget);
      await t.tap(find.text('Simpan'));
      await segarkan(t);
      await segarkan(t);
      expect(find.byType(DompetSheet), findsNothing);
      expect(find.text('Dana'), findsOneWidget);
      await t.drag(find.byType(CustomScrollView), const Offset(0, 600));
      await t.pumpAndSettle();
      expect(
        find.text(rupiah(totalAwal + 100000, ringkas: true)),
        findsWidgets,
      );
    });
  });

  group('Analitik', () {
    testWidgets('tampil dengan data contoh dan rincian per hari', (t) async {
      await buka(t, const AnalitikScreen());
      expect(find.text('Pengeluaran 7 hari'), findsOneWidget);
      expect(find.text('Kategori teratas'), findsOneWidget);
      expect(find.text('Rincian per hari'), findsOneWidget);
      expect(find.textContaining('rata-rata'), findsWidgets);
    });

    testWidgets('tampil tanpa transaksi sama sekali', (t) async {
      await t.runAsync(() => dbx.db.delete('transactions'));
      await buka(t, const AnalitikScreen());
      expect(find.textContaining('belum ada transaksi'), findsOneWidget);
      expect(find.text('Belum ada pengeluaran di bulan ini.'), findsOneWidget);
    });
  });

  testWidgets('Beranda tanpa transaksi tetap tampil', (t) async {
    await t.runAsync(() => dbx.db.delete('transactions'));
    await buka(t, const BerandaScreen());
    expect(find.text('Belum ada catatan hari ini.'), findsOneWidget);
  });

  testWidgets('Beranda: tiga ubin pintasan tetap di atas saat digulir', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(390, 700));
    await pasang(t, const BerandaScreen());
    await segarkan(t);
    final awal = t.getTopLeft(find.text('Transaksi'));
    await t.drag(find.byType(ListView).first, const Offset(0, -400));
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.text('Transaksi')), awal);
  });

  for (final (judul, layar) in [
    ('Analitik', const AnalitikScreen() as Widget),
    ('Dompet & atur', const DompetScreen() as Widget),
  ]) {
    testWidgets('$judul: judul tetap di atas saat digulir', (t) async {
      await t.binding.setSurfaceSize(const Size(390, 700));
      await pasang(t, layar);
      await segarkan(t);
      final awal = t.getTopLeft(find.text(judul));
      await t.drag(find.byType(Scrollable).last, const Offset(0, -600));
      await t.pumpAndSettle();
      expect(t.getTopLeft(find.text(judul)), awal);
    });
  }
}
