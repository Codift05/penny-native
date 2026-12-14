<div align="center">

<img src="app/assets/icon/penny_icon_rounded.png" alt="Ikon Penny" width="112" />

# Penny

**Pencatat keuangan pribadi 100% lokal untuk Android & iOS.**
Tanpa server, tanpa akun, tanpa biaya langganan — semua data dan perhitungan berjalan langsung di SQLite perangkatmu.

<p>
  <img src="https://img.shields.io/badge/Flutter-Material%203-243731?style=flat-square&logo=flutter&logoColor=D3F85A" alt="Flutter" />
  <img src="https://img.shields.io/badge/Storage-SQLite%20Offline-27594E?style=flat-square&logo=sqlite&logoColor=D3F85A" alt="SQLite Offline" />
  <img src="https://img.shields.io/badge/Merchants-88%2B%20Logo-243731?style=flat-square&labelColor=141414&color=D3F85A" alt="88+ Merchant Logos" />
  <img src="https://img.shields.io/badge/Tests-175%20Passing-17A55B?style=flat-square" alt="175 Tests Passing" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-D3F85A?style=flat-square&labelColor=141414" alt="MIT License" /></a>
</p>

<p>
  <a href="https://penny.web.id"><b>Unduh di penny.web.id</b></a> ·
  <a href="https://github.com/Codift05/penny-native/releases/tag/v2.0.0">Rilis v2.0.0 (Android &amp; iOS)</a> ·
  <a href="https://saweria.co/mippp">Dukung via Saweria</a> ·
  <a href="https://ko-fi.com/mipmipp">Traktir di Ko-fi</a>
</p>

</div>

---

## Tampilan Aplikasi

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

## Mengapa Penny?

Penny dibuat untuk satu masalah sehari-hari yang nyata: uang habis pelan-pelan lewat QRIS tanpa terasa. Alih-alih grafik rumit, Penny menjawabnya dengan satu angka jujur di layar depan — **Jatah Aman Hari Ini**.

```text
jatah harian = sisa anggaran siklus (sebelum belanja hari ini) ÷ sisa hari siklus
```

- **Otomatis menyesuaikan:** boros kemarin membuat jatah hari ini mengecil; hemat hari ini membuat besok melonggar.
- **Ikut tanggal gajian:** siklus anggaran bisa dimulai tanggal 1–28, bukan terpaku tanggal 1 kalender.
- **Siap pakai bersih:** instalasi baru dimulai dari **Rp 0** tanpa saldo atau transaksi palsu.

---

## Fitur Utama

- **Onboarding 1 Layar & Beranda Minimalis** — Layar sambutan ringkas khusus pemakaian pertama kali, Sisa Jatah Aman Hari Ini (bisa diketuk langsung untuk atur anggaran, otomatis segar tiap 00.00 & saat aplikasi dibuka kembali), tombol cepat **Catat**, tumpukan kartu dompet yang bisa digeser, 3 ubin pintasan dikunci di atas, transaksi hari ini, dan pil pengeluaran rutin satu ketuk.
- **Catat Kilat Lengkap (< 5 detik)** — Mode **Keluar / Masuk**, numpad sendiri (format titik ribuan otomatis `100.000`), kolom merchant + pemilih **kisi 4 kolom 88+ logo merchant**, kategori dari database, toggle **Kebutuhan / Keinginan**, pilihan **Dompet & Metode** sinkron 2 arah, serta konfirmasi centang **Tersimpan** + haptic.
- **Riwayat Transaksi Bulanan & Cepat** — Bawaan tersaring per bulan (`< Bulan Tahun >` + tombol `Semua`) lengkap dengan kartu ringkasan bulan dan total pengeluaran tiap tanggal, pagination keyset (40 baris/halaman), pencarian SQL lintas bulan, lembar saring kategori & QRIS, serta ubah/hapus transaksi yang otomatis mengoreksi saldo dompet terkait.
- **Analitik Bulanan & Rincian Harian** — Pemilih bulan, grafik batang 7 hari interaktif (ketuk batang untuk melihat nominal harian), persentase transaksi QRIS, porsi pengeluaran Keinginan, peringkat kategori teratas dengan animasi bar halus, serta kartu **Rincian per hari**.
- **Dompet, Kategori, Preset, & Data** — Tambah/ubah/hapus dompet, kategori, preset, target anggaran, **Export PDF & CSV**, serta **Cadangkan & Pulihkan JSON** langsung di perangkat.

---

## 88+ Logo Merchant Indonesia Siap Pakai

Penny membundel **88 logo merchant populer** langsung di dalam aplikasi (100% offline, tanpa unduh gambar dari internet) yang bisa dipilih lewat kisi 4 kolom + kolom pencarian di lembar **Catat**, **Ubah Transaksi**, dan **Preset**:

| Kategori | Contoh Merchant Terbundel |
|---|---|
| **Minimarket & Retail** | Indomaret, Alfamart, Alfamidi, Lawson, FamilyMart, Circle K, Hypermart, Transmart, IKEA, Uniqlo, Gramedia |
| **Ojek & E-Commerce** | Gojek (GoFood/GoPay), Grab (GrabFood), Shopee (ShopeePay), Tokopedia, TikTok Shop, Lazada, Bukalapak |
| **Kopi & F&B** | Kopi Kenangan, Fore Coffee, Janji Jiwa, Starbucks, Point Coffee, Mixue, J.CO, McDonald's, KFC, Subway, Yoshinoya |
| **Bank & E-Wallet** | BCA, Bank Mandiri, BRI, BNI, BSI, CIMB Niaga, Bank Jago, SeaBank, OVO, LinkAja |
| **Tagihan, Pulsa & BBM** | PLN (Token/Listrik), Pertamina, Shell, Telkomsel, Indosat, XL, AXIS, Smartfren, IndiHome, Biznet |
| **Transportasi & Travel** | MRT Jakarta, Traveloka, tiket.com, AirAsia, Lion Air, Airbnb |
| **Langganan & Hiburan** | Netflix, Spotify, YouTube, Apple/iCloud, Google Play, Prime Video, Vidio, Cinema XXI, CGV, ChatGPT, Claude, Canva, Steam, PlayStation |

