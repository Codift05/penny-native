import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'core/storage/penny_database.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/bingkai_iphone.dart';
import 'features/beranda/beranda_screen.dart';
import 'features/onboarding/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Font dibundel lokal; jangan pernah mengunduh saat runtime.
  GoogleFonts.config.allowRuntimeFetching = false;
  await _bukaDatabase();
  final sudahOnboarding = await PennyDatabase.instance.sudahOnboarding();
  runApp(PennyApp(tampilOnboarding: !sudahOnboarding));
}

/// Membuka SQLite sesuai platform.
///
/// `sqflite` hanya punya implementasi Android & iOS. Di desktop (dipakai untuk
/// meninjau tampilan tanpa emulator) dipakai `sqflite_common_ffi`, dengan
/// berkas database di folder dukungan aplikasi karena `getDatabasesPath()`
/// tidak tersedia di sana.
Future<void> _bukaDatabase() async {
  final desktop =
      !kIsWeb && (Platform.isLinux || Platform.isWindows || Platform.isMacOS);
  if (!desktop) {
    await PennyDatabase.instance.init();
    return;
  }
  sqfliteFfiInit();
  final dir = await getApplicationSupportDirectory();
  await PennyDatabase.instance.init(
    pathOverride: p.join(dir.path, PennyDatabase.dbFileName),
    factoryOverride: databaseFactoryFfi,
  );
}

/// Build Linux hanya dipakai untuk meninjau tampilan, bukan untuk pengguna.
final bool _diLinux = !kIsWeb && Platform.isLinux;

/// Penny: pencatat keuangan pribadi, satu pengguna, sepenuhnya offline.
/// Tidak ada login karena tidak ada server dan tidak ada data orang lain.
class PennyApp extends StatelessWidget {
  final bool tampilOnboarding;

  const PennyApp({super.key, this.tampilOnboarding = false});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Penny',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // Pertama kali pakai tampil 1 layar onboarding ringkas; sesudahnya
      // langsung ke Beranda tanpa bottom nav.
      home: tampilOnboarding ? const OnboardingScreen() : const BerandaScreen(),
      // Di Linux aplikasi dibungkus bingkai iPhone 13 supaya tinjauan desktop
      // memakai ukuran dan safe area HP sungguhan. Di HP tidak dipasang.
      builder: _diLinux
          ? (context, child) => BingkaiIphone(child: child ?? const SizedBox())
          : null,
      // Bawaan desktop Flutter: daftar tidak bisa diseret dengan mouse.
      // Di dalam bingkai iPhone, seret mouse harus terasa seperti jari.
      scrollBehavior: _diLinux ? const _SeretMouse() : null,
    );
  }
}

/// Mengizinkan seret mouse menggulir daftar, seperti sentuhan di HP.
class _SeretMouse extends MaterialScrollBehavior {
  const _SeretMouse();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    ...super.dragDevices,
    PointerDeviceKind.mouse,
  };
}
