# Penny

Pencatat keuangan pribadi untuk Android & iOS. **Satu pengguna, berjalan
sepenuhnya di perangkat** — tanpa server, tanpa akun, tanpa biaya hosting.

Dibuat untuk satu masalah yang nyata: uang habis pelan-pelan lewat QRIS tanpa
terasa. Penny menjawabnya dengan satu angka di layar depan —
**Jatah Aman Hari Ini**.

```
jatah harian = sisa anggaran siklus ÷ sisa hari siklus
```

Kalau kemarin boros, jatah hari ini otomatis mengecil. Kalau hemat, besok
melonggar. Tidak ada ceramah, hanya satu angka dan satu maskot yang ekspresinya
berubah mengikuti pemakaian.

## Isi

- **Beranda** — Jatah Aman Hari Ini, sisa anggaran, terpakai hari ini,
  transaksi QRIS, rata-rata harian, tren 7 hari, transaksi hari ini
- **Transaksi** — riwayat per tanggal, heatmap 5 minggu, cari & filter
- **Analitik** — kebocoran QRIS, distribusi kategori, Kebutuhan vs Keinginan
- **Dompet & atur** — saldo dompet, target anggaran & tanggal siklus, preset,
  export PDF/CSV, cadangkan & pulihkan JSON
- **Catat kilat** — numpad sendiri, preset satu ketuk, default QRIS

## Dokumentasi

- [`docs/LOCAL_ARCHITECTURE.md`](docs/LOCAL_ARCHITECTURE.md) — skema SQLite,
  rumus Jatah Aman, export & cadangan
- [`docs/FRONTEND.md`](docs/FRONTEND.md) — peta layar, status fitur, changelog
- [`AGENTS.md`](AGENTS.md) — aturan untuk AI yang menyunting repo ini

## Menjalankan

```bash
cd app
flutter pub get
flutter run -d emulator-5554     # atau perangkat Android/iOS
```

Uji logika anggaran (tanpa perangkat, tanpa jaringan):

```bash
cd app && XDG_CONFIG_HOME=/tmp flutter test --no-pub
```

Web tidak didukung: data memakai SQLite perangkat.

## Privasi

Tidak ada data yang meninggalkan perangkat. Tidak ada analitik, tidak ada
telemetri, tidak ada permintaan jaringan saat runtime — font pun dibundel di
dalam aplikasi. Berkas export dan cadangan hanya tersimpan di perangkat sampai
kamu sendiri membagikannya.
