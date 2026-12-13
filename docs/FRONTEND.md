# Penny — Frontend (Flutter)

> Keadaan layar dan komponen. Arsitektur data: [`LOCAL_ARCHITECTURE.md`](LOCAL_ARCHITECTURE.md).
> **Perbarui berkas ini setiap kali UI berubah** (lihat `../AGENTS.md` RULE 0).

## Mulai dari sini

Penny adalah pencatat keuangan pribadi **satu pengguna, offline penuh**.
Tidak ada login: aplikasi langsung membuka Beranda. Seluruh angka berasal dari
SQLite di perangkat.

Jalankan: `flutter run -d emulator-5554` (AVD `iphone_13`) atau ke HP.
Tanpa emulator: `flutter run -d linux`. Di Linux aplikasi dibungkus
`BingkaiIphone` (`core/widgets/bingkai_iphone.dart`, dipasang lewat
`MaterialApp.builder` hanya bila `Platform.isLinux`): layar dikunci 390 x 844
pt dengan safe area 47/34 pt seperti iPhone 13, diskalakan utuh mengikuti
jendela. Bilah statusnya berisi jam laptop (format 13.05), baterai laptop
sungguhan dari `/sys/class/power_supply/BAT*` (hijau saat dicas, merah di 20%
ke bawah), serta sinyal dan Wi-Fi statis. **Warnanya dibaca dari
`AnnotatedRegion<SystemUiOverlayStyle>` layar yang tampil**, mekanisme yang
sama dengan yang dipakai iOS, jadi bingkai dan iPhone asli selalu sepakat.
Di Linux juga dipasang `scrollBehavior` `_SeretMouse` (`main.dart`) supaya
daftar horizontal (preset, chip) bisa diseret dengan mouse seperti jari;
bawaan desktop Flutter hanya menggulir lewat roda/trackpad.
Build Android/iOS tidak memakai bingkai ini.
Web **tidak didukung** (SQLite perangkat); `PennyDatabase.init()` menolaknya
dengan pesan yang jelas.

## Stack

Flutter + Material 3 · `sqflite` · `google_fonts` (Poppins, dibundel lokal,
`allowRuntimeFetching = false`) · `iconsax_plus` · `flutter_animate` ·
`skeletonizer` · `pdf` · `path_provider` · `open_filex` · `url_launcher`.

## Peta folder (`app/lib`)

```
core/
  budget/penny_engine.dart      # Jatah Aman Hari Ini, tren, QRIS, kategori, needs/wants
  storage/penny_database.dart   # SQLite: accounts, budget_cycles, transactions, presets
  export/penny_exporter.dart    # PDF, CSV, cadangan & pulihkan JSON
  theme/app_theme.dart          # token warna, numStyle, labelStyle, kEaseOut
  util/rupiah.dart              # format Rp dengan opsi ringkas (jt/M/rb)
  util/kategori.dart            # 6 kategori tetap, 4 metode bayar, ikonnya
  widgets/
    penny_mascot.dart           # maskot 4 ekspresi, CustomPainter
    jatah_hero.dart             # kartu hero Jatah Aman + progress bar
    app_card.dart               # AppCard, StatTile
    kartu_dompet.dart           # satu kartu dompet ala kartu fisik
    tumpukan_dompet.dart        # tumpukan kartu yang diganti dengan geser
    pressable.dart              # scale-on-press + Semantics
features/
  beranda/beranda_screen.dart   # layar utama: jatah, tumpukan dompet, 4 pintasan, transaksi, preset
  transaksi/transaksi_screen.dart  # riwayat per tanggal, cari, filter
  transaksi/transaksi_tile.dart
  analitik/analitik_screen.dart # kebocoran QRIS, donut kategori, needs vs wants
  dompet/dompet_screen.dart     # saldo, anggaran, preset, export & cadangan
  quick_add/quick_add_sheet.dart   # numpad input kilat
```

## Layar

**Judul dikunci di atas** di Transaksi, Analitik, dan Dompet & atur: judul +
tombol kembali (Transaksi: juga kolom cari, tombol saring, chip saringan;
Analitik: juga baris ringkasan siklus) berada di luar area gulir, hanya isi
di bawahnya yang menggulir. Dijaga tes "judul tetap di atas saat digulir".

Tanpa navbar. `BerandaScreen` adalah `home`; tombol lime **Catat** di samping
angka jatah dan tiga ubin pintasan (Transaksi, Analitik, Dompet) membuka sheet
atau layar penuh.

