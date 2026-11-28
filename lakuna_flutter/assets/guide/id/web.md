# Versi web

**Lakuna versi web** adalah aplikasi Lakuna yang sama, dibuka di browser komputer atau HP. Pemilik bisa memantau [Dashboard semua cabang](dashboard), laporan, stok, pembelian, dan pengaturan toko dari mana saja. Data tersinkron dengan perangkat kasir lewat server [versi hosting](hosting).

![Halaman masuk versi web.](web)

## Yang perlu disiapkan

- Toko sudah memakai [versi hosting](hosting).
- Alamat versi web: alamat server ditambah `/app/`, mis. `https://sync.tokoanda.id/app/`. Membuka alamat server tanpa `/app/` juga diarahkan ke sana.
- Browser terbaru: Chrome, Edge, Firefox, atau Safari. Mode privat (penyamaran) tidak bisa dipakai karena data toko disimpan di browser.
- Aplikasi authenticator di HP, mis. Google Authenticator, Microsoft Authenticator, atau Aegis.

## Mengaktifkan verifikasi 2 langkah

Login web pemilik wajib memakai verifikasi 2 langkah. Aktifkan sekali dari aplikasi kasir:

1. Buka **Pengaturan › Versi hosting**. Pada baris **Verifikasi 2 langkah**, tekan **Aktifkan**.
2. Masukkan PIN Anda, lalu email dan kata sandi akun pemilik di server.
3. Pindai kode QR dengan aplikasi authenticator. Tidak bisa memindai? Ketik kunci teks yang tampil di bawahnya.
4. Ketik kode 6 angka dari aplikasi authenticator, lalu tekan **Lanjut**.
5. Simpan **8 kode cadangan**. Setiap kode bisa dipakai sekali bila HP authenticator hilang. Kode ini hanya tampil sekali: tekan **Salin semua** atau catat, lalu **Sudah saya simpan**.

> [!warning] Bila HP authenticator hilang dan kode cadangan juga tidak ada, minta admin server menghapus verifikasi 2 langkah akun Anda, lalu aktifkan lagi dari langkah 1.

## Masuk di browser

1. Buka alamat versi web.
2. Isi **Email** dan **Kata sandi** akun pemilik. Biarkan **Ingat perangkat ini 30 hari** dicentang di komputer sendiri; tanpa centang, sesi berakhir setelah 12 jam.
3. Tekan **Masuk**, lalu ketik 6 angka dari aplikasi authenticator (atau satu kode cadangan) dan tekan **Verifikasi**. Bila akun memiliki lebih dari satu toko, pilih **Toko** lebih dulu.
4. *Menyiapkan data toko*: data ditarik ke browser. Bila tab tertutup, proses dilanjutkan saat halaman dibuka lagi.
5. Pilih cabang di bilah atas bila toko punya lebih dari satu cabang. Stok, laporan, dan pembelian mengikuti cabang terpilih.

Lupa kata sandi? Tekan **Lupa kata sandi?**, ketik kode dari email, lalu kata sandi baru dua kali.

Staf lain (mis. komputer back office) bisa masuk tanpa akun pemilik: tekan **Pakai kode pasang** di halaman masuk dan tempel kode pasang dari **Pengaturan › Versi hosting** di aplikasi kasir.

## Yang berbeda dari aplikasi kasir

- Tidak ada menu **Kasir**, **Meja**, dan **Sesi kasir**: penjualan tetap dicatat di perangkat kasir.
- Lakuna hanya bisa dibuka di satu tab per browser. Bila tampil *Lakuna sudah terbuka di tab lain*, pakai tab itu.
- Tekan **Keluar** di bilah atas saat selesai di komputer bersama. Perubahan dikirim dulu ke server, lalu data toko dihapus dari browser.

> [!note] Menutup tab atau memuat ulang halaman saat masih ada perubahan belum terkirim memunculkan peringatan browser. Tunggu sampai status sync di bilah atas tersinkron.
