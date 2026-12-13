import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:penny/core/storage/penny_database.dart';
import 'package:penny/core/theme/app_theme.dart';
import 'package:penny/features/beranda/beranda_screen.dart';
import 'package:penny/features/onboarding/onboarding_screen.dart';

import '_bantu.dart';

void main() {
  final dbx = PennyDatabase.instance;

  setUpAll(siapkanDb);

  testWidgets('onboarding hanya muncul sekali: ketuk Lanjut masuk Beranda', (
    t,
  ) async {
    await t.runAsync(
      () => dbx.db.delete(
        'app_meta',
        where: 'key = ?',
        whereArgs: ['onboarding_selesai'],
      ),
    );
    expect(await t.runAsync(dbx.sudahOnboarding), isFalse);

    await t.binding.setSurfaceSize(const Size(390, 844));
    await t.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const OnboardingScreen()),
    );
    await t.pumpAndSettle();

    expect(find.text('Selamat datang\ndi Penny'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);

    await t.tap(find.text('Lanjut'));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    await t.pump();

    expect(await t.runAsync(dbx.sudahOnboarding), isTrue);
    expect(find.byType(BerandaScreen), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
  });
}
