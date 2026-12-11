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
`skeletonizer` · `pdf` · `path_provider` · `open_filex`.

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

Tanpa navbar. `BerandaScreen` adalah `home`; tombol lime **Catat** di samping
angka jatah dan tiga ubin pintasan (Transaksi, Analitik, Dompet) membuka sheet
atau layar penuh.

| Layar | Isi |
|---|---|
| **Beranda** | Komposisi sengaja **berbeda** dari `docs/Referensi/Refrensi 1.png` (permintaan user, takut plagiasi). Zona forest: salam kecil + tanggal di kiri, avatar di kanan; angka **Sisa jatah hari ini** rata kiri dengan baris "dari {jatah harian} · N hari lagi" (dari mesin) dan pil lime **Catat** di kanan bawahnya; tumpukan kartu dompet (lihat bawah). Lembar abu bersudut bulat: tiga ubin putih persegi terpisah (ikon kiri atas, label kiri bawah), Transaksi hari ini, Pengeluaran rutin sebagai pil satu baris (logo, nama, nominal). Jangan kembalikan angka di tengah, avatar di kiri, atau empat tombol bundar dalam satu kartu |
| **Transaksi** | Judul saja, tanpa baris ringkasan abu (dipindah ke Analitik atas permintaan user). Kolom cari + tombol saring bundar (ink bila ada saringan aktif) yang membuka lembar bawah: chip kategori berikon + sakelar "Hanya QRIS". Saringan aktif tampil sebagai chip ink dengan ikon silang untuk melepas. Daftar: satu kartu per tanggal, total hari hanya bila transaksinya lebih dari satu. Baris: logo/ikon, merchant, "metode · jam", nominal tanpa tanda minus (pemasukan "+" hijau); label "keinginan" hanya di detail dan Analitik |
| **Analitik** | Mengikuti `docs/Referensi/Refrensi Analytic bar.png`. Di bawah judul: baris abu "Siklus ini · Rp X keluar · N transaksi" (total pengeluaran siklus + `jumlahTransaksiSiklus`). Kartu hero gradasi lime (lime pucat ke lime): "Pengeluaran 7 hari", total 30 px, "naik/turun x% dari 7 hari sebelumnya" (disembunyikan bila minggu lalu 0), 7 batang putih transparan per hari (hari ini lebih pekat, label tebal). Dua kotak angka 22 px: % pengeluaran lewat QRIS (+ jumlah transaksi) dan % masuk keinginan (+ nominal). Kartu "Kategori teratas": bar horizontal `forestCard` di atas `surfaceAlt`, persen + nominal. Donut, kartu hitam QRIS, dan catatan kaki dibuang |
| **Dompet & atur** | Kebalikan Beranda (permintaan user, supaya tidak monoton): latar terang `bg` di seluruh layar, judul ink, lalu `TumpukanDompet` hijau yang sama (strip lime memuat total semua dompet, jadi tidak ada angka total terpisah; kartu ini satu-satunya elemen gelap), lalu daftar dompet (satu kartu bergaris pemisah, sama dengan preset), target anggaran (bisa diubah: nominal + tanggal mulai siklus), preset, Export PDF/CSV, Cadangkan, Pulihkan |

## Input kilat (< 5 detik)

`QuickAddSheet` dibuka dari pintasan **Catat** di Beranda.
Numpad sendiri (tanpa papan ketik sistem), preset satu ketuk, kategori satu
ketuk, metode **default QRIS**, dan toggle Kebutuhan/Keinginan. Menerima
`nominalAwal`/`merchantAwal`/`sumber` supaya OCR struk dan penangkapan
notifikasi nanti tinggal memanggilnya dengan form pra-isi.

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
| Jatah Aman Hari Ini + mood | **Selesai**, diuji 10/10 |
| Beranda + 4 pintasan + input kilat | **Selesai**, analyze bersih |
| Tumpukan kartu dompet (geser) | **Selesai**, 16 widget test |
| Logo merchant + ikon kategori di preset, edit preset di Dompet | **Selesai**, 15 tes |
| Export PDF/CSV, cadangan & pulihkan | **Selesai**, belum diuji di perangkat |
| Maskot 4 ekspresi | **Selesai** (CustomPainter) |
| URL scheme `penny://` | Terdaftar di `Info.plist`; penanganannya di aplikasi belum ada |
| Notification Listener Android | **Belum** |
| Share-to-Record OCR | **Belum** |
| Widget iOS WidgetKit | **Belum** |

## Utang yang diketahui

- Tab Dompet belum bisa menambah/mengubah dompet & preset (baru menampilkan).
- Saldo akun belum berkurang otomatis saat transaksi dicatat.
- Transaksi belum bisa diubah atau dihapus setelah tersimpan.
- Tipe `income` dan `transfer` sudah ada di skema tetapi belum punya UI.

## Changelog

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
