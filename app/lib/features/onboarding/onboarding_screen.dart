import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/storage/penny_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';
import '../beranda/beranda_screen.dart';

/// Satu layar sambutan minimalis yang hanya muncul saat pertama kali memakai
/// Penny. Mengetuk "Lanjut" menyimpannya di `app_meta` dan langsung masuk ke
/// [BerandaScreen] dengan transisi fade + scale yang halus.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  bool _masuk = false;
  late final AnimationController _masukCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  late final Animation<double> _logo = CurvedAnimation(
    parent: _masukCtrl,
    curve: const Interval(0.0, 0.58, curve: kEaseOut),
  );
  late final Animation<double> _judul = CurvedAnimation(
    parent: _masukCtrl,
    curve: const Interval(0.18, 0.72, curve: kEaseOut),
  );
  late final Animation<double> _sub = CurvedAnimation(
    parent: _masukCtrl,
    curve: const Interval(0.30, 0.82, curve: kEaseOut),
  );
  late final Animation<double> _aksi = CurvedAnimation(
    parent: _masukCtrl,
    curve: const Interval(0.42, 1.0, curve: kEaseOut),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_masukCtrl.status == AnimationStatus.dismissed) {
      final kurangiGerak =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (kurangiGerak) {
        _masukCtrl.value = 1.0;
      } else {
        _masukCtrl.forward();
      }
    }
  }

  @override
  void dispose() {
    _masukCtrl.dispose();
    super.dispose();
  }

  Future<void> _lanjut() async {
    if (_masuk) return;
    setState(() => _masuk = true);
    HapticFeedback.lightImpact();
    await PennyDatabase.instance.tandaiOnboardingSelesai();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (_, _, _) => const BerandaScreen(),
        transitionsBuilder: (_, anim, _, child) {
          final kurva = CurvedAnimation(parent: anim, curve: kEaseOut);
          return FadeTransition(
            opacity: kurva,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.97, end: 1.0).animate(kurva),
              child: child,
            ),
          );
        },
      ),
    );
  }

  Widget _masukHalus({
    required Animation<double> anim,
    double geserY = 14,
    double skalaAwal = 1.0,
    required Widget child,
  }) {
    return AnimatedBuilder(
      animation: anim,
      child: child,
      builder: (_, anak) {
        final v = anim.value;
        return Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, geserY * (1 - v)),
            child: skalaAwal == 1.0
                ? anak
                : Transform.scale(
                    scale: skalaAwal + (1 - skalaAwal) * v,
                    child: anak,
                  ),
          ),
        );
      },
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
                    _masukHalus(
                      anim: _logo,
                      geserY: 10,
                      skalaAwal: 0.88,
                      child: Center(
                        child: Container(
                          width: 124,
                          height: 124,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: AppShadows.card,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(30),
                            child: Image.asset(
                              'assets/icon/penny_icon_rounded.png',
                              width: 124,
                              height: 124,
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                              errorBuilder: (_, _, _) => Container(
                                color: AppColors.forest,
                                alignment: Alignment.center,
                                child: const Icon(
                                  IconsaxPlusLinear.wallet_3,
                                  color: AppColors.lime,
                                  size: 52,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(flex: 2),
                    _masukHalus(
                      anim: _judul,
                      geserY: 14,
                      child: Text(
                        'Selamat datang\ndi Penny',
                        textAlign: TextAlign.center,
                        style: numStyle(
                          size: 30,
                          weight: FontWeight.w700,
                          color: AppColors.ink,
                        ).copyWith(height: 1.18),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _masukHalus(
                      anim: _sub,
                      geserY: 12,
                      child: Center(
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
                    ),
                    const Spacer(flex: 3),
                    _masukHalus(
                      anim: _aksi,
                      geserY: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Pressable(
                            semanticLabel: 'Lanjut ke Beranda',
                            onTap: _lanjut,
                            child: Container(
                              height: 54,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.lime,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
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
