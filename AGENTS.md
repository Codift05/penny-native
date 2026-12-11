# AGENTS.md — Aturan untuk AI yang menyunting repo ini

> Baca ini lebih dulu. Berlaku untuk semua agent AI (Claude, GPT, Gemini, dll).
> Arsitektur data: [`docs/LOCAL_ARCHITECTURE.md`](docs/LOCAL_ARCHITECTURE.md).
> Keadaan layar: [`docs/FRONTEND.md`](docs/FRONTEND.md).
> Daftar tes dan hasil terakhir: [`docs/TESTING.md`](docs/TESTING.md).

## RULE 0 — Dokumentasi wajib
Setiap perubahan aplikasi HARUS disertai pembaruan dokumen **dalam perubahan
yang sama**:
- Perubahan UI → `docs/FRONTEND.md`
- Perubahan data/logika → `docs/LOCAL_ARCHITECTURE.md`
- Keputusan/konvensi baru → berkas ini
- Tambahkan baris bertanggal di **Changelog** `docs/FRONTEND.md`

Perubahan tanpa dokumentasi dianggap belum selesai. User sering berganti AI;
dokumen inilah yang membuat agent berikutnya paham tanpa membaca semua kode.

## Proyek dalam satu kalimat
**Penny** — pencatat keuangan pribadi Flutter (Android/iOS), **satu pengguna,
100% lokal di perangkat (SQLite)**, tanpa backend, akun, atau hosting.

## Yang sengaja TIDAK ada (jangan ditambahkan tanpa diminta)
Perusahaan, cabang, pengguna, peran/izin, log aktivitas, shipment, vendor,
customer, login, dan panggilan HTTP apa pun saat runtime. Semuanya dibuang
pada perombakan 10 Des 2026 dari aplikasi freight forwarding sebelumnya.

## Konvensi keras
- **Copy UI Bahasa Indonesia.**
- **Anti AI-slop:** tanpa label ALL-CAPS ber-letterSpacing, tanpa em-dash di
  teks UI, **tanpa angka karangan** — semua angka dihitung dari SQLite.
- **Dua peran warna jangan tertukar:** `lime #D3F85A` = aksi interaktif;
  `green #17A55B` / `loss #E0523D` = arti data. Pengecualian yang disetujui
  user: strip kartu dompet dan kartu hero Analitik (gradasi lime, dari
  referensi). Jangan menambah bidang lime non-interaktif lain.
- **Satu kartu gelap (`inkDeep`) per layar** untuk hal terpenting.
- **Hierarki angka:** hero 30px, KPI sekunder 19px (rasio ~1,6x). Menaikkan
  KPI sekunder ke 24+ membuat layar terasa "besar-besar" (user menolak ini).
- **Bobot angka w700** dengan tracking negatif; pill/tombol kecil tetap w800.
  Pengecualian: angka hero Beranda (38 px) dan tanggal header w500, user
  menilai versi tebalnya terlalu bold.
- **Font hanya Poppins** (`numStyle`/tema); referensi visual tidak mengubah
  font. Onest khusus wordmark di `logo_mark.dart`. Dijaga `font_layar_test`.
- **Token desain saja** dari `lib/core/theme/app_theme.dart`; jangan hard-code hex.
- **Judul layar push dikunci di atas:** `SafeArea > Column[judul,
  Expanded(daftar gulir)]`, jangan taruh judul dan tombol kembali di dalam
  ListView/CustomScrollView.
- **`Pressable`** untuk semua elemen interaktif (scale + haptic).
- **Setiap penulisan SQLite wajib `PennyDatabase.instance.notifyChanged()`**,
  kalau tidak layar tidak menyegarkan angkanya.
- **Tanpa navbar.** Beranda satu layar; Transaksi, Analitik, Dompet dibuka
  dari 3 ubin pintasan, Catat dari pil lime di samping angka jatah. Jangan
  kembalikan navbar tanpa diminta.
