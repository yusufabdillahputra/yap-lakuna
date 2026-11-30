# F1-20b · Keyboard ponsel tidak menutupi form, dialog tidak terpotong

- **Fase:** 1
- **Status:** Rilis v0.173.0
- **Layar:** semua dialog dan lembar bawah, Setup toko (1.1 / 1.1b), Login
  (1.2), layar web (gabung, login, sesi berakhir).
- **Acuan:** laporan pemilik 2026-11-30 dari uji Android: *saat mengisi PIN
  di setup pertama keyboard menutupi form, dan banyak dialog ketarik ke
  atas sehingga terpotong*. Modul induk:
  [F1-20 Tata letak mobile](2026-11-04-f1-20-mobile-beranda-design.md).
  Storeku tidak punya padanan (Dioxus, belum diuji di Android).

## Penyebab (hasil penelusuran)

1. **Setup, login, dan layar web** tidak berada di `FScaffold`, jadi tidak
   ada yang menyisihkan tinggi keyboard. Area gulir memanjang sampai ke
   bawah keyboard, sehingga isian terakhir (PIN, ulangi PIN) dan tombol
   *Lanjut* tertutup dan tidak bisa digulir ke atas keyboard.
2. **Dialog di dalam menu dihitung keyboard dua kali.** `FScaffold`
   mengecilkan isi halaman setinggi keyboard, tetapi `viewInsets` tetap
   diteruskan ke navigator menu. Dialog yang dibuka di navigator itu
   (sebagian besar dialog) menyisihkan keyboard sekali lagi lewat
   `AnimatedPadding` `FDialog`. Di ponsel 360×640 ruang dialog menjadi
   0 px: dialog terjepit, terdorong ke atas, dan terpotong.
3. **Dialog tidak memakai area aman.** Android 15+ (targetSdk 36) selalu
   edge-to-edge, sedangkan `showFDialog` memakai `useSafeArea: false` dan
   hanya memberi jarak 24 px. Dialog tinggi masuk ke bawah status bar /
   poni kamera.
4. **Isi dialog sebagian besar `Column` biasa.** Saat keyboard terbuka
   `FDialog` mengecilkan dialog ke ruang di atas keyboard; isi yang tidak
   bisa digulir meluap dan terpotong (mis. dialog shift, kategori
   pelanggan, kategori pengeluaran).
5. **Lembar bawah Forui** digeser ke atas keyboard tanpa dikecilkan. Lembar
   kategori produk di ponsel juga menambah jarak keyboard sendiri, jadi
   keyboard terhitung dua kali dan lembar naik ke bawah status bar.

## Aturan

1. Semua dialog memakai `AppDialog` + `showAppDialog`, semua lembar memakai
   `showAppSheet` (`lib/ui/core/app_dialog.dart`). `FDialog`,
   `showFDialog`, dan `showFSheet` tidak dipakai langsung di luar berkas
   itu (dijaga tes).
2. `AppDialog`:
   - dibungkus `SafeArea`, jadi tidak masuk ke bawah status bar;
   - menyisihkan keyboard sendiri tanpa animasi (bukan `AnimatedPadding`
     `FDialog`), supaya isian berfokus digulir ke tampilan pada frame yang
     sama dengan perubahan keyboard;
   - isi ditata setinggi ruang **tanpa keyboard** (tinggi ruang terakhir
     saat keyboard tertutup diingat; keyboard dibaca reaktif dari jendela)
     di dalam gulir. Setelah keyboard ditutup, termasuk bertahap per frame,
     dialog kembali persis seperti semula. Dialog pendek
     tetap utuh di atas keyboard; dialog tinggi bisa digulir dan isian
     berfokus otomatis terlihat. `Column` biasa maupun `Column` dengan
     `Flexible` tetap mendapat tinggi terbatas;
   - struktur pohon sama dengan atau tanpa keyboard (mengganti pembungkus
     di sekitar isian menghilangkan fokus);
   - tanpa keyboard (desktop, tablet, ponsel tanpa keyboard) posisi dan
     ukuran dialog sama persis dengan `FDialog`.
