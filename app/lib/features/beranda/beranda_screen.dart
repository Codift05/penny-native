import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/budget/penny_engine.dart';
import '../../core/storage/master_repository.dart';
import '../../core/storage/penny_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/util/rupiah.dart';
import '../../core/widgets/tumpukan_dompet.dart';
import '../../core/widgets/pressable.dart';
import '../analitik/analitik_screen.dart';
import '../dompet/dompet_screen.dart';
import '../quick_add/quick_add_sheet.dart';
import '../transaksi/transaksi_screen.dart';
import '../transaksi/detail_transaksi_sheet.dart';

/// Tab 1. Lima blok saja: sapaan, jatah, kartu dompet, pengeluaran rutin,
/// transaksi hari ini.
///
/// Versi sebelumnya punya delapan blok dan menyampaikan suasana empat kali
/// (maskot, judul, warna bar, baris sisa). Lihat anti-slop/audit-001.
class BerandaScreen extends StatefulWidget {
  const BerandaScreen({super.key});

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  final _db = PennyDatabase.instance;

  @override
  void initState() {
    super.initState();
    _db.changeTick.addListener(_segarkan);
  }

  @override
  void dispose() {
    _db.changeTick.removeListener(_segarkan);
    super.dispose();
  }

  void _segarkan() => setState(() {});

