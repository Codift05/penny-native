import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:penny/core/storage/penny_database.dart';
import 'package:penny/core/theme/app_theme.dart';
import 'package:penny/features/transaksi/transaksi_screen.dart';

void main() {
  sqfliteFfiInit();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUpAll(() async {
    await PennyDatabase.instance.init(
      pathOverride: inMemoryDatabasePath,
      factoryOverride: databaseFactoryFfi,
      seedContoh: true,
    );
  });

  Future<void> buka(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(390, 2400));
    await t.runAsync(() async {
      await t.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: TransaksiScreen()),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await t.pump();
  }

  /// Pressable memanggil onTap setelah animasi tekan, dan layar memuat
  /// ulang dari SQLite (async sungguhan), jadi: selesaikan animasi, beri
  /// waktu query, lalu bangun ulang.
  Future<void> segarkan(WidgetTester t) async {
    await t.pumpAndSettle();
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await t.pumpAndSettle();
  }

  testWidgets('saring kategori lewat lembar, lalu lepas lewat chip', (t) async {
    await buka(t);
    expect(find.text('Warteg Bahari'), findsOneWidget);

    await t.tap(find.bySemanticsLabel('Saring'));
    await t.pumpAndSettle();
    await t.tap(find.text('Kopi').last);
    await t.pumpAndSettle();
    // Tutup lembar.
    t.state<NavigatorState>(find.byType(Navigator)).pop();
    await segarkan(t);
    expect(find.text('Hanya QRIS'), findsNothing, reason: 'lembar tertutup');

    expect(find.text('Warteg Bahari'), findsNothing, reason: 'bukan kopi');
    expect(find.text('Kopi Kenangan'), findsWidgets);
    expect(
      find.bySemanticsLabel(RegExp(r'^Lepas saringan Kopi')),
      findsOneWidget,
    );

    await t.tap(find.byIcon(IconsaxPlusLinear.close_circle));
    await segarkan(t);
    expect(find.text('Warteg Bahari'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Lepas saringan Kopi')),
      findsNothing,
    );
  });

  testWidgets('pengeluaran tanpa tanda minus, tanpa ringkasan abu', (t) async {
    await buka(t);
    expect(find.textContaining('-Rp'), findsNothing);
    // Ringkasan dipindah ke Analitik atas permintaan user.
    expect(find.textContaining(' keluar · '), findsNothing);
  });
}
