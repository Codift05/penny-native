import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Penyimpanan SQLite lokal Penny: pengguna tunggal, 100% offline.
///
/// Tidak ada akun, login, perusahaan, atau peran. Tiga tabel saja:
/// [accounts] (dompet/rekening), [budget_cycles] (anggaran per siklus), dan
/// [transactions] (catatan pemasukan/pengeluaran/transfer).
class PennyDatabase {
  PennyDatabase._();
  static final instance = PennyDatabase._();

  static const int schemaVersion = 4;
  static const String dbFileName = 'penny_local.db';
  static const String backupSchemaId = 'penny-local-v3';

  /// Cadangan yang masih bisa dipulihkan. v2 belum punya `presets.merchant`;
  /// barisnya tetap masuk karena kolom itu punya nilai bawaan ''.
  static const Set<String> backupDiterima = {'penny-local-v2', backupSchemaId};

  Database? _db;

  /// Naik setiap kali data berubah, supaya layar menyegarkan diri sendiri.
  final ValueNotifier<int> changeTick = ValueNotifier<int>(0);

  bool get isReady => _db != null;

  Database get db {
    final d = _db;
    if (d == null) {
      throw StateError(
        'PennyDatabase belum diinisialisasi. Panggil init() dulu.',
      );
    }
    return d;
  }

  void notifyChanged() => changeTick.value++;