- **Referensi = inspirasi, bukan cetakan.** User takut plagiasi, jadi susunan
  Beranda dibuat berbeda dari `docs/Referensi/Refrensi 1.png`: jangan
  kembalikan angka di tengah, avatar di kiri, atau empat tombol bundar dalam
  satu kartu.
- **Desain dan warna `KartuDompet`/`TumpukanDompet` dikunci user.** Sempat
  diganti kartu polos dan ditolak keras. Jangan ubah tanpa diminta.
- **Geser kartu dompet hanya memilih kartu yang dilihat**, tidak menyaring
  transaksi dan tidak mengubah angka jatah. Lihat `docs/FRONTEND.md`.
- **Layar berlatar atas gelap wajib membungkus dirinya dengan
  `AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.light)`**
  (contoh: Beranda). Tanpa itu jam iPhone hitam di atas latar gelap, dan
  bingkai iPhone di Linux ikut menampilkan teks gelap.
- **Daftar = satu kartu putih, baris dipisah garis tipis** (`Divider`
  `AppColors.line`), bukan satu kartu per baris. Lihat Beranda, Transaksi,
  Dompet. User minta tampilan minimalis, tidak ramai.
- **Alias logo baru:** nama yang juga kata sehari-hari (Mandiri, Jago,
  Steam) masuk `persis`, bukan `alias`; tambahkan tes "kata sehari-hari".
- **Tanpa foto atau wajah karangan:** avatar pengguna = `AvatarAnonim`
  (siluet). User menolak ilustrasi wajah.
- **Logo merek hanya untuk merchant yang dipilih user.** Jangan menebak
  merek dari nama preset/kategori ("Kopi" bukan Starbucks). Logo baru: taruh
  di `assets/merchant/`, daftarkan di `daftarLogoMerchant`, catat sumbernya di
  `assets/merchant/SUMBER.md`.
- **Ikon kategori hanya dari `ikonKategori`** (`lib/core/util/kategori.dart`,
  Iconsax Linear, gaya sama dengan tombol pintasan). Jangan menambah set
  ikon atau emoji kedua; user sudah menolak emoji 3D dan ikon Phosphor.
  Kategori atau kata baru: tambahkan di fungsi itu dan ujinya.
- **Layar yang dibuka lewat push butuh `Scaffold`** (lihat `_buka` di
  Beranda); tanpa itu TextField melempar "No Material widget found".
- **Tanpa Co-Authored-By Claude** di commit (aturan user).

## Logika yang paling mudah dirusak
`lib/core/budget/penny_engine.dart` — rumus **Jatah Aman Hari Ini**.
Pembilangnya memakai sisa anggaran **sebelum** belanja hari ini. Kalau diubah
jadi "sesudah", angka jatah ikut menyusut tiap kali user jajan sehingga tidak
pernah menjawab "hari ini boleh habis berapa". Ada 10 pengujian yang menjaga
ini; jalankan sebelum dan sesudah menyentuhnya.

## Cara menjalankan
- Emulator AVD `iphone_13` (skin iPhone 13, 1170x2532 @460dpi = 390x844pt).
  **AVD disimpan di `/home/mip/.avd-data/`**, bukan `~/.android/avd/`; berkas
  `.ini`-nya menunjuk ke sana. Skin ada di `android-sdk/skins/iphone_13/`.
- `flutter run -d emulator-5554`. Hot reload = SIGUSR1, hot restart = SIGUSR2.
- Tanpa emulator: `flutter run -d linux`, tampil dalam bingkai iPhone 13
  (`BingkaiIphone`, hanya di Linux). Jendelanya sengaja tembus pandang
  (visual RGBA + CSS di `my_application.cc`) supaya blur Hyprland terlihat;
  jangan kembalikan latar solid di `BingkaiIphone`. F12 / tombol kamera di
  pojok jendela memotret layar (1170 x 2532), Shift+F12 dengan bingkai, ke
  `~/Pictures/Penny/`. Bingkai ada di atas Navigator: jangan pakai Tooltip
  (tidak ada Overlay). Ubah ukuran jendela di
  `linux/runner/my_application.cc` butuh build ulang penuh.
