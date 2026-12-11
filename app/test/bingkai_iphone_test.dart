import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:penny/core/theme/app_theme.dart';
import 'package:penny/core/widgets/bingkai_iphone.dart';

/// Warna bilah status harus mengikuti deklarasi `SystemUiOverlayStyle` layar
/// yang tampil, sama seperti iOS sungguhan, bukan tebakan.
void main() {
  Future<Color?> warnaJam(WidgetTester tester, Widget layar) async {
    tester.view.physicalSize = const Size(470, 920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: layar,
        builder: (context, child) => BingkaiIphone(child: child!),
      ),
    );
    await tester.pump(); // frame kedua: gaya dibaca setelah frame pertama
    await tester.pump();
    final jam = tester.widget<Text>(
      find.byWidgetPredicate(
        (w) => w is Text && RegExp(r'^\d\d\.\d\d$').hasMatch(w.data ?? ''),
      ),
    );
    return jam.style?.color;
  }

  testWidgets('layar terang tanpa deklarasi: teks gelap seperti bawaan iOS', (
    tester,
  ) async {
    final warna = await warnaJam(
      tester,
      const Scaffold(backgroundColor: Colors.white),
    );
    expect(warna, AppColors.ink);
  });

  testWidgets('layar yang mendeklarasikan light: teks putih', (tester) async {
    final warna = await warnaJam(
      tester,
      const AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(backgroundColor: AppColors.forest),
      ),
    );
    expect(warna, Colors.white);
  });

  testWidgets('layar dengan AppBar terang: teks gelap', (tester) async {
    final warna = await warnaJam(
      tester,
      Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          title: const Text('Transaksi'),
        ),
      ),
    );
    expect(warna, AppColors.ink);
  });

  testWidgets('jam berformat Indonesia dan tanpa garis bawah debug', (
    tester,
  ) async {
    await warnaJam(tester, const Scaffold());
    final jam = tester.widget<Text>(
      find.byWidgetPredicate(
        (w) => w is Text && RegExp(r'^\d\d\.\d\d$').hasMatch(w.data ?? ''),
      ),
    );
    expect(jam.style?.decoration, TextDecoration.none);
  });

  testWidgets('layar dikunci 390 x 844 dengan safe area iPhone 13', (
    tester,
  ) async {
    late MediaQueryData mq;
    await warnaJam(
      tester,
      Builder(
        builder: (c) {
          mq = MediaQuery.of(c);
          return const SizedBox();
        },
      ),
    );
    expect(mq.size, const Size(390, 844));
    expect(mq.padding, const EdgeInsets.only(top: 47, bottom: 34));
  });

  group('foto layar', () {
    /// Tunggu sampai PNG selesai ditulis (bukan sekadar muncul), maksimal
    /// 10 detik: saat semua tes berjalan paralel, menyimpan bisa lambat.
    Future<void> tungguBerkas(Directory folder) async {
      for (var i = 0; i < 100; i++) {
        final f = folder.listSync().whereType<File>();
        if (f.isNotEmpty && f.first.lengthSync() > 1000) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }

    Future<Directory> pasangDanFoto(
      WidgetTester tester, {
      required bool bingkai,
    }) async {
      final folder = Directory.systemTemp.createTempSync('penny-foto-');
      addTearDown(() => folder.deleteSync(recursive: true));
      tester.view.physicalSize = const Size(470, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: const Scaffold(backgroundColor: Colors.white),
          builder: (context, child) =>
              BingkaiIphone(folderFoto: folder, child: child!),
        ),
      );
      await tester.pump();
      if (bingkai) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.runAsync(() async {
        await tester.sendKeyEvent(LogicalKeyboardKey.f12);
        await tungguBerkas(folder);
      });
      if (bingkai) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      return folder;
    }

    Future<Size> ukuranPng(File f) async {
      final b = await f.readAsBytes();
      // Header PNG: lebar di byte 16-19, tinggi di 20-23 (big endian).
      int baca(int i) =>
          (b[i] << 24) | (b[i + 1] << 16) | (b[i + 2] << 8) | b[i + 3];
      return Size(baca(16).toDouble(), baca(20).toDouble());
    }

    testWidgets('F12: layar saja, 1170 x 2532 seperti iPhone 13', (
      tester,
    ) async {
      final folder = await pasangDanFoto(tester, bingkai: false);
      final berkas = folder.listSync().whereType<File>().toList();
      expect(berkas, hasLength(1));
      expect(berkas.single.path, contains('penny-layar-'));
      expect(
        await tester.runAsync(() => ukuranPng(berkas.single)),
        const Size(1170, 2532),
      );
      expect(find.textContaining('Tersimpan:'), findsOneWidget);
    });

    testWidgets('Shift+F12: dengan bingkai, lebih besar dari layar', (
      tester,
    ) async {
      final folder = await pasangDanFoto(tester, bingkai: true);
      final f = folder.listSync().whereType<File>().single;
      expect(f.path, contains('penny-bingkai-'));
      final u = (await tester.runAsync(() => ukuranPng(f)))!;
      expect(u.width, greaterThan(1170));
      expect(u.height, greaterThan(2532));
    });

    testWidgets('tombol kamera di jendela juga memotret', (tester) async {
      final folder = Directory.systemTemp.createTempSync('penny-foto-');
      addTearDown(() => folder.deleteSync(recursive: true));
      tester.view.physicalSize = const Size(470, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: const Scaffold(),
          builder: (context, child) =>
              BingkaiIphone(folderFoto: folder, child: child!),
        ),
      );
      await tester.runAsync(() async {
        await tester.tap(find.bySemanticsLabel('Foto layar (F12)'));
        await tungguBerkas(folder);
      });
      expect(folder.listSync(), hasLength(1));
    });
  });
}
