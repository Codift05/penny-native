import 'package:flutter/material.dart';

import '../budget/penny_engine.dart';
import '../theme/app_theme.dart';
import '../util/rupiah.dart';
import 'penny_mascot.dart';

/// Kartu utama Beranda: Jatah Aman Hari Ini.
///
/// Mengganti kartu hero laba versi lama, tetapi mempertahankan bentuknya:
/// kartu gelap, label kecil, satu angka besar, dan meta di bawahnya.
class JatahHero extends StatelessWidget {
  final RingkasanHarian r;
  const JatahHero(this.r, {super.key});

  @override
  Widget build(BuildContext context) {
    final warna = PennyMascot.warna(r.mood);
    final lewat = r.sisaHariIni < 0;
    final persen = (r.persenTerpakai / 100).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.inkDeep,
        borderRadius: BorderRadius.circular(AppRadii.card),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Jatah aman hari ini',
                      style: TextStyle(color: AppColors.onDark, fontSize: 12.5),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      rupiah(r.jatahHarian),
                      style: numStyle(size: 30, color: Colors.white),
                    ),
                  ],
                ),
              ),
              PennyMascot(r.mood, size: 54, onDark: true),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: LinearProgressIndicator(
              value: persen,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation(warna),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _kolom('Terpakai', rupiah(r.terpakaiHariIni)),
              const SizedBox(width: 22),
              _kolom(
                lewat ? 'Kelebihan' : 'Sisa hari ini',
                rupiah(r.sisaHariIni.abs()),
                warna: lewat ? AppColors.loss : AppColors.greenBright,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            r.mood.pesan,
            style: const TextStyle(
              color: AppColors.onDark,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kolom(String label, String nilai, {Color? warna}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(color: AppColors.onDark, fontSize: 11.5),
      ),
      const SizedBox(height: 3),
      Text(nilai, style: numStyle(size: 16, color: warna ?? Colors.white)),
    ],
  );
}
