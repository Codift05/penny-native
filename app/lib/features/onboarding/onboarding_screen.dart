import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/storage/penny_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';
import '../beranda/beranda_screen.dart';

/// Satu layar sambutan ringkas yang hanya muncul saat pertama kali memakai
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
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.forest,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/icon/penny_icon_rounded.png',
                        width: 44,
                        height: 44,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) => Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.forestCard,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            IconsaxPlusLinear.wallet_3,
                            color: AppColors.lime,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Penny',
                      style: numStyle(
                        size: 22,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const Spacer(flex: 2),
                Text(
                  'Tahu jatah hari ini,\ndompet tetap aman.',
                  style: numStyle(
                    size: 32,
                    weight: FontWeight.w600,
                    color: Colors.white,
                  ).copyWith(height: 1.2),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Pencatat keuangan pribadi 100% lokal di perangkatmu. Tanpa akun, tanpa server.',
                  style: TextStyle(
                    color: AppColors.onForest,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.forestPanel,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Column(
                    children: [
                      _Poin(
                        ikon: IconsaxPlusLinear.calendar_tick,
                        judul: 'Jatah harian otomatis',
                        keterangan:
                            'Target anggaran dibagi sisa hari siklus gajianmu.',
                      ),
                      Divider(height: 1, color: AppColors.forest),
                      _Poin(
                        ikon: IconsaxPlusLinear.flash_1,
                        judul: 'Catat dalam 5 detik',
                        keterangan:
                            'Numpad cepat, 88+ logo merchant, dan dompet sinkron.',
                      ),
                      Divider(height: 1, color: AppColors.forest),
                      _Poin(
                        ikon: IconsaxPlusLinear.shield_tick,
                        judul: '100% offline dan privat',
                        keterangan:
                            'Seluruh data tersimpan di perangkatmu sendiri.',
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 3),
                Pressable(
                  semanticLabel: 'Lanjut ke Beranda',
                  onTap: _lanjut,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.lime,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Lanjut',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(
                          IconsaxPlusLinear.arrow_right_3,
                          size: 18,
                          color: AppColors.ink,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Poin extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String keterangan;

  const _Poin({
    required this.ikon,
    required this.judul,
    required this.keterangan,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.forestCard,
            shape: BoxShape.circle,
          ),
          child: Icon(ikon, size: 17, color: AppColors.lime),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                judul,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                keterangan,
                style: const TextStyle(
                  color: AppColors.onForest,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
