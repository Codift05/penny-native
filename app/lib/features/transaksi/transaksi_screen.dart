import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/storage/master_repository.dart';
import '../../core/storage/penny_database.dart';
import '../../core/storage/transaksi_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/util/kategori.dart';
import '../../core/util/rupiah.dart';
import '../../core/widgets/angka_bergerak.dart';
import '../../core/widgets/pressable.dart';
import 'detail_transaksi_sheet.dart';
import 'transaksi_tile.dart';

/// Tab 2: riwayat lengkap, dikelompokkan per tanggal.
class TransaksiScreen extends StatefulWidget {
  const TransaksiScreen({super.key});

  @override
  State<TransaksiScreen> createState() => _TransaksiScreenState();
}

class _TransaksiScreenState extends State<TransaksiScreen> {
  final _db = PennyDatabase.instance;
  final _repo = TransaksiRepository.instance;
  final _cari = TextEditingController();
  final _gulir = ScrollController();
  Timer? _jedaCari;
  String _query = '';
  String? _kategori;
  bool _hanyaQris = false;
  DateTime? _bulan = DateTime(DateTime.now().year, DateTime.now().month);
  int _arahBulan = 1;
  RingkasanBulan? _ringkasBulan;
  List<Kategori> _daftarKategori = const [];

  /// Baris yang sudah dimuat, terbaru dulu. Bertambah per halaman saat
  /// digulir ke bawah.
  List<Map<String, Object?>> _baris = const [];
  List<_Butir> _butir = const [];
  bool _masihAda = true;
  bool _memuat = false;
  bool _memuatLagi = false;
  bool _sudahDimuat = false;

  /// Naik setiap kali saringan berubah. Hasil query yang datang terlambat
  /// dari saringan lama dibuang, supaya ketikan cepat tidak menampilkan
  /// hasil yang salah.
  int _generasi = 0;

  @override
  void initState() {
    super.initState();
    _db.changeTick.addListener(_segarkan);
    _gulir.addListener(_cekUjung);
    MasterRepository.instance.kategori().then((v) {
      if (mounted) setState(() => _daftarKategori = v);
    });
    _muatUlang();
  }

  @override
  void dispose() {
    _db.changeTick.removeListener(_segarkan);
    _jedaCari?.cancel();
    _gulir.dispose();
    _cari.dispose();
    super.dispose();
  }

  /// Data berubah (catat, ubah, hapus): muat ulang sebanyak yang sudah
  /// tampil, supaya posisi gulir tidak terlempar ke atas.
  void _segarkan() {
    MasterRepository.instance.kategori().then((v) {
      if (mounted) setState(() => _daftarKategori = v);
    });
    _muatUlang(sebanyak: _baris.length);
  }

  void _ketikCari(String v) {
    // Tunggu jeda ketik 250 ms: satu query per kata, bukan per huruf.
    _jedaCari?.cancel();
    _jedaCari = Timer(const Duration(milliseconds: 250), () {
      _query = v;
      _muatUlang();
    });
  }

  void _ubahSaringan(VoidCallback f) {
    setState(f);
    _muatUlang();
  }

  void _cekUjung() {
    final pos = _gulir.position;
    // Mulai memuat halaman berikutnya 800 px sebelum ujung, jadi pengguna
    // tidak pernah melihat ujung daftar selagi masih ada data.
    if (pos.pixels > pos.maxScrollExtent - 800) _muatLagi();
  }

  Future<void> _muatUlang({int sebanyak = 0}) async {
    final gen = ++_generasi;
    setState(() => _memuat = true);
    // Saat sedang mencari teks, pindai seluruh riwayat lintas bulan supaya
    // transaksi lama tetap ketemu.
    final bulanAktif = _query.trim().isNotEmpty ? null : _bulan;
    final h = await _repo.halaman(
      cari: _query,
      kategori: _kategori,
      hanyaQris: _hanyaQris,
      bulan: bulanAktif,
      batas: sebanyak > TransaksiRepository.ukuranHalaman
          ? sebanyak
          : TransaksiRepository.ukuranHalaman,
    );
    final ringkas = bulanAktif == null
        ? null
        : await _repo.ringkasanBulan(bulanAktif);
    if (!mounted || gen != _generasi) return;
    setState(() {
      _baris = h.baris;
      _ringkasBulan = ringkas;
      _masihAda = h.masihAda;
      _memuat = false;
      _sudahDimuat = true;
      _butir = _susun(_baris);
    });
  }

