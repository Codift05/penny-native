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
  transaksi/transaksi_screen.dart  # riwayat per tanggal, heatmap, cari, filter
  transaksi/transaksi_tile.dart
  analitik/analitik_screen.dart # kebocoran QRIS, donut kategori, needs vs wants
  dompet/dompet_screen.dart     # saldo, anggaran, preset, export & cadangan
  quick_add/quick_add_sheet.dart   # numpad input kilat
```

## Layar

Tanpa navbar. `BerandaScreen` adalah `home`; empat pintasan di lembar
putihnya (Catat, Transaksi, Analitik, Dompet) membuka sheet atau layar penuh.

| Layar | Isi |
|---|---|
| **Beranda** | Zona forest: sapaan, angka **Sisa jatah hari ini**, tumpukan kartu dompet (lihat bawah). Lembar abu bersudut bulat: kartu putih 4 pintasan, Transaksi hari ini, Pengeluaran rutin (preset) |
| **Transaksi** | Riwayat dikelompokkan per tanggal (Hari ini/Kemarin/tanggal), heatmap 5 minggu, pencarian merchant/kategori, filter kategori + "QRIS saja" |
| **Analitik** | Kartu gelap kebocoran QRIS (porsi & rata-rata sekali bayar), donut distribusi kategori + legenda, rasio Kebutuhan vs Keinginan |
| **Dompet & atur** | Total saldo, daftar dompet, target anggaran (bisa diubah: nominal + tanggal mulai siklus), preset, Export PDF/CSV, Cadangkan, Pulihkan |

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

**Tinggi:** `KartuDompet.tinggi(context, lebar)` = lebar / 2,05 + perkiraan
strip lime (ikut skala teks sistem, sengaja longgar). Badan kartu `Expanded`,
jadi kelonggaran diserap badan dan strip tidak pernah meluber. Kolom luar kartu
**wajib** `CrossAxisAlignment.stretch`; tanpa itu badan menyusut selebar teks
saldo (bug yang sempat terjadi).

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
