import 'package:sqflite/sqflite.dart';

import '../storage/penny_database.dart';

/// Suasana Penny mengikuti persentase pemakaian jatah harian.
enum MoodState { chill, alert, panic, broken }

extension MoodStateInfo on MoodState {
  /// Ambang sesuai spesifikasi: 0-50, 51-85, 86-100, >100.
  static MoodState dariPersen(double persen) {
    if (persen > 100) return MoodState.broken;
    if (persen > 85) return MoodState.panic;
    if (persen > 50) return MoodState.alert;
    return MoodState.chill;
  }

  String get kode => name;

  String get judul => switch (this) {
    MoodState.chill => 'Masih aman',
    MoodState.alert => 'Mulai boros',
    MoodState.panic => 'Hampir habis',
    MoodState.broken => 'Jatah kelewat',
  };

  /// Microcopy singkat, tanpa menggurui.
  String get pesan => switch (this) {
    MoodState.chill => 'Pengeluaran hari ini masih di bawah setengah jatah.',
    MoodState.alert => 'Separuh jatah hari ini sudah terpakai.',
    MoodState.panic =>
      'Sisa jatah tinggal sedikit. Tahan dulu yang bisa ditunda.',
    MoodState.broken => 'Hari ini lewat jatah. Besok otomatis menyesuaikan.',
  };
}

/// Ringkasan harian yang dipakai Dashboard dan widget iOS.
class RingkasanHarian {
  final int jatahHarian; // rupiah, hasil bagi sisa anggaran / sisa hari
  final int terpakaiHariIni;
  final int sisaHariIni;
  final int sisaAnggaranBulan;
  final int targetAnggaran;
  final int sisaHariSiklus; // termasuk hari ini
  final double persenTerpakai;
  final MoodState mood;

  const RingkasanHarian({
    required this.jatahHarian,
    required this.terpakaiHariIni,
    required this.sisaHariIni,
    required this.sisaAnggaranBulan,
    required this.targetAnggaran,
    required this.sisaHariSiklus,
    required this.persenTerpakai,
    required this.mood,
  });
}

/// Rekap lengkap pengeluaran untuk satu bulan kalender, termasuk rincian
/// per hari agar pengguna langsung melihat total bulan sekaligus harian.
class RekapBulan {
  final DateTime bulan;
  final int totalKeluar;
  final int totalMasuk;
  final int jumlahTransaksi;
  final int rataRataHarian;
  final ({int jumlah, int nominal}) qris;
  final ({int kebutuhan, int keinginan}) nw;
  final List<({String kategori, int total})> kategori;
  final List<({DateTime tanggal, int total, int jumlah})> rincianHarian;
  final List<int> harian14;

  const RekapBulan({
    required this.bulan,
    required this.totalKeluar,
    required this.totalMasuk,
    required this.jumlahTransaksi,
    required this.rataRataHarian,
    required this.qris,
    required this.nw,
    required this.kategori,
    required this.rincianHarian,
    required this.harian14,
  });
}

/// Perhitungan anggaran Penny. Semua angka diambil dari SQLite lokal.
class PennyEngine {
  PennyEngine._();
  static final instance = PennyEngine._();

  Database get _db => PennyDatabase.instance.db;

  static int _int(Object? v) => (v as num?)?.round() ?? 0;

  /// Awal siklus berjalan berdasarkan [tanggalMulai] (mis. tanggal gajian).
  /// Kalau hari ini belum melewati tanggal itu, siklus dimulai bulan lalu.
  static DateTime awalSiklus(DateTime kini, int tanggalMulai) {
    final t = tanggalMulai.clamp(1, 28);
    return kini.day >= t
        ? DateTime(kini.year, kini.month, t)
        : DateTime(kini.year, kini.month - 1, t);
  }

  static DateTime akhirSiklus(DateTime awal) =>
      DateTime(awal.year, awal.month + 1, awal.day);

  Future<Map<String, Object?>?> _siklusAktif() async {
    final r = await _db.query(
      'budget_cycles',
      where: 'aktif = 1',
      orderBy: 'mulai_pada DESC',
      limit: 1,
    );
    return r.isEmpty ? null : r.first;
  }