| Layar | Isi |
|---|---|
| **Onboarding** | Satu layar sambutan minimalis (`OnboardingScreen`) yang **hanya muncul saat pertama kali memakai aplikasi** (penanda `onboarding_selesai` di `app_meta`). Latar putih bersih `surface` dengan sapuan atmosfer hijau lembut di kanan atas (`AnnotatedRegion` dark), ikon Panda Penny di tengah, judul `"Selamat datang di Penny"`, 1 kalimat keterangan singkat, tombol pil lime **Lanjut** penuh lebar (`pushReplacement` ke Beranda), dan catatan kecil offline tanpa akun |
| **Beranda** | Komposisi sengaja **berbeda** dari `docs/Referensi/Refrensi 1.png` (permintaan user, takut plagiasi). Zona forest: salam kecil + tanggal di kiri, avatar di kanan; angka **Sisa jatah hari ini** rata kiri dengan baris "dari {jatah harian} · N hari lagi" (dari mesin) dan pil lime **Catat** di kanan bawahnya; tumpukan kartu dompet (lihat bawah). Lembar abu bersudut bulat: tiga ubin putih persegi terpisah (ikon kiri atas, label kiri bawah) **dikunci di atas** sehingga tidak ikut tergulir, lalu di bawahnya area gulir berisi Transaksi hari ini dan Pengeluaran rutin sebagai pil satu baris (logo, nama, nominal). Jangan kembalikan angka di tengah, avatar di kiri, atau empat tombol bundar dalam satu kartu |
| **Transaksi** | Dimuat **per halaman** (40 baris, keyset) dan dibangun malas (`SliverList.builder`): halaman berikut dimuat 800 px sebelum ujung, cari dengan jeda ketik 250 ms di SQL (lintas bulan saat mencari). **Bawaan tersaring per bulan** dengan pemilih `< Bulan Tahun >` + tombol **`Semua`** (dikunci di atas bersama kolom cari & tombol saring) dan **kartu ringkasan bulan** (total keluar, rata-rata/hari, jumlah transaksi, hari belanja, pemasukan). Daftar di bawahnya menampilkan rincian per tanggal dengan **total pengeluaran setiap hari** selalu tampil. Tombol saring membuka lembar bawah (Kategori 3 x 2, Hanya QRIS, Atur ulang, Selesai) |
| **Analitik** | Mengikuti `docs/Referensi/Refrensi Analytic bar.png`, kini dengan **pemilih bulan** (`< Bulan Tahun >`) dikunci di atas + ringkasan total keluar, jumlah transaksi, dan rata-rata harian bulan tersebut. Kartu hero gradasi lime ("Pengeluaran 7 hari"), dua kotak angka (% QRIS dan % keinginan), kartu "Kategori teratas", lalu kartu **"Rincian per hari"** (total dan jumlah transaksi tiap tanggal di bulan yang dipilih) |
| **Dompet & atur** | Kebalikan Beranda (permintaan user, supaya tidak monoton): latar terang `bg` di seluruh layar, judul ink, lalu `TumpukanDompet` hijau yang sama (strip lime memuat total semua dompet, jadi tidak ada angka total terpisah; kartu ini satu-satunya elemen gelap), lalu daftar dompet (satu kartu bergaris pemisah; ketuk = `DompetSheet` ubah nama/jenis/koreksi saldo/hapus, baris "Tambah dompet"), target anggaran (bisa diubah: nominal + tanggal mulai siklus), preset, **Kategori** (ketuk = `KategoriSheet` ganti nama/hapus, "Tambah kategori"; nama ganda dan "Pemasukan" ditolak), Export PDF/CSV, Cadangkan, Pulihkan. Hapus selalu dua ketukan |
| **Dukung developer** | Dibuka dari ketuk avatar profil di kanan atas Beranda (`SupportDeveloperScreen`). Latar terang `bg`, judul dikunci di atas, satu kartu gelap `inkDeep` berisi info pembuat (`Codift05`), satu kartu putih bergaris pemisah berisi tautan Saweria (`saweria.co/mippp`), Ko-fi (`ko-fi.com/mipmipp`), GitHub (`github.com/Codift05`), repositori (`github.com/Codift05/penny-native`), dan lisensi MIT; ketuk baris membuka tautan di peramban bawaan (`url_launcher`, butuh internet saat dibuka; otomatis salin bila gagal), ketuk ikon salin di kanan menyalin URL ke papan klip |

## Input kilat (< 5 detik)

`QuickAddSheet` dibuka dari pintasan **Catat** di Beranda (atau ketuk preset).
Kapsul **Keluar / Masuk** di atas nominal (format titik ribuan otomatis, mis.
`Rp 100.000`): Masuk mencatat pemasukan (nominal hijau bertanda +, baris
kategori disembunyikan tapi tingginya dijaga supaya numpad tidak melompat).
Dilengkapi opsi langsung tanpa harus membuat preset lebih dulu:
- **Merchant / keterangan** (opsional) dengan pratinjau logo/ikon live +
  tombol **Pilih** yang membuka `PilihLogoMerchantSheet` (**kisi 4 kolom 88
  logo merchant + kolom cari**, tanpa geser menyamping panjang).
- **Kategori** (1 baris pil cepat dari database, termasuk kategori buatan user).
- **1 baris ringkas tanpa scroll**: pil **Dompet & Metode** (mis.
  `Dompet QRIS · QRIS`, mengetuknya membuka lembar pilih Dompet & Metode yang
  tersinkron 2 arah termasuk dompet tambahan seperti `Dana`) + pil toggle 1
  ketuk **Kebutuhan / Keinginan**.
- **Numpad sendiri** (tanpa papan ketik sistem saat mengetik angka) dan pra-isi
  lengkap (`nominalAwal`, `merchantAwal`, `kategoriAwal`, `metodeAwal`,
  `wantAwal`, `sumber`) saat dibuka dari preset maupun OCR/notifikasi nanti.

## Tumpukan kartu dompet

`TumpukanDompet` (`core/widgets/tumpukan_dompet.dart`) menampilkan semua baris
`accounts` sebagai tumpukan kartu. Geser ke samping untuk berganti dompet.

**Yang berganti saat digeser hanya nama dan saldo di kartu.** Angka jatah
harian, kolom Total di strip lime, dan daftar transaksi **sengaja diam**:
jatah dihitung dari anggaran siklus, bukan dari satu dompet, dan geser bukan
penyaring. Jangan sambungkan geser ke filter apa pun tanpa diminta user.

Perilaku:
- Kartu berikutnya menunggu tepat di bawah kartu depan (5% lebih kecil, sedikit
  gelap), lalu membesar saat kartu depan ditarik keluar sambil miring.
- Kartu yang keluar **tidak memudar**. Versi awal memudar dan teks dua kartu
  bertumpuk jadi bayangan.
- Semua kartu forest. Versi awal mengubah warna sand ke forest, dan campurannya
  jadi hijau-zaitun kusam di tengah animasi.
- Dua tepi sand di atas kartu = badan tumpukan. Jumlahnya mengikuti sisa kartu
  (2, 1, 0) dan turun perlahan saat habis. Itu penanda posisi; tanpa titik.
