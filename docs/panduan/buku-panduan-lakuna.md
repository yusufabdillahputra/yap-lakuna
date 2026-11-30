---
title: "Buku Panduan Teknis Lakuna"
subtitle: "Memakai aplikasi kasir dan memasang server sendiri di VPS (contoh IDCloudhost dan Hostinger)"
versi: "Untuk Lakuna v0.172.0"
tanggal: "November 2026"
lang: id-ID
---

# Tentang buku ini {.unnumbered}

Buku ini memandu Anda dari nol sampai toko berjalan dengan Lakuna, baik
hanya di satu perangkat kasir (gratis, tanpa internet) maupun dengan
**server sendiri di VPS** sehingga semua kasir, cabang, dan versi web
tersinkron.

**Untuk siapa.** Pemilik toko atau staf IT yang baru pertama kali menyewa
VPS. Anda tidak perlu menjadi programmer. Yang dibutuhkan hanya kemauan
mengetik perintah persis seperti contoh, satu per satu, dan membaca
hasilnya.

**Isi buku.**

- **Bagian I (Bab 1 sampai 7)**: mengenal Lakuna dan memakai aplikasinya
  secara ringkas, dari memasang aplikasi sampai laporan dan backup.
- **Bagian II (Bab 8 sampai 23)**: menyiapkan server di VPS langkah demi
  langkah, dengan contoh IDCloudhost dan Hostinger: membuat VPS, masuk SSH,
  keamanan dasar, Docker, domain + HTTPS, menjalankan server Lakuna,
  menghubungkan aplikasi, versi web, backup, pembaruan, dan pemecahan
  masalah.
- **Lampiran**: ringkasan perintah, penjelasan setiap isian `.env`, daftar
  hal yang belum tersedia, dan glosarium.

**Versi.** Isi buku disesuaikan dengan kode Lakuna **v0.172.0** (rilis 29
November 2026). Perintah Docker di Bab 15, 16, dan 19 sudah dijalankan
ulang dengan paket deploy versi itu (Docker Compose, Postgres 16, Caddy) di
komputer uji, dan contoh keluarannya diambil dari uji itu. Langkah
pengamanan VPS, DNS, dan sertifikat HTTPS mengikuti praktik standar Ubuntu
24.04; hasil di VPS Anda bisa sedikit berbeda. Bila
Anda memakai versi yang lebih baru, utamakan berkas
`docs/server/vps.md` di repositori dan Panduan di dalam aplikasi; keduanya
selalu ikut diperbarui setiap rilis.

**Tampilan panel penyedia VPS dapat berubah.** Nama menu IDCloudhost dan
Hostinger di buku ini ditulis sesuai keadaan saat buku disusun. Bila nama
tombolnya sedikit berbeda, cari menu dengan arti yang sama; langkah di
dalam VPS (mulai Bab 11) tidak bergantung pada penyedia.

## Cara membaca perintah {.unnumbered}

Perintah yang diketik di terminal ditulis dalam kotak seperti ini:

```bash
docker compose ps
```

- Ketik (atau salin-tempel) **satu baris perintah**, tekan **Enter**,
  tunggu sampai selesai, baru lanjut ke perintah berikutnya.
- Baris yang diawali `#` adalah **keterangan**, tidak perlu diketik.
- Teks seperti `<IP-VPS>`, `sync.tokoanda.id`, atau `admin` adalah
  **contoh**. Ganti dengan milik Anda (tanpa tanda `<` `>`).
- Contoh keluaran (hasil perintah) ditulis dalam kotak berlabel *Contoh
  keluaran*. Angka, tanggal, dan kode di keluaran Anda tentu berbeda.
- Di terminal Linux, tempel teks dengan **Ctrl+Shift+V** atau klik kanan.
  Di PowerShell Windows, klik kanan langsung menempel.

Kotak berwarna dipakai untuk:

::: catatan
**Catatan**: informasi tambahan yang membantu.
:::

::: peringatan
**Penting**: hal yang bisa membuat data hilang atau server tidak bisa
diakses bila dilewati.
:::

::: belum
**Belum tersedia**: fitur yang direncanakan tetapi belum ada di versi
ini. Daftar lengkapnya ada di Lampiran C.
:::

# Bagian I · Memakai aplikasi Lakuna {.bagian .unnumbered}

# Bab 1 · Mengenal Lakuna

Lakuna adalah aplikasi kasir (POS) untuk UMKM Indonesia dengan dua mode
usaha: **Retail** (toko, minimarket, grosir) dan **F&B** (kafe, rumah
makan), atau **Campuran**. Aplikasinya berjalan di Windows, macOS, Linux,
Android, dan tablet, serta versi web untuk pemilik.

## 1.1 Offline-first: data ada di perangkat

Semua data toko disimpan di **database SQLite di perangkat** itu sendiri.
Kasir tetap bisa berjualan walau internet mati. Inilah yang disebut
*offline-first*.

Lakuna bisa dipakai dengan dua cara:

| | **Versi gratis (offline)** | **Versi hosting (sync)** |
| --- | --- | --- |
| Data | Hanya di satu perangkat | Di setiap perangkat **dan** salinan bersama di server |
| Internet | Tidak perlu | Perlu untuk sync, kasir tetap jalan saat offline |
| Banyak kasir / cabang | Masing-masing terpisah | Tersinkron satu sama lain |
| Versi web + dashboard semua cabang | Tidak ada | Ada (`https://domain/app/`) |
| Backup | Berkas `.zip` di perangkat | Berkas `.zip` + backup database harian di server |
| Yang perlu disiapkan | Hanya aplikasi | VPS, domain, dan buku ini Bagian II |

## 1.2 Gambaran besar versi hosting

![Arsitektur Lakuna: perangkat toko menyimpan data sendiri, lalu sync lewat internet ke server di VPS (Caddy, server Lakuna, Postgres, backup).](gambar/diagram-arsitektur.svg){width=100%}

- Setiap perangkat tetap memegang data lengkapnya sendiri.
- Saat ada internet, perubahan dikirim ke **server Lakuna** di VPS dan
  perubahan dari perangkat lain ditarik.
- Di VPS ada beberapa "kotak" (container Docker): **caddy** (pintu depan
  HTTPS), **server** (aplikasi server Lakuna), **postgres** (database),
  **backup** (backup harian), dan **s3** opsional untuk gambar.
- Satu server bisa melayani satu toko (server sendiri) atau banyak toko
  sekaligus (server hosting). Data antartoko tidak pernah tercampur.

## 1.3 Istilah yang sering dipakai

- **Cabang (outlet)**: lokasi usaha. Punya kode, mis. `PST` (Pusat).
- **Kode perangkat**: kode kasir, mis. `K01`. Dipakai di nomor nota
  `PST-K01-261104-0001` supaya nota dari kasir berbeda tidak bentrok.
- **Kode aktivasi**: kode 8 huruf/angka dari admin server untuk
  mengaktifkan versi hosting satu toko.
- **Kode pasang**: kode sementara (15 menit) untuk menambahkan perangkat
  baru ke toko yang sudah memakai versi hosting.

# Bab 2 · Memasang aplikasi dan menyiapkan toko

## 2.1 Mengunduh installer

Semua installer resmi ada di halaman **Releases** repositori:
<https://github.com/yusufabdillahputra/yap-lakuna/releases>. Pilih versi
teratas (paling baru), lalu buka bagian **Assets**.

| Perangkat | Berkas | Keterangan |
| --- | --- | --- |
| Windows 10/11 | `Lakuna-<versi>-windows-x64-setup.exe` **atau** `Lakuna-<versi>-windows-x64.msi` | Pilih salah satu saja |
| macOS | `Lakuna-<versi>-macos.dmg` | Buka, seret Lakuna ke Applications |
| Linux (Ubuntu/Debian) | `lakuna_<versi>_amd64.deb` | `sudo apt install ./lakuna_<versi>_amd64.deb` |
| Android HP/tablet | `Lakuna-<versi>-android-uji.apk` | Lihat peringatan di bawah |
| iPhone/iPad | `Lakuna-<versi>-ios-unsigned.ipa` | Hanya untuk pengujian |
| Server (versi web) | `Lakuna-<versi>-web.zip` | Sudah termasuk di image `lakuna-caddy`, tidak perlu diunduh |

**Memeriksa keaslian unduhan (opsional).** Setiap rilis menyertakan
`SHA256SUMS.txt`. Letakkan di folder yang sama, lalu di Linux jalankan
`sha256sum -c SHA256SUMS.txt --ignore-missing`, atau di macOS
`shasum -a 256 -c SHA256SUMS.txt --ignore-missing`. Di Windows
PowerShell: `Get-FileHash .\Lakuna-<versi>-windows-x64-setup.exe`, lalu
cocokkan angkanya dengan isi `SHA256SUMS.txt`.

::: peringatan
**Android versi uji.** Sampai pemilik proyek memasang kunci tanda tangan
permanen (lihat `docs/rilis/README.md`), berkas Android berakhiran `-uji`.
Pembaruan ke versi berikutnya mengharuskan **uninstall**, yang **menghapus
data di HP**. Untuk data toko sungguhan di Android, selalu buat backup
(Bab 7.4) sebelum memperbarui, atau aktifkan versi hosting agar data
tersimpan juga di server.
:::

::: catatan
Installer Windows dan macOS belum ditandatangani sertifikat penerbit.
Windows dapat menampilkan **"Windows protected your PC"**: klik **More
info** lalu **Run anyway**. macOS dapat menolak membuka aplikasi dari
"pengembang tidak dikenal": buka **System Settings › Privacy & Security**,
lalu klik **Open Anyway** di bagian bawah.
:::

## 2.2 Setup toko pertama kali

Saat pertama dibuka, Lakuna meminta empat langkah:

1. **Bahasa & tema**: Bahasa Indonesia atau English; tema Terang, Gelap,
   atau Ikuti sistem.
2. **Jenis usaha & cabang**: *Retail*, *F&B*, atau *Campuran*; nama usaha,
   nama cabang, **kode cabang** (2 sampai 6 huruf/angka), **kode
   perangkat**, dan zona waktu.