  Future<int> _totalPengeluaran(DateTime dari, DateTime sampai) async {
    final r = await _db.rawQuery(
      "SELECT COALESCE(SUM(nominal),0) AS t FROM transactions "
      "WHERE tipe = 'expense' AND created_at >= ? AND created_at < ?",
      [dari.toIso8601String(), sampai.toIso8601String()],
    );
    return _int(r.first['t']);
  }

  /// Bulatkan jatah ke ribuan **ke bawah** supaya angkanya mudah dibaca dan
  /// tidak pernah menjanjikan lebih dari yang tersedia. Nilai di bawah seribu
  /// dibiarkan apa adanya; membulatkannya akan menghasilkan Rp 0 yang
  /// menyesatkan.
  static int bulatkanKeBawah(int nilai) =>
      nilai < 1000 ? nilai : (nilai ~/ 1000) * 1000;

  /// Inti fitur: **Jatah Aman Hari Ini**.
  ///
  /// `(sisa anggaran siklus) / (sisa hari termasuk hari ini)`. Pembagi tidak
  /// pernah nol, dan jatah tidak pernah negatif supaya UI tetap masuk akal
  /// ketika anggaran sudah terlampaui.
  Future<RingkasanHarian> ringkasanHariIni([DateTime? sekarang]) async {
    final kini = sekarang ?? DateTime.now();
    final siklus = await _siklusAktif();
    final target = _int(siklus?['target']);
    final tanggalMulai = _int(siklus?['tanggal_mulai']) == 0
        ? 1
        : _int(siklus?['tanggal_mulai']);

    final awal = awalSiklus(kini, tanggalMulai);
    final akhir = akhirSiklus(awal);

    final terpakaiSiklus = await _totalPengeluaran(awal, akhir);
    final awalHari = DateTime(kini.year, kini.month, kini.day);
    final terpakaiHariIni = await _totalPengeluaran(
      awalHari,
      awalHari.add(const Duration(days: 1)),
    );

    final sisaAnggaran = target - terpakaiSiklus;
    // Sisa hari dihitung dari awal hari ini supaya hasilnya bulat & stabil.
    final sisaHari = akhir.difference(awalHari).inDays.clamp(1, 366);

    // Anggaran sisa sudah termasuk pengeluaran hari ini, jadi jatah hari ini
    // dihitung dari sisa sebelum belanja hari ini.
    final sisaSebelumHariIni = sisaAnggaran + terpakaiHariIni;
    final jatahTepat = sisaSebelumHariIni <= 0
        ? 0
        : (sisaSebelumHariIni / sisaHari).floor();
    final jatah = bulatkanKeBawah(jatahTepat);

    final sisaHariIni = jatah - terpakaiHariIni;
    final persen = jatah <= 0
        ? (terpakaiHariIni > 0 ? 101.0 : 0.0)
        : terpakaiHariIni / jatah * 100;

    return RingkasanHarian(
      jatahHarian: jatah,
      terpakaiHariIni: terpakaiHariIni,
      sisaHariIni: sisaHariIni,
      sisaAnggaranBulan: sisaAnggaran,
      targetAnggaran: target,
      sisaHariSiklus: sisaHari,
      persenTerpakai: persen,
      mood: MoodStateInfo.dariPersen(persen),
    );
  }

  /// Total pengeluaran 7 hari terakhir (indeks 0 = 6 hari lalu, 6 = hari ini).
  Future<List<({DateTime hari, int total})>> tren7Hari([
    DateTime? sekarang,
  ]) async {
    final kini = sekarang ?? DateTime.now();
    final hasil = <({DateTime hari, int total})>[];
    for (var i = 6; i >= 0; i--) {
      final h = DateTime(
        kini.year,
        kini.month,
        kini.day,
      ).subtract(Duration(days: i));
      hasil.add((
        hari: h,
        total: await _totalPengeluaran(h, h.add(const Duration(days: 1))),
      ));
    }
    return hasil;
  }

  /// Jumlah dan nominal transaksi QRIS dalam siklus berjalan.
  Future<({int jumlah, int nominal})> qrisSiklus([DateTime? sekarang]) async {
    final kini = sekarang ?? DateTime.now();
    final siklus = await _siklusAktif();
    final awal = awalSiklus(kini, _int(siklus?['tanggal_mulai']).clamp(1, 28));
    final r = await _db.rawQuery(
      "SELECT COUNT(*) AS n, COALESCE(SUM(nominal),0) AS t FROM transactions "
      "WHERE tipe = 'expense' AND metode = 'qris' AND created_at >= ? AND created_at < ?",
      [awal.toIso8601String(), akhirSiklus(awal).toIso8601String()],
    );
    return (jumlah: _int(r.first['n']), nominal: _int(r.first['t']));
  }

