import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:penny/core/widgets/kartu_dompet.dart';
import 'package:penny/core/widgets/tumpukan_dompet.dart';

/// Menguji tumpukan kartu dompet dengan gestur sungguhan: geser pelan, lempar
/// cepat, tahanan di ujung, ketuk, dan jalur semantik tanpa gestur.
/// Posisi dibaca dari label semantik "Kartu dompet, N dari M" karena teks
/// kartu di belakang tetap ada di pohon widget (hanya disembunyikan).
void main() {
  final empat = [
    {'nama': 'Rekening Utama', 'saldo': 4850000},
    {'nama': 'Dompet QRIS', 'saldo': 320000},
    {'nama': 'E-Wallet', 'saldo': 185000},
    {'nama': 'Tunai', 'saldo': 95000},
  ];

  Future<void> pasang(
    WidgetTester tester, {
    List<Map<String, Object?>>? dompet,
    VoidCallback? onKetuk,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 350,
              child: TumpukanDompet(
                dompet: dompet ?? empat,
                totalSemua: 5450000,
                onKetuk: onKetuk,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Finder posisi(int n, int dari) =>
      find.bySemanticsLabel(RegExp('^Kartu dompet, $n dari $dari\\.'));

  testWidgets('mulai dari kartu pertama', (tester) async {
    await pasang(tester);
    expect(posisi(1, 4), findsOneWidget);
  });

  testWidgets('geser ke kiri lebih dari separuh pindah ke kartu berikutnya', (
    tester,
  ) async {
    await pasang(tester);
    await tester.drag(find.byType(TumpukanDompet), const Offset(-220, 0));
    await tester.pumpAndSettle();
    expect(posisi(2, 4), findsOneWidget);
  });

  testWidgets('geser pendek dan pelan kembali ke kartu semula', (tester) async {
    await pasang(tester);
    await tester.timedDrag(
      find.byType(TumpukanDompet),
      const Offset(-60, 0),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(posisi(1, 4), findsOneWidget);
  });

  testWidgets('lemparan cepat pendek tetap pindah satu kartu', (tester) async {
    await pasang(tester);
    await tester.fling(find.byType(TumpukanDompet), const Offset(-70, 0), 900);
    await tester.pumpAndSettle();
    expect(posisi(2, 4), findsOneWidget);
  });

  testWidgets('lemparan sekuat apa pun hanya pindah satu kartu', (
    tester,
  ) async {
    await pasang(tester);
    await tester.fling(
      find.byType(TumpukanDompet),
      const Offset(-300, 0),
      6000,
    );
    await tester.pumpAndSettle();
    expect(posisi(2, 4), findsOneWidget);
  });

  testWidgets('geser ke kanan di kartu pertama tertahan, tidak melingkar', (
    tester,
  ) async {
    await pasang(tester);
    await tester.drag(find.byType(TumpukanDompet), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(posisi(1, 4), findsOneWidget);
  });

  testWidgets('kartu terakhir tidak bisa digeser lebih jauh', (tester) async {
    await pasang(tester);
    for (var i = 0; i < 5; i++) {
      await tester.drag(find.byType(TumpukanDompet), const Offset(-220, 0));
      await tester.pumpAndSettle();
    }
    expect(posisi(4, 4), findsOneWidget);
  });

  testWidgets('bisa kembali ke kartu sebelumnya', (tester) async {
    await pasang(tester);
    await tester.drag(find.byType(TumpukanDompet), const Offset(-220, 0));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(TumpukanDompet), const Offset(220, 0));
    await tester.pumpAndSettle();
    expect(posisi(1, 4), findsOneWidget);
  });

  testWidgets('ketuk memanggil onKetuk', (tester) async {
    var diketuk = 0;
    await pasang(tester, onKetuk: () => diketuk++);
    await tester.tap(find.byType(TumpukanDompet));
    await tester.pump();
    expect(diketuk, 1);
  });

  testWidgets('aksi semantik naik/turun mengganti kartu tanpa gestur', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pasang(tester);
    final node = tester.getSemantics(posisi(1, 4));
    expect(node.value, 'Rekening Utama, Rp 4.850.000');
    expect(node.increasedValue, 'Dompet QRIS, Rp 320.000');
    tester.semantics.performAction(
      find.semantics.byLabel(RegExp('^Kartu dompet, 1 dari 4')),
      SemanticsAction.increase,
    );
    await tester.pumpAndSettle();
    expect(posisi(2, 4), findsOneWidget);
    handle.dispose();
  });

  testWidgets('satu dompet: tidak ada tepi kosong, tidak ada aksi geser', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pasang(tester, dompet: [empat.first]);
    final node = tester.getSemantics(posisi(1, 1));
    expect(
      node.getSemanticsData().hasAction(SemanticsAction.increase),
      isFalse,
    );
    expect(
      node.getSemanticsData().hasAction(SemanticsAction.decrease),
      isFalse,
    );
    handle.dispose();
  });

  testWidgets('dompet kosong tidak menggambar apa pun', (tester) async {
    await pasang(tester, dompet: const []);
    expect(find.bySemanticsLabel(RegExp('Kartu dompet')), findsNothing);
  });

  testWidgets('nama dompet kosong tidak menjatuhkan assertion semantik', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pasang(
      tester,
      dompet: [
        {'nama': '', 'saldo': 0},
        {'nama': '  ', 'saldo': 0},
      ],
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('mode kurangi gerak: kartu langsung berganti tanpa animasi', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 350,
              child: TumpukanDompet(dompet: empat, totalSemua: 0),
            ),
          ),
        ),
      ),
    );
    await tester.drag(find.byType(TumpukanDompet), const Offset(-220, 0));
    await tester.pump(); // satu frame saja, tanpa pumpAndSettle
    expect(posisi(2, 4), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('isi kartu di belakang tidak dibacakan pembaca layar', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pasang(tester);
    final node = tester.getSemantics(posisi(1, 4));
    expect(node.label, isNot(contains('Dompet QRIS')));
    expect(node.label, contains('Total semua dompet'));
    expect(find.bySemanticsLabel(RegExp('E-Wallet|Tunai')), findsNothing);
    handle.dispose();
  });

  testWidgets('papan ketik: panah mengganti kartu, Enter membuka', (
    tester,
  ) async {
    var diketuk = 0;
    await pasang(tester, onKetuk: () => diketuk++);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(posisi(2, 4), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(posisi(1, 4), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(diketuk, 1);
  });

  testWidgets('tiap kartu terisolasi RepaintBoundary agar geser ringan', (
    tester,
  ) async {
    await pasang(tester);
    final kartu = find.byType(KartuDompet);
    expect(kartu, findsWidgets);
    for (final e in kartu.evaluate()) {
      final punyaBoundary =
          find
              .ancestor(
                of: find.byWidget(e.widget),
                matching: find.byType(RepaintBoundary),
              )
              .evaluate()
              .isNotEmpty;
      expect(punyaBoundary, isTrue);
    }
  });
}