3. **Akun pemilik & PIN**: nama, email, kata sandi (diketik dua kali), dan
   PIN 6 angka (diketik dua kali).
4. **Produk pertama**: tambah satu produk, import dari Excel/CSV, atau
   lewati dulu. Tekan **Mulai jualan**.

::: peringatan
Jenis usaha, zona waktu, kode cabang, dan kode perangkat **tidak bisa
diubah** setelah setup, karena menentukan menu, tanggal laporan, dan nomor
nota. Pikirkan dulu sebelum menekan Mulai jualan.
:::

Sudah punya toko yang memakai versi hosting dan ingin menambah perangkat?
Jangan setup toko baru. Di layar awal pilih **Gabung ke toko yang sudah
memakai hosting** (Bab 16.4).

![Beranda setelah toko siap dipakai.](gambar/layar-home.jpg){width=88%}

# Bab 3 · Pekerjaan harian kasir

## 3.1 Masuk dengan PIN dan ganti kasir

Setiap staf masuk di layar *Siapa yang bertugas?*: ketuk nama, lalu ketik
PIN 6 angka. Untuk bergantian di tengah shift tekan **Ganti kasir**.
Setelah 5 kali salah PIN, nama itu dikunci 1 menit. Pemilik yang lupa PIN
bisa masuk dengan **email dan kata sandi** lalu mengganti PIN di **Akun
saya**.

![Layar masuk: pilih nama, lalu PIN.](gambar/layar-login.jpg){width=80%}

## 3.2 Sesi kasir (buka dan tutup laci)

Kasir tidak bisa menjual sebelum **sesi kasir** dibuka.

1. Menu **Sesi kasir** › pilih **Shift** bila dipakai › isi **Saldo awal
   laci** › **Buka sesi**.
2. Uang masuk/keluar di luar penjualan (mis. beli es batu): **Catat uang
   laci**. Nyalakan *Catat juga sebagai pengeluaran* bila itu biaya toko.
3. Akhir shift: **Tutup sesi**, hitung uang fisik per pecahan, isi
   catatan bila ada selisih, lalu konfirmasi. Rekap bisa dicetak atau
   dibagikan sebagai PDF.

QRIS dan kartu tidak masuk laci; keduanya tampil terpisah di rekap untuk
dicocokkan dengan mutasi rekening.

## 3.3 Berjualan

![Layar Kasir: produk di kiri, pesanan di kanan.](gambar/layar-sale.jpg){width=88%}

1. Cari produk atau **scan barcode** (scanner USB/Bluetooth langsung
   bekerja), atau ketuk produk di grid.
2. Pilih varian/satuan bila diminta. Ubah jumlah dengan tombol tambah/kurang.
3. Harga grosir dipakai otomatis saat jumlah mencapai tingkat grosir.
4. Pelanggan belum jadi bayar? Tekan **Simpan** (nota tersimpan), layani
   pelanggan berikutnya, lalu lanjutkan dari **Nota tersimpan**.
5. Tekan **Bayar**.

## 3.4 Pembayaran

- **Tunai**: isi uang diterima (ada tombol nominal cepat), kembalian
  dihitung otomatis.
- **QRIS statis**: gambar stiker QRIS toko tampil di layar. Setelah dana
  benar-benar masuk (cek notifikasi/mutasi), tekan **Sudah Terbayar**.
  Jangan percaya tangkapan layar pelanggan saja. Pemilik bisa mewajibkan
  PIN manajer untuk konfirmasi ini.
- **Kartu / transfer**: catat nomor referensi dan rekening tujuan
  (daftar rekening diisi di **Pengaturan › Penjualan & stok › Rekening
  transfer**).
- **Bagi beberapa metode** (split payment): mis. sebagian tunai, sebagian
  QRIS.
- **Kredit / piutang**: untuk pelanggan terdaftar dengan limit; bisa
  dengan uang muka.

![Menerima QRIS statis: stiker tampil utuh, menunggu konfirmasi kasir.](gambar/layar-pay-qris.jpg){width=88%}

Stiker QRIS diunggah pemilik di **Pengaturan › Metode pembayaran** (satu
gambar per cabang, PNG/JPG/WebP, maksimal 5 MB, atau **Foto stiker** dari
kamera HP). Lakuna membaca kode QR-nya tanpa internet dan mengisi NMID
serta nama merchant.

## 3.5 Struk, void, dan retur

- Struk bisa dicetak ke printer thermal **LAN (ESC/POS)**, **Bluetooth**
  (Android), printer biasa/USB lewat dialog cetak sistem, atau
  disimpan/dibagikan sebagai PDF. Atur di **Pengaturan › Struk &
  printer**.
- Menu **Riwayat**: cari nota (nomor, pelanggan, nama barang, referensi),
  cetak ulang, **retur** sebagian/penuh, atau **void** dengan persetujuan
  PIN manajer.

# Bab 4 · Mode F&B: meja, open bill, split bill

Usaha *F&B* dan *Campuran* mendapat menu **Meja**.

1. Buat area dan meja di **Master data › Meja & area** (tombol **Tambah
   beberapa** untuk M1 sampai M12 sekaligus). Denah bisa digambar dan
   meja diseret sesuai tata letak ruangan.
2. Atur service charge dan PB1 di **Pengaturan › Pajak & service**.
3. Ketuk meja kosong › isi jumlah tamu › **Buka bill**. Untuk bawa pulang,
   tekan **Take away baru**.
4. **+ Menu**, pilih menu (menu dengan **modifier** seperti level pedas
   atau ukuran membuka pilihan dulu), lalu **Kirim ke dapur**. Tiket bisa
   langsung tercetak di printer dapur/bar.
5. Saat tamu minta tagihan: **Minta bill**, lalu **Cetak tagihan** bila
   perlu, dan **Tutup & bayar**.
6. Tamu bayar sendiri-sendiri? Pakai **Split bill** (per item atau rata),
   termasuk tagihan per tamu.

![Denah meja dan open bill.](gambar/layar-tables.jpg){width=88%}

# Bab 5 · Produk, stok, dan pembelian

**Produk.** Menu **Produk › Produk baru**: nama, kategori, jenis (*Barang*
dengan stok, *Jasa* tanpa stok, atau *Menu F&B*), satuan dasar, lalu
varian (harga beli, harga jual, stok awal, stok minimum, SKU, barcode).
Tab tambahan: **Satuan & konversi** (mis. dus isi 12), **Harga grosir**,
dan **Modifier**. Banyak produk sekaligus: **Import Excel** dengan
**Unduh templat**. Barang tanpa barcode: ikon **Buat barcode** lalu
**Cetak label**.

![Form produk dengan tab varian, satuan, grosir, dan modifier.](gambar/layar-product.jpg){width=88%}

**Stok.** Stok dicatat sebagai **ledger** (setiap perubahan tercatat,
tidak pernah ditimpa). Menu **Stok** berisi daftar stok per lokasi,
**penyesuaian** (hasil hitung fisik), **kartu stok** (riwayat keluar-masuk
per barang), dan **stok minimum** dengan tombol **Buat pembelian**.

**Pembelian.** Menu **Pembelian**: buat draf, pilih supplier, isi barang
(harga terakhir terisi otomatis), lalu **Terima** untuk menambah stok dan
menghitung HPP. Pembelian tempo menjadi **hutang** dengan jatuh tempo;
bayar di menu **Supplier**. Ada retur pembelian dan foto faktur (sampai 5
foto).

# Bab 6 · Pelanggan, supplier, pengeluaran, laporan

- **Pelanggan**: data, grup (harga grosir per grup), limit kredit, tempo,
  piutang per nota, **Terima pembayaran**, kuitansi A5/thermal.
- **Supplier**: data, tempo standar, hutang, **Bayar hutang** (dari kas
  toko, laci, atau bank) dengan foto bukti.
- **Pengeluaran**: catat biaya (listrik, gaji harian, dll.) per jenis,
  dengan foto nota.
- **Laporan**: ringkasan, penjualan per produk/kasir/kategori, terlaris,
  **laba rugi**, stok, kas & sesi, piutang & hutang (termasuk umur),
  retur. Periode bebas, bisa diunduh **PDF** atau **Excel**. Angka laba
  hanya untuk staf dengan izin melihat laba.

![Laporan dengan ringkasan dan laba rugi.](gambar/layar-reports.jpg){width=88%}

# Bab 7 · Pengguna, pengaturan, dan backup lokal

## 7.1 Pengguna & role

Menu **Pengguna & role**: tambah staf (nama + PIN), atur role (Pemilik,
Manajer, Kasir, atau role buatan sendiri) dengan matriks izin, reset atau
buka kunci PIN, dan tab **Log masuk** (siapa masuk/keluar kapan).

## 7.2 Pengaturan toko

**Pengaturan** berisi: Profil toko, Cabang ini, Metode pembayaran (QRIS
statis), Struk & printer, Pajak & service, Penjualan & stok
(mis. izinkan stok minus, rekening transfer, target margin), Data & backup, **Versi
hosting**, Tampilan & bahasa, dan Tentang Lakuna.

## 7.3 Panduan di dalam aplikasi

Menu **Panduan** berisi 29 artikel bergambar (ID + EN) yang lebih rinci
daripada Bagian I buku ini. Gunakan kolom cari bila lupa langkahnya.

## 7.4 Backup data di perangkat

**Pengaturan › Data & backup**:

- **Backup sekarang** menghasilkan berkas `.zip` berisi seluruh data dan
  gambar. Backup bisa diberi **kata sandi** (dienkripsi).
- Di komputer desktop ada **backup otomatis** (setiap 6/12/24 jam, simpan
  3 sampai 30 berkas).
- **Pulihkan** mengganti data perangkat dengan isi berkas backup.

::: peringatan
Simpan salinan backup di luar perangkat (flashdisk, Google Drive). HP
hilang atau rusak berarti data ikut hilang bila tidak ada backup dan
versi hosting belum aktif. Memulihkan backup mematikan versi hosting di
perangkat itu; aktifkan atau gabung lagi setelahnya.
:::

# Bagian II · Server sendiri di VPS {.bagian .unnumbered}

