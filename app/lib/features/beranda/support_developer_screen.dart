import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/avatar_anonim.dart';
import '../../core/widgets/pressable.dart';

/// Halaman dukungan developer: profil pembuat, tautan Saweria, Ko-fi, GitHub,
/// dan repositori Penny.
///
/// Mengetuk baris membuka tautan di peramban bawaan perangkat (butuh koneksi
/// internet saat dibuka); mengetuk ikon salin di kanan menyalin URL ke papan
/// klip agar tetap bisa dipakai kapan saja.
class SupportDeveloperScreen extends StatelessWidget {
  static const urlSaweria = 'https://saweria.co/mippp';
  static const urlKofi = 'https://ko-fi.com/mipmipp';
  static const urlGithub = 'https://github.com/Codift05';
  static const urlRepo = 'https://github.com/Codift05/penny-native';

  const SupportDeveloperScreen({super.key});

  Future<void> _buka(BuildContext context, String url, String label) async {
    HapticFeedback.selectionClick();
    var terbuka = false;
    try {
      terbuka = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      terbuka = false;
    }
    if (!terbuka && context.mounted) {
      await Clipboard.setData(ClipboardData(text: url));
      if (!context.mounted) return;
      _pesan(context, 'Gagal membuka peramban. $label disalin ke papan klip.');
    }
  }

  Future<void> _salin(BuildContext context, String url, String label) async {
    await Clipboard.setData(ClipboardData(text: url));
    HapticFeedback.lightImpact();
    if (!context.mounted) return;
    _pesan(context, '$label disalin ke papan klip.');
  }

  void _pesan(BuildContext context, String teks) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(teks),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.inkDeep,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: ColoredBox(
        color: AppColors.bg,
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Row(
                  children: [
                    Pressable(
                      semanticLabel: 'Kembali',
                      onTap: () => Navigator.of(context).maybePop(),
                      child: const Padding(
                        padding: EdgeInsets.only(right: 10, top: 2),
                        child: Icon(
                          IconsaxPlusLinear.arrow_left,
                          size: 20,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Dukung developer',
                        style: numStyle(size: 20),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                  children: [
                    // Satu kartu gelap di layar ini untuk identitas pembuat.
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.inkDeep,
                        borderRadius: BorderRadius.circular(AppRadii.card),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const AvatarAnonim(ukuran: 48),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Codift05',
                                      style: numStyle(
                                        size: 19,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
                                      'Pembuat Penny · v2.0.0',
                                      style: TextStyle(
                                        color: AppColors.onDark,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Penny dibuat untuk pencatatan keuangan harian yang ringan, cepat, dan sepenuhnya lokal di perangkatmu. Kalau aplikasi ini membantu, kamu bisa dukung lewat Saweria, Ko-fi, atau beri bintang di GitHub.',
                            style: TextStyle(
                              color: AppColors.onDark,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text('Tautan', style: numStyle(size: 15)),
                    const SizedBox(height: 10),
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          _barisTautan(
                            context,
                            ikon: IconsaxPlusLinear.heart,
                            judul: 'Saweria',
                            subjudul: 'saweria.co/mippp',
                            url: urlSaweria,
                            labelSalin: 'Tautan Saweria',
                          ),
                          const Divider(height: 1, color: AppColors.line),
                          _barisTautan(
                            context,
                            ikon: IconsaxPlusLinear.coffee,
                            judul: 'Traktir kopi (Ko-fi)',
                            subjudul: 'ko-fi.com/mipmipp',
                            url: urlKofi,
                            labelSalin: 'Tautan Ko-fi',
                          ),
                          const Divider(height: 1, color: AppColors.line),
                          _barisTautan(
                            context,
                            ikon: IconsaxPlusLinear.user,
                            judul: 'GitHub Developer',
                            subjudul: 'github.com/Codift05',
                            url: urlGithub,
                            labelSalin: 'Tautan GitHub',
                          ),
                          const Divider(height: 1, color: AppColors.line),
                          _barisTautan(
                            context,
                            ikon: IconsaxPlusLinear.code,
                            judul: 'Repositori Penny',
                            subjudul: 'github.com/Codift05/penny-native',
                            url: urlRepo,
                            labelSalin: 'Tautan repositori',
                          ),
                          const Divider(height: 1, color: AppColors.line),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: AppColors.surfaceAlt,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    IconsaxPlusLinear.shield_tick,
                                    size: 17,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Lisensi',
                                        style: TextStyle(
                                          color: AppColors.ink,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'MIT · Sumber terbuka dan 100% offline',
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
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.lime,
                        foregroundColor: AppColors.ink,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                      ),
                      onPressed: () =>
                          _buka(context, urlSaweria, 'Tautan Saweria'),
                      child: const Text(
                        'Dukung lewat Saweria',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Ketuk baris untuk membuka di peramban (butuh internet), atau ketuk ikon salin di kanan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _barisTautan(
    BuildContext context, {
    required IconData ikon,
    required String judul,
    required String subjudul,
    required String url,
    required String labelSalin,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        Expanded(
          child: Pressable(
            semanticLabel: 'Buka $judul',
            onTap: () => _buka(context, url, labelSalin),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceAlt,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(ikon, size: 17, color: AppColors.ink),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          judul,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subjudul,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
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
        ),
        const SizedBox(width: 6),
        Pressable(
          semanticLabel: 'Salin $judul',
          onTap: () => _salin(context, url, labelSalin),
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.surfaceAlt,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              IconsaxPlusLinear.copy,
              size: 16,
              color: AppColors.inkSoft,
            ),
          ),
        ),
      ],
    ),
  );
}