- Tidak melingkar. Ujung pertama/terakhir punya tahanan karet (gerakan 1/3).
- Snap dengan pegas (stiffness 420, damping 34). Lemparan > 0,6 kartu/detik
  pindah satu kartu; lemparan sekeras apa pun tetap satu kartu.
- Getar `selectionClick` sekali saat kartu benar-benar berganti.
- Ketuk = buka Dompet & Atur.
- Performa animasi: posisi geser memakai `ValueNotifier` + `ValueListenableBuilder`
  (hanya `Stack` kartu yang diperbarui per frame, bukan `Semantics`/`LayoutBuilder`),
  dan tiap `KartuDompet` dibungkus `RepaintBoundary` agar lapis kartu ter-cache di GPU.
- Aksesibilitas: aksi semantik naik/turun dengan nama + saldo kartu tetangga,
  isi kartu tersembunyi dikecualikan dari pembaca layar, panah kiri/kanan dan
  Enter di papan ketik dengan cincin fokus lime, "kurangi gerak" = tanpa animasi.

**Kenapa bukan `PageView`:** `PageView` hanya membangun halaman yang terlihat.
Semua kartu di sini menumpuk di satu titik, jadi kartu di belakang tidak pernah
dibangun. Gestur, pegas, dan tahanan ditulis sendiri.

**Desain kartu dikunci user** (11 Des 2026): forest bergelombang, dua
lingkaran lime/sand, saldo berjarak huruf lebar, strip lime "Dompet / Total",
tepi sand di atas. Sempat diganti kartu polos pendek dan user menolaknya
("tetep kayak tadi, jangan diubah, warnanya juga"). Jangan ubah bentuk
maupun warnanya.

**Tinggi:** `KartuDompet.tinggi(context, lebar)` = lebar / 2,05 + perkiraan
strip lime (ikut skala teks sistem, sengaja longgar). Badan kartu `Expanded`,
jadi kelonggaran diserap badan dan strip tidak pernah meluber. Kolom luar kartu
**wajib** `CrossAxisAlignment.stretch`; tanpa itu badan menyusut selebar teks
saldo (bug yang sempat terjadi).

## Gambar preset: logo merchant atau ikon kategori

`GambarMerchant` (`core/widgets/gambar_merchant.dart`) dipakai kartu preset di
Beranda, daftar preset di Dompet, dan `TransaksiTile` (layar Transaksi,
ukuran 40). Merchant transaksi adalah teks yang ditulis user sendiri, jadi
logo resmi tampil bila namanya dikenal (Shopee, Gojek, Listrik PLN, ...). Logo merchant bila user memilih merchant
yang dikenal (lencana bulat 192 px, garis tepi tipis `line` untuk semua logo
karena beberapa berlatar putih), selain itu ikon kategori Iconsax Linear
warna `ink` di lingkaran `surfaceAlt`, persis gaya tombol pintasan Beranda.
Semua ikon kategori datang dari satu fungsi, `ikonKategori` di
`core/util/kategori.dart`: kata di nama preset/merchant dulu (bensin, parkir,
listrik/token, pulsa/kuota, internet/wifi), lalu nama kategori bawaan, lalu
kunci `categories.ikon`, terakhir ikon umum `category`. Ikon yang sama
tampil di kartu preset, daftar transaksi, dan chip kategori (Catat, sheet
preset, detail transaksi). Emoji 3D lalu ikon Phosphor berwarna sempat
dicoba dan ditolak user: dua gaya ikon di satu layar terasa tidak rapi. Gambar dikecualikan dari semantik; nama selalu tertulis.

`PresetSheet` (`features/dompet/preset_sheet.dart`), dibuka dengan mengetuk
baris preset atau "Tambah preset" di Dompet: pratinjau gambar, nama, nominal,
chip kategori, kolom merchant, deretan logo yang tersaring oleh teks di kolom
merchant ("bank", "kop"; terpilih selalu di depan; ketuk = pilih, ketuk lagi =
lepas), chip merchant dari riwayat yang belum punya logo, Simpan, dan Hapus
dua ketukan. Metode bayar dan kebutuhan/keinginan tidak ada di sini.

Logo berbentuk tulisan (Kopi Kenangan, Indomaret, OVO) memang kecil di
lingkaran 34-36 pt; itu bentuk logonya, bukan bug.

## Bahasa desain (dipertahankan dari versi sebelumnya)

- **Lime `#D3F85A`** = aksi interaktif. **Hijau `#17A55B` / merah `#E0523D`** =
  arti data. Jangan tertukar.
- **Satu kartu gelap `inkDeep` per layar** untuk hal terpenting.
- Hierarki angka: hero 30px, KPI sekunder 19px (rasio ~1,6x).
- Bobot angka w700 dengan tracking negatif; pill kecil tetap w800.
- Semua elemen interaktif pakai `Pressable` (scale + haptic).

## Status fitur

| Fitur | Status |
|---|---|
| Jatah Aman Hari Ini + mood | **Selesai**, diuji |
| Beranda (Catat + 3 pintasan) + input kilat keluar/masuk | **Selesai**, diuji `layar_test`, `quick_add_test` |
| Transaksi: per halaman, cari, saring, ubah, hapus | **Selesai**, diuji `transaksi_repository_test`, `transaksi_gulir_test`, `detail_transaksi_test` |
| Tumpukan kartu dompet (geser) | **Selesai**, 16 widget test |
| Dompet & kategori: tambah, ubah, hapus | **Selesai**, diuji `atur_sheet_test` |
| Preset dengan logo merchant | **Selesai**, diuji `preset_sheet_test` |
| Analitik | **Selesai**, diuji `layar_test` |
| Export PDF/CSV, cadangan & pulihkan | **Selesai**, diuji `exporter_test`; belum dicoba di HP |
| Foto layar di bingkai Linux (F12 / Shift+F12) | **Selesai**, diuji; belum dicoba manual |
| Ikon aplikasi Panda (Android legacy + adaptive, iOS) | **Selesai** (`assets/icon/penny_icon.png`) |
| Transfer antar dompet | **Belum** (tipe `transfer` ada di skema, belum ada UI) |
| Memilih dompet tambahan saat mencatat | **Selesai**, diuji `quick_add_test` (di `QuickAddSheet` & `DetailTransaksiSheet`) |
| Ukur frame time / jank (lihat bawah) | **Belum** |
| URL scheme `penny://` | Terdaftar di `Info.plist`; penanganannya di aplikasi belum ada |
| Notification Listener Android | **Belum** |
| Share-to-Record OCR | **Belum** |
| Widget iOS WidgetKit | **Belum** |

