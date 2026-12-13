import 'package:sqflite/sqflite.dart';

import 'penny_database.dart';

/// Ringkasan pemasukan dan pengeluaran untuk satu bulan kalender.
class RingkasanBulan {
  final int keluar;
  final int masuk;
  final int jumlahTransaksi;
  final int hariAktif;

  const RingkasanBulan({
    required this.keluar,
    required this.masuk,
    required this.jumlahTransaksi,
    required this.hariAktif,
  });
}

/// Satu halaman hasil [TransaksiRepository.halaman].
class HalamanTransaksi {
  final List<Map<String, Object?>> baris;

  /// Masih ada baris lebih lama setelah halaman ini.
  final bool masihAda;

  const HalamanTransaksi(this.baris, {required this.masihAda});

  /// Kursor untuk halaman berikutnya: baris terakhir halaman ini.
  Map<String, Object?>? get kursor => baris.isEmpty ? null : baris.last;
}

/// Pembacaan daftar transaksi per halaman.
///
/// **Kenapa keyset, bukan OFFSET:** OFFSET memaksa SQLite melewati semua baris
/// sebelumnya, makin lambat di halaman jauh, dan bisa melompati atau
/// mengulang baris bila ada transaksi baru masuk selagi menggulir. Keyset
/// melanjutkan dari `(created_at, id)` baris terakhir lewat indeks
/// `idx_tx_waktu`, jadi setiap halaman sama cepatnya.
///
/// Cari dan saring dikerjakan di SQL, bukan di Dart, supaya hasil yang cocok
/// di transaksi lama tetap ketemu (versi lama memuat 400 baris lalu menyaring
/// di memori, sehingga transaksi ke-401 tidak pernah tampil).
class TransaksiRepository {
  TransaksiRepository._();
  static final instance = TransaksiRepository._();

  /// Ukuran halaman bawaan: cukup untuk mengisi layar dua kali.
  static const int ukuranHalaman = 40;

  Database get _db => PennyDatabase.instance.db;

  Future<HalamanTransaksi> halaman({
    String cari = '',
    String? kategori,
    bool hanyaQris = false,
    DateTime? bulan,
    Map<String, Object?>? setelah,
    int batas = ukuranHalaman,
  }) async {
    final syarat = <String>[];
    final arg = <Object?>[];

    if (bulan != null) {
      final awal = DateTime(bulan.year, bulan.month, 1);
      final akhir = DateTime(bulan.year, bulan.month + 1, 1);
      syarat.add('created_at >= ? AND created_at < ?');
      arg.addAll([awal.toIso8601String(), akhir.toIso8601String()]);
    }
    final q = cari.trim().toLowerCase();
    if (q.isNotEmpty) {
      // LIKE dengan ESCAPE supaya % dan _ yang diketik user dicari apa adanya.
      final pola =
          '%${q.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_')}%';
      syarat.add(
        "(lower(COALESCE(merchant,'')) LIKE ? ESCAPE '\\' "
        "OR lower(kategori) LIKE ? ESCAPE '\\' "
        "OR lower(COALESCE(catatan,'')) LIKE ? ESCAPE '\\')",
      );
      arg.addAll([pola, pola, pola]);
    }
    if (kategori != null) {
      syarat.add('kategori = ?');
      arg.add(kategori);
    }
    if (hanyaQris) syarat.add("metode = 'qris'");
    if (setelah != null) {
      syarat.add('(created_at < ? OR (created_at = ? AND id < ?))');
      final w = setelah['created_at'];
      arg.addAll([w, w, setelah['id']]);
    }

    // Ambil satu baris lebih untuk tahu masih ada halaman berikutnya tanpa
    // query COUNT terpisah.
    final r = await _db.query(
      'transactions',
      where: syarat.isEmpty ? null : syarat.join(' AND '),
      whereArgs: arg.isEmpty ? null : arg,
      orderBy: 'created_at DESC, id DESC',
      limit: batas + 1,
    );
    final ada = r.length > batas;
    return HalamanTransaksi(ada ? r.sublist(0, batas) : r, masihAda: ada);
  }

  /// Total pengeluaran, pemasukan, jumlah transaksi, dan banyaknya hari aktif
  /// dalam satu bulan kalender [bulan]. Satu query SQL memakai indeks waktu.
  Future<RingkasanBulan> ringkasanBulan(DateTime bulan) async {
    final awal = DateTime(bulan.year, bulan.month, 1);
    final akhir = DateTime(bulan.year, bulan.month + 1, 1);
    final r = await _db.rawQuery(
      "SELECT "
      "COALESCE(SUM(CASE WHEN tipe = 'expense' THEN nominal ELSE 0 END), 0) AS keluar, "
      "COALESCE(SUM(CASE WHEN tipe = 'income' THEN nominal ELSE 0 END), 0) AS masuk, "
      "COUNT(*) AS n, "
      "COUNT(DISTINCT CASE WHEN tipe = 'expense' THEN substr(created_at, 1, 10) END) AS hari "
      "FROM transactions WHERE created_at >= ? AND created_at < ?",
      [awal.toIso8601String(), akhir.toIso8601String()],
    );
    final b = r.first;
    return RingkasanBulan(
      keluar: (b['keluar'] as num?)?.toInt() ?? 0,
      masuk: (b['masuk'] as num?)?.toInt() ?? 0,
      jumlahTransaksi: (b['n'] as num?)?.toInt() ?? 0,
      hariAktif: (b['hari'] as num?)?.toInt() ?? 0,
    );
  }
}
