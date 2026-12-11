# AGENTS.md — Aturan untuk AI yang menyunting repo ini

> Baca ini lebih dulu. Berlaku untuk semua agent AI (Claude, GPT, Gemini, dll).
> Arsitektur data: [`docs/LOCAL_ARCHITECTURE.md`](docs/LOCAL_ARCHITECTURE.md).
> Keadaan layar: [`docs/FRONTEND.md`](docs/FRONTEND.md).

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
  `green #17A55B` / `loss #E0523D` = arti data.
- **Satu kartu gelap (`inkDeep`) per layar** untuk hal terpenting.
- **Hierarki angka:** hero 30px, KPI sekunder 19px (rasio ~1,6x). Menaikkan
  KPI sekunder ke 24+ membuat layar terasa "besar-besar" (user menolak ini).
- **Bobot angka w700** dengan tracking negatif; pill/tombol kecil tetap w800.
- **Token desain saja** dari `lib/core/theme/app_theme.dart`; jangan hard-code hex.
- **`Pressable`** untuk semua elemen interaktif (scale + haptic).
- **Setiap penulisan SQLite wajib `PennyDatabase.instance.notifyChanged()`**,
  kalau tidak layar tidak menyegarkan angkanya.
- **Tanpa navbar.** Beranda satu layar; Transaksi, Analitik, Dompet dibuka
  dari 4 pintasan di Beranda. Jangan kembalikan navbar tanpa diminta.
- **Geser kartu dompet hanya memilih kartu yang dilihat**, tidak menyaring
  transaksi dan tidak mengubah angka jatah. Lihat `docs/FRONTEND.md`.
- **Layar berlatar atas gelap wajib membungkus dirinya dengan
  `AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.light)`**
  (contoh: Beranda). Tanpa itu jam iPhone hitam di atas latar gelap, dan
  bingkai iPhone di Linux ikut menampilkan teks gelap.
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
  (`BingkaiIphone`, hanya di Linux). Ubah ukuran jendela di
  `linux/runner/my_application.cc` butuh build ulang penuh.
- Aset baru / perubahan `pubspec.yaml` butuh **build ulang penuh**.
- Uji: `cd app && XDG_CONFIG_HOME=/tmp flutter test --no-pub`.
  Hook `sqlite3` di `pubspec.yaml` memakai `libsqlite3.so.0` sistem supaya
  test jalan tanpa jaringan.
- **Web tidak didukung** — `PennyDatabase.init()` menolaknya dengan pesan jelas.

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
2. `flutter test` lulus.
3. Aplikasi dijalankan dan alur yang diubah benar-benar diklik.
4. Dokumen diperbarui sesuai RULE 0.
