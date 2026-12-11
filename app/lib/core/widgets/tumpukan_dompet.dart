import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../util/rupiah.dart';
import 'kartu_dompet.dart';

/// Tumpukan kartu dompet yang diganti dengan menggeser jari ke samping,
/// seperti menarik satu kartu keluar dari dompet.
///
/// **Yang ikut berganti saat digeser:** nama dan saldo pada kartu, itu saja.
/// Hero jatah harian, kolom Total pada strip lime, dan daftar transaksi
/// sengaja diam. Jatah dihitung dari anggaran satu siklus, bukan dari isi
/// satu dompet, jadi kalau ikut berubah angkanya jadi karangan. Dan geser
/// bukan penyaring: kalau daftar transaksi ikut tersaring, gerakan melihat
/// lihat berubah jadi aksi yang mengubah arti layar.
///
/// **Kenapa digulung sendiri, bukan `PageView`:** `PageView` hanya membangun
/// halaman yang sedang terlihat. Di sini semua kartu menumpuk di satu titik,
/// sehingga kartu di belakang dianggap di luar layar dan tidak pernah
/// dibangun. Tumpukannya hilang justru karena itu. Harga yang dibayar:
/// fisika lempar, snap, dan tahanan ujung ditulis sendiri di bawah ini.
class TumpukanDompet extends StatefulWidget {
  /// Baris tabel `accounts`, sudah terurut kolom `urutan`.
  final List<Map<String, Object?>> dompet;

  /// Jumlah saldo seluruh dompet, dipakai kolom Total yang tidak bergerak.
  final int totalSemua;

  /// Ketukan pada tumpukan. Dipakai untuk membuka Dompet & Atur, tempat
  /// seluruh dompet terlihat sekaligus tanpa perlu menggeser.
  final VoidCallback? onKetuk;

  const TumpukanDompet({
    super.key,
    required this.dompet,
    required this.totalSemua,
    this.onKetuk,
  });

  @override
  State<TumpukanDompet> createState() => _TumpukanDompetState();
}

