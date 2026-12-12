import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:penny/core/storage/penny_database.dart';
import 'package:penny/core/theme/app_theme.dart';

/// Pembantu bersama untuk widget test yang menulis ke SQLite sungguhan
/// (in-memory, lewat FFI).
Future<void> siapkanDb({bool contoh = true}) async {
  sqfliteFfiInit();
  GoogleFonts.config.allowRuntimeFetching = false;
  await PennyDatabase.instance.init(
    pathOverride: inMemoryDatabasePath,
    factoryOverride: databaseFactoryFfi,
    seedContoh: contoh,
  );
}

/// Buka [anak] sebagai halaman di atas halaman dasar, seperti lembar di
/// aplikasi, sehingga `Navigator.pop` setelah Simpan kembali ke dasar.
Future<void> pasang(WidgetTester t, Widget anak) async {
  await t.binding.setSurfaceSize(const Size(390, 1400));
  final kunci = GlobalKey<NavigatorState>();
  await t.runAsync(() async {
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: kunci,
        theme: buildAppTheme(),
        home: const Scaffold(body: Text('dasar')),
      ),
    );
    kunci.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => Scaffold(body: anak)),
    );
    // initState lembar baru berjalan saat di-pump; query kategorinya butuh
    // waktu nyata, jadi pump dulu lalu tunggu di dalam runAsync.
    await t.pump();
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await t.pumpAndSettle();
}

/// Selesaikan animasi, beri waktu SQLite (async sungguhan), bangun ulang.
Future<void> segarkan(WidgetTester t) async {
  await t.pumpAndSettle();
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 250)),
  );
  await t.pumpAndSettle();
}

Future<int> saldo(String id) async {
  final r = await PennyDatabase.instance.db.query(
    'accounts',
    where: 'id = ?',
    whereArgs: [id],
  );
  return (r.first['saldo'] as num).toInt();
}