  Future<void> _muatLagi() async {
    if (_memuat || !_masihAda || _baris.isEmpty) return;
    final gen = _generasi;
    setState(() => _memuat = _memuatLagi = true);
    final bulanAktif = _query.trim().isNotEmpty ? null : _bulan;
    final h = await _repo.halaman(
      cari: _query,
      kategori: _kategori,
      hanyaQris: _hanyaQris,
      bulan: bulanAktif,
      setelah: _baris.last,
    );
    if (!mounted || gen != _generasi) {
      _memuatLagi = false;
      return;
    }
    setState(() {
      _baris = [..._baris, ...h.baris];
      _masihAda = h.masihAda;
      _memuat = _memuatLagi = false;
      _butir = _sambungButir(_butir, h.baris);
    });
  }

  /// Ratakan baris jadi butir daftar: judul tanggal, lalu baris-barisnya
  /// dengan penanda awal/akhir kelompok untuk sudut kartu. Dihitung sekali
  /// per perubahan data, bukan per gambar ulang.
  static List<_Butir> _susun(List<Map<String, Object?>> baris) {
    final grup = <String, List<Map<String, Object?>>>{};
    for (final t in baris) {
      final d = DateTime.tryParse(t['created_at'] as String? ?? '');
      if (d == null) continue;
      grup.putIfAbsent(_tanggal(d), () => []).add(t);
    }
    final hasil = <_Butir>[];
    for (final g in grup.entries) {
      // Total hari = pengeluaran saja; selalu ditampilkan bila ada pengeluaran
      // supaya rincian per hari langsung terbaca jelas.
      final total = g.value
          .where((t) => t['tipe'] == 'expense')
          .fold<int>(0, (s, t) => s + ((t['nominal'] as num?)?.toInt() ?? 0));
      hasil.add(_Butir.judul(g.key, total > 0 ? total : null));
      for (var i = 0; i < g.value.length; i++) {
        hasil.add(
          _Butir.baris(
            g.value[i],
            awal: i == 0,
            akhir: i == g.value.length - 1,
          ),
        );
      }
    }
    return hasil;
  }

  /// Sambungkan halaman baru ke [_butir] tanpa menyusun ulang seluruh daftar
  /// dari awal (O(halaman), bukan O(total)). Bila tanggal pertama halaman baru
  /// sama dengan tanggal terakhir daftar lama, gabungkan ke kelompok itu dan
  /// perbarui total harinya.
  static List<_Butir> _sambungButir(
    List<_Butir> lama,
    List<Map<String, Object?>> tambahan,
  ) {
    if (tambahan.isEmpty) return lama;
    if (lama.isEmpty) return _susun(tambahan);

    final grup = <String, List<Map<String, Object?>>>{};
    for (final t in tambahan) {
      final d = DateTime.tryParse(t['created_at'] as String? ?? '');
      if (d == null) continue;
      grup.putIfAbsent(_tanggal(d), () => []).add(t);
    }
    if (grup.isEmpty) return lama;

    final hasil = [...lama];
    var indeksJudulTerakhir = hasil.lastIndexWhere((b) => b.transaksi == null);
    var pertama = true;
    for (final g in grup.entries) {
      if (pertama &&
          indeksJudulTerakhir >= 0 &&
          hasil[indeksJudulTerakhir].judul == g.key) {
        // Gabung ke kelompok tanggal terakhir.
        final terakhir = hasil.last;
        hasil[hasil.length - 1] = _Butir.baris(
          terakhir.transaksi!,
          awal: terakhir.awal,
          akhir: false,
        );
        for (var i = 0; i < g.value.length; i++) {
          hasil.add(
            _Butir.baris(
              g.value[i],
              awal: false,
              akhir: i == g.value.length - 1,
            ),
          );
        }
        // Hitung ulang total hari yang baru digabung (hanya baris hari ini).
        var total = 0;
        for (var i = indeksJudulTerakhir + 1; i < hasil.length; i++) {
          final tx = hasil[i].transaksi;
          if (tx == null) break;
          if (tx['tipe'] == 'expense') {
            total += (tx['nominal'] as num?)?.toInt() ?? 0;
          }
        }
        hasil[indeksJudulTerakhir] = _Butir.judul(
          g.key,
          total > 0 ? total : null,
        );
        pertama = false;
        continue;
      }
      pertama = false;
      final total = g.value
          .where((t) => t['tipe'] == 'expense')
          .fold<int>(0, (s, t) => s + ((t['nominal'] as num?)?.toInt() ?? 0));
      hasil.add(_Butir.judul(g.key, total > 0 ? total : null));
      for (var i = 0; i < g.value.length; i++) {
        hasil.add(
          _Butir.baris(
            g.value[i],
            awal: i == 0,
            akhir: i == g.value.length - 1,
          ),
        );
      }
    }
    return hasil;
  }