## Laju respon: latency dan frame time

Rasa "ngelag" terdiri dari dua hal yang diukur terpisah:

| Istilah | Arti | Gejala bila buruk |
|---|---|---|
| **Latency** (waktu respons) | Jeda dari aksi sampai hasil tampil (ketuk, data muncul) | Terasa lambat |
| **Frame time / FPS** | Waktu menggambar satu frame. Jatah 16,7 ms di 60 Hz, 8,3 ms di 120 Hz | Animasi/guliran tersendat |
| **Jank** | Frame yang melewati jatah itu | Patah-patah |

**Sudah diukur (latency query, `test/performa_test.dart`, 20.000
transaksi):** halaman pertama 0,8 ms, halaman ke-475 1,7 ms, cari 1 ms,
angka Beranda 5 ms, semua angka Analitik 11 ms. Query berjalan di isolate
sqflite, jadi tidak memakan jatah frame.

**Belum diukur: frame time.** Rencana: jalankan `flutter run --profile`,
lalu tes integrasi (`integration_test` + `traceAction`) yang menggulir daftar
Transaksi dan menggeser kartu dompet, dan gagal bila ada frame build/raster
di atas 16,7 ms. Target: setara aplikasi bank seperti wondr, tanpa jank yang
terasa.

## Utang yang diketahui

- Transfer antar dompet belum punya UI.
- Total harian di Transaksi dihitung dari baris yang sudah dimuat; hari yang
  terbelah di batas halaman baru lengkap setelah halaman berikutnya dimuat.
- Tujuh widget lama tidak dipakai di mana pun (`illustrations`, `empty_state`,
  `jatah_hero`, `logo_mark`, `mode_icon`, `screen_header`, `sparkline`);
  belum dihapus, menunggu keputusan user.
- Export, foto layar, dan Linux blur belum dicoba manual oleh user.

## Changelog

- 2026-12-13 — **Paket animasi UX halus di Beranda, Analitik, Transaksi, dan Catat.**
  - Menambahkan widget `AngkaBergerak` (`core/widgets/angka_bergerak.dart`,
    `kEaseOut`, mematikan animasi otomatis bila `disableAnimations` aktif)
    untuk angka yang meluncur mulus saat berubah tanpa menghitung dari nol saat
    pertama kali dipasang.
  - **Beranda**: angka `Sisa jatah hari ini` meluncur mulus dengan
    `AngkaBergerak`.
  - **Analitik**: koreografi masuk kartu berurutan (520 ms), batang 7 hari
    tumbuh halus dari bawah dan **bisa diketuk** untuk memunculkan pil nominal
    harian di pojok kanan atas kartu hero, `AngkaBergerak` di total 7 hari dan
    % QRIS / % keinginan, bar kategori terisi mulus dari kiri ke kanan, serta
    transisi geser-fade saat berpindah bulan (`< Bulan Tahun >`).
  - **Transaksi**: transisi geser-fade pada label pemilih bulan dan
    `AngkaBergerak` pada total keluar bulanan.
  - **Catat (`QuickAddSheet`)**: tombol **Simpan** berubah sebentar (220 ms)
    menjadi centang hijau **Tersimpan** + haptic sebelum lembar menutup.

- 2026-12-13 — **Desain ulang Onboarding lebih bersih & minimalis (anti AI-slop).**
  - Mengubah `OnboardingScreen` dari kartu 3 poin berlatar gelap menjadi kanvas
    putih bersih (`surface`) dengan sapuan atmosfer hijau lembut di kanan atas,
    ikon Panda Penny terpusat (124 px), judul `"Selamat datang di Penny"`,
    subtitle singkat 2 baris, tombol pil lime **Lanjut**, dan catatan kecil
    `"Data tersimpan lokal di perangkat, tanpa akun."`.
  - Menambahkan koreografi masuk berurutan 620 ms (`kEaseOut`, fade + geser
    halus + scale logo 0,88 -> 1,0, menghormati `disableAnimations`) serta
    transisi masuk ke Beranda dengan fade + scale 380 ms.

- 2026-12-13 — **Auto-refresh jatah harian setiap berganti hari (00:00 & resume aplikasi).**
  - `BerandaScreen` kini memasang `WidgetsBindingObserver` dan timer tengah
    malam (`00:00:01`) sehingga saat berganti hari (baik ketika aplikasi tetap
    terbuka lewat tengah malam maupun saat dibuka kembali dari background di
    hari baru), tanggal, salam, **Sisa jatah hari ini**, sisa hari siklus, dan
    daftar **Transaksi hari ini** langsung dihitung ulang dan disegarkan
    otomatis (termasuk memicu `notifyChanged()` agar layar lain ikut segar).
  - Tes baru di `test/ganti_hari_test.dart` (total 175 tes).

- 2026-12-13 — **Layar Onboarding satu halaman khusus pemakaian pertama kali.**
  - Menambahkan `OnboardingScreen` (`features/onboarding/onboarding_screen.dart`):
    satu layar ringkas berlatar `forest` dengan ikon Panda Penny (`assets/icon/`
    didaftarkan di `pubspec.yaml`), 3 poin inti, dan tombol lime **Lanjut** ke
    `BerandaScreen`.
  - Disimpan di `app_meta` (`onboarding_selesai`) lewat `sudahOnboarding()` &
    `tandaiOnboardingSelesai()` di `PennyDatabase`, dicek di `main.dart`
    sebelum `runApp` sehingga hanya muncul sekali saat pertama kali pakai.
  - Tes baru di `test/onboarding_test.dart` (total 173 tes).