# Bab 8 · Persiapan server

## 8.1 Apa yang akan dibangun

Di akhir Bagian II Anda memiliki:

- `https://sync.tokoanda.id`: alamat server yang diisi di aplikasi.
- `https://sync.tokoanda.id/app/`: Lakuna versi web untuk pemilik.
- Sertifikat HTTPS otomatis dan diperpanjang sendiri (Let's Encrypt).
- Database PostgreSQL dengan backup harian.
- VPS yang sudah diamankan: login dengan SSH key, root tidak bisa login,
  firewall aktif, pembaruan keamanan otomatis.

![Peta langkah setup server.](gambar/diagram-alur-setup.svg){width=100%}

## 8.2 Daftar kebutuhan

| Kebutuhan | Minimal | Saran |
| --- | --- | --- |
| VPS | 1 vCPU, **2 GB RAM**, 20 GB disk | 2 vCPU, 4 GB RAM, 40 GB atau lebih |
| Sistem operasi | Ubuntu 24.04 LTS 64-bit | Ubuntu 24.04 LTS (Debian 12 juga bisa) |
| Domain | Satu subdomain, mis. `sync.tokoanda.id` | Domain sendiri yang DNS-nya bisa diatur |
| Port terbuka | 22 (SSH), 80, 443 TCP, 443 UDP | Sama |
| Email SMTP | Opsional | Disarankan, untuk kode verifikasi pemilik |
| Komputer pengelola | Windows 10/11, macOS, atau Linux | Dengan terminal (PowerShell/Terminal) |

Untuk **server hosting banyak toko**, mulai dari 2 vCPU, 4 GB RAM, dan 80
GB disk, lalu pantau disknya (Bab 21).

::: catatan
**Lokasi data center.** Pilih yang terdekat dengan toko (Indonesia, atau
Singapura bila tidak ada). Makin dekat, makin cepat sync. Untuk data
pelanggan dan transaksi, lokasi Indonesia juga lebih mudah dijelaskan
kepada pelanggan Anda.
:::

## 8.3 Siapkan catatan

Siapkan satu berkas catatan (di pengelola kata sandi, bukan di kertas
yang ditempel) untuk mencatat:

- Akun panel penyedia (email + kata sandi + 2FA panel).
- **Alamat IP VPS** dan nama user Linux.
- Lokasi berkas **SSH key** di komputer Anda.
- Domain server, mis. `sync.tokoanda.id`.
- **Salinan berkas `.env`** dari Bab 15 (berisi rahasia server).

# Bab 9 · Membuat VPS di IDCloudhost

IDCloudhost menjual **Cloud VPS** dengan data center di Indonesia dan
pembayaran **pay-as-you-go**: biaya dihitung per jam dari saldo, dengan
batas bulanan, dan ditagih awal bulan.

## 9.1 Daftar dan isi saldo

1. Buka **idcloudhost.com**, daftar akun, lalu verifikasi email (dan nomor
   HP bila diminta).
2. Masuk ke **Client Area / panel**, isi saldo (top up) secukupnya untuk
   beberapa bulan. Saldo top up tidak dapat dikembalikan.
3. Aktifkan **verifikasi 2 langkah** di akun panel bila tersedia. Siapa
   pun yang bisa masuk panel bisa menghapus VPS Anda.

## 9.2 Membuat VM

1. Di panel Cloud VPS, klik **Create a Cloud VPS** / **Buat VM**.
2. **Lokasi**: pilih data center Indonesia (atau Singapura).
3. **Sistem operasi**: pilih **Ubuntu**, versi **24.04 LTS**.
4. **Ukuran**: atur vCPU, RAM, dan disk. Untuk satu toko: 1 sampai 2 vCPU,
   2 GB RAM, 20 sampai 40 GB disk. Ukuran bisa dinaikkan nanti.
5. **Nama VM**: mis. `lakuna-sync`.
6. **Login**: isi **username** (mis. `admin`) dan **password** yang kuat.
   Bila ada pilihan **SSH key**, tempel *public key* dari Bab 12.2
   (boleh juga ditambahkan nanti).
7. Pastikan VM mendapat **Public IP**, lalu klik **Create**. Tunggu
   beberapa menit sampai status *Running*.
8. Buka detail VM dan catat **alamat IP publik**.

::: catatan
**User non-root.** Bila panel meminta Anda membuat username sendiri saat
membuat VM, user itulah yang dipakai untuk login (bukan `root`). Di Bab
12.1 Anda cukup memastikan user itu punya hak `sudo` dan tidak perlu
membuat user baru. Bila panel memberi akses `root`, ikuti Bab 12
seluruhnya seperti contoh Hostinger.
:::

## 9.3 Fitur IDCloudhost yang berguna

- **Snapshot**: salinan utuh VM sebelum perubahan besar (mis. sebelum
  memperbarui Lakuna). Ini pelengkap, bukan pengganti backup database di
  Bab 19.
- **Console di panel**: layar VPS lewat browser, tetap bisa dipakai bila
  SSH terkunci. Masuk dengan username dan kata sandi user Anda.
- **Public IP** bisa dipertahankan saat VM diganti.

::: peringatan
VM yang dimatikan (*Stop*) **tetap ditagih**. Tagihan berhenti hanya bila
VM dihapus (*Destroy*). Jangan menghapus VM sebelum backup database
tersalin ke luar VPS.
:::

# Bab 10 · Membuat VPS di Hostinger

Hostinger menjual **VPS** dengan paket bernama **KVM 1**, **KVM 2**, dan
seterusnya, dibayar di muka per periode. Panel kendalinya bernama
**hPanel**.

## 10.1 Membeli paket

1. Buka **hostinger.co.id**, pilih **VPS**, lalu paket. **KVM 1** cukup
   untuk satu toko; **KVM 2** atau lebih untuk server banyak toko. Periksa
   spesifikasi terbaru (vCPU, RAM, disk) di halaman paket; minimal 2 GB
   RAM.
2. Selesaikan pembayaran, lalu masuk **hPanel**. Aktifkan **2FA** akun
   Hostinger.

## 10.2 Menyiapkan VPS

1. Di hPanel buka menu **VPS**, lalu klik **Setup** pada paket yang baru
   dibeli.
2. **Lokasi server**: pilih yang terdekat dengan toko.
3. **Sistem operasi**: pilih OS polos (*Plain OS*) **Ubuntu 24.04 LTS**.
   Jangan pilih template panel (CyberPanel, cPanel, dll.): panel itu
   memakai port 80/443 dan akan bentrok dengan Lakuna.
4. **Kata sandi root**: buat kata sandi kuat dan simpan.
5. **SSH key** (opsional, disarankan): tempel *public key* dari Bab 12.2.
6. Selesaikan setup dan tunggu beberapa menit.
7. Di **VPS › Ringkasan (Overview)**, lihat bagian **SSH access**: di sana
   ada **alamat IP**, user `root`, port 22, dan contoh perintah
   `ssh root@<IP-VPS>`. Catat alamat IP.

## 10.3 Fitur Hostinger yang berguna

- **Terminal browser** di Ringkasan VPS: membuka SSH sebagai `root` di
  tab baru. Setelah Bab 12.4 (root tidak boleh login) terminal ini **tidak
  bisa dipakai lagi**. Untuk keadaan darurat pakai **VPS Web Console**
  (konsol layar VPS, tidak lewat SSH; masuk dengan user `admin` dan kata
  sandinya) atau **Recovery mode** di hPanel.
- **Firewall** di **Keamanan › Firewall**: firewall di sisi Hostinger,
  sebelum paket sampai ke VPS. Bila Anda membuat konfigurasi firewall di
  sini, **wajib** menambahkan aturan masuk untuk TCP 22, TCP 80, TCP 443,
  dan UDP 443. Bila tidak membuat konfigurasi apa pun, cukup pakai `ufw`
  di Bab 12.5.
- **Snapshot** dan backup mingguan VPS: pelengkap backup database Bab 19.
- **Ganti OS** di **OS & Panel** menghapus **seluruh** isi VPS.

::: catatan
Hostinger memberi VPS alamat IPv6 juga. Itu tidak masalah, tetapi
**jangan** membuat AAAA record (IPv6) untuk domain server (Bab 14).
:::

# Bab 11 · Masuk ke VPS lewat SSH

SSH adalah cara mengendalikan VPS dari komputer Anda melalui terminal.

## 11.1 Membuka terminal

- **Windows 10/11**: buka **Start**, ketik **PowerShell** atau **Terminal**,
  lalu buka. Perintah `ssh` sudah tersedia.
- **macOS**: buka **Terminal** (Launchpad › Other › Terminal).
- **Linux**: buka aplikasi **Terminal**.

## 11.2 Login pertama

Ganti `<IP-VPS>` dengan alamat IP dari panel. User `root` untuk Hostinger;
username Anda sendiri untuk IDCloudhost.

```bash
ssh root@<IP-VPS>
```

Pertama kali, SSH bertanya apakah Anda percaya server ini:

*Contoh keluaran*

```text
The authenticity of host '203.0.113.10 (203.0.113.10)' can't be established.
ED25519 key fingerprint is SHA256:Qk3v.....
Are you sure you want to continue connecting (yes/no/[fingerprint])?
```

Ketik `yes` lalu Enter, kemudian ketik kata sandi. **Saat kata sandi
diketik, layar tidak menampilkan apa pun** (bahkan bintang); itu normal.
Bila berhasil, muncul tanda prompt seperti `root@lakuna-sync:~#`.

Untuk keluar dari VPS, ketik `exit`.

::: catatan
Bila nanti muncul peringatan **REMOTE HOST IDENTIFICATION HAS CHANGED**
setelah Anda memasang ulang OS VPS, hapus catatan lama di komputer Anda
dengan `ssh-keygen -R <IP-VPS>`, lalu login lagi. Bila Anda **tidak**
memasang ulang OS, jangan lanjutkan dan periksa dulu ke penyedia.
:::

# Bab 12 · Keamanan dasar VPS

VPS yang baru dibuat langsung dipindai bot dari internet dalam hitungan
menit. Bab ini membuat VPS cukup aman untuk dipakai toko: user khusus,
login dengan kunci, root tidak bisa login, firewall, pencegah tebak
kata sandi, dan pembaruan otomatis.

::: peringatan
Kerjakan berurutan dan **jangan menutup jendela SSH yang sedang terbuka**
sampai login dengan cara baru sudah dicoba di jendela kedua. Bila salah
langkah dan terkunci, pakai konsol di panel penyedia yang tidak lewat SSH
(Bab 9.3 / 10.3). Konsol itu meminta **kata sandi user** Anda, jadi simpan
kata sandi user `admin` walau nanti login SSH memakai kunci.
:::

## 12.1 Perbarui sistem, zona waktu, dan user non-root

Sebagai `root` (Hostinger):

```bash
apt update && apt upgrade -y
timedatectl set-timezone Asia/Jakarta
```

Sebagai user biasa (IDCloudhost), setiap perintah diberi `sudo`:

```bash
sudo apt update && sudo apt upgrade -y
sudo timedatectl set-timezone Asia/Jakarta
```

Bila muncul layar biru *"A new version of configuration file
/etc/ssh/sshd_config is available"*, pilih **keep the local version
currently installed**. Bila muncul layar *Daemons using outdated
libraries* (needrestart), tekan Enter untuk menerima pilihan bawaan.

Bila sistem meminta *reboot* setelah pembaruan kernel, jalankan `reboot`,
tunggu satu menit, lalu login lagi.

**Hostinger (login sebagai root):** buat user `admin` dan beri hak `sudo`:

```bash
adduser admin
usermod -aG sudo admin
```

`adduser` meminta kata sandi untuk user baru (diketik dua kali) dan
beberapa data opsional (tekan Enter saja).

**IDCloudhost (sudah login dengan user sendiri):** pastikan user ada di
grup `sudo`:

```bash
groups
```

Keluarannya harus memuat kata `sudo`.

Mulai bagian berikutnya, semua perintah dijalankan sebagai user `admin`
dengan `sudo` di depan perintah yang butuh hak administrator.

::: catatan
Buku ini memakai nama user **`admin`**. Bila Anda memakai nama lain (mis.
username buatan di panel IDCloudhost), ganti `admin` dengan nama itu di
**semua** perintah berikutnya, termasuk `chown`, `usermod`, `ssh`, dan
`scp`. Perintah yang berjalan di VPS juga bisa memakai `$USER`, yang
otomatis berisi nama user yang sedang login.
:::

## 12.2 Membuat SSH key di komputer Anda

SSH key adalah sepasang berkas: **private key** (rahasia, tetap di
komputer Anda) dan **public key** (boleh dibagikan, dipasang di VPS).
Login dengan kunci jauh lebih aman daripada kata sandi.

Jalankan **di komputer Anda**, bukan di VPS (PowerShell/Terminal baru):

```bash
ssh-keygen -t ed25519 -C "laptop-kantor"
```

Tekan Enter untuk lokasi bawaan, lalu isi **passphrase** (kata sandi untuk
kunci itu) dua kali. Hasilnya dua berkas di folder `.ssh` pengguna Anda:
`id_ed25519` (private, jangan dibagikan) dan `id_ed25519.pub` (public).

## 12.3 Memasang public key di VPS

**macOS/Linux** (di komputer Anda):

```bash
ssh-copy-id admin@<IP-VPS>
```

**Windows PowerShell** (di komputer Anda, satu baris):

```powershell
type $env:USERPROFILE\.ssh\id_ed25519.pub | ssh admin@<IP-VPS> "mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"
```

Masukkan kata sandi user `admin` sekali. Lalu coba login:

```bash
ssh admin@<IP-VPS>
```

Kali ini SSH meminta **passphrase kunci**, bukan kata sandi user. Bila
bisa masuk, lanjutkan.

**Bila langkah di atas gagal dengan `Permission denied (publickey)`**:
VPS Anda sudah menolak login kata sandi, biasanya karena SSH key sudah
ditempel saat membuat VPS (key itu terpasang untuk `root`). Masuk sebagai
`root` dengan key itu, lalu salin key ke user `admin`:

```bash
mkdir -p /home/admin/.ssh
cp ~/.ssh/authorized_keys /home/admin/.ssh/
chown -R admin:admin /home/admin/.ssh
chmod 700 /home/admin/.ssh && chmod 600 /home/admin/.ssh/authorized_keys
```

Setelah itu `ssh admin@<IP-VPS>` dari komputer Anda harus berhasil.

## 12.4 Matikan login root dan login kata sandi

Di VPS (sebagai `admin`), buat berkas pengaturan SSH:

```bash
sudo nano /etc/ssh/sshd_config.d/00-lakuna.conf
```

Isi dengan empat baris ini, lalu simpan (**Ctrl+O**, Enter) dan keluar
(**Ctrl+X**):

```text
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
```

::: catatan
Nama berkas diawali `00-` dengan sengaja. Ubuntu 24.04 di cloud sering
memiliki `50-cloud-init.conf` yang menyalakan `PasswordAuthentication`.
SSH memakai nilai **pertama** yang ia baca, dan berkas dibaca menurut
urutan nama, jadi `00-lakuna.conf` harus dibaca lebih dulu.
:::

Periksa, lalu terapkan:

```bash
sudo sshd -t && sudo sshd -T | grep -E '^(permitrootlogin|passwordauthentication|kbdinteractiveauthentication)'
sudo systemctl restart ssh
```

*Contoh keluaran* (perintah pertama)

```text
permitrootlogin no
passwordauthentication no
kbdinteractiveauthentication no
```

**Sekarang buka jendela terminal kedua** dan coba `ssh admin@<IP-VPS>`.
Bila berhasil, pengaturan aman. Coba juga `ssh root@<IP-VPS>`: harus
ditolak (*Permission denied*).

::: peringatan
Private key `id_ed25519` sekarang satu-satunya cara masuk lewat SSH.
Salin ke tempat aman kedua (mis. flashdisk terenkripsi). Bila hilang,
masuk lewat console panel penyedia, lalu pasang public key baru.
:::

## 12.5 Firewall `ufw`

```bash
sudo apt install -y ufw
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw allow 443/udp
sudo ufw enable
sudo ufw status verbose
```

Jawab `y` saat `ufw enable` bertanya. Keluaran terakhir harus
memperlihatkan `Status: active` dengan aturan 22, 80, 443/tcp, 443/udp.

::: peringatan
**Docker melewati `ufw`.** Port yang dibuka container Docker (bagian
`ports:` di `docker-compose.yaml`) tetap terbuka ke internet walau tidak
diizinkan `ufw`. Paket Lakuna hanya membuka 80 dan 443 milik Caddy;
database dan server sengaja tidak dibuka. **Jangan pernah** menambahkan
`ports:` untuk `postgres` atau `server`.
:::

## 12.6 Pencegah tebak kata sandi: `fail2ban`

```bash
sudo apt install -y fail2ban python3-systemd
sudo nano /etc/fail2ban/jail.local
```

Isi:

```ini
[sshd]
enabled = true
backend = systemd
maxretry = 5
findtime = 10m
bantime = 1h
```

Simpan, lalu:

```bash
sudo systemctl enable --now fail2ban
sudo systemctl restart fail2ban
sudo fail2ban-client status sshd
```

IP yang salah login 5 kali dalam 10 menit diblokir 1 jam.

## 12.7 Pembaruan keamanan otomatis

```bash
sudo apt install -y unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades
```

Pilih **Yes**. Ubuntu akan memasang pembaruan keamanan setiap hari.
Sesekali (mis. sebulan sekali) jalankan `sudo apt update && sudo apt
upgrade -y` dan `sudo reboot` bila diminta.

## 12.8 Swap (untuk VPS 2 GB RAM)

Swap adalah "RAM cadangan" di disk agar server tidak mati saat memori
penuh sesaat (mis. saat memperbarui image). Periksa dulu:

```bash
free -h
```

Bila baris `Swap` sudah bukan `0B`, lewati bagian ini. Bila `0B`, buat
swap 2 GB:

```bash
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
free -h
```

# Bab 13 · Memasang Docker

Docker menjalankan setiap bagian server dalam container terpisah. Docker
Compose menyalakan semuanya dengan satu perintah.

```bash
sudo apt install -y ca-certificates curl git
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker admin
```

**Keluar lalu login lagi** (`exit`, kemudian `ssh admin@<IP-VPS>`) agar
user `admin` bisa memakai Docker tanpa `sudo`. Periksa:

```bash
docker --version
docker compose version
docker run --rm hello-world
```

`docker compose version` harus menampilkan **Docker Compose version
v2.x** atau lebih baru, dan `hello-world` menampilkan *Hello from
Docker!*.

::: catatan
Anggota grup `docker` setara dengan root di VPS itu. Tambahkan ke grup
ini hanya user yang memang mengelola server.
:::

# Bab 14 · Domain dan DNS

Aplikasi dan browser menghubungi server lewat nama domain, mis.
`sync.tokoanda.id`, bukan IP. Caddy memakai nama ini untuk meminta
sertifikat HTTPS.

## 14.1 Membuat A record

Buka pengelola DNS tempat domain Anda terdaftar, lalu buat:

| Tipe | Nama (host) | Nilai (points to) | TTL |
| --- | --- | --- | --- |
| A | `sync` | `<IP-VPS>` | 3600 (atau bawaan) |

- **Domain di IDCloudhost**: Client Area › **Domain** › pilih domain ›
  **DNS Management / Kelola DNS** › tambah record.
- **Domain di Hostinger**: hPanel › **Domain** › pilih domain ›
  **DNS / Nameserver** › **Kelola record DNS** › tambah record tipe A.
- **Cloudflare**: tambah record A, lalu set **Proxy status** ke **DNS
  only** (awan abu-abu). Mode proxy (awan oranye) membuat semua pengguna
  terlihat dari IP Cloudflare sehingga batas laju per IP tidak adil.
- Penyedia lain: menu bernama *DNS Zone*, *DNS Records*, atau *Kelola
  DNS*. Konsepnya sama.

::: peringatan
**Jangan buat AAAA record** (IPv6) untuk `sync.tokoanda.id`. Jaringan
Docker paket ini hanya IPv4, dan lewat IPv6 semua pengguna terlihat dari
satu alamat sehingga batas laju per IP tidak adil. Hapus AAAA record bila
penyedia membuatnya otomatis.
:::

## 14.2 Memeriksa DNS

Tunggu 5 sampai 30 menit, lalu dari komputer Anda:

```bash
nslookup sync.tokoanda.id
```

Alamat yang muncul harus sama dengan IP VPS. Di VPS (lebih rinci):

```bash
sudo apt install -y dnsutils
dig +short A sync.tokoanda.id      # harus IP VPS
dig +short AAAA sync.tokoanda.id   # harus kosong
```

Jangan lanjut ke Bab 15 sebelum A record benar. Bila Caddy mencoba
meminta sertifikat dengan DNS yang salah berulang kali, Let's Encrypt
bisa menahan permintaan selama sekitar satu jam.

# Bab 15 · Menjalankan server Lakuna

## 15.1 Ambil paket deploy

Cari versi rilis terbaru di halaman Releases, atau dengan perintah:

```bash
curl -s https://api.github.com/repos/yusufabdillahputra/yap-lakuna/releases | grep -m1 '"tag_name"'
```

*Contoh keluaran*

```text
    "tag_name": "v0.172.0",
```

Ambil paket dengan versi yang sama (ganti `v0.172.0`):

```bash
sudo mkdir -p /opt/lakuna /opt/lakuna-src
sudo chown admin:admin /opt/lakuna /opt/lakuna-src
git clone --depth 1 --branch v0.172.0 https://github.com/yusufabdillahputra/yap-lakuna.git /opt/lakuna-src
cp -r /opt/lakuna-src/lakuna_server/deploy/. /opt/lakuna/
cd /opt/lakuna
cp .env.example .env
chmod 600 .env
ls -la
```

Isi folder `/opt/lakuna`:

| Berkas | Isi |
| --- | --- |
| `docker-compose.yaml` | Daftar layanan: `server`, `postgres`, `caddy`, `backup`, dan `s3` (opsional) |
| `Caddyfile` | Pengaturan HTTPS, versi web `/app/`, batas laju |
| `.env` | Pengaturan dan **rahasia** server Anda (dibuat dari `.env.example`) |
| `backup.sh` | Skrip backup harian |
| `docker-compose.build.yaml` | Hanya untuk membangun image sendiri (tidak dipakai biasanya) |

## 15.2 Isi `.env`

**Langkah 1: buat enam rahasia acak** sekaligus:

```bash
cd /opt/lakuna
for k in POSTGRES_PASSWORD SERVICE_SECRET EMAIL_SECRET_HASH_PEPPER JWT_HMAC_SHA512_PRIVATE_KEY JWT_REFRESH_TOKEN_HASH_PEPPER TOTP_ENCRYPTION_KEY; do
  sed -i "s|^$k=.*|$k=$(openssl rand -hex 32)|" .env
done
grep -E '^(POSTGRES_PASSWORD|SERVICE_SECRET|TOTP_ENCRYPTION_KEY)=' .env
```

Setiap baris yang tampil harus berisi 64 karakter acak setelah tanda `=`.

**Langkah 2: buka `.env`** dan ubah dua isian wajib:

```bash
nano .env
```

```bash
LAKUNA_DOMAIN=sync.tokoanda.id     # domain dari Bab 14, tanpa https://
ACME_EMAIL=admin@tokoanda.id       # email Anda, untuk pemberitahuan sertifikat
```

**Langkah 3 (disarankan): SMTP** agar kode verifikasi pendaftaran pemilik
terkirim ke email. Isi dari penyedia email Anda, contoh:

```bash
SMTP_HOST=smtp.hostinger.com       # contoh email Hostinger
SMTP_PORT=465                      # 465 = SSL, 587 = STARTTLS
SMTP_USER=noreply@tokoanda.id
SMTP_PASSWORD=<kata sandi email itu>
SMTP_FROM=noreply@tokoanda.id
```

Untuk email hosting IDCloudhost biasanya host-nya `mail.<domain-anda>`;
untuk Gmail `smtp.gmail.com` port 587 dengan *App Password* (akun harus
memakai verifikasi 2 langkah). Periksa nilai pastinya di panel email
masing-masing. Tanpa SMTP, kode verifikasi bisa dibaca di log server
(Bab 16.2).

**Langkah 4 (disarankan): kunci versi image** agar sama dengan paket yang
diambil di 15.1 (ganti `0.172.0` dengan versi Anda, tanpa huruf `v`):

```bash
LAKUNA_SERVER_IMAGE=ghcr.io/yusufabdillahputra/lakuna-server:0.172.0
LAKUNA_CADDY_IMAGE=ghcr.io/yusufabdillahputra/lakuna-caddy:0.172.0
```

Tanpa ini, server memakai image `latest` yang bisa lebih baru dari berkas
paket Anda. Cara memperbarui versi ada di Bab 20.

Simpan (**Ctrl+O**, Enter) dan keluar (**Ctrl+X**). Penjelasan setiap
isian ada di Lampiran B.

::: peringatan
**Simpan salinan `.env` di tempat aman di luar VPS** (pengelola kata
sandi). Rahasia JWT, pepper, `POSTGRES_PASSWORD`, dan `TOTP_ENCRYPTION_KEY`
**tidak boleh diubah** setelah server dipakai: login pemilik dan kode
verifikasi tidak berlaku, database tidak bisa dimasuki, dan rahasia
authenticator pemilik tidak bisa dibuka lagi. Jangan mengirim isi `.env`
lewat chat atau mengunggahnya ke GitHub.
:::

## 15.3 Nyalakan

```bash
cd /opt/lakuna
docker compose pull
docker compose up -d
docker compose ps
```

*Contoh keluaran* `docker compose ps` (beberapa kolom dipersingkat)

```text
NAME                SERVICE    STATUS                    PORTS
lakuna-backup-1     backup     Up 2 minutes              5432/tcp
lakuna-caddy-1      caddy      Up 2 minutes              0.0.0.0:80->80/tcp, 0.0.0.0:443->443/tcp, 0.0.0.0:443->443/udp
lakuna-postgres-1   postgres   Up 2 minutes (healthy)    5432/tcp
lakuna-server-1     server     Up 2 minutes (healthy)    8080/tcp
```

Empat layanan harus **Up**, dan `postgres` serta `server` **healthy**.
Saat pertama menyala, server menerapkan migrasi database sendiri. Lihat
lognya:

```bash
docker compose logs -f server      # Ctrl+C untuk berhenti melihat
```

*Contoh keluaran* (awal log server)

```text
SERVERPOD version: 4.1.0, dart: 3.13.7 (stable) on "linux_x64"
runMode: production
applyMigrations: true
SERVERPOD initialized
Applied database migration:
 - 20261128162839756-login-web
```

Caddy meminta sertifikat HTTPS dalam beberapa detik pertama. Periksa
dengan `docker compose logs caddy`; cari baris `certificate obtained
successfully`.

## 15.4 Uji dari luar

Dari browser di komputer atau HP, buka:

- `https://sync.tokoanda.id/readyz`: halaman kosong (atau `OK`) dengan
  ikon gembok di bilah alamat berarti server **siap**. Dari terminal:
  `curl -i https://sync.tokoanda.id/readyz` menampilkan `HTTP/2 200`.
- `https://sync.tokoanda.id/`: otomatis dialihkan ke halaman masuk versi
  web (`/app/`).

Bila salah satu gagal, lihat Bab 22.

# Bab 16 · Aktivasi dan menghubungkan aplikasi

![Alur aktivasi dan menambah perangkat.](gambar/diagram-aktivasi.svg){width=100%}

## 16.1 Membuat kode aktivasi

Di VPS:

```bash
cd /opt/lakuna
docker compose exec server ./bin/admin activation-code --note "Toko Anda"
```

*Contoh keluaran*

```text
Kode aktivasi untuk "Toko Anda" (berlaku 30 hari):

    FHKT-8VMH

Kode hanya tampil sekali.
```

- Kode berlaku 30 hari (tambahkan `--days 60` untuk lebih lama) dan
  hanya untuk **satu toko**.
- Kode tampil **sekali**. Bila terlewat, buat kode baru.
- Daftar kode yang pernah dibuat (tanpa isi kodenya):

```bash
docker compose exec postgres psql -U lakuna -d lakuna -c "SELECT note, created_at, expires_at, used_at FROM activation_codes ORDER BY created_at DESC LIMIT 20;"
```

## 16.2 Mengaktifkan di perangkat utama

Pilih perangkat yang datanya paling lengkap (biasanya kasir utama) dan
masuk sebagai **pemilik**.

1. Buka **Pengaturan › Versi hosting**, tekan **Aktifkan versi hosting**.
2. **Server & kode**: pilih **Server sendiri**, isi alamat
   `https://sync.tokoanda.id` (tanpa `/app/`) dan kode aktivasi, tekan
   **Periksa**, lalu **Lanjut**.
3. **Akun pemilik**: masuk, atau **Daftar akun baru**: isi email, tekan
   **Kirim kode**, isi kode dari email, lalu kata sandi dua kali (minimal
   8 karakter).
4. **Unggah data**: tekan **Aktifkan dan unggah data**. Produk, stok, dan
   riwayat diunggah bertahap; bisa dijeda dan dilanjutkan.
5. Tekan **Selesai**. Kartu menampilkan *Aktif · server ...*.

![Kartu Versi hosting setelah aktif.](gambar/layar-hosting.jpg){width=88%}

**Belum memasang SMTP?** Ambil kode verifikasi pendaftaran dari log
server:

```bash
docker compose exec postgres psql -U lakuna -d lakuna -c "SELECT \"time\", message FROM serverpod_log WHERE message LIKE 'SMTP belum diatur%' ORDER BY \"time\" DESC LIMIT 3;"
```

## 16.3 Membaca status sync

Chip di kanan atas aplikasi:

| Status | Arti |
| --- | --- |
| **Tersinkron · 14.32** | Semua perubahan sudah terkirim |
| **Menyinkronkan… (35)** | Ada 35 perubahan sedang dikirim |
| **Menunggu jaringan (35)** | Offline; dikirim otomatis saat online |
| **Sync dijeda** | Dihentikan sementara dari kartu Versi hosting |
| **Perlu perhatian** | Ada masalah (mis. jam perangkat salah). Pemilik menekan chip untuk penjelasan |

Tombol di kartu Versi hosting: **Sync sekarang**, **Jeda sync** /
**Lanjutkan sync**, dan **Buat kode pasang perangkat**.

## 16.4 Menambah perangkat atau cabang

1. Di perangkat yang sudah aktif: **Buat kode pasang perangkat**. Tekan
   **Salin kode lengkap** (bentuknya `https://sync.tokoanda.id#ABCD2345`)
   dan kirim ke perangkat baru, mis. lewat WhatsApp. Kode berlaku **15
   menit**, sekali pakai.
2. Di perangkat baru: pada layar awal pilih **Gabung ke toko yang sudah
   memakai hosting** (perangkat yang sudah punya data: **Pengaturan ›
   Versi hosting**, tombol yang sama).
3. Tempel kode lengkap, tekan **Periksa kode**.
4. Pilih **cabang**, isi **Kode perangkat** (mis. `K02`, harus berbeda
   dari kasir lain di cabang itu) dan nama perangkat, tekan **Gabung**.
5. Data ditarik dari server, aplikasi dimuat ulang. Masuk dengan PIN.

::: peringatan
**Gabung mengganti data di perangkat baru** dengan data toko dari
server. Bila perangkat itu sudah berisi penjualan, aplikasi memperingatkan
dan membuat backup otomatis (*backup-sebelum-gabung*) lebih dulu.
:::

## 16.5 Gambar

Foto produk, foto faktur, bukti pengeluaran, stiker QRIS, logo struk, dan
denah ikut tersinkron. Gambar diunggah setelah datanya terkirim dan
diunduh perangkat lain saat dibutuhkan. Selama belum terunduh, tampil
gambar pengganti. Secara bawaan gambar disimpan di database; untuk banyak
toko lihat Bab 18.

# Bab 17 · Versi web dan dashboard semua cabang

Versi web adalah aplikasi Lakuna yang sama di browser, untuk pemilik
memantau semua cabang dari mana saja: **dashboard semua cabang**, laporan,
stok, pembelian, dan pengaturan. Menu Kasir, Meja, dan Sesi kasir tidak
ada di web.

## 17.1 Syarat di server

- `TOTP_ENCRYPTION_KEY` di `.env` terisi (otomatis bila Anda mengikuti Bab
  15.2).
- Paket deploy v0.172.0 atau lebih baru (Caddy menyajikan `/app/`).

## 17.2 Aktifkan verifikasi 2 langkah (sekali, dari aplikasi kasir)

1. Pasang aplikasi authenticator di HP: Google Authenticator, Microsoft
   Authenticator, atau Aegis.
2. Di aplikasi kasir: **Pengaturan › Versi hosting** › baris
   **Verifikasi 2 langkah** › **Aktifkan**.
3. Masukkan PIN, lalu email dan kata sandi akun pemilik.
4. Pindai kode QR dengan authenticator, ketik kode 6 angka, **Lanjut**.
5. Simpan **8 kode cadangan** (tampil sekali) di tempat aman.

## 17.3 Masuk di browser

1. Buka `https://sync.tokoanda.id/app/` di Chrome, Edge, Firefox, atau
   Safari terbaru (bukan mode penyamaran).
2. Isi email dan kata sandi pemilik. **Ingat perangkat ini 30 hari**
   sudah tercentang; di komputer bersama **hapus centangnya** (sesi
   berakhir setelah 12 jam).
3. Tekan **Masuk**, lalu ketik kode 6 angka dari authenticator (atau satu
   kode cadangan) dan tekan **Verifikasi**.
4. Tunggu *Menyiapkan data toko*, lalu pilih cabang di bilah atas.

![Halaman masuk versi web.](gambar/layar-web.jpg){width=88%}

Staf back office tanpa akun pemilik bisa masuk dengan **Pakai kode
pasang** (kode dari Bab 16.4). Di komputer bersama, selalu tekan
**Keluar** setelah selesai: perubahan dikirim dulu, lalu data dihapus
dari browser.

## 17.4 Dashboard semua cabang

Menu **Dashboard semua cabang** (di web dan di perangkat yang versi
hostingnya aktif, untuk staf berizin *Lihat laporan*) menampilkan
penjualan hari ini per cabang, rata-rata per nota, perangkat online,
konflik sync, penjualan per jam, terlaris minggu ini, dan daftar *Perlu
perhatian*. Tombol **Unduh laporan** menyimpan ringkasannya ke Excel.

![Dashboard semua cabang.](gambar/layar-dashboard.jpg){width=88%}

## 17.5 Pemilik kehilangan HP authenticator

Bila kode cadangan juga tidak ada, admin server menghapus verifikasi 2
langkah akun itu, lalu pemilik mengaktifkannya lagi (17.2):

```bash
docker compose exec server ./bin/admin totp-reset --email pemilik@tokoanda.id
```

# Bab 18 · Gambar di object storage (opsional)

Tanpa pengaturan, gambar disimpan di Postgres. Itu cukup untuk satu toko.
Untuk banyak toko atau banyak foto, pindahkan ke object storage
S3-compatible.

**Pilihan A: SeaweedFS di VPS yang sama.**

1. Buat A record kedua, mis. `media.tokoanda.id` → IP VPS (tanpa AAAA).
2. Di `.env`, ubah isian berikut (sudah ada di berkas) dan tambahkan baris
   `COMPOSE_PROFILES=s3`:

```bash
MEDIA_DOMAIN=media.tokoanda.id
S3_ENDPOINT=https://media.tokoanda.id
S3_ACCESS_KEY=lakuna
S3_SECRET_KEY=<hasil: openssl rand -hex 24>
S3_BUCKET=lakuna-media
COMPOSE_PROFILES=s3
```

3. Jalankan `docker compose up -d`. Layanan `s3-init` membuat bucket
   privat otomatis.

**Pilihan B: object storage penyedia** (mis. IDCloudhost Object Storage,
Cloudflare R2, Wasabi). Isi `S3_ENDPOINT`, `S3_ACCESS_KEY`,
`S3_SECRET_KEY`, `S3_BUCKET`, `S3_REGION` dari penyedia (R2: region
`auto`), **kosongkan** `MEDIA_DOMAIN`, lalu `docker compose up -d`.
Agar gambar tampil di versi web, tambahkan aturan **CORS** di bucket:

```json
[{"AllowedOrigins": ["https://sync.tokoanda.id"],
  "AllowedMethods": ["GET", "PUT"],
  "AllowedHeaders": ["Content-Type"],
  "MaxAgeSeconds": 86400}]
```

::: catatan
`S3_ENDPOINT` harus alamat yang bisa dibuka **dari perangkat kasir**
(jangan `http://s3:8333`). Keempat isian `S3_ENDPOINT`, `S3_ACCESS_KEY`,
`S3_SECRET_KEY`, `S3_BUCKET` harus terisi semua; bila salah satu kosong,
server kembali menyimpan gambar di database. Gambar lama di database
tidak dipindahkan otomatis.
:::

# Bab 19 · Backup dan pemulihan

## 19.1 Backup harian otomatis

Layanan `backup` membuat `pg_dump` saat menyala lalu setiap 24 jam ke
volume `backups`, dan menghapus berkas yang lebih tua dari
`BACKUP_KEEP_DAYS` (bawaan 14) hari. Backup lama baru dihapus setelah
backup baru berhasil.

```bash
cd /opt/lakuna
docker compose exec backup sh /usr/local/bin/lakuna-backup once   # backup sekarang
docker compose exec backup ls -lh /backups                        # daftar backup
```

*Contoh keluaran*

```text
backup: /backups/lakuna-20261130-035037.dump
total 272K
-rw-------    1 root     root      266.2K Nov 30 03:50 lakuna-20261130-035037.dump
```

## 19.2 Salin ke luar VPS (wajib, minimal seminggu sekali)

Backup di dalam VPS ikut hilang bila VPS rusak atau terhapus. Salin keluar:

**Langkah 1, di VPS:** kumpulkan backup ke folder biasa.

```bash
cd /opt/lakuna
docker compose cp backup:/backups ./backups-$(date +%F)
ls backups-*
```

**Langkah 2, di komputer Anda:** unduh folder itu (ganti tanggalnya).

```bash
scp -r admin@<IP-VPS>:/opt/lakuna/backups-2026-11-30 .
```

Simpan hasilnya di komputer kantor dan di penyimpanan awan (Google
Drive, dll.). Setelah tersalin, hapus folder `backups-*` di VPS
(`rm -r /opt/lakuna/backups-2026-11-30`) agar disk tidak penuh.

Bila memakai SeaweedFS (Bab 18), salin juga gambarnya. Hentikan SeaweedFS
sebentar agar salinannya utuh (perangkat mengulang unggahan gambar
nanti):

```bash
docker compose stop s3
docker compose cp s3:/data ./s3-$(date +%F)
docker compose start s3
```

::: catatan
**Snapshot penyedia** (IDCloudhost/Hostinger) menyalin seluruh VPS dan
bagus diambil sebelum pembaruan besar. Tetapi snapshot tersimpan di
penyedia yang sama, jadi tetap simpan backup database di luar.
:::

## 19.3 Memulihkan backup (jalan terakhir)

Pulihkan backup hanya bila database server rusak atau hilang. Selama
server masih berjalan, data toko aman di server **dan** di setiap
perangkat; tidak ada yang perlu dipulihkan.

::: peringatan
Pemulihan **mengganti** seluruh data server dengan isi backup. Buat
backup baru dulu (19.1) agar keadaan sekarang tidak hilang.

**Perangkat tidak otomatis menyamakan diri setelah pemulihan.** Perubahan
yang sudah diterima server sebelum pemulihan **tidak dikirim ulang** oleh
perangkat, dan posisi tarik data perangkat lebih maju dari server yang
dipulihkan sehingga perubahan baru dari perangkat lain bisa terlewat.
Perangkat dan kode pasang yang dibuat setelah waktu backup juga hilang
(perangkat itu melihat *Server menolak token*). Jadi semua penjualan yang
masuk server setelah waktu backup tidak ada di server yang dipulihkan.
:::

```bash
cd /opt/lakuna
docker compose stop server
docker compose cp ./backups-2026-11-30/lakuna-20261130-035037.dump postgres:/tmp/pulih.dump
docker compose exec postgres pg_restore -U lakuna -d lakuna --clean --if-exists /tmp/pulih.dump
docker compose start server
```

Setelah pemulihan, data di perangkat tetap utuh (perangkat menyimpan
semua datanya sendiri), tetapi server dan perangkat tidak lagi selaras.
Catat waktu backup yang dipulihkan, periksa laporan per perangkat, dan
hubungi pengembang Lakuna untuk menyelaraskan ulang perangkat.

::: belum
**Belum tersedia**: penyelarasan ulang otomatis perangkat setelah server
dipulihkan dari backup lama (lihat Lampiran C).
:::

## 19.4 Pindah ke VPS baru

Kuncinya: hentikan server lama **sebelum** backup terakhir, supaya tidak
ada penjualan yang masuk ke server lama setelah backup. Selama
perpindahan, kasir tetap berjualan offline dan perubahan menunggu di
perangkat.

1. Siapkan VPS baru (Bab 9 sampai 13) dan ambil paket versi yang **sama**
   dengan server lama (15.1). Jangan nyalakan dulu.
2. Di VPS lama, hentikan server lalu backup:

```bash
cd /opt/lakuna
docker compose stop caddy server
docker compose exec backup sh /usr/local/bin/lakuna-backup once
docker compose cp backup:/backups ./backups-pindah
```

3. Salin berkas backup terbaru dan `/opt/lakuna/.env` ke komputer Anda
   (`scp`), lalu ke VPS baru.
4. Di VPS baru, taruh **`.env` lama** di `/opt/lakuna/.env` (jangan buat
   rahasia baru), lalu nyalakan database saja dan pulihkan:

```bash
cd /opt/lakuna
docker compose up -d postgres
docker compose cp ./lakuna-<tanggal>.dump postgres:/tmp/pulih.dump
docker compose exec postgres pg_restore -U lakuna -d lakuna --clean --if-exists /tmp/pulih.dump
```

5. Ubah A record domain ke IP VPS baru dan tunggu sampai `dig +short A
   sync.tokoanda.id` menampilkan IP baru (Bab 14.2).
6. Nyalakan semuanya: `docker compose up -d`. Caddy meminta sertifikat
   baru; bila gagal karena DNS belum berganti, tunggu lalu
   `docker compose restart caddy`.
7. Periksa `https://sync.tokoanda.id/readyz`, lalu tekan **Sync sekarang**
   di perangkat. Aplikasi tidak perlu diubah karena alamatnya tetap domain
   yang sama. Setelah semua perangkat tersinkron, VPS lama boleh dihapus.

# Bab 20 · Memperbarui versi

::: peringatan
**Perbarui server lebih dulu, baru aplikasi di perangkat.** Aplikasi baru
menolak server yang lebih lama dengan pesan *Server perlu diperbarui*.
:::

```bash
cd /opt/lakuna
docker compose exec backup sh /usr/local/bin/lakuna-backup once   # jaga-jaga
docker compose pull
docker compose up -d
docker compose logs --since 5m server        # migrasi diterapkan otomatis
docker image prune -f                        # buang image lama
```

**Bila rilis baru mengubah berkas paket** (`docker-compose.yaml`,
`Caddyfile`, catatan rilis akan menyebutnya), ambil ulang berkasnya:

```bash
git -C /opt/lakuna-src fetch --depth 1 origin tag v0.173.0
git -C /opt/lakuna-src checkout v0.173.0
cp /opt/lakuna-src/lakuna_server/deploy/docker-compose.yaml /opt/lakuna/
cp /opt/lakuna-src/lakuna_server/deploy/Caddyfile /opt/lakuna/
cp /opt/lakuna-src/lakuna_server/deploy/backup.sh /opt/lakuna/
cd /opt/lakuna && docker compose pull && docker compose up -d
```

Jangan menimpa `.env`. Bandingkan `.env.example` baru dengan `.env` Anda
(`diff <(grep -o '^[A-Z0-9_]*' /opt/lakuna-src/lakuna_server/deploy/.env.example) <(grep -o '^[A-Z0-9_]*' /opt/lakuna/.env)`)
dan tambahkan isian baru yang belum ada.

**Versi terkunci.** Bila Anda mengunci versi image di `.env` (Bab 15.2
langkah 4), ganti dulu angkanya ke versi baru sebelum `docker compose
pull`, mis.:

```bash
LAKUNA_SERVER_IMAGE=ghcr.io/yusufabdillahputra/lakuna-server:0.172.0
LAKUNA_CADDY_IMAGE=ghcr.io/yusufabdillahputra/lakuna-caddy:0.172.0
```

**Kembali ke versi lama** setelah pembaruan gagal: kunci image ke versi
sebelumnya seperti di atas lalu `docker compose up -d`. Bila migrasi
database versi baru sudah berjalan, pulihkan juga backup sebelum
pembaruan (19.3).

# Bab 21 · Pemantauan dan perawatan rutin

| Kapan | Apa | Perintah / tempat |
| --- | --- | --- |
| Harian (cepat) | Dashboard semua cabang: perangkat online, konflik | Aplikasi / web |
| Mingguan | Semua layanan jalan | `docker compose ps` |
| Mingguan | Galat terbaru | `docker compose logs --since 24h server \| tail -50` |
| Mingguan | Salin backup ke luar VPS | Bab 19.2 |
| Mingguan | Sisa disk (sisakan minimal 20%) | `df -h /` |
| Bulanan | Pembaruan Ubuntu + reboot bila diminta | `sudo apt update && sudo apt upgrade -y` |
| Bulanan | Ukuran volume Docker | `docker system df -v \| head -30` |
| Saat rilis | Perbarui Lakuna | Bab 20 |
| 3 bulan sekali | Uji pemulihan backup di VPS uji | Bab 19.3 |

Ukuran data per toko (berguna untuk server banyak toko):

```bash
docker compose exec postgres psql -U lakuna -d lakuna -c "
  SELECT t.name,
         (SELECT count(*) FROM device_credentials d
            WHERE d.tenant_id = t.id AND d.revoked_at IS NULL) AS perangkat,
         (SELECT max(d.last_seen_at) FROM device_credentials d
            WHERE d.tenant_id = t.id) AS terakhir_sync,
         (SELECT pg_size_pretty(coalesce(sum(m.size_bytes), 0)) FROM media_files m
            WHERE m.tenant_id = t.id) AS gambar
  FROM tenants t ORDER BY t.name;"
```

Log container dibatasi otomatis (3 berkas × 10 MB per layanan), jadi
tidak memenuhi disk.

# Bab 22 · Pemecahan masalah

## 22.1 Alur diagnosis "aplikasi tidak bisa terhubung"

![Alur diagnosis bila aplikasi tidak bisa terhubung ke server.](gambar/diagram-diagnosis.svg){width=100%}

## 22.2 Tabel gejala

| Gejala | Penyebab umum | Yang dilakukan |
| --- | --- | --- |
| Aplikasi: *Server tidak terjangkau* / tidak bisa dihubungi | Server mati, DNS salah, port tertutup, alamat salah | Ikuti 22.1. Alamat di aplikasi `https://domain` tanpa `/app/` |
| Aplikasi: *Server perlu diperbarui* | Server lebih lama dari aplikasi | Bab 20 |
| `https://domain` peringatan sertifikat / tidak aman | Caddy belum dapat sertifikat | `docker compose logs caddy`; cek A record, port 80 terbuka, lalu tunggu. Batas Let's Encrypt: tunggu 1 jam |
| `docker compose ps`: `server` *Restarting* | Rahasia `.env` kosong, database belum siap | `docker compose logs server`; pastikan enam rahasia terisi |
| Log server: `errno = 97`, *Address family not supported* | IPv6 dimatikan di kernel VPS (`ipv6.disable=1`) | Server mendengarkan di alamat IPv6. Hapus `ipv6.disable=1` dari `GRUB_CMDLINE_LINUX` di `/etc/default/grub`, `sudo update-grub`, `sudo reboot` |
| `docker compose up`: *isi POSTGRES_PASSWORD di .env* | Isian wajib kosong | Bab 15.2 |
| `docker compose pull`: *unauthorized/denied* | Image GHCR privat atau salah nama | Periksa `LAKUNA_SERVER_IMAGE`; lihat `docs/server/vps.md` |
| Kode verifikasi email tidak datang | SMTP salah/kosong, masuk spam | Cek folder spam; perbaiki `SMTP_*`; sementara ambil kode dari log (16.2) |
| *Terlalu banyak percobaan masuk* / HTTP 429 | Banyak kasir satu IP (NAT kantor) | Naikkan `AUTH_RATE_LIMIT` / `SYNC_RATE_LIMIT` di `.env`, `docker compose up -d` |
| Gambar tidak muncul di perangkat lain | `S3_ENDPOINT` tidak bisa dibuka dari perangkat | Bab 18; `docker compose logs server s3` |
| Gambar tidak muncul hanya di web | CORS bucket | Bab 18 pilihan B; F12 di browser menyebut *CORS* |
| `/app/` kosong atau 404 | `Caddyfile`/image Caddy lama | Ambil ulang `Caddyfile` (Bab 20), `docker compose pull && docker compose up -d` |
| *Verifikasi 2 langkah belum aktif* (web) | Pemilik belum mengaktifkan, atau `TOTP_ENCRYPTION_KEY` kosong | Bab 17.1 dan 17.2 |
| Chip *Perlu perhatian*: jam perangkat | Jam/tanggal perangkat manual | Atur tanggal & jam otomatis, lalu **Sync sekarang** |
| Chip: *Server menolak token* | Perangkat dicabut atau toko dihapus | Hubungi admin server; gabung ulang dengan kode pasang |
| Tidak bisa SSH: *Permission denied (publickey)* | Private key salah/hilang | Pakai konsol panel yang tidak lewat SSH (IDCloudhost console, Hostinger VPS Web Console / Recovery mode), pasang public key baru di `~/.ssh/authorized_keys` |
| Tidak bisa SSH: *Connection timed out* | Firewall panel/`ufw` menutup 22, atau IP diblokir `fail2ban` | Console panel: `sudo ufw allow OpenSSH`; `sudo fail2ban-client set sshd unbanip <IP-Anda>` |
| Backup gagal | Disk penuh, database mati | `docker compose logs backup` (cari `backup gagal`) |
| Disk penuh | Backup, gambar, image lama | `docker system df -v`; kurangi `BACKUP_KEEP_DAYS`; Bab 18; `docker image prune` |

## 22.3 Perintah diagnosis yang sering dipakai

```bash
cd /opt/lakuna
docker compose ps                         # status layanan
docker compose logs --since 30m server    # log server 30 menit terakhir
docker compose logs --since 30m caddy     # log HTTPS / akses
docker compose restart server             # nyalakan ulang server saja
curl -i https://sync.tokoanda.id/readyz   # cek dari VPS sendiri
sudo ufw status                           # firewall
df -h / && free -h                        # disk dan memori
```

Saat meminta bantuan, sertakan keluaran `docker compose ps` dan potongan
log yang relevan. **Jangan** sertakan isi `.env`.

# Bab 23 · Mengelola server untuk banyak toko

Satu server yang sama bisa melayani banyak toko (tenant terpisah, data
tidak tercampur). Bedanya hanya jumlah kode aktivasi.

1. Buat satu kode per toko, dengan catatan nama toko atau nomor
   langganan:

```bash
docker compose exec server ./bin/admin activation-code --note "Toko Ani · INV-2026-031" --days 14
```

2. Kirim kode dan alamat server ke pemilik toko. Mereka mengikuti Bab 16.2.
3. Kode yang tidak dipakai kedaluwarsa sendiri; kode yang sudah dipakai
   tidak bisa dipakai toko lain.
4. Pantau disk dan ukuran per toko (Bab 21). Mulai dari 2 vCPU / 4 GB /
   80 GB dan pindahkan gambar ke object storage (Bab 18).

**Server Lakuna bawaan di aplikasi.** Build aplikasi yang dibuat dengan
variabel repo `LAKUNA_HOSTING_URL` menampilkan pilihan **Server Lakuna**,
sehingga pemilik toko cukup mengisi kode aktivasi. Tanpa variabel itu,
aplikasi hanya menawarkan **Server sendiri**.

::: belum
**Belum tersedia di v0.172.0**: layar admin untuk mencabut perangkat,
menghapus toko, atau melihat daftar toko dari aplikasi; layar status sync
dan tinjau konflik; serta transfer stok antarcabang. Untuk sementara,
pemantauan memakai perintah `psql` di Bab 21. Lihat Lampiran C.
:::

# Lampiran A · Ringkasan perintah {.unnumbered}

| Keperluan | Perintah (di `/opt/lakuna`) |
| --- | --- |
| Status layanan | `docker compose ps` |
| Nyalakan / terapkan perubahan `.env` | `docker compose up -d` |
| Matikan semua | `docker compose down` (data di volume tetap aman) |
| Nyalakan ulang server | `docker compose restart server` |
| Log server langsung | `docker compose logs -f server` |
| Kode aktivasi | `docker compose exec server ./bin/admin activation-code --note "Nama toko"` |
| Hapus 2 langkah pemilik | `docker compose exec server ./bin/admin totp-reset --email <email>` |
| Backup sekarang | `docker compose exec backup sh /usr/local/bin/lakuna-backup once` |
| Daftar backup | `docker compose exec backup ls -lh /backups` |
| Salin backup ke folder VPS | `docker compose cp backup:/backups ./backups-$(date +%F)` |
| Perbarui | `docker compose pull && docker compose up -d` |
| Masuk database | `docker compose exec postgres psql -U lakuna -d lakuna` |
| Sisa disk | `df -h /` |
| Firewall | `sudo ufw status verbose` |

::: peringatan
**`docker compose down -v` menghapus volume**, termasuk database dan
backup. Jangan pernah menambahkan `-v` kecuali memang ingin menghapus
seluruh data server.
:::

# Lampiran B · Isi berkas `.env` {.unnumbered}

| Isian | Wajib | Penjelasan |
| --- | --- | --- |
| `LAKUNA_DOMAIN` | Ya | Domain server tanpa `https://`, mis. `sync.tokoanda.id` |
| `ACME_EMAIL` | Ya | Email untuk Let's Encrypt (pemberitahuan sertifikat) |
| `POSTGRES_PASSWORD` | Ya | Kata sandi database. **Jangan diubah** setelah server pertama menyala |
| `SERVICE_SECRET` | Ya | Rahasia internal server |
| `EMAIL_SECRET_HASH_PEPPER` | Ya | Rahasia kode verifikasi email. Jangan diubah |
| `JWT_HMAC_SHA512_PRIVATE_KEY` | Ya | Kunci token login pemilik. Jangan diubah |
| `JWT_REFRESH_TOKEN_HASH_PEPPER` | Ya | Rahasia token login. Jangan diubah |
| `TOTP_ENCRYPTION_KEY` | Untuk web | Kunci rahasia authenticator pemilik. Jangan diubah setelah ada yang memakai 2 langkah |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASSWORD`, `SMTP_FROM` | Disarankan | Pengirim email kode verifikasi |
| `MEDIA_DOMAIN` | Tidak | Domain SeaweedFS (Bab 18 pilihan A) |
| `S3_ENDPOINT`, `S3_ACCESS_KEY`, `S3_SECRET_KEY`, `S3_BUCKET`, `S3_REGION` | Tidak | Object storage gambar (Bab 18) |
| `COMPOSE_PROFILES` | Tidak | `s3` untuk menyertakan SeaweedFS |
| `LAKUNA_SCHEME`, `LAKUNA_PUBLIC_PORT` | Tidak | Biarkan `https` / `443` di VPS |
| `BACKUP_KEEP_DAYS` | Tidak | Lama backup disimpan (hari), bawaan 14 |
| `AUTH_RATE_LIMIT` | Tidak | Batas permintaan login/aktivasi per IP per menit, bawaan 30 |
| `SYNC_RATE_LIMIT` | Tidak | Batas permintaan sync per IP per menit, bawaan 600 |
| `LAKUNA_SERVER_IMAGE`, `LAKUNA_CADDY_IMAGE` | Tidak | Image yang dipakai; isi tag versi untuk mengunci versi |

Setelah mengubah `.env`, terapkan dengan `docker compose up -d`.

# Lampiran C · Yang belum tersedia di v0.172.0 {.unnumbered}

| Hal | Keadaan sekarang | Rencana |
| --- | --- | --- |
| Layar status sync dan tinjau konflik | Jumlah konflik tampil di dashboard; belum ada layar untuk meninjaunya | Fase 2 modul 3 |
| Kelola cabang & perangkat (cabut perangkat, lihat daftar) dari aplikasi | Belum ada; admin CLI hanya `activation-code` dan `totp-reset` | Fase 2 modul 4 |
| Transfer stok antarcabang | Belum ada | Fase 2 modul 5 |
| Menghapus toko (tenant) dari server | Belum ada perintah resmi | Bersama modul cabang & perangkat |
| APK Android bertanda tangan permanen, Google Play, App Store | APK berakhiran `-uji`; iOS tanpa tanda tangan | Menunggu akun dan kunci pemilik proyek |
| Installer Windows/macOS bertanda tangan penerbit | Muncul peringatan SmartScreen/Gatekeeper (Bab 2.1) | Belum dijadwalkan |
| Printer Bluetooth Low Energy (BLE) | Bluetooth klasik dan LAN sudah ada | Menyusul |
| Stock opname terjadwal, QRIS dinamis, e-wallet, struk WhatsApp, promo, membership, kasbon/gaji | Belum ada | Fase 3 |
| Penyelarasan ulang perangkat setelah server dipulihkan dari backup lama | Perangkat tidak mengirim ulang perubahan yang sudah diterima server (Bab 19.3) | Belum dijadwalkan |
| Pemindahan otomatis gambar lama dari database ke object storage | Hanya gambar baru yang masuk object storage | Belum dijadwalkan |

# Lampiran D · Glosarium {.unnumbered}

- **A record**: catatan DNS yang mengarahkan nama domain ke alamat IPv4.
- **Caddy**: web server di depan Lakuna; mengurus HTTPS otomatis.
- **Container**: "kotak" berisi satu program beserta kebutuhannya, dijalankan Docker.
- **Docker Compose**: alat menyalakan beberapa container sekaligus dari `docker-compose.yaml`.
- **`.env`**: berkas pengaturan dan rahasia server.
- **Firewall / `ufw`**: penyaring koneksi masuk; hanya port yang diizinkan yang terbuka.
- **HTTPS / sertifikat**: koneksi terenkripsi (ikon gembok); sertifikat dari Let's Encrypt.
- **Ledger**: cara mencatat stok/saldo sebagai daftar perubahan, tidak pernah ditimpa.
- **Offline-first**: aplikasi bekerja penuh tanpa internet, sync saat online.
- **PostgreSQL (Postgres)**: database di server.
- **SSH / SSH key**: cara aman mengendalikan VPS dari jarak jauh; key = pasangan kunci pengganti kata sandi.
- **Sync**: proses mengirim dan menarik perubahan antara perangkat dan server.
- **Tenant**: satu toko di server; server hosting bisa memiliki banyak tenant.
- **TOTP / verifikasi 2 langkah**: kode 6 angka dari aplikasi authenticator.
- **VPS**: Virtual Private Server, komputer sewaan di data center yang aktif 24 jam.
- **Volume**: tempat data container disimpan permanen (database, backup, sertifikat).