  @override
  Widget build(BuildContext context) {
    final adaSaringan =
        _query.trim().isNotEmpty || _kategori != null || _hanyaQris;
    // Judul, tombol kembali, kolom cari, dan saringan dikunci di atas; hanya
    // daftar di bawahnya yang menggulir.
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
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
                      child: Text('Transaksi', style: numStyle(size: 20)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _cari,
                        onChanged: _ketikCari,
                        decoration: InputDecoration(
                          hintText: 'Cari merchant atau kategori',
                          hintStyle: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 13.5,
                          ),
                          prefixIcon: const Icon(
                            IconsaxPlusLinear.search_normal_1,
                            color: AppColors.ink,
                            size: 19,
                          ),
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _tombolSaring(),
                  ],
                ),
                const SizedBox(height: 10),
                _barisPemilihBulan(),
                if (_kategori != null || _hanyaQris) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (_kategori != null)
                        _chipAktif(
                          labelPendek(_kategori!),
                          () => _ubahSaringan(() => _kategori = null),
                        ),
                      if (_hanyaQris)
                        _chipAktif(
                          'Hanya QRIS',
                          () => _ubahSaringan(() => _hanyaQris = false),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 4),
              ],
            ),
          ),
          Expanded(
            child: CustomScrollView(
              controller: _gulir,
              slivers: [
                if (_bulan != null &&
                    _query.trim().isEmpty &&
                    _ringkasBulan != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                      child: _kartuRingkasBulan(_bulan!, _ringkasBulan!),
                    ),
                  ),
                // Hanya baris yang terlihat yang dibangun, berapa pun banyaknya
                // transaksi yang sudah dimuat.
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.builder(
                    itemCount: _butir.length,
                    itemBuilder: (_, i) => _bangunButir(_butir[i]),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    child: _kaki(adaSaringan),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kaki(bool adaSaringan) {
    // Spinner hanya saat pertama kali dan saat menambah halaman. Saat
    // saringan berubah, hasil lama tetap tampil sampai hasil baru siap:
    // tidak ada kedipan kosong.
    if (!_sudahDimuat || _memuatLagi) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: AppColors.ink,
          ),
        ),
      );
    }
    if (_baris.isEmpty && !_memuat) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Text(
            adaSaringan
                ? 'Tidak ada transaksi yang cocok.'
                : 'Belum ada transaksi.',
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _bangunButir(_Butir b) {
    final t = b.transaksi;
    if (t == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                b.judul!,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            // Satu transaksi: totalnya sama dengan barisnya.
            if (b.total != null)
              Text(
                rupiah(b.total!, ringkas: true),
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      );
    }
    // Satu kartu per hari dirangkai dari potongan: potongan pertama bersudut
    // atas, terakhir bersudut bawah, di antaranya garis tipis.
    const r = Radius.circular(AppRadii.card);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: b.awal ? r : Radius.zero,
          bottom: b.akhir ? r : Radius.zero,
        ),
      ),
      child: Column(
        children: [
          if (!b.awal) const Divider(height: 1, color: AppColors.line),
          TransaksiTile(t, onTap: () => DetailTransaksiSheet.buka(context, t)),
        ],
      ),
    );
  }

  static String _tanggal(DateTime d) {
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
    final kini = DateTime.now();
    final hari = DateTime(d.year, d.month, d.day);
    final ini = DateTime(kini.year, kini.month, kini.day);
    if (hari == ini) return 'Hari ini';
    if (hari == ini.subtract(const Duration(days: 1))) return 'Kemarin';
    return '${d.day} ${bulan[d.month - 1]} ${d.year}';
  }

  bool get _bisaBulanDepan {
    if (_bulan == null) return false;
    final kini = DateTime.now();
    return _bulan!.year < kini.year ||
        (_bulan!.year == kini.year && _bulan!.month < kini.month);
  }

  void _geserBulan(int delta) {
    final dasar = _bulan ?? DateTime(DateTime.now().year, DateTime.now().month);
    final baru = DateTime(dasar.year, dasar.month + delta);
    final kini = DateTime.now();
    if (baru.year > kini.year ||
        (baru.year == kini.year && baru.month > kini.month)) {
      return;
    }
    _ubahSaringan(() {
      _arahBulan = delta >= 0 ? 1 : -1;
      _bulan = baru;
    });
  }

  static String _labelBulan(DateTime b) {
    const nama = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${nama[b.month - 1]} ${b.year}';
  }

  Widget _barisPemilihBulan() {
    final modeSemua = _bulan == null;
    final label = modeSemua ? 'Semua bulan' : _labelBulan(_bulan!);
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: Row(
              children: [
                Pressable(
                  semanticLabel: 'Bulan sebelumnya',
                  onTap: () => _geserBulan(-1),
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(
                      IconsaxPlusLinear.arrow_left_2,
                      size: 16,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                Expanded(
                  child: ClipRect(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: kEaseOut,
                      switchOutCurve: kEaseOut,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: Offset(_arahBulan * 0.16, 0),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: Text(
                        label,
                        key: ValueKey(label),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                Pressable(
                  semanticLabel: 'Bulan berikutnya',
                  onTap: _bisaBulanDepan ? () => _geserBulan(1) : () {},
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      IconsaxPlusLinear.arrow_right_3,
                      size: 16,
                      color: _bisaBulanDepan ? AppColors.ink : AppColors.line,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Pressable(
          semanticLabel: modeSemua ? 'Kembali ke bulan ini' : 'Semua bulan',
          onTap: () => _ubahSaringan(
            () => _bulan = modeSemua
                ? DateTime(DateTime.now().year, DateTime.now().month)
                : null,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: modeSemua ? AppColors.ink : AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: Text(
              'Semua',
              style: TextStyle(
                color: modeSemua ? Colors.white : AppColors.inkSoft,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _kartuRingkasBulan(DateTime bulan, RingkasanBulan r) {
    final kini = DateTime.now();
    final bulanSama = bulan.year == kini.year && bulan.month == kini.month;
    final jumlahHari = DateTime(bulan.year, bulan.month + 1, 0).day;
    final pembagi = bulanSama ? kini.day : jumlahHari;
    final rata = pembagi <= 0 ? 0 : (r.keluar / pembagi).round();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Keluar ${_labelBulan(bulan)}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    AngkaBergerak(
                      nilai: r.keluar,
                      format: rupiah,
                      style: numStyle(size: 19),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Rata-rata / hari',
                    style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    rupiah(rata, ringkas: true),
                    style: numStyle(size: 14.5, color: AppColors.inkSoft),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 8),
          Text(
            [
              '${r.jumlahTransaksi} transaksi',
              if (r.hariAktif > 0) '${r.hariAktif} hari belanja',
              if (r.masuk > 0) 'Masuk +${rupiah(r.masuk, ringkas: true)}',
            ].join(' · '),
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  /// Tombol saring di samping kolom cari. Pilihan kategori dan QRIS jarang
  /// dipakai, jadi disimpan di lembar bawah alih-alih deretan chip yang
  /// selalu tampil. Titik lime menandai ada saringan aktif.
  Widget _tombolSaring() {
    final aktif = _kategori != null || _hanyaQris;
    return Pressable(
      semanticLabel: aktif ? 'Saring, ada saringan aktif' : 'Saring',
      onTap: _bukaSaring,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: aktif ? AppColors.ink : AppColors.surface,
          shape: BoxShape.circle,
        ),
        child: Icon(
          IconsaxPlusLinear.setting_4,
          size: 19,
          color: aktif ? Colors.white : AppColors.ink,
        ),
      ),
    );
  }

  /// Chip saringan aktif; diketuk untuk melepas.
  Widget _chipAktif(String label, VoidCallback lepas) => Pressable(
    semanticLabel: 'Lepas saringan $label',
    onTap: lepas,
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 7, 9, 7),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 6),
          const Icon(
            IconsaxPlusLinear.close_circle,
            size: 15,
            color: Colors.white,
          ),
        ],
      ),
    ),
  );

  Future<void> _bukaSaring() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLembar) {
          void ubah(VoidCallback f) {
            _ubahSaringan(f);
            setLembar(() {});
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.line,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Judul + Atur ulang (hanya bila ada saringan aktif).
                  Row(
                    children: [
                      Expanded(
                        child: Text('Saring', style: numStyle(size: 17)),
                      ),
                      if (_kategori != null || _hanyaQris)
                        Pressable(
                          semanticLabel: 'Atur ulang',
                          onTap: () => ubah(() {
                            _kategori = null;
                            _hanyaQris = false;
                          }),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 6),
                            child: Text(
                              'Atur ulang',
                              style: TextStyle(
                                color: AppColors.greenInk,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _judulBagian('Kategori'),
                  // Enam kategori dalam kisi 3 x 2 berlebar sama. Chip
                  // "Semua" dibuang: ketuk kategori aktif sekali lagi atau
                  // Atur ulang untuk kembali ke semua.
                  LayoutBuilder(
                    builder: (_, batas) {
                      final lebar = (batas.maxWidth - 16) / 3;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final k in _daftarKategori)
                            SizedBox(
                              width: lebar,
                              child: _pilihan(
                                labelPendek(k.nama),
                                ikonKategori(k.nama, kunci: k.ikon),
                                _kategori == k.nama,
                                () => ubah(
                                  () => _kategori = _kategori == k.nama
                                      ? null
                                      : k.nama,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  _judulBagian('Metode'),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          IconsaxPlusLinear.scan_barcode,
                          size: 18,
                          color: AppColors.ink,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Hanya QRIS',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Switch.adaptive(
                          value: _hanyaQris,
                          onChanged: (v) => ubah(() => _hanyaQris = v),
                          activeTrackColor: AppColors.lime,
                          activeThumbColor: AppColors.ink,
                          inactiveTrackColor: AppColors.onDark,
                          inactiveThumbColor: AppColors.surface,
                          trackOutlineColor: const WidgetStatePropertyAll(
                            Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.lime,
                        foregroundColor: AppColors.ink,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text(
                        'Selesai',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static Widget _judulBagian(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      t,
      style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
    ),
  );

  Widget _pilihan(
    String label,
    IconData? ikon,
    bool aktif,
    VoidCallback onTap,
  ) => Pressable(
    semanticLabel: label,
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: kEaseOut,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      decoration: BoxDecoration(
        color: aktif ? AppColors.ink : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (ikon != null) ...[
            Icon(ikon, size: 15, color: aktif ? Colors.white : AppColors.ink),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              color: aktif ? Colors.white : AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Satu butir daftar Transaksi: judul tanggal atau satu baris transaksi.
class _Butir {
  final String? judul;
  final int? total;
  final Map<String, Object?>? transaksi;
  final bool awal, akhir;

  const _Butir.judul(this.judul, this.total)
    : transaksi = null,
      awal = false,
      akhir = false;

  const _Butir.baris(this.transaksi, {required this.awal, required this.akhir})
    : judul = null,
      total = null;
}
