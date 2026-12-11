import 'package:sqflite/sqflite.dart';

import 'penny_database.dart';

/// Satu kategori pengeluaran.
class Kategori {
  final String id, nama, ikon;
  final int urutan;
  final bool bawaan;
  const Kategori({
    required this.id,
    required this.nama,
    required this.ikon,
    required this.urutan,
    required this.bawaan,
  });

  static Kategori dari(Map<String, Object?> m) => Kategori(
    id: m['id'] as String,
    nama: m['nama'] as String,
    ikon: m['ikon'] as String? ?? 'lainnya',
    urutan: (m['urutan'] as num?)?.toInt() ?? 0,
    bawaan: ((m['bawaan'] as num?)?.toInt() ?? 0) == 1,
  );
}

/// Data master yang bisa diatur pengguna: kategori, dompet, dan preset.
///
/// Merchant **tidak** disimpan di sini. Daftarnya dipelajari dari riwayat
/// transaksi, supaya pengguna tidak perlu mendaftarkan apa pun sebelum bisa
/// mencatat.
class MasterRepository {
  MasterRepository._();
  static final instance = MasterRepository._();

  PennyDatabase get _p => PennyDatabase.instance;
  Database get _db => _p.db;

  // ------------------------------------------------------------ kategori ---

  Future<List<Kategori>> kategori() async {
    final r = await _db.query('categories', orderBy: 'urutan, nama');
    return [for (final m in r) Kategori.dari(m)];
  }

  Future<void> tambahKategori(String nama, {String ikon = 'lainnya'}) async {
    final bersih = nama.trim();
    if (bersih.isEmpty) return;
    final maks = await _db.rawQuery('SELECT MAX(urutan) AS m FROM categories');
    await _db.insert('categories', {
      'id': 'cat-${DateTime.now().microsecondsSinceEpoch}',
      'nama': bersih,
      'ikon': ikon,
      'urutan': (((maks.first['m'] as num?)?.toInt()) ?? 0) + 1,
      'bawaan': 0,
    });
    _p.notifyChanged();
  }

  /// Mengganti nama kategori **sekaligus** memindahkan transaksi lama ke nama
  /// baru. Tanpa ini, riwayat akan menunjuk kategori yang sudah tidak ada.
  Future<void> ubahKategori(String id, {String? nama, String? ikon}) async {
    final lama = await _db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (lama.isEmpty) return;
    final namaLama = lama.first['nama'] as String;
    final namaBaru = (nama ?? namaLama).trim();
    if (namaBaru.isEmpty) return;

    await _db.transaction((txn) async {
      await txn.update(
        'categories',
        {'nama': namaBaru, 'ikon': ?ikon},
        where: 'id = ?',
        whereArgs: [id],
      );
      if (namaBaru != namaLama) {
        await txn.update(
          'transactions',
          {'kategori': namaBaru},
          where: 'kategori = ?',
          whereArgs: [namaLama],
        );
        await txn.update(
          'presets',
          {'kategori': namaBaru},
          where: 'kategori = ?',
          whereArgs: [namaLama],
        );
      }
    });
    _p.notifyChanged();
  }

  /// Hapus kategori; transaksi yang memakainya dipindahkan ke [pindahKe]
  /// supaya tidak ada transaksi yatim. Kategori terakhir tidak boleh hilang.
  Future<bool> hapusKategori(String id, {String pindahKe = 'Lainnya'}) async {
    final semua = await kategori();
    if (semua.length <= 1) return false;
    final target = semua.firstWhere(
      (k) => k.id == id,
      orElse: () => semua.first,
    );
    final tujuan = semua.firstWhere(
      (k) => k.id != id && k.nama == pindahKe,
      orElse: () => semua.firstWhere((k) => k.id != id),
    );
    await _db.transaction((txn) async {
      await txn.update(
        'transactions',
        {'kategori': tujuan.nama},
        where: 'kategori = ?',
        whereArgs: [target.nama],
      );
      await txn.update(
        'presets',
        {'kategori': tujuan.nama},
        where: 'kategori = ?',
        whereArgs: [target.nama],
      );
      await txn.delete('categories', where: 'id = ?', whereArgs: [id]);
    });
    _p.notifyChanged();
    return true;
  }

  // -------------------------------------------------------------- dompet ---

  Future<List<Map<String, Object?>>> dompet() =>
      _db.query('accounts', orderBy: 'urutan, nama');

