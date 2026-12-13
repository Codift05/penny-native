# Penny — Arsitektur Local-First

> Pencatat keuangan pribadi. **Satu pengguna, satu perangkat, tanpa server.**
> Tidak ada backend, tidak ada akun, tidak ada biaya hosting.

## 1. Prinsip

| Prinsip | Konsekuensinya |
|---|---|
| Tidak ada server | Tidak ada login, token, atau sinkronisasi. Data tidak pernah meninggalkan perangkat kecuali pengguna sendiri yang meng-export. |
| Satu pengguna | Tidak ada `user_id`, peran, atau izin di mana pun. Menambahkannya kembali berarti membatalkan keputusan ini. |
| Angka harus jujur | Semua yang tampil dihitung dari SQLite. Tidak ada angka yang dipatok di kode. |
| Cepat mencatat | Target: satu pengeluaran tercatat **di bawah 5 detik** sejak aplikasi dibuka. |

## 2. Skema SQLite (`penny_local.db`, versi 1)

Berkas: `lib/core/storage/penny_database.dart`.

### `accounts` — dompet/rekening
`id` · `nama` · `jenis` (bank/ewallet/tunai) · `saldo` · `urutan` · `utama`

### `budget_cycles` — anggaran per siklus
`id` · `target` (rupiah penuh) · `tanggal_mulai` (1–28, mis. tanggal gajian) ·
`mulai_pada` (ISO-8601) · `aktif`

Siklus **tidak** selalu 1 kalender bulan. Kalau `tanggal_mulai = 25`, siklus
berjalan 25 Nov–25 Des. Ini yang membuat fitur ini berguna bagi orang gajian.

### `transactions` — catatan utama
`id` · `nominal` (selalu positif) · `tipe` (expense/income/transfer) ·
`kategori` · `metode` (qris/transfer/ewallet/tunai) · `account_id` ·
`account_tujuan_id` · `is_want` (0 kebutuhan, 1 keinginan) · `catatan` ·
`merchant` · `lampiran` (path struk) · `sumber` (manual/notifikasi/ocr) ·
`created_at`

Indeks (skema v4): `idx_tx_waktu`, `idx_tx_tipe`, `idx_tx_waktu_id`
(created_at, id), `idx_tx_kategori` (kategori, created_at), `idx_tx_metode`
(metode, created_at). Migrasi v3 -> v4 hanya menambah indeks
(`CREATE INDEX IF NOT EXISTS`), diuji `test/migrasi_v3_test.dart`.

**Daftar per halaman** (`core/storage/transaksi_repository.dart`):
`TransaksiRepository.halaman({cari, kategori, hanyaQris, bulan, setelah, batas})`
dan `ringkasanBulan(bulan)`.
Keyset, bukan OFFSET: halaman berikutnya `WHERE created_at < ? OR
(created_at = ? AND id < ?)` dari baris terakhir, urut `created_at DESC, id
DESC`, memakai `idx_tx_waktu_id` tanpa pengurutan sementara. Filter `bulan`
memakai rentang `[awalBulan, awalBulanBerikut)` di SQL; saat `cari` terisi,
pencarian tetap lintas bulan. Ambil `batas + 1` baris untuk tahu `masihAda`
tanpa COUNT. Ukuran halaman 40. Diuji `transaksi_repository_test` dan
`performa_test` (20.000 transaksi: halaman < 2 ms, Beranda ~5 ms, Analitik ~11
ms di mesin uji).

**Pemasukan** dari lembar Catat: `tipe = income`, `kategori =
kKategoriPemasukan` ('Pemasukan', bukan kategori belanja), `metode =
transfer` (dompet bank). Engine hanya membaca `expense`, jadi jatah dan
Analitik tidak terpengaruh.

**Dompet inti** `PennyDatabase.dompetInti` (acc-bank, acc-qris, acc-ewallet,
acc-tunai) adalah tujuan bawaan `akunUntuk(metode)`; `hapusDompet` menolaknya,
juga dompet yang masih punya transaksi. Dompet tambahan (dari lembar Dompet)
kini dapat dipilih langsung saat mencatat di `QuickAddSheet` maupun saat
mengubah transaksi di `DetailTransaksiSheet`, sehingga saldonya ikut
berkurang/bertambah otomatis.

Kolom `sumber` sengaja ada sejak awal supaya penangkapan notifikasi dan OCR
struk nanti tinggal mengisi, tanpa migrasi skema.

### `presets` — pengeluaran rutin
`id` · `label` · `nominal` · `kategori` · `metode` · `is_want` · `urutan` ·
`merchant` (skema v3, `TEXT NOT NULL DEFAULT ''`)

`merchant` diisi user lewat `PresetSheet`. Kosong = belum dipilih. Saat preset
diketuk di Beranda, merchant ini (atau nama preset bila kosong) terbawa ke
transaksi. Migrasi v2 -> v3 hanya `ALTER TABLE presets ADD COLUMN merchant`,
diuji `test/migrasi_v3_test.dart`.

