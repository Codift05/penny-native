# Pengujian Penny

> Penny 100% lokal (SQLite di perangkat), **tanpa API/endpoint HTTP**. Jadi
> yang diuji: logika (unit), database (SQLite sungguhan in-memory lewat FFI),
> layar dan tombol (widget test), dan laju respon (performa).

## Cara menjalankan

```bash
cd app
flutter analyze lib test
XDG_CONFIG_HOME=/tmp flutter test --no-pub
```

Satu berkas saja: `XDG_CONFIG_HOME=/tmp flutter test --no-pub test/performa_test.dart`.

## Hasil terakhir

**13 Des 2026: 175 tes, 175 lulus, 0 gagal.** `flutter analyze` bersih.
Dijalankan penuh beberapa kali berturut-turut (tidak ada tes yang kadang gagal).

Perbarui baris ini setiap kali jumlah tes berubah.

## Daftar berkas tes

| Berkas | Tes | Yang diuji |
|---|---:|---|
| `penny_engine_test.dart` | 13 | Rumus Jatah Aman Hari Ini (pembilang = sisa **sebelum** belanja hari ini), siklus, QRIS, rata-rata harian, `pengeluaranHarian`, `jumlahTransaksiSiklus` |
| `saldo_test.dart` | 7 | Catat/ubah/hapus transaksi menggeser saldo dompet dengan benar, termasuk pemasukan dan transfer |
| `master_test.dart` | 14 | Repositori kategori, dompet, preset, saran dan penyamaan ejaan merchant, pulihkan cadangan v2, tolak berkas asing |
| `migrasi_v3_test.dart` | 1 | Migrasi v2 -> v4: kolom `presets.merchant` dan indeks v4 |
| `transaksi_repository_test.dart` | 12 | Pagination keyset: 40/40/20 tanpa ganda/terlewat, waktu kembar, transaksi baru saat menggulir, cari (huruf besar/kecil, `%` dan `_`), saring kategori/QRIS |
| `performa_test.dart` | 10 | Laju respon dengan **20.000 transaksi**: halaman pertama/jauh, cari, menggulir sampai habis, angka Beranda dan Analitik, rencana query memakai indeks, plus cache `cariLogoMerchant` (10.000 panggilan < 25 ms) |
| `transaksi_gulir_test.dart` | 9 | Layar Transaksi: hanya baris terlihat yang dibangun, muat halaman saat menggulir (`Semua`), ringkasan bulan & pindah bulan, cari transaksi lama lintas bulan, ketikan cepat, segar saat data berubah, judul tetap di atas, penggabungan hari terbelah tanpa judul ganda |
| `transaksi_saring_test.dart` | 2 | Lembar Saring (pilih/lepas kategori), tanpa tanda minus |
| `quick_add_test.dart` | 10 | Catat: numpad, Simpan nonaktif di Rp 0, simpan + saldo, **pemasukan**, ganti Keluar/Masuk, pilih kategori, batas 12 digit, opsi lengkap (merchant, metode, keinginan, dompet tambahan), pra-isi preset, ketuk logo merchant & sinkronisasi 2-arah metode–dompet |
| `detail_transaksi_test.dart` | 3 | Ubah nominal/merchant (saldo dikoreksi), nominal 0 ditolak, hapus dengan Batal/Hapus |
| `preset_sheet_test.dart` | 2 | Buat preset, ubah, hapus dua ketukan |
| `atur_sheet_test.dart` | 11 | Dompet: tambah, ubah, saldo hanya angka, dompet inti dan dompet berisi transaksi ditolak, hapus. Kategori: tambah, nama ganda/"Pemasukan" ditolak, ganti nama memindah transaksi, hapus memindah ke Lainnya |
| `exporter_test.dart` | 4 | CSV (koma/kutip aman), PDF sah, cadangkan lalu pulihkan, tolak berkas asing |
| `layar_test.dart` | 23 | Beranda, Analitik, Dompet & atur, Dukung developer tampil; setiap tombol, avatar, & blok jatah membuka tujuan yang benar; anggaran tersimpan; tambah dompet menaikkan total; judul & 3 ubin pintasan Beranda tetap di atas saat digulir |
| `tumpukan_dompet_test.dart` | 17 | Geser kartu dompet: geser, lempar, tahanan ujung, ketuk, semantik, papan ketik, kurangi gerak, isolasi `RepaintBoundary` per kartu |
| `bingkai_iphone_test.dart` | 8 | Bingkai Linux: warna bilah status; **foto layar** F12 (1170 x 2532), Shift+F12 (dengan bingkai), tombol kamera |
| `merchant_logo_test.dart` | 10 | Pencocokan logo per kata utuh, kata sehari-hari tidak salah cocok, saring pemilih logo |
| `ikon_kategori_test.dart` | 5 | Ikon kategori dari nama/kata kunci |
| `font_layar_test.dart` | 4 | Semua teks di empat layar memakai Poppins |
| `font_bundle_test.dart` | 1 | Berkas font terbundel di aset |
| `rupiah_input_test.dart` | 5 | `RupiahInputFormatter`, `formatRibuan`, `parseRupiah`, dan pembulatan setengah-ke-atas `rupiah(ringkas: true)` tanpa galat float |
| `data_awal_test.dart` | 1 | Instalasi bersih produksi: semua dompet Rp 0, target anggaran Rp 0, 0 transaksi, 6 kategori bawaan |
| `onboarding_test.dart` | 1 | Onboarding muncul pertama kali, ketuk Lanjut menandai selesai di `app_meta` dan masuk Beranda |
| `ganti_hari_test.dart` | 2 | Auto-refresh jatah harian, tanggal, dan transaksi hari ini saat resume di hari baru maupun lewat tengah malam (00:00) |

Pembantu bersama: `test/_bantu.dart` (`siapkanDb`, `pasang`, `segarkan`, `saldo`).

## Laju respon yang diukur

Angka dari `performa_test.dart`, 20.000 transaksi, mesin uji (mode debug):

| Aksi | Waktu | Batas di tes |
|---|---:|---:|
| Halaman pertama Transaksi | 0,8 ms | 40 ms |
| Halaman ke-475 (setelah baris 19.000) | 1,7 ms | 40 ms |
| Saring kategori + QRIS | 0,5 ms | 40 ms |
| Cari teks | 1,0 ms | 150 ms |
| Angka Beranda | 5,2 ms | 60 ms |
| Semua angka Analitik | 11,4 ms | 100 ms |

Istilah (latency, frame time, jank) dan rencana mengukur frame time: lihat
"Laju respon" di [`FRONTEND.md`](FRONTEND.md).

## Yang belum diuji

- **Frame time / jank** saat menggulir dan menggeser kartu (butuh
  `integration_test` + `flutter run --profile`).
- Di HP sungguhan: export membuka berkas, pulihkan cadangan, haptic.
- Foto layar, blur jendela Linux: lolos tes otomatis, belum dicoba manual.

## Kiat menulis tes di repo ini

- Query SQLite di widget test butuh `t.runAsync(...)`.
- Spinner yang berputar membuat `pumpAndSettle` tidak pernah selesai; pakai
  `pump(Duration)` berulang (lihat tes pintasan di `layar_test.dart`).
- Lembar yang memanggil `Navigator.pop` dipasang lewat `pasang()` supaya ada
  halaman dasar di bawahnya.
- Teks dengan label semantik `Pressable` digabung dengan teks anaknya; pakai
  `find.bySemanticsLabel(RegExp('^...'))`.