  /// [pathOverride], [factoryOverride], dan [seedContoh] dipakai pengujian
  /// (`sqflite_common_ffi`). Bawaan aplikasi produksi: `seedContoh = false`
  /// (saldo Rp 0, anggaran Rp 0, 0 transaksi).
  Future<void> init({
    String? pathOverride,
    DatabaseFactory? factoryOverride,
    bool seedContoh = false,
  }) async {
    if (_db != null) return;
    if (kIsWeb) {
      throw UnsupportedError(
        'Penny menyimpan data di SQLite perangkat; target web belum didukung.',
      );
    }
    if (factoryOverride != null) databaseFactory = factoryOverride;

    final dbPath = pathOverride ?? p.join(await getDatabasesPath(), dbFileName);
    _db = await openDatabase(
      dbPath,
      version: schemaVersion,
      onCreate: (db, _) async => _createSchema(db),
      onUpgrade: _migrasi,
    );
    await _seedIfEmpty(contoh: seedContoh);
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        nama TEXT NOT NULL,
        jenis TEXT NOT NULL,            -- bank | ewallet | tunai
        saldo INTEGER NOT NULL DEFAULT 0,
        urutan INTEGER NOT NULL DEFAULT 0,
        utama INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE budget_cycles (
        id TEXT PRIMARY KEY,
        target INTEGER NOT NULL,        -- anggaran satu siklus, rupiah penuh
        tanggal_mulai INTEGER NOT NULL, -- 1..28, mis. tanggal gajian
        mulai_pada TEXT NOT NULL,       -- ISO-8601 awal siklus berjalan
        aktif INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        nominal INTEGER NOT NULL,       -- rupiah penuh, selalu positif
        tipe TEXT NOT NULL,             -- expense | income | transfer
        kategori TEXT NOT NULL,
        metode TEXT NOT NULL,           -- qris | transfer | ewallet | tunai
        account_id TEXT,
        account_tujuan_id TEXT,         -- khusus transfer
        is_want INTEGER NOT NULL DEFAULT 0, -- 0 kebutuhan, 1 keinginan
        catatan TEXT NOT NULL DEFAULT '',
        merchant TEXT NOT NULL DEFAULT '',
        lampiran TEXT,                  -- path struk di perangkat
        sumber TEXT NOT NULL DEFAULT 'manual', -- manual | notifikasi | ocr
        created_at TEXT NOT NULL        -- ISO-8601
      )
    ''');

    await db.execute('''
      CREATE TABLE presets (
        id TEXT PRIMARY KEY,
        label TEXT NOT NULL,
        nominal INTEGER NOT NULL,
        kategori TEXT NOT NULL,
        metode TEXT NOT NULL,
        is_want INTEGER NOT NULL DEFAULT 0,
        urutan INTEGER NOT NULL DEFAULT 0,
        merchant TEXT NOT NULL DEFAULT ''
      )
    ''');

    await _buatTabelKategori(db);
    await db.execute(
      'CREATE TABLE app_meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
    await db.execute('CREATE INDEX idx_tx_waktu ON transactions(created_at)');
    await db.execute('CREATE INDEX idx_tx_tipe ON transactions(tipe)');
    await _buatIndeksV4(db);
  }

  /// Kategori kini data master di basis data, bukan daftar tetap di kode,
  /// supaya pengguna bisa menyesuaikannya dengan pola belanjanya sendiri.
  static Future<void> _buatTabelKategori(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        nama TEXT NOT NULL,
        ikon TEXT NOT NULL DEFAULT 'lainnya',
        urutan INTEGER NOT NULL DEFAULT 0,
        bawaan INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  /// Enam kategori awal. `bawaan = 1` hanya menandai asalnya; semuanya tetap
  /// boleh diubah atau dihapus oleh pengguna.
  static const kategoriAwal = <(String, String, String)>[
    ('cat-makan', 'Makanan & Minuman', 'makan'),
    ('cat-kopi', 'Kopi & Jajan', 'kopi'),
    ('cat-transport', 'Transportasi', 'transport'),
    ('cat-belanja', 'Belanja', 'belanja'),
    ('cat-tagihan', 'Tagihan', 'tagihan'),
    ('cat-lainnya', 'Lainnya', 'lainnya'),
  ];

  static Future<void> _isiKategoriAwal(DatabaseExecutor db) async {
    for (var i = 0; i < kategoriAwal.length; i++) {
      final k = kategoriAwal[i];
      await db.insert('categories', {
        'id': k.$1,
        'nama': k.$2,
        'ikon': k.$3,
        'urutan': i,
        'bawaan': 1,
      });
    }
  }

  /// Indeks v4 untuk daftar Transaksi per halaman: urutan (created_at, id)
  /// cocok persis dengan kursor keyset, jadi tidak ada pengurutan sementara;
  /// kategori dan metode untuk saringan.
  static Future<void> _buatIndeksV4(DatabaseExecutor db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tx_waktu_id ON transactions(created_at, id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tx_kategori ON transactions(kategori, created_at)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tx_metode ON transactions(metode, created_at)',
    );
  }

  /// v1 -> v2: kategori dipindahkan dari kode ke basis data.
  static Future<void> _migrasi(Database db, int dari, int ke) async {
    if (dari < 2) {
      await _buatTabelKategori(db);
      await _isiKategoriAwal(db);
      // Kategori yang terlanjur dipakai transaksi tapi tidak ada di daftar
      // awal tetap diselamatkan supaya tidak ada transaksi yatim.
      final tambahan = await db.rawQuery(
        'SELECT DISTINCT kategori FROM transactions '
        'WHERE kategori NOT IN (SELECT nama FROM categories)',
      );
      var urut = kategoriAwal.length;
      for (final t in tambahan) {
        final nama = t['kategori'] as String? ?? '';
        if (nama.isEmpty) continue;
        await db.insert('categories', {
          'id': 'cat-${nama.hashCode.toUnsigned(32)}',
          'nama': nama,
          'ikon': 'lainnya',
          'urutan': urut++,
          'bawaan': 0,
        });
      }
    }
    if (dari < 3) {
      // Merchant pilihan user untuk preset, dipakai menampilkan logonya.
      // Kosong = belum dipilih, tampil ikon kategori.
      await db.execute(
        "ALTER TABLE presets ADD COLUMN merchant TEXT NOT NULL DEFAULT ''",
      );
    }
    if (dari < 4) await _buatIndeksV4(db);
  }

  // --------------------------------------------------------- transaksi ---

  /// Dompet bawaan untuk tiap metode bayar. Dipakai bila UI tidak menentukan
  /// akun secara eksplisit.
  /// Dompet yang dituju [akunUntuk]. Tidak boleh dihapus: setiap transaksi
  /// baru menggeser saldonya, jadi kalau hilang saldonya ikut hilang diam-diam.
  static const dompetInti = {
    'acc-bank',
    'acc-qris',
    'acc-ewallet',
    'acc-tunai',
  };

  static String akunUntuk(String metode) => switch (metode) {
    'transfer' => 'acc-bank',
    'ewallet' => 'acc-ewallet',
    'tunai' => 'acc-tunai',
    _ => 'acc-qris',
  };

  /// Seberapa besar saldo sebuah akun berubah oleh transaksi [t].
  /// Pengeluaran mengurangi, pemasukan menambah, transfer memindahkan.
  static int _dampak(Map<String, Object?> t, String akunId) {
    final nominal = (t['nominal'] as num?)?.toInt() ?? 0;
    final tipe = t['tipe'] as String? ?? 'expense';
    final asal = t['account_id'] as String?;
    final tujuan = t['account_tujuan_id'] as String?;
    var delta = 0;
    if (tipe == 'transfer') {
      if (asal == akunId) delta -= nominal;
      if (tujuan == akunId) delta += nominal;
      return delta;
    }
    if (asal != akunId) return 0;
    return tipe == 'income' ? nominal : -nominal;
  }

  Future<void> _geserSaldo(
    Transaction txn,
    Map<String, Object?> t, {
    required bool balik,
  }) async {
    final akun = <String?>{
      t['account_id'] as String?,
      t['account_tujuan_id'] as String?,
    };
    for (final id in akun) {
      if (id == null || id.isEmpty) continue;
      final delta = _dampak(t, id) * (balik ? -1 : 1);
      if (delta == 0) continue;
      await txn.rawUpdate(
        'UPDATE accounts SET saldo = saldo + ? WHERE id = ?',
        [delta, id],
      );
    }
  }

  /// Simpan transaksi **dan** sesuaikan saldo dompet dalam satu transaksi
  /// database, supaya keduanya tidak pernah berbeda.
  Future<void> catatTransaksi(Map<String, Object?> t) async {
    await db.transaction((txn) async {
      await txn.insert('transactions', t);
      await _geserSaldo(txn, t, balik: false);
    });
    notifyChanged();
  }

  /// Hapus transaksi dan kembalikan saldo seperti sebelum transaksi itu ada.
  Future<void> hapusTransaksi(String id) async {
    await db.transaction((txn) async {
      final r = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (r.isEmpty) return;
      await _geserSaldo(txn, r.first, balik: true);
      await txn.delete('transactions', where: 'id = ?', whereArgs: [id]);
    });
    notifyChanged();
  }

  /// Ubah transaksi: batalkan dampak lama, lalu terapkan yang baru.
  Future<void> ubahTransaksi(String id, Map<String, Object?> baru) async {
    await db.transaction((txn) async {
      final r = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (r.isEmpty) return;
      await _geserSaldo(txn, r.first, balik: true);
      await txn.update('transactions', baru, where: 'id = ?', whereArgs: [id]);
      await _geserSaldo(txn, {...r.first, ...baru}, balik: false);
    });
    notifyChanged();
  }

  // ---------------------------------------------------------------- seed ---

  /// Inisialisasi data awal sekali saja (ditandai di `app_meta`).
  ///
  /// Bawaan rilis produksi ([contoh] = false): 4 dompet inti dimulai dari
  /// **saldo Rp 0**, target anggaran **Rp 0**, dan **0 transaksi** — hanya
  /// 6 kategori bawaan dan 4 preset pintasan. Pengujian memakai `contoh: true`
  /// lewat `test/_bantu.dart`.
  Future<void> _seedIfEmpty({bool contoh = false}) async {
    final sudah = await db.query(
      'app_meta',
      where: 'key = ?',
      whereArgs: ['seeded'],
    );
    if (sudah.isNotEmpty) return;

    final now = DateTime.now();
    final batch = db.batch();

    for (final a in [
      ('acc-bank', 'Rekening Utama', 'bank', contoh ? 4850000 : 0, 0, 1),
      ('acc-qris', 'Dompet QRIS', 'ewallet', contoh ? 320000 : 0, 1, 0),
      ('acc-ewallet', 'E-Wallet', 'ewallet', contoh ? 185000 : 0, 2, 0),
      ('acc-tunai', 'Tunai', 'tunai', contoh ? 95000 : 0, 3, 0),
    ]) {
      batch.insert('accounts', {
        'id': a.$1,
        'nama': a.$2,
        'jenis': a.$3,
        'saldo': a.$4,
        'urutan': a.$5,
        'utama': a.$6,
      });
    }

    batch.insert('budget_cycles', {
      'id': 'cycle-aktif',
      'target': contoh ? 3000000 : 0,
      'tanggal_mulai': 1,
      'mulai_pada': DateTime(now.year, now.month, 1).toIso8601String(),
      'aktif': 1,
    });

    for (final pr in const [
      ('pre-kopi', 'Kopi', 22000, 'Kopi & Jajan', 'qris', 1, 0),
      ('pre-makan', 'Makan siang', 25000, 'Makanan & Minuman', 'qris', 0, 1),
      ('pre-bensin', 'Bensin', 20000, 'Transportasi', 'tunai', 0, 2),
      ('pre-parkir', 'Parkir', 3000, 'Transportasi', 'tunai', 0, 3),
    ]) {
      batch.insert('presets', {
        'id': pr.$1,
        'label': pr.$2,
        'nominal': pr.$3,
        'kategori': pr.$4,
        'metode': pr.$5,
        'is_want': pr.$6,
        'urutan': pr.$7,
      });
    }

    if (contoh) {
      // Beberapa transaksi contoh khusus pengujian agar tren 7 hari terbaca.
      const transaksiContoh = [
        (0, 22000, 'Kopi & Jajan', 'qris', 1, 'Kopi Kenangan'),
        (0, 28000, 'Makanan & Minuman', 'qris', 0, 'Warteg Bahari'),
        (1, 150000, 'Belanja', 'ewallet', 1, 'Shopee'),
        (1, 25000, 'Makanan & Minuman', 'qris', 0, 'Ayam Geprek'),
        (2, 35000, 'Transportasi', 'ewallet', 0, 'Gojek'),
        (3, 18000, 'Kopi & Jajan', 'qris', 1, 'Janji Jiwa'),
        (3, 240000, 'Tagihan', 'transfer', 0, 'Listrik PLN'),
        (4, 32000, 'Makanan & Minuman', 'qris', 0, 'Padang Sederhana'),
        (5, 55000, 'Belanja', 'qris', 1, 'Indomaret'),
        (6, 27000, 'Makanan & Minuman', 'qris', 0, 'Bakso Pak Jo'),
      ];
      for (var i = 0; i < transaksiContoh.length; i++) {
        final c = transaksiContoh[i];
        final waktu = now.subtract(Duration(days: c.$1, minutes: 37 * i));
        batch.insert('transactions', {
          'id': 'tx-seed-$i',
          'nominal': c.$2,
          'tipe': 'expense',
          'kategori': c.$3,
          'metode': c.$4,
          'account_id': c.$4 == 'tunai' ? 'acc-tunai' : 'acc-qris',
          'is_want': c.$5,
          'catatan': '',
          'merchant': c.$6,
          'sumber': 'manual',
          'created_at': waktu.toIso8601String(),
        });
      }
    }

    await _isiKategoriAwal(db);
    batch.insert('app_meta', {'key': 'seeded', 'value': now.toIso8601String()});
    await batch.commit(noResult: true);
    notifyChanged();
  }

  // ----------------------------------------------------------- onboarding ---

  /// Apakah pengguna sudah melewati layar sambutan pertama kali.
  Future<bool> sudahOnboarding() async {
    final r = await db.query(
      'app_meta',
      where: 'key = ?',
      whereArgs: ['onboarding_selesai'],
      limit: 1,
    );
    return r.isNotEmpty;
  }

  /// Tandai onboarding selesai agar pembukaan berikutnya langsung ke Beranda.
  Future<void> tandaiOnboardingSelesai() async {
    await db.insert('app_meta', {
      'key': 'onboarding_selesai',
      'value': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // -------------------------------------------------------------- backup ---

  Future<String> exportJson() async {
    final isi = <String, dynamic>{
      'schema': backupSchemaId,
      'dibuat': DateTime.now().toIso8601String(),
      for (final t in [
        'accounts',
        'budget_cycles',
        'transactions',
        'presets',
        'categories',
      ])
        t: await db.query(t),
    };
    return const JsonEncoder.withIndent('  ').convert(isi);
  }

  /// Mengganti seluruh isi database dengan [json]. Tidak bisa dibatalkan.
  Future<void> importJson(String json) async {
    final data = jsonDecode(json);
    if (data is! Map || !backupDiterima.contains(data['schema'])) {
      throw const FormatException('Berkas cadangan bukan milik Penny.');
    }
    final batch = db.batch();
    for (final t in [
      'transactions',
      'presets',
      'budget_cycles',
      'accounts',
      'categories',
    ]) {
      batch.delete(t);
    }
    for (final t in [
      'accounts',
      'budget_cycles',
      'transactions',
      'presets',
      'categories',
    ]) {
      for (final baris in (data[t] as List? ?? const [])) {
        batch.insert(t, Map<String, Object?>.from(baris as Map));
      }
    }
    await batch.commit(noResult: true);
    notifyChanged();
  }
}
