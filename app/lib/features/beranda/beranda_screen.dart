import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/budget/penny_engine.dart';
import '../../core/storage/master_repository.dart';
import '../../core/storage/penny_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/util/rupiah.dart';
import '../../core/widgets/angka_bergerak.dart';
import '../../core/widgets/avatar_anonim.dart';
import '../../core/widgets/gambar_merchant.dart';
import '../../core/widgets/tumpukan_dompet.dart';
import '../../core/widgets/pressable.dart';
import '../analitik/analitik_screen.dart';
import '../dompet/anggaran_sheet.dart';
import '../dompet/dompet_screen.dart';
import '../quick_add/quick_add_sheet.dart';
import '../transaksi/transaksi_screen.dart';
import '../transaksi/detail_transaksi_sheet.dart';
import 'support_developer_screen.dart';

/// Layar utama. Zona forest: tanggal, jatah rata kiri dengan tombol Catat,
/// tumpukan dompet. Lembar abu: tiga pintasan, transaksi hari ini,
/// pengeluaran rutin.
///
/// Komposisinya sengaja **berbeda** dari `docs/Referensi/Refrensi 1.png`
/// (11 Des 2026, permintaan user, takut plagiasi): angka tidak di tengah,
/// avatar di kanan, tidak ada deretan empat tombol bundar dalam kartu putih,
/// dan kartu dompet bukan kartu kredit. Jangan kembalikan susunan itu.
class BerandaScreen extends StatefulWidget {
  /// Pengganti jam untuk pengujian; di aplikasi selalu memakai `DateTime.now`.
  final DateTime Function()? kini;