class _TumpukanDompetState extends State<TumpukanDompet>
    with SingleTickerProviderStateMixin {
  /// Banyaknya tepi tumpukan yang terlihat di atas kartu depan. Lebih dari
  /// dua jadi tumpukan kertas, bukan dompet.
  static const int _maksLapis = 2;

  /// Tinggi tiap tepi yang mengintip, diukur dari lapis sand pada kartu
  /// referensi.
  static const double _intip = 13;

  /// Penyusutan lebar tiap tepi tumpukan, supaya tepi yang lebih jauh
  /// terlihat lebih kecil.
  static const double _susutTepi = 0.055;

  /// Seberapa kecil kartu berikutnya selagi masih tertindih kartu depan.
  /// Cukup kecil untuk tersembunyi seluruhnya di balik kartu depan, cukup
  /// besar supaya pertumbuhannya terasa sebagai maju, bukan muncul.
  static const double _susutAntre = 0.05;

  late final AnimationController _anim;

  /// Posisi tumpukan dalam satuan kartu: 0 berarti kartu pertama di depan,
  /// 1,5 berarti sedang di tengah jalan antara kartu kedua dan ketiga.
  /// Disimpan di [ValueNotifier] supaya animasi pegas / geser hanya membangun
  /// ulang lapis tumpukan, bukan [Semantics], [FocusableActionDetector], atau
  /// [LayoutBuilder] di setiap frame.
  final ValueNotifier<double> _posisi = ValueNotifier<double>(0);

  /// Kartu yang dianggap sedang dilihat, dipakai label semantik dan getar.
  int _indeks = 0;

  /// Sorotan fokus papan ketik. Hanya menyala saat navigasi pakai papan
  /// ketik, bukan saat disentuh, mengikuti perilaku fokus Flutter.
  bool _sorot = false;

  int get _jumlah => widget.dompet.length;

  /// Lapis yang benar benar ada. Dengan satu dompet tidak ada tepi yang
  /// mengintip, jadi tidak ada ruang kosong menganggur di atas kartu.
  int get _lapis => math.min(_maksLapis, _jumlah - 1).clamp(0, _maksLapis);

  @override
  void initState() {
    super.initState();
    _anim = AnimationController.unbounded(vsync: this)
      ..addListener(() => _posisi.value = _anim.value);
  }

  @override
  void didUpdateWidget(TumpukanDompet oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Dompet bisa dihapus di layar Dompet & Atur selagi tumpukan ini hidup.
    if (_jumlah > 0 && _posisi.value > _jumlah - 1) {
      _anim.stop();
      _indeks = _jumlah - 1;
      _posisi.value = _indeks.toDouble();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    _posisi.dispose();
    super.dispose();
  }

  void _ke(int tujuan, {double kecepatan = 0}) {
    final t = tujuan.clamp(0, _jumlah - 1);
    if (t != _indeks) {
      setState(() => _indeks = t);
      HapticFeedback.selectionClick();
    }
    // Setelan aksesibilitas "kurangi gerak" dihormati: kartu berganti tanpa
    // animasi, bukan tetap bergerak lebih lambat.
    if (MediaQuery.of(context).disableAnimations) {
      _anim.stop();
      _posisi.value = t.toDouble();
      return;
    }
    _anim.animateWith(
      SpringSimulation(
        // Redaman 0,83 dari kritis: kartu mendarat cepat dengan sedikit sekali
        // ayunan balik, seperti kartu yang jatuh ke tumpukannya.
        const SpringDescription(mass: 1, stiffness: 420, damping: 34),
        _posisi.value,
        t.toDouble(),
        kecepatan,
      ),
    );
  }

  void _mulai(DragStartDetails _) => _anim.stop();

  void _jalan(DragUpdateDetails d, double lebar) {
    final langkah = -(d.primaryDelta ?? 0) / lebar;
    final maks = (_jumlah - 1).toDouble();
    var p = _posisi.value + langkah;
    if (p < 0 || p > maks) {
      // Tahanan karet: di luar jangkauan, gerakan jari hanya dihitung
      // sepertiga, jadi ujung tumpukan terasa sebagai ujung.
      p = (_posisi.value + langkah / 3).clamp(-0.28, maks + 0.28);
    }
    _posisi.value = p;
  }

  void _selesai(DragEndDetails d, double lebar) {
    final v = -d.velocity.pixelsPerSecond.dx / lebar; // kartu per detik
    var tujuan = _posisi.value.round();
    if (v.abs() > 0.6) {
      tujuan = v > 0 ? _posisi.value.floor() + 1 : _posisi.value.ceil() - 1;
    }
    _ke(tujuan, kecepatan: v);
  }

  /// Nama dompet ke-[i], tidak pernah kosong: pasangan `value` dan
  /// `increasedValue` pada [Semantics] harus sama sama terisi atau sama sama
  /// kosong, jadi nama kosong akan menjatuhkan assertion.
  String _nama(int i) {
    final baris = widget.dompet[i.clamp(0, _jumlah - 1)];
    final n = (baris['nama'] as String?) ?? '';
    final saldo = (baris['saldo'] as num?)?.toInt() ?? 0;
    return '${n.trim().isEmpty ? 'Dompet ${i + 1}' : n}, ${rupiah(saldo)}';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.dompet.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, batas) {
        final lebar = batas.maxWidth;
        final tinggiKartu = KartuDompet.tinggi(context, lebar);
        return Semantics(
          container: true,
          label:
              'Kartu dompet, ${_indeks + 1} dari $_jumlah. '
              'Total semua dompet ${rupiah(widget.totalSemua, ringkas: true)}',
          // `value` dan `increasedValue`/`decreasedValue` wajib terisi
          // bersama sama begitu aksinya ada, kalau tidak Flutter melempar
          // assertion saat membangun pohon semantik. Nilainya nama dompet
          // tetangga, jadi pembaca layar menyebutkan kartu mana yang akan maju.
          value: _nama(_indeks),
          increasedValue: _indeks < _jumlah - 1 ? _nama(_indeks + 1) : '',
          decreasedValue: _indeks > 0 ? _nama(_indeks - 1) : '',
          // Jalan tanpa gestur geser, untuk pembaca layar dan papan tombol.
          // Daftar lengkapnya juga selalu ada di Dompet & Atur, jadi tidak ada
          // informasi yang hanya bisa dicapai dengan menggeser.
          onIncrease: _indeks < _jumlah - 1 ? () => _ke(_indeks + 1) : null,
          onDecrease: _indeks > 0 ? () => _ke(_indeks - 1) : null,
          onTap: widget.onKetuk,
          child: FocusableActionDetector(
            onShowFocusHighlight: (v) => setState(() => _sorot = v),
            // Panah kiri/kanan mengganti kartu, Enter/Spasi membuka Dompet &
            // Atur. Tanpa ini pengguna papan ketik atau switch access tidak
            // punya cara mengganti kartu selain gestur.
            shortcuts: const {
              SingleActivator(LogicalKeyboardKey.arrowRight): _MajuIntent(),
              SingleActivator(LogicalKeyboardKey.arrowLeft): _MundurIntent(),
            },
            actions: {
              _MajuIntent: CallbackAction<_MajuIntent>(
                onInvoke: (_) => _ke(_indeks + 1),
              ),
              _MundurIntent: CallbackAction<_MundurIntent>(
                onInvoke: (_) => _ke(_indeks - 1),
              ),
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) => widget.onKetuk?.call(),
              ),
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // Aksi semantik bawaan detektor (scrollLeft/scrollRight) dimatikan:
              // jalur aksesibilitasnya sudah dirancang di Semantics di atas, dan
              // dua jalur yang tumpang tindih membingungkan pembaca layar.
              excludeFromSemantics: true,
              onTap: widget.onKetuk,
              onHorizontalDragStart: _mulai,
              onHorizontalDragUpdate: (d) => _jalan(d, lebar),
              onHorizontalDragEnd: (d) => _selesai(d, lebar),
              // Teks kartu dikecualikan: tanpa ini pembaca layar ikut
              // membacakan isi kartu yang tersembunyi di belakang tumpukan.
              // Isi kartu terdepan sudah diwakili `value` di atas.
              child: ExcludeSemantics(
                child: SizedBox(
                  height: tinggiKartu + _intip * _lapis,
                  child: ValueListenableBuilder<double>(
                    valueListenable: _posisi,
                    builder: (_, posisi, _) => Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Tepi tumpukan paling belakang dulu.
                        for (int k = _lapis; k >= 1; k--)
                          _tepi(k, tinggiKartu, posisi),
                        // Lalu kartu, dari belakang ke depan: indeks besar dulu,
                        // supaya kartu yang ditarik keluar lewat di atas kartu
                        // yang menggantikannya.
                        for (int i = _jumlah - 1; i >= 0; i--)
                          if (i - posisi < 1 && i - posisi > -1.15)
                            _kartu(i, lebar, tinggiKartu, posisi),
                        // Cincin fokus di luar kartu terdepan. Lime karena lime
                        // adalah warna aksi interaktif di Penny, dan kontrasnya
                        // tinggi di atas latar forest.
                        if (_sorot)
                          Positioned(
                            top: _intip * _lapis - 4,
                            left: -4,
                            right: -4,
                            height: tinggiKartu + 8,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: AppColors.lime,
                                    width: 2.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Tepi tumpukan ke-[k] (1 = tepat di belakang kartu depan).
  ///
  /// Tepi ini badan tumpukan, bukan kartu dompet tertentu. Jumlahnya
  /// mengikuti sisa kartu di belakang kartu depan: dua selama masih ada dua
  /// atau lebih, lalu satu, lalu habis di kartu terakhir. Saat sisa kartunya
  /// berkurang, tepinya turun perlahan ke balik kartu depan. Itulah penanda
  /// posisi, jadi tidak perlu titik titik indikator.
  Widget _tepi(int k, double tinggiKartu, double posisi) {
    final sisa = (_jumlah - 1 - posisi).clamp(0.0, _lapis.toDouble());
    final tampak = (sisa - (k - 1)).clamp(0.0, 1.0);
    // Tepi kedua sedikit lebih gelap: kedalaman dari warna, bukan bayangan.
    final warna = k == 1
        ? AppColors.sand
        : Color.lerp(AppColors.sand, AppColors.forestPanel, 0.45)!;
    return Positioned(
      top: _intip * (_lapis - k * tampak),
      left: 0,
      right: 0,
      height: tinggiKartu,
      child: Transform.scale(
        scale: 1 - _susutTepi * k,
        alignment: Alignment.topCenter, // tepi atas tetap, intip presisi
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: warna,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }

  Widget _kartu(int i, double lebar, double tinggiKartu, double posisi) {
    final jarak = i - posisi;
    // Kartu berikutnya (0 < jarak < 1) menunggu tepat di bawah kartu depan,
    // sedikit lebih kecil dan gelap, lalu membesar dan terang selagi kartu
    // depan ditarik keluar. Kartu yang keluar (jarak < 0) meluncur ke
    // samping sambil miring dan tidak memudar: memudar di atas kartu baru
    // membuat teks keduanya bertumpuk jadi bayangan.
    final antre = jarak.clamp(0.0, 1.0);
    final keluar = math.min(jarak, 0.0);
    final baris = widget.dompet[i];

    return Positioned(
      top: _intip * _lapis,
      left: 0,
      right: 0,
      height: tinggiKartu,
      child: Transform.translate(
        offset: Offset(keluar * lebar * 1.08, 0),
        child: Transform.rotate(
          angle: keluar * 0.07, // miring sedikit, seperti kartu yang ditarik
          child: Transform.scale(
            scale: 1 - _susutAntre * antre,
            alignment: Alignment.topCenter,
            child: RepaintBoundary(
              child: KartuDompet(
                nama: baris['nama'] as String? ?? '-',
                saldo: (baris['saldo'] as num?)?.toInt() ?? 0,
                totalSemua: widget.totalSemua,
                redup: antre,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MajuIntent extends Intent {
  const _MajuIntent();
}

class _MundurIntent extends Intent {
  const _MundurIntent();
}