- 2026-12-13 — **Rekap per bulan + rincian per hari di Transaksi & Analitik.**
  - `TransaksiRepository`: menambah filter `bulan` di `halaman()` (memakai
    indeks waktu) dan `ringkasanBulan(bulan)`.
  - `PennyEngine`: menambah `rekapBulan(bulan)` (total keluar/masuk, rata-rata
    harian, QRIS, kebutuhan vs keinginan, kategori teratas, rincian harian, dan
    grafik 14 hari per bulan).
  - `TransaksiScreen`: bawaan menampilkan bulan berjalan dengan pemilih
    `< Bulan Tahun >` + tombol `Semua`, kartu ringkasan bulan (total keluar +
    rata-rata/hari), dan total pengeluaran setiap hari selalu tampil di header
    tanggal. Pencarian teks tetap lintas bulan.
  - `AnalitikScreen`: menambah pemilih `< Bulan Tahun >` dan kartu **Rincian per
    hari** di bawah Kategori teratas.
  - Tes diperbarui & ditambah di `transaksi_gulir_test` dan `layar_test` (total
    172 tes).

- 2026-12-12 — **Ketuk Sisa jatah hari ini di Beranda untuk langsung atur anggaran.**
  - Mengekstrak `AnggaranSheet` (`features/dompet/anggaran_sheet.dart`) yang
    dipakai bersama oleh Beranda dan Dompet & atur, dilengkapi pratinjau
    langsung perkiraan jatah harian (`Perkiraan jatah: Rp X / hari (N hari
    tersisa)`).
  - Blok **Sisa jatah hari ini** di `BerandaScreen` kini bisa diketuk langsung
    untuk membuka `AnggaranSheet`, dan menampilkan `"Ketuk untuk atur anggaran"`
    saat target masih Rp 0. Tes baru di `test/layar_test.dart` (total 171 tes).

- 2026-12-12 — **Tiga ubin pintasan Beranda dikunci di atas saat digulir.**
  `BerandaScreen`: tiga ubin pintasan (Transaksi, Analitik, Dompet) dipindahkan
  keluar dari `ListView` ke atas `Column` lembar abu, sehingga saat menggulir
  Transaksi hari ini dan Pengeluaran rutin, tiga ubin tetap diam di atas. Tes
  baru di `test/layar_test.dart` (total 170 tes).

- 2026-12-12 — **Data awal bersih siap rilis (Rp 0 & 0 transaksi) + workflow iOS Penny v2.0.0.**
  - `PennyDatabase.init()` secara bawaan (`seedContoh: false`) kini memulai
    instalasi baru dengan semua saldo dompet **Rp 0**, target anggaran **Rp 0**,
    dan **0 transaksi** (hanya 6 kategori bawaan & 4 preset pintasan). Tes
    memakai `seedContoh: true` di `test/_bantu.dart`, plus tes baru
    `test/data_awal_test.dart` (total 169 tes).
  - `.github/workflows/build-ios.yml` dirapikan menjadi `Penny-v2.0.0-iOS.ipa`
    (Release `v2.0.0`) dan membuang job `build-ios-webapp` lama.

- 2026-12-12 — **Halaman Dukung developer dari avatar profil Beranda.**
  Menambahkan `SupportDeveloperScreen` (`features/beranda/support_developer_screen.dart`),
  dibuka dengan mengetuk `AvatarAnonim` di kanan atas Beranda. Menampilkan
  profil pembuat (`Codift05`), tautan Saweria (`saweria.co/mippp`), Ko-fi
  (`ko-fi.com/mipmipp`), GitHub (`github.com/Codift05`), repositori
  (`github.com/Codift05/penny-native`), dan lisensi MIT; ketuk baris membuka
  tautan langsung di peramban bawaan lewat `url_launcher` (dengan fallback
  salin bila gagal), dan tombol ikon salin di kanan tetap menyalin ke papan
  klip. Tes baru di `test/layar_test.dart` (total 168 tes).

- 2026-12-12 — **Penataan ulang Catat & Detail Transaksi (ringkas, kisi logo 4 kolom).**
  - Menambahkan `PilihLogoMerchantSheet` (`core/widgets/pilih_logo_merchant_sheet.dart`):
    kisi 4 kolom 88 logo merchant + kolom cari + tombol Lepas.
  - `QuickAddSheet`: dirapikan dari 4 baris geser horizontal menjadi 1 baris
    Merchant (+ tombol `Pilih` buka kisi logo), 1 baris Kategori, dan 1 baris
    ringkas tanpa scroll (`Dompet & Metode` dengan ikon pemilih `unfold_more`
    + garis tepi tipis, dan toggle `Kebutuhan/Keinginan`).
    Mengetuk `Dompet & Metode` membuka lembar pemilih yang tersinkron 2 arah
    (metode + daftar dompet beserta saldonya).
  - `DetailTransaksiSheet`: memakai `PilihLogoMerchantSheet` yang sama lewat
    tombol `Pilih` di sebelah kolom Merchant.

- 2026-12-12 — **Pemilih 88 logo merchant & sinkronisasi 2-arah Metode ↔ Dompet.**
  - `QuickAddSheet` dan `DetailTransaksiSheet`: menambahkan baris pil 88 logo
    merchant langsung di bawah kolom merchant (tersaring otomatis saat mengetik,
    terpilih selalu di depan, ketuk untuk memilih/melepas).
  - Sinkronisasi 2-arah antara Metode dan Dompet: memilih metode selalu
    menyelaraskan dompet bawaannya, dan memilih dompet (termasuk dompet tambahan
    seperti `Dana`) ikut menyelaraskan metode sesuai jenisnya sehingga tidak
    pernah bertabrakan (mis. `Tunai` + `E-Wallet`).
  - Tes baru di `test/quick_add_test.dart` (total 167 tes).