  const BerandaScreen({super.key, this.kini});

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen>
    with WidgetsBindingObserver {
  final _db = PennyDatabase.instance;
  late DateTime _hariAktif;
  Timer? _timerGantiHari;

  DateTime _waktuKini() => widget.kini?.call() ?? DateTime.now();

  static DateTime _kunciHari(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void initState() {
    super.initState();
    _hariAktif = _kunciHari(_waktuKini());
    WidgetsBinding.instance.addObserver(this);
    _db.changeTick.addListener(_segarkan);
    _jadwalkanGantiHari();
  }

  @override
  void dispose() {
    _timerGantiHari?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _db.changeTick.removeListener(_segarkan);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _cekGantiHari();
    }
  }

  /// Jadwalkan penyegaran otomatis tepat lewat tengah malam (00:00:01) supaya
  /// jatah harian, sisa hari siklus, tanggal, dan daftar transaksi hari ini
  /// langsung berganti tanpa perlu menutup aplikasi.
  void _jadwalkanGantiHari() {
    _timerGantiHari?.cancel();
    final kini = _waktuKini();
    final besok = DateTime(kini.year, kini.month, kini.day + 1);
    final tunggu = besok.difference(kini) + const Duration(seconds: 1);
    _timerGantiHari = Timer(tunggu, _saatGantiHari);
  }

  void _saatGantiHari() {
    if (!mounted) return;
    _hariAktif = _kunciHari(_waktuKini());
    _jadwalkanGantiHari();
    _db.notifyChanged();
  }

  void _cekGantiHari() {
    if (!mounted) return;
    final hariBaru = _kunciHari(_waktuKini());
    _jadwalkanGantiHari();
    if (hariBaru != _hariAktif) {
      _hariAktif = hariBaru;
      // Menyegarkan Beranda sekaligus layar lain (Analitik/Transaksi/Dompet)
      // jika aplikasi dibuka kembali di hari yang baru dari background.
      _db.notifyChanged();
    } else {
      // Segarkan teks salam (pagi/siang/sore/malam) tanpa query ulang.
      setState(() {});
    }
  }

  /// Data disimpan, bukan dibuat di `build`. Dulu `future: _muat()` ada di
  /// dalam build sehingga setiap gambar ulang (animasi tekan, ketikan)
  /// menjalankan semua query lagi. Sekarang query hanya jalan saat data
  /// berubah (`changeTick`) dan data lama tetap tampil selama memuat.
  late Future<_Data> _data = _muat();

  void _segarkan() => setState(() {
    _data = _muat();
  });

  Future<_Data> _muat() async {
    final kini = _waktuKini();
    final awalHari = _kunciHari(kini);
    final besok = awalHari.add(const Duration(days: 1));
    return _Data(
      ringkasan: await PennyEngine.instance.ringkasanHariIni(kini),
      dompet: await MasterRepository.instance.dompet(),
      preset: await MasterRepository.instance.preset(),
      hariIni: await _db.db.query(
        'transactions',
        where: 'created_at >= ? AND created_at < ?',
        whereArgs: [awalHari.toIso8601String(), besok.toIso8601String()],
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
          future: _data,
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
                        const SizedBox(height: 22),
                        _jatah(r),
                        const SizedBox(height: 20),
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
                    // Tiga ubin pintasan dikunci di atas lembar abu supaya
                    // tetap mudah dijangkau saat daftar di bawahnya digulir.
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                          child: _navigasi(),
                        ),
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                            children: [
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

  /// Layar Transaksi, Analitik, dan Dompet dulunya tab di dalam Scaffold
  /// navbar. Sejak navbar dibuang mereka dibuka lewat push, jadi Scaffold-nya
  /// dipasang di sini. Tanpa itu tidak ada Material (TextField melempar
  /// "No Material widget found") dan tidak ada warna latar.
  void _buka(Widget layar) => Navigator.of(context)
      .push(
        MaterialPageRoute(
          builder: (_) => Scaffold(backgroundColor: AppColors.bg, body: layar),
        ),
      )
      .then((_) => mounted ? _segarkan() : null);

  /// Tiga pintasan ini **adalah** navigasinya, menggantikan navbar. Catat
  /// tidak di sini: ia aksi utama, jadi tinggal di samping angka jatah.
  /// Ubin persegi terpisah, ikon di kiri atas dan label di kiri bawah,
  /// bukan deretan tombol bundar dalam satu kartu seperti di referensi.
  Widget _navigasi() => Row(
    children: [
      _ubin(
        IconsaxPlusLinear.receipt_2_1,
        'Transaksi',
        () => _buka(const TransaksiScreen()),
      ),
      const SizedBox(width: 10),
      _ubin(
        IconsaxPlusLinear.chart_2,
        'Analitik',
        () => _buka(const AnalitikScreen()),
      ),
      const SizedBox(width: 10),
      _ubin(
        IconsaxPlusLinear.empty_wallet,
        'Dompet',
        () => _buka(const DompetScreen()),
      ),
    ],
  );

  Widget _ubin(IconData ikon, String label, VoidCallback onTap) => Expanded(
    child: Pressable(
      semanticLabel: label,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(ikon, size: 22, color: AppColors.ink),
            const SizedBox(height: 18),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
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

  /// Tanggal sebagai baris utama, salam kecil di atasnya, avatar di kanan.
  Widget _sapaan(RingkasanHarian r) {
    final kini = _waktuKini();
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
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                salam,
                style: const TextStyle(
                  color: AppColors.onForest,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${hari[kini.weekday - 1]}, ${kini.day} ${bulan[kini.month - 1]}',
                style: numStyle(
                  size: 16,
                  weight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        Pressable(
          semanticLabel: 'Dukung developer',
          onTap: () => _buka(const SupportDeveloperScreen()),
          child: const AvatarAnonim(ukuran: 38),
        ),
      ],
    );
  }

  /// Satu titik fokus layar ini: **sisa jatah hari ini**, rata kiri, dengan
  /// baris konteks dari mesin (jatah penuh dan sisa hari siklus) dan tombol
  /// Catat di kanan bawahnya.
  ///
  /// Angkanya sisa, bukan jatah penuh, jadi angkanya sendiri yang menyusut
  /// saat berbelanja. Merah ketika jatah terlewat.
  Widget _jatah(RingkasanHarian r) {
    final lewat = r.sisaHariIni < 0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Pressable(
            semanticLabel: 'Atur target anggaran',
            onTap: () => AnggaranSheet.buka(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lewat ? 'Lewat jatah hari ini' : 'Sisa jatah hari ini',
                  style: const TextStyle(
                    color: AppColors.onForest,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AngkaBergerak(
                    nilai: r.sisaHariIni.abs(),
                    format: rupiah,
                    // w500, bukan w600: pada 38 px w600 terasa terlalu tebal
                    // (permintaan user).
                    style: numStyle(
                      size: 38,
                      weight: FontWeight.w500,
                      color: lewat ? AppColors.loss : Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  r.targetAnggaran <= 0
                      ? 'Ketuk untuk atur anggaran'
                      : 'dari ${rupiah(r.jatahHarian, ringkas: true)} · '
                            '${r.sisaHariSiklus} hari lagi',
                  style: const TextStyle(
                    color: AppColors.onForest,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Pressable(
          semanticLabel: 'Catat',
          onTap: () => QuickAddSheet.buka(context),
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.lime,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(IconsaxPlusBold.add, size: 18, color: AppColors.ink),
                SizedBox(width: 6),
                Text(
                  'Catat',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Pengeluaran rutin sebagai pil satu baris (logo, nama, nominal), sekali
  /// ketuk membuka Catat yang sudah terisi.
  Widget _preset(List<Map<String, Object?>> preset) => SizedBox(
    height: 46,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: preset.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, i) {
        final p = preset[i];
        final label = p['label'] as String? ?? '-';
        final merchant = (p['merchant'] as String? ?? '').trim();
        return Pressable(
          semanticLabel: 'Catat $label',
          onTap: () => QuickAddSheet.buka(
            context,
            nominalAwal: (p['nominal'] as num?)?.toInt(),
            // Merchant pilihan user bila ada; kalau belum, nama preset
            // seperti sebelumnya supaya riwayat tetap punya keterangan.
            merchantAwal: merchant.isNotEmpty ? merchant : label,
            kategoriAwal: p['kategori'] as String?,
            metodeAwal: p['metode'] as String?,
            wantAwal: ((p['is_want'] as num?)?.toInt() ?? 0) == 1,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: Row(
              children: [
                GambarMerchant(
                  kategori: p['kategori'] as String? ?? '',
                  merchant: merchant,
                  nama: label,
                  ukuran: 34,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  rupiah((p['nominal'] as num?)?.toInt() ?? 0, ringkas: true),
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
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