3. `AppShell` menghapus `viewInsets` bawah dari `MediaQuery` isi halaman
   (FScaffold sudah mengecilkan isi), dan jarak atas (dipakai header) serta
   jarak bawah di ponsel (dipakai navigasi bawah).
4. `showAppSheet` membatasi tinggi lembar ke ruang di antara status bar dan
   keyboard. Isi lembar tidak menambah jarak keyboard sendiri.
5. Layar penuh di luar menu (setup, login, gabung web, login web, sesi web
   berakhir) dibungkus `KeyboardInset` (`lib/ui/core/keyboard_inset.dart`),
   setara `resizeToAvoidBottomInset`.
6. Setup di ponsel: judul langkah ikut digulir bersama isian, tombol tetap
   di bawah, agar isian dan tombol muat di atas keyboard. Label tombol
   panjang dibungkus, tidak meluap.

## Tes

`test/ui/core/keyboard_insets_test.dart`, ponsel 360×640, status bar
32 px, keyboard 300 px. Semua gagal sebelum perbaikan:

- setup langkah 3: kolom PIN, tombol *Lanjut*, dan ulangi PIN di atas
  keyboard;
- login pemilik: kata sandi dan *Masuk* di atas keyboard;
- `AppDialog`: form tinggi tanpa gulir (isian, judul, *Simpan* terjangkau,
  tanpa luapan), dialog daftar dengan `Flexible`, dialog pendek utuh di
  atas keyboard, dialog setinggi layar di bawah status bar;
- keyboard dibuka lalu ditutup bertahap (per 10 px) untuk dialog daftar di
  navigator menu: tombol *Simpan* kembali ke posisi semula, tidak ada sisa
  gulir;
- dialog nyata: form pelanggan dan dialog shift (keduanya navigator utama),
  lembar kategori produk. Dialog di navigator menu diuji lewat dialog uji
  `_openDialog`.
- Regresi: di 1280×800 dan 820×1180 posisi dan ukuran `AppDialog` sama
  dengan `FDialog`.

`test/ui/core/app_dialog_usage_test.dart`: tidak ada `FDialog(`,
`showFDialog`, atau `showFSheet` di luar `app_dialog.dart`.

## Status & gap

| Topik | Desain | Status | Catatan |
| --- | --- | --- | --- |
| Keyboard di setup, login, layar web | — | Rilis v0.173.0 | — |
| Dialog: area aman + gulir saat keyboard | — | Rilis v0.173.0 | 57 dialog lewat `AppDialog`. |
| Keyboard tidak dihitung dua kali di menu | — | Rilis v0.173.0 | `AppShell`. |
| Lembar bawah di atas keyboard | — | Rilis v0.173.0 | — |
| Dialog yang sudah meluap **tanpa** keyboard di ponsel sangat pendek | — | Belum | Di luar laporan ini; `AppDialog` tetap memberi tinggi ruang tanpa keyboard. Belum ditemukan dialog seperti itu di 360×640. |
| Dialog ponsel menutupi layar penuh | — | Tidak dipakai | Dicoba (navigator utama di ponsel): ruang di atas keyboard +±60 px, tetapi mengubah perilaku F1-15c (navigasi bawah saat dialog form terbuka bertanya dulu) dan 3 tes alur gagal. Dialog di menu tetap di area halaman dan digulir. |
| Dialog daftar saat keyboard terbuka: dua area gulir | — | Diterima | Daftar di dalam dialog menggulir sendiri; tombol bawah dicapai dengan menggeser judul/isian. Jauh lebih baik dari dialog 0 px sebelumnya. |
| Setup di ponsel mendatar (lebar ≥ 600) | — | Belum | Tata letak lebar (judul & tombol tetap) sudah meluap ±100 px tanpa keyboard sebelum perubahan ini; dengan keyboard ruang isian habis. Perlu judul ikut digulir juga di tata letak lebar, tanpa memilih tata letak dari tinggi layar (keyboard akan menukar pohon dan fokus hilang). |
| Uji di perangkat Android sungguhan | — | Menunggu pemilik | Cloud hanya bisa uji widget + tangkapan layar simulasi keyboard. |
