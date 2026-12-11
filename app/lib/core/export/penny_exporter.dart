import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../budget/penny_engine.dart';
import '../storage/penny_database.dart';
import '../util/rupiah.dart';

/// Export laporan & cadangan data, seluruhnya di perangkat.
///
/// Tidak ada unggahan ke mana pun: berkas ditulis ke folder dokumen aplikasi
/// lalu dibuka dengan aplikasi bawaan perangkat.
class PennyExporter {
  PennyExporter._();
  static final instance = PennyExporter._();

  PennyDatabase get _db => PennyDatabase.instance;

  Future<Directory> _folder() async {
    final dir = await getApplicationDocumentsDirectory();
    final sub = Directory(p.join(dir.path, 'penny'));
    if (!await sub.exists()) await sub.create(recursive: true);
    return sub;
  }

  String _stempel() {
    final n = DateTime.now();
    String dua(int v) => v.toString().padLeft(2, '0');
    return '${n.year}${dua(n.month)}${dua(n.day)}-${dua(n.hour)}${dua(n.minute)}';
  }

  Future<List<Map<String, Object?>>> _transaksiSiklus() async {
    final kini = DateTime.now();
    final siklus = await _db.db.query(
      'budget_cycles',
      where: 'aktif = 1',
      limit: 1,
    );
    final tgl = siklus.isEmpty
        ? 1
        : ((siklus.first['tanggal_mulai'] as num?)?.toInt() ?? 1);
    final awal = PennyEngine.awalSiklus(kini, tgl);
    return _db.db.query(
      'transactions',
      where: 'created_at >= ? AND created_at < ?',
      whereArgs: [
        awal.toIso8601String(),
        PennyEngine.akhirSiklus(awal).toIso8601String(),
      ],
      orderBy: 'created_at DESC',
    );
  }

  // ------------------------------------------------------------------ CSV ---

  /// CSV mentah satu baris per transaksi, untuk diolah di spreadsheet.
  Future<File> exportCsv() async {
    final rows = await _transaksiSiklus();
    final b = StringBuffer()
      ..writeln(
        'tanggal,nominal,tipe,kategori,metode,kebutuhan_keinginan,merchant,catatan',
      );
    for (final t in rows) {
      final waktu = t['created_at'] as String? ?? '';
      b.writeln(
        [
          waktu,
          '${(t['nominal'] as num?)?.toInt() ?? 0}',
          t['tipe'] ?? '',
          _csv(t['kategori']),
          t['metode'] ?? '',
          ((t['is_want'] as num?)?.toInt() ?? 0) == 1
              ? 'keinginan'
              : 'kebutuhan',
          _csv(t['merchant']),
          _csv(t['catatan']),
        ].join(','),
      );
    }
    final f = File(
      p.join((await _folder()).path, 'penny-transaksi-${_stempel()}.csv'),
    );
    return f.writeAsString(b.toString());
  }

  /// Bungkus nilai yang mungkin memuat koma atau tanda kutip.
  static String _csv(Object? v) {
    final s = (v ?? '').toString();
    if (!s.contains(',') && !s.contains('"') && !s.contains('\n')) return s;
    return '"${s.replaceAll('"', '""')}"';
  }

  // ------------------------------------------------------------------ PDF ---

  /// Ringkasan siklus siap cetak: angka pokok, kategori, dan daftar transaksi.
  Future<File> exportPdf() async {
    final e = PennyEngine.instance;
    final r = await e.ringkasanHariIni();
    final kategori = await e.perKategori();
    final nw = await e.needsVsWants();
    final qris = await e.qrisSiklus();
    final rows = await _transaksiSiklus();
    final rataHarian = await e.rataRataHarian();
    final totalKeluar = kategori.fold<int>(0, (s, k) => s + k.total);

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          pw.Text(
            'Laporan Penny',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Siklus berjalan - dibuat ${DateTime.now().toString().substring(0, 16)}',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 18),
          _blok('Ringkasan', [
            ['Target anggaran', rupiah(r.targetAnggaran)],
            ['Terpakai', rupiah(r.targetAnggaran - r.sisaAnggaranBulan)],
            ['Sisa anggaran', rupiah(r.sisaAnggaranBulan)],
            ['Jatah harian saat ini', rupiah(r.jatahHarian)],
            ['Sisa hari siklus', '${r.sisaHariSiklus} hari'],
            ['Rata-rata harian', rupiah(rataHarian)],
          ]),
          pw.SizedBox(height: 14),
          _blok('Kebiasaan bayar', [
            ['Transaksi QRIS', '${qris.jumlah}x'],
            ['Nominal QRIS', rupiah(qris.nominal)],
            [
              'Porsi QRIS',
              totalKeluar == 0
                  ? '-'
                  : '${(qris.nominal / totalKeluar * 100).toStringAsFixed(0)}%',
            ],
            ['Kebutuhan', rupiah(nw.kebutuhan)],
            ['Keinginan', rupiah(nw.keinginan)],
          ]),
          pw.SizedBox(height: 14),
          _blok('Per kategori', [
            for (final k in kategori) [k.kategori, rupiah(k.total)],
          ]),
          pw.SizedBox(height: 18),
          pw.Text(
            'Transaksi (${rows.length})',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: ['Tanggal', 'Merchant', 'Kategori', 'Metode', 'Nominal'],
            headerStyle: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignments: {4: pw.Alignment.centerRight},
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            data: [
              for (final t in rows)
                [
                  (t['created_at'] as String? ?? '').substring(0, 10),
                  (t['merchant'] as String? ?? '').isEmpty
                      ? '-'
                      : t['merchant'] as String,
                  t['kategori'] as String? ?? '',
                  (t['metode'] as String? ?? '').toUpperCase(),
                  rupiah((t['nominal'] as num?)?.toInt() ?? 0),
                ],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Dibuat otomatis oleh Penny. Seluruh angka berasal dari data di perangkat ini.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
    );

    final f = File(
      p.join((await _folder()).path, 'penny-laporan-${_stempel()}.pdf'),
    );
    return f.writeAsBytes(await doc.save());
  }

  static pw.Widget _blok(String judul, List<List<String>> baris) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        judul,
        style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
      ),
      pw.SizedBox(height: 6),
      for (final b in baris)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 3),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(b[0], style: const pw.TextStyle(fontSize: 10)),
              pw.Text(
                b[1],
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
    ],
  );

  // --------------------------------------------------------------- backup ---

  Future<File> cadangkan() async {
    final f = File(
      p.join((await _folder()).path, 'penny-backup-${_stempel()}.json'),
    );
    return f.writeAsString(await _db.exportJson());
  }

  /// Daftar berkas cadangan yang ada di perangkat, terbaru lebih dulu.
  Future<List<File>> daftarCadangan() async {
    final dir = await _folder();
    final berkas = await dir
        .list()
        .where((e) => e is File && e.path.endsWith('.json'))
        .cast<File>()
        .toList();
    berkas.sort((a, b) => b.path.compareTo(a.path));
    return berkas;
  }

  /// Mengganti seluruh isi database dengan cadangan. Tidak bisa dibatalkan.
  Future<void> pulihkan(File berkas) async =>
      _db.importJson(await berkas.readAsString());
}
