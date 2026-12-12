<div align="center">

<img src="app/assets/icon/penny_icon_rounded.png" alt="Ikon Penny" width="112" />

# Penny

**Pencatat keuangan pribadi 100% lokal untuk Android & iOS.**
Tanpa server, tanpa akun, tanpa biaya hosting — semua angka dihitung langsung dari SQLite di perangkat.

<p>
  <img src="https://img.shields.io/badge/Flutter-Material%203-243731?style=flat-square&logo=flutter&logoColor=D3F85A" alt="Flutter" />
  <img src="https://img.shields.io/badge/Storage-SQLite%20Offline-27594E?style=flat-square&logo=sqlite&logoColor=D3F85A" alt="SQLite Offline" />
  <img src="https://img.shields.io/badge/Tests-167%20Passing-17A55B?style=flat-square" alt="167 Tests Passing" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-D3F85A?style=flat-square&labelColor=141414" alt="MIT License" /></a>
</p>

</div>

---

## Tampilan

<div align="center">
<table>
  <tr>
    <td align="center" width="33%">
      <img src="screenshots/beranda.png" alt="Beranda Penny" width="230" /><br />
      <sub><b>Beranda</b> — Jatah harian, kartu dompet geser, & preset</sub>
    </td>
    <td align="center" width="33%">
      <img src="screenshots/analitik.png" alt="Analitik Penny" width="230" /><br />
      <sub><b>Analitik</b> — Tren 7 hari, QRIS, keinginan, & kategori</sub>
    </td>
    <td align="center" width="33%">
      <img src="screenshots/preset.png" alt="Preset dan Logo Merchant" width="230" /><br />
      <sub><b>Dompet & Preset</b> — 88+ logo merchant & atur anggaran</sub>
    </td>
  </tr>
</table>
</div>

---

## Konsep Inti: Jatah Aman Hari Ini

Dibuat untuk satu masalah yang nyata: uang habis pelan-pelan lewat QRIS tanpa terasa. Penny menjawabnya dengan satu angka di layar depan — **Jatah Aman Hari Ini**.

```text
jatah harian = sisa anggaran siklus (sebelum belanja hari ini) ÷ sisa hari siklus
```

Kalau kemarin boros, jatah hari ini otomatis mengecil. Kalau hemat, besok melonggar. Siklus anggaran mengikuti tanggal gajian (1–28), bukan selalu tanggal 1 kalender.

## Fitur Utama

- **Beranda** — Sisa Jatah Aman Hari Ini, tombol kilat **Catat**, tumpukan kartu dompet yang bisa digeser, transaksi hari ini, dan pil pengeluaran rutin satu ketuk.
- **Catat Kilat (< 5 detik)** — Mode **Keluar / Masuk**, numpad sendiri (tanpa keyboard sistem), preset satu ketuk, metode default QRIS, dan penanda Kebutuhan / Keinginan.
- **Transaksi** — Riwayat per tanggal dengan pagination keyset (40 baris per halaman), pencarian SQL real-time, lembar saring kategori & QRIS, serta ubah/hapus transaksi yang otomatis mengoreksi saldo dompet.
- **Analitik** — Grafik pengeluaran 7 hari vs 7 hari sebelumnya, persentase pengeluaran lewat QRIS, porsi keinginan, dan kategori teratas.
- **Dompet & Atur** — Kelola dompet, kategori, target anggaran & tanggal mulai siklus, preset dengan **88+ logo merchant Indonesia**, serta **Export PDF/CSV** dan **Cadangkan / Pulihkan JSON**.

## Performa & Pengujian

Diuji pada **20.000 transaksi** (setara ~5 tahun pemakaian berat) dengan indeks SQLite dan pagination keyset:

| Aksi | Waktu rata-rata | Batas tes |
|---|---:|---:|
| Halaman pertama Transaksi | `0,8 ms` | `< 40 ms` |
| Halaman ke-475 (setelah baris 19.000) | `1,7 ms` | `< 40 ms` |
| Saring kategori + QRIS | `0,5 ms` | `< 40 ms` |
| Cari teks di SQL | `1,0 ms` | `< 150 ms` |
| Ringkasan Beranda | `5,2 ms` | `< 60 ms` |
| Semua metrik Analitik | `11,4 ms` | `< 100 ms` |

Total saat ini: **167/167 tes lulus** (`flutter analyze` bersih). Rincian lengkap ada di [`docs/TESTING.md`](docs/TESTING.md).

## Menjalankan

```bash
cd app
flutter pub get
flutter run -d emulator-5554     # Android / iOS
flutter run -d linux             # pratinjau desktop dalam bingkai iPhone 13 (F12 = foto layar)
```

Menjalankan seluruh tes (tanpa perangkat, tanpa jaringan):

```bash
cd app && XDG_CONFIG_HOME=/tmp flutter test --no-pub
```

> Web tidak didukung karena seluruh data tersimpan di SQLite perangkat.

## Dokumentasi

- [`docs/LOCAL_ARCHITECTURE.md`](docs/LOCAL_ARCHITECTURE.md) — skema SQLite v4, rumus Jatah Aman, export & cadangan
- [`docs/FRONTEND.md`](docs/FRONTEND.md) — peta layar, desain komponen, status fitur, dan changelog
- [`docs/TESTING.md`](docs/TESTING.md) — daftar 21 berkas tes (167 tes) dan hasil benchmark
- [`AGENTS.md`](AGENTS.md) — aturan dan konvensi repo untuk AI

## Privasi

Tidak ada data yang meninggalkan perangkat. Tidak ada analitik, tidak ada telemetri, tidak ada permintaan jaringan saat runtime — seluruh font dan aset dibundel lokal di dalam aplikasi. Berkas export dan cadangan hanya tersimpan di perangkat sampai kamu sendiri membagikannya.

## Lisensi

Dirilis di bawah lisensi [MIT](LICENSE).