  /// Banyaknya transaksi (pengeluaran dan pemasukan) dalam siklus berjalan.
  /// Dipakai baris ringkasan di bawah judul Analitik.
  Future<int> jumlahTransaksiSiklus([DateTime? sekarang]) async {
    final kini = sekarang ?? DateTime.now();
    final siklus = await _siklusAktif();
    final awal = awalSiklus(kini, _int(siklus?['tanggal_mulai']).clamp(1, 28));
    final r = await _db.rawQuery(
      'SELECT COUNT(*) AS n FROM transactions '
      'WHERE created_at >= ? AND created_at < ?',
      [awal.toIso8601String(), akhirSiklus(awal).toIso8601String()],
    );
    return _int(r.first['n']);
  }

  /// Rata-rata pengeluaran harian sejak awal siklus (hari berjalan dihitung).
  Future<int> rataRataHarian([DateTime? sekarang]) async {
    final kini = sekarang ?? DateTime.now();
    final siklus = await _siklusAktif();
    final awal = awalSiklus(kini, _int(siklus?['tanggal_mulai']).clamp(1, 28));
    final total = await _totalPengeluaran(awal, akhirSiklus(awal));
    final hariBerjalan =
        DateTime(kini.year, kini.month, kini.day).difference(awal).inDays + 1;
    return hariBerjalan <= 0 ? 0 : (total / hariBerjalan).round();
  }

  /// Total pengeluaran per hari untuk [hari] hari terakhir, hari ini paling
  /// akhir. Hari tanpa transaksi bernilai 0. Dipakai grafik batang Analitik
  /// (7 hari terakhir dibanding 7 hari sebelumnya).
  Future<List<int>> pengeluaranHarian({
    int hari = 14,
    DateTime? sekarang,
  }) async {
    final kini = sekarang ?? DateTime.now();
    final akhir = DateTime(kini.year, kini.month, kini.day + 1);
    final awal = DateTime(kini.year, kini.month, kini.day - (hari - 1));
    final r = await _db.rawQuery(
      "SELECT substr(created_at, 1, 10) AS h, SUM(nominal) AS t FROM transactions "
      "WHERE tipe = 'expense' AND created_at >= ? AND created_at < ? GROUP BY h",
      [awal.toIso8601String(), akhir.toIso8601String()],
    );
    final perHari = {for (final b in r) b['h'] as String: _int(b['t'])};
    return [
      for (var i = 0; i < hari; i++)
        perHari[DateTime(
              awal.year,
              awal.month,
              awal.day + i,
            ).toIso8601String().substring(0, 10)] ??
            0,
    ];
  }

  /// Distribusi pengeluaran per kategori dalam siklus berjalan.
  Future<List<({String kategori, int total})>> perKategori([
    DateTime? sekarang,
  ]) async {
    final kini = sekarang ?? DateTime.now();
    final siklus = await _siklusAktif();
    final awal = awalSiklus(kini, _int(siklus?['tanggal_mulai']).clamp(1, 28));
    final r = await _db.rawQuery(
      "SELECT kategori, SUM(nominal) AS t FROM transactions "
      "WHERE tipe = 'expense' AND created_at >= ? AND created_at < ? "
      "GROUP BY kategori ORDER BY t DESC",
      [awal.toIso8601String(), akhirSiklus(awal).toIso8601String()],
    );
    return [
      for (final b in r)
        (kategori: b['kategori'] as String, total: _int(b['t'])),
    ];
  }

  /// Rasio Kebutuhan vs Keinginan dalam siklus berjalan.
  Future<({int kebutuhan, int keinginan})> needsVsWants([
    DateTime? sekarang,
  ]) async {
    final kini = sekarang ?? DateTime.now();
    final siklus = await _siklusAktif();
    final awal = awalSiklus(kini, _int(siklus?['tanggal_mulai']).clamp(1, 28));
    final r = await _db.rawQuery(
      "SELECT is_want, COALESCE(SUM(nominal),0) AS t FROM transactions "
      "WHERE tipe = 'expense' AND created_at >= ? AND created_at < ? GROUP BY is_want",
      [awal.toIso8601String(), akhirSiklus(awal).toIso8601String()],
    );
    var butuh = 0, ingin = 0;
    for (final b in r) {
      if (_int(b['is_want']) == 1) {
        ingin = _int(b['t']);
      } else {
        butuh = _int(b['t']);
      }
    }
    return (kebutuhan: butuh, keinginan: ingin);
  }

