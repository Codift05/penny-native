import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:penny/core/storage/penny_database.dart';
import 'package:penny/core/theme/app_theme.dart';
import 'package:penny/features/analitik/analitik_screen.dart';
import 'package:penny/features/beranda/beranda_screen.dart';
import 'package:penny/features/dompet/dompet_screen.dart';
import 'package:penny/features/transaksi/transaksi_screen.dart';

/// Semua teks di layar utama harus Poppins (font sistem Penny), termasuk
/// layar yang dirombak mengikuti referensi dengan font berbeda.
void main() {
  sqfliteFfiInit();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUpAll(() async {
    await PennyDatabase.instance.init(
      pathOverride: inMemoryDatabasePath,
      factoryOverride: databaseFactoryFfi,
    );
  });

  final layar = <String, Widget>{
    'Beranda': const BerandaScreen(),
    'Transaksi': const Scaffold(body: TransaksiScreen()),
    'Analitik': const Scaffold(body: AnalitikScreen()),
    'Dompet': const Scaffold(body: DompetScreen()),
  };

  for (final e in layar.entries) {
    testWidgets('semua teks ${e.key} memakai Poppins', (t) async {
      await t.binding.setSurfaceSize(const Size(390, 1600));
      await t.runAsync(() async {
        await t.pumpWidget(MaterialApp(theme: buildAppTheme(), home: e.value));
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await t.pump();
      await t.pump(const Duration(seconds: 1));

      final teks = t.widgetList<RichText>(find.byType(RichText)).toList();
      expect(teks, isNotEmpty);
      for (final r in teks) {
        final gaya = r.text.style;
        // Teks ikon (Iconsax) memakai font ikonnya sendiri.
        if (gaya?.fontFamily?.contains('Iconsax') ?? false) continue;
        expect(
          gaya?.fontFamily,
          startsWith('Poppins'),
          reason: '"${r.text.toPlainText()}" di ${e.key}',
        );
      }
    });
  }
}