  Future<void> tambahDompet(String nama, String jenis, int saldo) async {
    final bersih = nama.trim();
    if (bersih.isEmpty) return;
    final maks = await _db.rawQuery('SELECT MAX(urutan) AS m FROM accounts');
    await _db.insert('accounts', {
      'id': 'acc-${DateTime.now().microsecondsSinceEpoch}',
      'nama': bersih,
      'jenis': jenis,
      'saldo': saldo,
      'urutan': (((maks.first['m'] as num?)?.toInt()) ?? 0) + 1,
      'utama': 0,
    });
    _p.notifyChanged();
  }

  Future<void> ubahDompet(
    String id, {
    String? nama,
    String? jenis,
    int? saldo,
  }) async {
    await _db.update(
      'accounts',
      {
        if (nama != null && nama.trim().isNotEmpty) 'nama': nama.trim(),
        'jenis': ?jenis,
        'saldo': ?saldo,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    _p.notifyChanged();
  }

  /// Dompet yang masih dipakai transaksi tidak boleh dihapus: saldo dan
  /// riwayatnya akan jadi tidak konsisten. Dompet inti (tujuan metode bayar)
  /// juga tidak, lihat [PennyDatabase.dompetInti].
  Future<bool> hapusDompet(String id) async {
    if (PennyDatabase.dompetInti.contains(id)) return false;
    final dipakai = await _db.rawQuery(
      'SELECT COUNT(*) AS n FROM transactions '
      'WHERE account_id = ? OR account_tujuan_id = ?',
      [id, id],
    );
    if (((dipakai.first['n'] as num?)?.toInt() ?? 0) > 0) return false;
    await _db.delete('accounts', where: 'id = ?', whereArgs: [id]);
    _p.notifyChanged();
    return true;
  }

  // -------------------------------------------------------------- preset ---

  Future<List<Map<String, Object?>>> preset() =>
      _db.query('presets', orderBy: 'urutan, label');

  Future<void> simpanPreset({
    String? id,
    required String label,
    required int nominal,
    required String kategori,
    required String metode,
    required bool want,
    String merchant = '',
  }) async {
    final bersih = label.trim();
    if (bersih.isEmpty || nominal <= 0) return;
    final data = {
      'label': bersih,
      'nominal': nominal,
      'kategori': kategori,
      'metode': metode,
      'is_want': want ? 1 : 0,
      'merchant': merchant.trim(),
    };
    if (id == null) {
      final maks = await _db.rawQuery('SELECT MAX(urutan) AS m FROM presets');
      await _db.insert('presets', {
        'id': 'pre-${DateTime.now().microsecondsSinceEpoch}',
        ...data,
        'urutan': (((maks.first['m'] as num?)?.toInt()) ?? 0) + 1,
      });
    } else {
      await _db.update('presets', data, where: 'id = ?', whereArgs: [id]);
    }
    _p.notifyChanged();
  }

  Future<void> hapusPreset(String id) async {
    await _db.delete('presets', where: 'id = ?', whereArgs: [id]);
    _p.notifyChanged();
  }

  // ------------------------------------------------------------ merchant ---

  /// Saran merchant dari riwayat, dikelompokkan **tanpa membedakan huruf
  /// besar/kecil** supaya "kopi kenangan" dan "Kopi Kenangan" tidak terhitung
  /// dua merchant berbeda. Ejaan yang ditampilkan diambil dari catatan
  /// terbaru, dan urutannya: paling sering dulu, lalu paling baru.
  Future<List<({String nama, int jumlah})>> saranMerchant({
    String query = '',
    int batas = 8,
  }) async {
    final q = query.trim().toLowerCase();
    final r = await _db.rawQuery('''
      SELECT merchant, COUNT(*) AS n, MAX(created_at) AS terakhir
      FROM transactions
      WHERE TRIM(merchant) <> ''
      GROUP BY LOWER(TRIM(merchant))
      ORDER BY n DESC, terakhir DESC
    ''');
    final hasil = <({String nama, int jumlah})>[];
    for (final m in r) {
      final nama = (m['merchant'] as String? ?? '').trim();
      if (nama.isEmpty) continue;
      if (q.isNotEmpty && !nama.toLowerCase().contains(q)) continue;
      hasil.add((nama: nama, jumlah: (m['n'] as num?)?.toInt() ?? 0));
      if (hasil.length >= batas) break;
    }
    return hasil;
  }

  /// Samakan ejaan seluruh riwayat sebuah merchant, mis. menggabungkan
  /// "kopi kenangan" ke "Kopi Kenangan".
  Future<int> samakanMerchant(String dariMirip, String menjadi) async {
    final n = await _db.rawUpdate(
      'UPDATE transactions SET merchant = ? WHERE LOWER(TRIM(merchant)) = ?',
      [menjadi.trim(), dariMirip.trim().toLowerCase()],
    );
    if (n > 0) _p.notifyChanged();
    return n;
  }
}
