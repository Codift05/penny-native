import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/storage/penny_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';
import '../beranda/beranda_screen.dart';

/// Satu layar sambutan minimalis yang hanya muncul saat pertama kali memakai
/// Penny. Mengetuk "Lanjut" menyimpannya di `app_meta` dan langsung masuk ke
/// [BerandaScreen].
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _masuk = false;

  Future<void> _lanjut() async {
    if (_masuk) return;
    setState(() => _masuk = true);
    HapticFeedback.lightImpact();
    await PennyDatabase.instance.tandaiOnboardingSelesai();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const BerandaScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Stack(
          children: [
            // Sapuan atmosfer tipis di kanan atas agar latar putih tidak datar,
            // tanpa menambah bidang lime non-interaktif.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.95, -0.95),
                      radius: 1.15,
                      colors: [
                        AppColors.forestCard.withValues(alpha: 0.16),
                        AppColors.greenSoft.withValues(alpha: 0.45),
                        AppColors.surface.withValues(alpha: 0),
                      ],
                      stops: const [0.0, 0.42, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Spacer(flex: 3),
                    Center(
                      child: Container(
                        width: 164,
                        height: 164,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(38),
                          boxShadow: AppShadows.card,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(38),
                          child: Image.asset(
                            'assets/icon/penny_icon_rounded.png',
                            width: 164,
                            height: 164,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                            errorBuilder: (_, _, _) => Container(
                              color: AppColors.forest,
                              alignment: Alignment.center,
                              child: const Icon(
                                IconsaxPlusLinear.wallet_3,
                                color: AppColors.lime,
                                size: 64,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(flex: 2),
                    Text(
                      'Selamat datang\ndi Penny',
                      textAlign: TextAlign.center,
                      style: numStyle(
                        size: 30,
                        weight: FontWeight.w700,
                        color: AppColors.ink,
                      ).copyWith(height: 1.18),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 290),
                        child: const Text(
                          'Catat pengeluaran harian dan pantau jatah amanmu setiap hari, sepenuhnya offline.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13.5,
                            height: 1.55,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(flex: 3),
                    Pressable(
                      semanticLabel: 'Lanjut ke Beranda',
                      onTap: _lanjut,
                      child: Container(
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.lime,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: const Text(
                          'Lanjut',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Data tersimpan lokal di perangkat, tanpa akun.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