- 2026-12-12 — **Lembar Catat & Detail Transaksi lengkap (merchant, metode, dompet tambahan, keinginan).**
  - `QuickAddSheet`: menambahkan kolom merchant/keterangan (opsional, dengan
    pratinjau logo/ikon), baris pilihan metode bayar + toggle
    Kebutuhan/Keinginan, dan baris pilihan dompet dari database (termasuk dompet
    tambahan buatan user). Saat preset di Beranda diketuk, `kategoriAwal`,
    `metodeAwal`, dan `wantAwal` ikut terbawa otomatis.
  - `DetailTransaksiSheet`: memuat daftar kategori dan dompet dari database
    (bukan hanya kategori/dompet bawaan) dan dibungkus `SingleChildScrollView`.
  - `PresetSheet`: hint nominal diubah ke `22.000` agar seragam dengan format
    titik ribuan di seluruh input.
  - Tes baru di `test/quick_add_test.dart` (total 166 tes).

- 2026-12-12 — **Pemisah ribuan otomatis & perbaikan pembulatan `rupiah(ringkas: true)`.**
  - Menambahkan `RupiahInputFormatter`, `formatRibuan`, dan `parseRupiah` di
    `core/util/rupiah.dart` (titik ribuan otomatis seperti `100.000` /
    `1.500.000`, hanya digit 0–9, batas 12 digit, posisi kursor terjaga saat
    menyunting di tengah angka). Dipasang ke semua kolom Rupiah: `DompetSheet`
    (saldo), `DompetScreen` (target anggaran), `PresetSheet` (nominal preset),
    dan `DetailTransaksiSheet` (nominal transaksi).
  - Memperbaiki pembulatan `rupiah(..., ringkas: true)` memakai bilangan bulat
    setengah-ke-atas (`_ringkasSatuan`), sehingga `5.550.000` tampil `Rp 5,6 jt`
    (bukan `Rp 5,5 jt` akibat galat float IEEE-754) dan `4.850.000` tampil
    `Rp 4,9 jt`.
  - Tes baru di `test/rupiah_input_test.dart` dan `test/layar_test.dart`
    (total 164 tes).

- 2026-12-11 — **Optimasi FPS (TumpukanDompet, cache logo, append halaman Transaksi).**
  - `TumpukanDompet`: posisi geser dipindah ke `ValueNotifier` +
    `ValueListenableBuilder` (hanya membangun ulang lapis `Stack`, bukan
    `Semantics`/`LayoutBuilder` tiap frame) dan tiap `KartuDompet` dibungkus
    `RepaintBoundary` agar kartu yang digeser tidak di-repaint tiap frame.
  - `cariLogoMerchant` (`core/util/merchant_logo.dart`): RegExp diangkat ke
    level modul + cache memoize (batas 512 entri) sehingga lookup berulang saat
    gulir daftar Transaksi jadi O(1).
  - `TransaksiScreen`: `_muatLagi()` menyambung halaman baru secara inkremental
    lewat `_sambungButir` (O(40) per halaman, bukan menyusun ulang seluruh baris
    dari awal) sambil tetap menggabungkan hari yang terbelah di batas halaman.
  - Tes 155 -> 158 (`performa_test`, `tumpukan_dompet_test`, `transaksi_gulir_test`).

- 2026-12-11 — **Ikon aplikasi Panda Penny (Android & iOS).** Mengganti ikon
  bawaan Flutter dengan ikon panda bergaya `docs/Referensi/Logo Refrensi.png`
  memakai palet Penny (`forest` `#243731`/`#27594E` + pendar `lime`
  `#D3F85A`). Sumber utama 1024x1024 disimpan di `app/assets/icon/penny_icon.png`
  dan versi rounded squircle (transparan) di `app/assets/icon/penny_icon_rounded.png`.
  Dipasang ke seluruh 15 berkas `ios/Runner/Assets.xcassets/AppIcon.appiconset/`
  (kotak penuh RGB tanpa alpha, karena iOS memotong squircle otomatis), 5
  ukuran legacy `android/app/src/main/res/mipmap-*/ic_launcher.png` (rounded
  squircle), serta Android Adaptive Icon (`mipmap-anydpi-v26/ic_launcher.xml`,
  `values/ic_launcher_background.xml`, dan `mipmap-*/ic_launcher_foreground.png`).

- 2026-12-11 — **`docs/TESTING.md` baru.** Daftar 20 berkas tes (155 tes)
  dengan isi masing-masing, cara menjalankan, hasil terakhir (155/155
  lulus), angka laju respon, dan yang belum diuji. Ditautkan dari AGENTS.md.

- 2026-12-11 — **Judul tidak ikut tergulir.** Transaksi, Analitik, dan
  Dompet & atur: judul + tombol kembali (dan kolom cari/saring di Transaksi)
  dikunci di atas; dulu ikut tergulir hilang. Tes baru di
  `transaksi_gulir_test` dan `layar_test` (155 tes).

- 2026-12-11 — **Dokumen status disegarkan.** Tabel Status fitur dan Utang
  yang diketahui sudah usang (masih menyebut dompet tak bisa diubah,
  transaksi tak bisa diedit); kini sesuai keadaan. Ditambah bagian "Laju
  respon: latency dan frame time" beserta rencana mengukur jank.