> Pencocokan nama merchant dilakukan secara ketat per kata utuh sehingga kata sehari-hari (seperti *"Ayam Jago"* atau *"Shella Bakery"*) tidak pernah salah ditebak menjadi merek. Merchant tanpa logo otomatis memakai ikon kategori yang seragam.

---

## Performa & Pengujian

Seluruh query berjalan di isolate SQLite dengan indeks terverifikasi (`EXPLAIN QUERY PLAN`, tanpa `TEMP B-TREE`) dan diuji pada **20.000 transaksi** (setara ~5 tahun pemakaian berat):

| Aksi | Waktu rata-rata | Batas tes |
|---|---:|---:|
| Halaman pertama Transaksi (40 baris) | `0,8 ms` | `< 40 ms` |
| Halaman ke-475 (setelah baris 19.000) | `1,7 ms` | `< 40 ms` |
| Saring kategori + QRIS | `0,5 ms` | `< 40 ms` |
| Cari teks di SQL | `1,0 ms` | `< 150 ms` |
| Ringkasan Beranda | `5,2 ms` | `< 60 ms` |
| Semua metrik Analitik | `11,4 ms` | `< 100 ms` |

Status pengujian saat ini: **175/175 tes lulus** (`flutter analyze` bersih). Rincian seluruh berkas tes ada di [`docs/TESTING.md`](docs/TESTING.md).

---

## Instalasi & Menjalankan

### Unduh Langsung (Android & iOS)
Buka website resmi **[penny.web.id](https://penny.web.id)** atau halaman [GitHub Releases v2.0.0](https://github.com/Codift05/penny-native/releases/tag/v2.0.0):

- **Android (`.apk`)**: Unduh `Penny-v2.0.0-Android.apk`, buka berkasnya, izinkan *"Sumber tidak dikenal"* bila diminta, lalu ketuk **Instal**.
- **iPhone (`.ipa`)**:
  - **AltStore / SideStore**: tambahkan source `https://penny.web.id/altstore.json` (atau ketuk tombol `+ AltStore` / `+ SideStore` langsung di [penny.web.id](https://penny.web.id)).
  - **Laptop (`xtool` / Sideloadly)**:
    ```bash
    xtool install Penny-v2.0.0-iOS.ipa
    ```

### Jalankan dari Source (Android / iOS / Linux Desktop)

```bash
cd app
flutter pub get
flutter run -d emulator-5554     # Android / iOS
flutter run -d linux             # pratinjau desktop dalam bingkai iPhone 13 (F12 = foto layar)
```

Menjalankan seluruh suite pengujian (tanpa perangkat, tanpa jaringan):

```bash
cd app && XDG_CONFIG_HOME=/tmp flutter test --no-pub
```

> Target web tidak didukung karena seluruh data tersimpan di SQLite perangkat.

---

## Dokumentasi Teknis

- [`docs/LOCAL_ARCHITECTURE.md`](docs/LOCAL_ARCHITECTURE.md) — skema SQLite v4, rumus Jatah Aman, export & cadangan
- [`docs/FRONTEND.md`](docs/FRONTEND.md) — peta layar, komponen UI, status fitur, dan changelog
- [`docs/TESTING.md`](docs/TESTING.md) — daftar 24 berkas tes (175 tes) dan hasil benchmark
- [`AGENTS.md`](AGENTS.md) — panduan dan konvensi repositori

---

## Privasi

Tidak ada data keuangan yang meninggalkan perangkat. Tidak ada akun, tidak ada server, tidak ada analitik, dan tidak ada telemetri — seluruh font dan 88+ logo merchant dibundel lokal di dalam aplikasi. Koneksi internet hanya digunakan bila kamu sendiri mengetuk tautan eksternal di halaman **Dukung developer**.

---

## Dukung Pengembangan

Penny dikembangkan dan dibagikan gratis secara terbuka oleh [@Codift05](https://github.com/Codift05). Jika Penny membantumu mengatur keuangan harian, kamu bisa membantu biaya publikasi ke **Google Play Store & Apple App Store** serta pengembangan lanjutan melalui:

<p>
  <a href="https://saweria.co/mippp"><img src="https://img.shields.io/badge/Saweria-Dukung%20di%20Saweria-FAAD14?style=for-the-badge&labelColor=141414" alt="Dukung di Saweria" /></a>
  <a href="https://ko-fi.com/mipmipp"><img src="https://img.shields.io/badge/Ko--fi-Traktir%20Kopi-FF5E5B?style=for-the-badge&logo=ko-fi&logoColor=white&labelColor=141414" alt="Traktir Kopi di Ko-fi" /></a>
</p>

Atau cukup beri **Star ⭐** di repositori ini dan kirim masukan lewat [Issues](https://github.com/Codift05/penny-native/issues).

---

## Lisensi

Dirilis di bawah lisensi [MIT](LICENSE).