  /// Rekap lengkap untuk satu bulan kalender [bulan]: total keluar/masuk,
  /// rata-rata harian, QRIS, kebutuhan vs keinginan, kategori, rincian per
  /// hari (hanya hari yang ada pengeluaran, terbaru dulu), serta 14 hari
  /// terakhir untuk grafik batang.
  Future<RekapBulan> rekapBulan(DateTime bulan, {DateTime? sekarang}) async {
    final kini = sekarang ?? DateTime.now();
    final awal = DateTime(bulan.year, bulan.month, 1);
    final akhir = DateTime(bulan.year, bulan.month + 1, 1);
    final aIso = awal.toIso8601String();
    final bIso = akhir.toIso8601String();

    final ringkas = (await _db.rawQuery(
      "SELECT "
      "COALESCE(SUM(CASE WHEN tipe = 'expense' THEN nominal ELSE 0 END), 0) AS keluar, "
      "COALESCE(SUM(CASE WHEN tipe = 'income' THEN nominal ELSE 0 END), 0) AS masuk, "
      "COUNT(*) AS n "
      "FROM transactions WHERE created_at >= ? AND created_at < ?",
      [aIso, bIso],
    )).first;

    final qrisRow = (await _db.rawQuery(
      "SELECT COUNT(*) AS n, COALESCE(SUM(nominal), 0) AS t FROM transactions "
      "WHERE tipe = 'expense' AND metode = 'qris' AND created_at >= ? AND created_at < ?",
      [aIso, bIso],
    )).first;

    final nwRows = await _db.rawQuery(
      "SELECT is_want, COALESCE(SUM(nominal), 0) AS t FROM transactions "
      "WHERE tipe = 'expense' AND created_at >= ? AND created_at < ? GROUP BY is_want",
      [aIso, bIso],
    );
    var butuh = 0, ingin = 0;
    for (final b in nwRows) {
      if (_int(b['is_want']) == 1) {
        ingin = _int(b['t']);
      } else {
        butuh = _int(b['t']);
      }
    }

    final katRows = await _db.rawQuery(
      "SELECT kategori, SUM(nominal) AS t FROM transactions "
      "WHERE tipe = 'expense' AND created_at >= ? AND created_at < ? "
      "GROUP BY kategori ORDER BY t DESC",
      [aIso, bIso],
    );

    final hariRows = await _db.rawQuery(
      "SELECT substr(created_at, 1, 10) AS h, SUM(nominal) AS t, COUNT(*) AS n "
      "FROM transactions "
      "WHERE tipe = 'expense' AND created_at >= ? AND created_at < ? "
      "GROUP BY h ORDER BY h DESC",
      [aIso, bIso],
    );

    final totalKeluar = _int(ringkas['keluar']);
    final bulanSama = bulan.year == kini.year && bulan.month == kini.month;
    final jumlahHariBulan = akhir.difference(awal).inDays;
    final pembagiHari = bulanSama ? kini.day : jumlahHariBulan;
    final rata = pembagiHari <= 0 ? 0 : (totalKeluar / pembagiHari).round();

    final patokanGrafik = bulanSama
        ? kini
        : akhir.subtract(const Duration(days: 1));

    return RekapBulan(
      bulan: awal,
      totalKeluar: totalKeluar,
      totalMasuk: _int(ringkas['masuk']),
      jumlahTransaksi: _int(ringkas['n']),
      rataRataHarian: rata,
      qris: (jumlah: _int(qrisRow['n']), nominal: _int(qrisRow['t'])),
      nw: (kebutuhan: butuh, keinginan: ingin),
      kategori: [
        for (final b in katRows)
          (kategori: b['kategori'] as String, total: _int(b['t'])),
      ],
      rincianHarian: [
        for (final b in hariRows)
          (
            tanggal: DateTime.parse(b['h'] as String),
            total: _int(b['t']),
            jumlah: _int(b['n']),
          ),
      ],
      harian14: await pengeluaranHarian(hari: 14, sekarang: patokanGrafik),
    );
  }
}