- 2026-12-11 — **Pagination, performa, CRUD lengkap, foto layar.**
  - Transaksi per halaman (keyset) + daftar malas + cari di SQL; dulu dibatasi
    400 baris sehingga transaksi lama tidak pernah tampil.
  - Semua layar menyimpan Future datanya; dulu `future: _muat()` di build
    menjalankan ulang semua query di setiap gambar ulang (sumber lag).
  - Bug ditemukan tes: `setState(() => _data = _muat())` mengembalikan
    Future dan melempar assertion saat data berubah; diperbaiki.
  - Catat bisa pemasukan; Dompet & atur bisa tambah/ubah/hapus dompet dan
    kategori; saringan kategori memakai kategori dari database.
  - Indeks skema v4. Bingkai Linux: F12 / tombol kamera = foto layar
    1170 x 2532, Shift+F12 = dengan bingkai (PNG transparan), ke
    `~/Pictures/Penny/`.
  - Tes 90 -> 152: pagination, performa 20.000 transaksi, guliran,
    pemasukan, atur dompet/kategori, semua layar dan tombolnya, foto layar.

- 2026-12-11 — **Lembar Saring dirapikan + tes CRUD.** Judul dengan "Atur
  ulang", kisi kategori 3 x 2, baris QRIS berlatar, tombol Selesai. Tes baru:
  `quick_add_test` (numpad, simpan, saldo), `detail_transaksi_test` (ubah,
  hapus, batal), `preset_sheet_test` (buat, ubah, hapus dua ketukan),
  `exporter_test` (CSV, PDF, cadangkan, pulihkan, tolak berkas asing), dengan
  pembantu bersama `test/_bantu.dart`. Total 90 tes.

- 2026-12-11 — **Jendela Linux tembus pandang.** Latar abu di luar bingkai
  iPhone dibuang (`BingkaiIphone` tanpa `ColoredBox`); `my_application.cc`
  memakai visual RGBA, latar `FlView` `#00000000`, dan CSS GTK yang membuat
  jendela + header bar transparan tipis. Hyprland (blur aktif) memburamkan
  wallpaper di belakangnya. Tanpa compositor latarnya hitam.

- 2026-12-11 — **Hero Beranda lebih tipis.** Angka sisa jatah (38 px) dan
  tanggal di header kini w500, bukan w600; user menilai terlalu tebal.

- 2026-12-11 — **Avatar anonim jadi putih/abu.** Latar putih ke abu muda,
  siluet abu `onDark`, tanpa garis tepi; versi hijau tenggelam di latar forest.

- 2026-12-11 — **Ringkasan pindah dari Transaksi ke Analitik.** Baris abu
  "Rp X keluar · N transaksi" di bawah judul Transaksi dihapus; Analitik kini
  menampilkan "Siklus ini · Rp X keluar · N transaksi" di bawah judulnya
  (menggantikan teks "Siklus ini" di kanan judul).

- 2026-12-11 — **Beranda dan kartu dompet tidak lagi meniru Refrensi 1**
  (user khawatir plagiasi). Angka jatah rata kiri + baris konteks + pil lime
  Catat; avatar pindah ke kanan; empat tombol bundar dalam kartu putih diganti
  tiga ubin persegi; preset jadi pil satu baris. Kartu dompet sempat diganti
  kartu polos, lalu **dikembalikan persis** atas permintaan user (desain dan
  warnanya dikunci); tanpa kartu itu Beranda terasa kosong.

- 2026-12-11 — **Transaksi disederhanakan (impeccable distill).** Deretan 8
  chip diganti tombol saring + lembar bawah; ringkasan total/jumlah di bawah
  judul; tanda minus dan label "keinginan" dibuang dari baris; total hari
  disembunyikan untuk hari bertransaksi tunggal. Tes alur saring di
  `test/transaksi_saring_test.dart`.
- 2026-12-11 — **Avatar anonim di Beranda.** Ilustrasi wajah
  `avatar_owner.png` diganti `AvatarAnonim` (`core/widgets/avatar_anonim.dart`):
  siluet kepala + bahu `onForest` di lingkaran gradasi `forestCard` ke
  `forestPanel`, digambar `CustomPainter`, dekoratif. Asetnya tidak dihapus.
  Analitik: perbandingan di atas 200% ditulis sebagai kelipatan ("23x lipat").
- 2026-12-11 — **Tes font layar.** `test/font_layar_test.dart` memastikan
  semua teks di Beranda, Transaksi, Analitik, Dompet memakai Poppins (ikon
  Iconsax dikecualikan). Layar yang mengikuti referensi tetap memakai font
  sistem Penny, bukan font referensinya.
- 2026-12-11 — **Analitik dirombak ke gaya referensi (lebih minimalis).**
  Kartu hero lime + grafik batang 7 hari (data `pengeluaranHarian`), dua
  kotak angka (QRIS, keinginan), kategori jadi bar horizontal. 2 tes engine
  baru.
- 2026-12-11 — **Dompet: latar dibalik jadi terang.** User minta warna
  dibalik dari Beranda. Latar forest dan lembar bersudut dibuang; seluruh
  layar `bg`, judul ink, `AnnotatedRegion` dark, kartu dompet tetap hijau.
- 2026-12-11 — **Dompet bergaya Beranda.** Kartu hitam "Total saldo" diganti
  zona forest dengan `TumpukanDompet` (bisa digeser, total di strip lime),
  lalu lembar abu bersudut bulat (`CustomScrollView` +
  `SliverFillRemaining`). Layar membungkus diri dengan
  `AnnotatedRegion` light. Subjudul "Saldo, anggaran, dan cadangan data"
  dibuang.
- 2026-12-11 — **Tampilan lebih minimalis + 68 logo merchant baru.**
  - Pola tunggal untuk daftar: satu kartu putih, baris dipisah garis tipis
    (seperti Transaksi hari ini di Beranda). Dipakai Transaksi (per tanggal)
    dan Dompet (daftar dompet). `TransaksiTile` jadi baris polos.
  - Transaksi: heatmap dibuang, chip datar berlabel pendek (`labelPendek`),
    jumlah catatan hanya saat menyaring.
  - Logo: 88 total (bank, operator, minimarket, resto, transportasi,
    langganan). Pencocokan diperketat ke kata utuh, alias `persis` untuk
    kata sehari-hari. Pemilih logo di sheet preset tersaring oleh ketikan.
    Sumber per berkas di `assets/merchant/SUMBER.md`.