  Future<_Data> _muat() async {
    final kini = DateTime.now();
    final awalHari = DateTime(kini.year, kini.month, kini.day);
    return _Data(
      ringkasan: await PennyEngine.instance.ringkasanHariIni(),
      dompet: await MasterRepository.instance.dompet(),
      preset: await MasterRepository.instance.preset(),
      hariIni: await _db.db.query(
        'transactions',
        where: 'created_at >= ?',
        whereArgs: [awalHari.toIso8601String()],
        orderBy: 'created_at DESC',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Latar atas Beranda forest gelap, jadi jam, sinyal, dan baterai di bilah
    // status harus putih. Tanpa deklarasi ini iOS memakai teks hitam yang
    // hilang di atas forest. Bingkai iPhone di Linux membaca nilai yang sama.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.forest,
        body: FutureBuilder<_Data>(
          future: _muat(),
          builder: (context, snap) {
            final d = snap.data;
            if (d == null) {
              return const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: AppColors.lime,
                  ),
                ),
              );
            }
            final r = d.ringkasan;
            final total = d.dompet.fold<int>(
              0,
              (s, a) => s + ((a['saldo'] as num?)?.toInt() ?? 0),
            );

            return Column(
              children: [
                // Zona hijau: sapaan, angka, kartu dompet.
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: Column(
                      children: [
                        _sapaan(r),
                        const SizedBox(height: 18),
                        _jatah(r),
                        const SizedBox(height: 18),
                        // Digeser ke samping untuk berganti dompet, diketuk
                        // untuk membuka daftar lengkapnya.
                        TumpukanDompet(
                          dompet: d.dompet,
                          totalSemua: total,
                          onKetuk: () => _buka(const DompetScreen()),
                        ),
                      ],
                    ),
                  ),
                ),
                // Lembar putih mengisi sisa layar, sudut atas membulat, menyatu
                // dengan navbar di bawahnya. Satu lembar, bukan kartu-kartu
                // putih yang mengambang terpisah.
                Expanded(
                  child: Container(
                    width: double.infinity,
                    // Lembar bawah berwarna abu muda, bukan putih: di referensi
                    // yang putih adalah kartu-kartu di atasnya. Tanpa beda ini
                    // semua isi terlihat rata dan layar terasa kosong.
                    decoration: const BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                    ),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      children: [
                        _navigasi(),
                        const SizedBox(height: 22),
                        _judul(
                          'Transaksi hari ini',
                          aksi: d.hariIni.isEmpty ? null : 'Lihat semua',
                          onAksi: () => _buka(const TransaksiScreen()),
                        ),
                        const SizedBox(height: 10),
                        _kartuTransaksi(d.hariIni),
                        if (d.preset.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          _judul('Pengeluaran rutin'),
                          const SizedBox(height: 10),
                          _preset(d.preset),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _buka(Widget layar) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => layar))
      .then((_) => mounted ? setState(() {}) : null);

  /// Empat tombol bundar ini **adalah** navigasinya, menggantikan navbar.
  /// Susunannya mengikuti baris Send/Request/Exchange/More di referensi.
  Widget _navigasi() => Container(
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        _tombol(
          IconsaxPlusBold.add,
          'Catat',
          utama: true,
          onTap: () => QuickAddSheet.buka(context),
        ),
        _tombol(
          IconsaxPlusLinear.receipt_2_1,
          'Transaksi',
          onTap: () => _buka(const TransaksiScreen()),
        ),
        _tombol(
          IconsaxPlusLinear.chart_2,
          'Analitik',
          onTap: () => _buka(const AnalitikScreen()),
        ),
        _tombol(
          IconsaxPlusLinear.empty_wallet,
          'Dompet',
          onTap: () => _buka(const DompetScreen()),
        ),
      ],
    ),
  );

  Widget _tombol(
    IconData ikon,
    String label, {
    bool utama = false,
    required VoidCallback onTap,
  }) => Expanded(
    child: Pressable(
      semanticLabel: label,
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: utama ? AppColors.lime : AppColors.surfaceAlt,
              shape: BoxShape.circle,
            ),
            child: Icon(ikon, size: 21, color: AppColors.ink),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _kartuTransaksi(List<Map<String, Object?>> rows) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: 16,
      vertical: rows.isEmpty ? 16 : 2,
    ),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
    ),
    child: rows.isEmpty
        ? const Text(
            'Belum ada catatan hari ini.',
            style: TextStyle(color: AppColors.muted, fontSize: 12.5),
          )
        : Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.line),
                _baris(rows[i]),
              ],
            ],
          ),
  );

  Widget _judul(String teks, {String? aksi, VoidCallback? onAksi}) => Row(
    children: [
      Expanded(child: Text(teks, style: numStyle(size: 13.5))),
      if (aksi != null)
        Pressable(
          onTap: onAksi ?? () {},
          child: Text(
            aksi,
            style: const TextStyle(
              color: AppColors.greenInk,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
    ],
  );

  /// Sapaan dua baris + foto profil, mengikuti susunan header referensi.
  ///
  /// Maskot dipindah dari sini: wajah tersenyum di pojok tidak menyampaikan
  /// apa pun yang belum dikatakan warna bar jatah. Tombol catat juga dibuang
  /// karena navbar sudah punya satu.
  Widget _sapaan(RingkasanHarian r) {
    final kini = DateTime.now();
    final jam = kini.hour;
    final salam = jam < 11
        ? 'Selamat pagi'
        : jam < 15
        ? 'Selamat siang'
        : jam < 19
        ? 'Selamat sore'
        : 'Selamat malam';
    const hari = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const bulan = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Image.asset(
            'assets/illustrations/avatar_owner.png',
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              salam,
              style: const TextStyle(color: AppColors.onForest, fontSize: 12.5),
            ),
            const SizedBox(height: 2),
            Text(
              '${hari[kini.weekday - 1]}, ${kini.day} ${bulan[kini.month - 1]}',
              style: numStyle(size: 16, color: Colors.white),
            ),
          ],
        ),
      ],
    );
  }

  /// Satu titik fokus layar ini, dan hanya dua elemen seperti blok
  /// "Total Balance" di referensi: label kecil dan satu angka besar.
  ///
  /// Angkanya **sisa jatah hari ini**, bukan jatah penuh. Dengan begitu
  /// angkanya sendiri yang menyusut saat berbelanja, sehingga tidak perlu
  /// progress bar maupun baris "terpakai sekian" untuk menyampaikan hal yang
  /// sama. Warna merah menggantikan bar ketika jatah terlewat.
  Widget _jatah(RingkasanHarian r) {
    final lewat = r.sisaHariIni < 0;
    return Column(
      children: [
        Text(
          lewat ? 'Lewat jatah hari ini' : 'Sisa jatah hari ini',
          style: const TextStyle(color: AppColors.onForest, fontSize: 12.5),
        ),
        const SizedBox(height: 6),
        Text(
          rupiah(r.sisaHariIni.abs()),
          style: numStyle(
            size: 38,
            color: lewat ? AppColors.loss : Colors.white,
          ),
        ),
      ],
    );
  }

  /// Pengeluaran rutin sebagai kartu putih berisi lingkaran + dua baris
  /// teks, mengikuti kartu Scheduled Payments di referensi.
  Widget _preset(List<Map<String, Object?>> preset) => SizedBox(
    height: 64,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: preset.length,
      separatorBuilder: (_, _) => const SizedBox(width: 10),
      itemBuilder: (_, i) {
        final p = preset[i];
        return Pressable(
          semanticLabel: 'Catat ${p['label']}',
          onTap: () => QuickAddSheet.buka(
            context,
            nominalAwal: (p['nominal'] as num?)?.toInt(),
            merchantAwal: p['label'] as String?,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: AppColors.greenSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    IconsaxPlusBold.flash_1,
                    size: 16,
                    color: AppColors.greenInk,
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p['label'] as String? ?? '-',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      rupiah(
                        (p['nominal'] as num?)?.toInt() ?? 0,
                        ringkas: true,
                      ),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  Widget _baris(Map<String, Object?> t) {
    final nominal = (t['nominal'] as num?)?.toInt() ?? 0;
    final merchant = (t['merchant'] as String? ?? '').trim();
    final kategori = t['kategori'] as String? ?? 'Lainnya';
    final waktu = DateTime.tryParse(t['created_at'] as String? ?? '');
    final masuk = t['tipe'] == 'income';

    return Pressable(
      onTap: () => DetailTransaksiSheet.buka(context, t),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    merchant.isEmpty ? kategori : merchant,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    waktu == null
                        ? kategori
                        : '$kategori · ${waktu.hour.toString().padLeft(2, '0')}.${waktu.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${masuk ? '+' : '-'}${rupiah(nominal, ringkas: true)}',
              style: numStyle(
                size: 14,
                color: masuk ? AppColors.green : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Data {
  final RingkasanHarian ringkasan;
  final List<Map<String, Object?>> dompet;
  final List<Map<String, Object?>> preset;
  final List<Map<String, Object?>> hariIni;
  const _Data({
    required this.ringkasan,
    required this.dompet,
    required this.preset,
    required this.hariIni,
  });
}