**Logo merchant** (`core/util/merchant_logo.dart`): `cariLogoMerchant(teks)`
mencocokkan teks bebas ke 88 logo di `assets/merchant/` lewat alias
ternormalisasi: cocok bila satu kata atau rangkaian kata utuh (digabung tanpa
spasi) sama dengan alias ("Listrik PLN", "Kopi Kenangan Sudirman"). Sengaja
tanpa "diawali"/"mengandung": "Shella Bakery" bukan Shell, "Niken Salon"
bukan Nike, "before" bukan Fore. Merek yang juga kata sehari-hari memakai
`persis` (seluruh teks harus sama): Mandiri, Jago, Matahari, ACE, AXIS,
Steam, Claude, Zara, H&M, Simpati. `cari` hanya kata bantu untuk menyaring
pemilih logo (`saringLogoMerchant`, misal "bank"), tidak pernah mencocokkan. **Logo hanya untuk
merchant yang dipilih user**; nama preset tidak pernah ditebak jadi merek.
Tanpa logo dipakai ikon Iconsax kategori (`ikonKategori` di `kategori.dart`), dengan pengecualian kata
"bensin"/"parkir" di nama. Sumber dan lisensi aset: `assets/*/SUMBER.md`.

### `app_meta`
Penanda internal: `seeded` dan `onboarding_selesai` (memastikan layar
onboarding hanya muncul pada pembukaan pertama kali).

**Data awal instalasi baru (`seedContoh: false`, bawaan rilis):** 4 dompet inti
(`Rekening Utama`, `Dompet QRIS`, `E-Wallet`, `Tunai`) dimulai dari **saldo
Rp 0**, target anggaran siklus **Rp 0**, dan **0 transaksi** (tanpa data uang
atau riwayat palsu). Hanya 6 kategori bawaan dan 4 preset pintasan yang diisi
otomatis. Pengujian memakai `seedContoh: true` lewat `test/_bantu.dart`.

**Indeks:** `idx_tx_waktu(created_at)`, `idx_tx_tipe(tipe)`.

## 3. Logika inti: Jatah Aman Hari Ini

Berkas: `lib/core/budget/penny_engine.dart`. Diuji di
`test/penny_engine_test.dart` (**10 pengujian, lulus semua**).

```
jatah harian = (sisa anggaran siklus sebelum belanja hari ini)
               / (sisa hari siklus termasuk hari ini)
```

Tiga keputusan yang penting dipahami sebelum mengubahnya:

1. **Pembilang memakai sisa anggaran *sebelum* belanja hari ini.** Kalau tidak,
   angka jatah ikut menyusut setiap kali pengguna jajan, sehingga tidak pernah
   bisa menjawab "hari ini saya boleh habis berapa", dan progress bar tidak
   pernah bisa penuh.
2. **Belanja kemarin tetap memperkecil jatah hari ini**, karena mengurangi sisa
   anggaran siklus. Ini inti dari "anti-bocor".
3. **Jatah tidak pernah negatif.** Bila anggaran sudah terlampaui, jatah = 0 dan
   mood langsung `broken`.

### MoodState

| Pemakaian jatah hari ini | Mood | Ekspresi maskot |
|---|---|---|
| 0–50% | `chill` | mata lengkung, senyum |
| 51–85% | `alert` | mata bulat, mulut datar |
| 86–100% | `panic` | mata besar, mulut terbuka |
| > 100% | `broken` | mata silang, cemberut |

Fungsi lain di engine: `tren7Hari`, `qrisSiklus`, `rataRataHarian`,
`perKategori`, `needsVsWants`, `pengeluaranHarian({hari, sekarang})`
(daftar total pengeluaran per hari, hari ini terakhir, satu query GROUP BY
tanggal; dipakai grafik Analitik untuk 14 hari = minggu ini + minggu lalu).
`jumlahTransaksiSiklus()`: banyaknya transaksi (masuk dan keluar) dalam siklus
berjalan. `rekapBulan(bulan)`: ringkasan lengkap satu bulan kalender (total
keluar/masuk, rata-rata harian, QRIS, kebutuhan vs keinginan, kategori teratas,
rincian pengeluaran per hari, dan 14 hari untuk grafik batang Analitik).

## 4. Export & cadangan

Berkas: `lib/core/export/penny_exporter.dart`. Semua ditulis ke
`<dokumen aplikasi>/penny/` lalu dibuka dengan aplikasi bawaan perangkat.

- **PDF** (`package:pdf`, Dart murni) — ringkasan siklus, kebiasaan bayar,
  per kategori, dan tabel transaksi.
- **CSV** — satu baris per transaksi untuk diolah di spreadsheet.
- **Cadangan JSON** — `PennyDatabase.exportJson()`, bertanda
  `penny-local-v3`. `importJson` menerima `backupDiterima` =
  {`penny-local-v2`, `penny-local-v3`}; preset dari cadangan v2 masuk dengan
  merchant kosong lewat nilai bawaan kolom.
- **Pulihkan** — memilih dari daftar berkas cadangan yang ada di perangkat.
  **Mengganti seluruh isi database dan tidak bisa dibatalkan.**

Pemulihan sengaja membaca dari folder aplikasi, bukan file picker, supaya tidak
menambah paket dan tetap berfungsi tanpa izin penyimpanan.

## 5. Reaktivitas

`PennyDatabase.changeTick` adalah `ValueNotifier<int>`. **Setiap penulisan wajib
memanggil `notifyChanged()`**; tanpa itu layar tidak menyegarkan angkanya.
Keempat tab mendengarkan notifier ini di `initState`.

## 6. Yang sengaja TIDAK ada

Perusahaan, cabang, pengguna, peran/izin, log aktivitas, shipment, vendor,
customer, login, dan panggilan HTTP apa pun. Semuanya dibuang pada perombakan
10 Des 2026. Jangan menambahkannya kembali tanpa permintaan eksplisit.