- Aset baru / perubahan `pubspec.yaml` butuh **build ulang penuh**.
- Uji: `cd app && XDG_CONFIG_HOME=/tmp flutter test --no-pub`.
  Hook `sqlite3` di `pubspec.yaml` memakai `libsqlite3.so.0` sistem supaya
  test jalan tanpa jaringan.
- **Web tidak didukung** — `PennyDatabase.init()` menolaknya dengan pesan jelas.

## Performa (jangan dirusak)
- **Jangan `future: _muat()` di dalam `build`.** Simpan Future di state
  (`late Future<X> _data = _muat();`) dan ganti hanya saat `changeTick`.
  Pakai `setState(() { _data = _muat(); })` dengan kurung kurawal: versi
  panah mengembalikan Future dan Flutter melempar assertion.
- **Daftar panjang wajib per halaman** lewat `TransaksiRepository.halaman`
  (keyset) dan `SliverList.builder`; jangan `query(...)` seluruh tabel lalu
  menyaring di Dart.
- `test/performa_test.dart` mengisi 20.000 transaksi dan memberi batas waktu;
  kalau gagal, ada query tanpa indeks atau memuat seluruh tabel.
- Istilah dan angka: lihat "Laju respon: latency dan frame time" di
  `docs/FRONTEND.md`. Latency query sudah diukur; **frame time (jank) belum**,
  rencananya tertulis di sana.

## Tes
- Daftar lengkap per berkas, hasil terakhir, dan yang belum diuji ada di
  `docs/TESTING.md`. **Tambah tes = perbarui tabel dan baris "Hasil
  terakhir" di sana** (bagian dari RULE 0).
- Pembantu bersama `test/_bantu.dart`: `siapkanDb`, `pasang` (membuka widget
  sebagai halaman di atas halaman dasar, supaya `Navigator.pop` aman),
  `segarkan`, `saldo`.
- Query SQLite di widget test butuh `t.runAsync`; spinner yang berputar
  membuat `pumpAndSettle` tidak pernah selesai, pakai `pump` berdurasi.

## Jebakan yang sudah memakan waktu
- **`pkill -f "flutter run ..."` membunuh shell-nya sendiri** karena polanya
  cocok dengan baris perintah pkill. Pakai kelas karakter: `run -d chro[m]e`.
  Sama untuk `pgrep -f qemu-system` (pakai `pgrep -c -x qemu-system-x86_64`).
- **`am force-stop` membuang kode hasil hot reload/restart.** Setelah
  force-stop, emulator menjalankan APK hasil install terakhir. Untuk menguji
  kode terbaru dari kondisi dingin, jalankan ulang `flutter run`.
- **`/tmp` dibersihkan saat tanggal berganti**; jangan simpan log di sana.
- **RAM 14 GB, pernah OOM** gara-gara Gradle `-Xmx8G`. Sekarang dikunci `-Xmx2G`
  + `org.gradle.daemon=false`. Jangan dinaikkan.
- **`avdmanager` bisa menulis AVD ke `~/.config/.android/avd/`**, bukan
  `~/.android/avd/`, sehingga `emulator -list-avds` kosong padahal avdmanager
  bilang "already exists".
- **`flutter analyze` tidak menangkap list `static const` yang ditimpa saat
  runtime** — itu baru meledak saat dijalankan.

## iOS
`.ipa` dibangun GitHub Actions (`.github/workflows/build-ios.yml`, macOS),
lalu dipasang ke iPhone dengan `xtool install`. **Tidak bisa dibangun dari
mesin Linux ini.** URL scheme `penny://` sudah terdaftar di `Info.plist`.

## Sebelum selesai
1. `flutter analyze lib test` bersih.
2. `flutter test` lulus, dan `docs/TESTING.md` diperbarui bila jumlah tes berubah.
3. Aplikasi dijalankan dan alur yang diubah benar-benar diklik.
4. Dokumen diperbarui sesuai RULE 0.
