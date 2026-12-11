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
}