- 2026-12-11 — **Logo resmi di daftar transaksi.** `TransaksiTile` memakai
  `GambarMerchant` (lingkaran 40) menggantikan kotak ikon kategori, jadi
  transaksi Shopee, Gojek, PLN, Indomaret tampil dengan logonya. Merchant
  tanpa logo (warung, Janji Jiwa) tetap ikon kategori.
- 2026-12-11 — **Ikon kategori disamakan dengan ikon pintasan (Iconsax).**
  Ikon Phosphor PNG dibuang (`assets/kategori/` dihapus). `ikonKategori`
  di `kategori.dart` jadi satu-satunya sumber, dengan ikon spesifik dari
  nama (bensin, parkir, listrik, pulsa, internet) dan cadangan untuk
  kategori buatan user. Chip kategori di Catat, sheet preset, dan detail
  transaksi kini berikon. 5 tes baru di `ikon_kategori_test.dart`.
- 2026-12-11 — **Emoji kategori diganti ikon Phosphor Duotone.** Emoji Fluent
  3D keruh di lingkaran 36 pt dan warnanya tidak menyatu. Delapan ikon
  Phosphor (MIT) diwarnai `forestCard` + `sand` dan dirender ke PNG di
  `assets/kategori/`; `emojiUntuk` jadi `ikonKategori`. Logo merchant tidak
  berubah.
- 2026-12-11 — **Seret mouse menggulir daftar di build Linux.** Baris
  "Pengeluaran rutin" tidak bisa digeser dengan mouse karena bawaan desktop
  Flutter mengecualikan mouse dari `dragDevices`. `_SeretMouse` di `main.dart`
  menambahkannya, hanya di Linux. Di HP tidak berubah (sentuhan sudah jalan).
- 2026-12-11 — **Logo merchant dan emoji 3D untuk preset; preset bisa diubah.**
  - Ikon petir yang sama di semua kartu preset diganti `GambarMerchant`.
  - 20 logo merchant (`assets/merchant/`) dan 8 emoji Fluent 3D MIT
    (`assets/emoji/`), sumber dan lisensi di `SUMBER.md` masing-masing.
    DANA dan Janji Jiwa sengaja tidak dibundel (gambar buram / tidak pasti).
  - `PresetSheet` baru; daftar preset di Dompet bisa diketuk + "Tambah preset".
  - **Perbaikan:** Transaksi, Analitik, Dompet dibuka tanpa `Scaffold` sejak
    navbar dibuang (TextField melempar "No Material widget found", tanpa
    warna latar). Kini dibungkus `Scaffold` di `_buka` Beranda.
  - Skema v3 (`presets.merchant`), lihat `LOCAL_ARCHITECTURE.md`.

- 2026-12-11 — **Bilah status di bingkai iPhone + perbaikan iOS.** Jam, sinyal,
  Wi-Fi, baterai di `BingkaiIphone`, warnanya dibaca dari deklarasi layar.
  Beranda kini mendeklarasikan `SystemUiOverlayStyle.light`; sebelumnya
  tidak ada layar yang mendeklarasikannya, sehingga di iPhone asli jam
  Beranda hitam di atas forest. `test/bingkai_iphone_test.dart` (5 tes).

- 2026-12-11 — **Bingkai iPhone 13 untuk build Linux.** `BingkaiIphone` baru,
  digambar sendiri tanpa paket (poni, tombol samping, garis beranda). Ukuran
  jendela bawaan Linux 470 x 920 (`linux/runner/my_application.cc`); di
  Hyprland jendela ditata otomatis dan bingkai ikut menyesuaikan.

- 2026-12-11 — **Kartu dompet bisa diganti dengan geser.**
  - `TumpukanDompet` baru menggantikan ketuk-untuk-ganti di Beranda (dulu ketuk
    mengganti kartu tanpa animasi dan tanpa tanda ada kartu lain).
  - `KartuDompet`: parameter `jenis` dan `onTap` dibuang, lapis sand pindah
    ke `TumpukanDompet`, tambah `redup` dan `tinggi()`.
  - `test/tumpukan_dompet_test.dart`: 16 tes (geser, lempar, tahanan ujung,
    ketuk, semantik, papan ketik, kurangi gerak, nama kosong, satu dompet).
  - Dokumen ini dibetulkan: navbar dan "4 tab" sudah lama tidak ada; font
    Poppins, bukan Onest.

- 2026-12-10 — **Perombakan total: FreightIntel AI menjadi Penny.**
  - Domain logistik dibuang seluruhnya: 10 layar lama (`shipments`, `vendors`,
    `customers`, `dashboard`, `finance`, `insight`, `notifications`, `reports`,
    `settings`, `auth`), `local_database.dart`, `local_session.dart`,
    `core/analytics`, dan `core/export` lama.
  - Skema 10 tabel enterprise diganti 4 tabel pribadi (`accounts`,
    `budget_cycles`, `transactions`, `presets` + `app_meta`).
  - `PennyEngine` baru: Jatah Aman Hari Ini, MoodState 4 tingkat, tren 7 hari,
    kebocoran QRIS, rata-rata harian, distribusi kategori, needs vs wants.
    Diuji `test/penny_engine_test.dart` — **10/10 lulus**.
  - 4 tab baru + `QuickAddSheet` numpad + maskot `PennyMascot` 4 ekspresi.
  - `PennyExporter`: PDF (`package:pdf`), CSV, cadangan & pulihkan JSON.
  - Identitas: paket `penny`, `com.penny.app` (Android & iOS), label "Penny",
    URL scheme `penny://`. Perubahan Linux desktop dari percobaan sebelumnya
    di-reset sesuai instruksi.
