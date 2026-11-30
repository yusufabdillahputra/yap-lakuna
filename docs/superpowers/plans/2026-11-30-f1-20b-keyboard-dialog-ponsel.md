# Rencana F1-20b · Keyboard ponsel & dialog terpotong

Spec: [F1-20b](../specs/2026-11-30-f1-20b-keyboard-dialog-ponsel-design.md).
Rilis: v0.173.0.

## Langkah

- [x] Telusuri penyebab (systematic debugging): layar di luar `FScaffold`,
  keyboard dihitung dua kali di navigator menu, `useSafeArea: false`,
  isi dialog `Column` biasa, lembar Forui tidak mengecil.
- [x] Tes gagal dulu: `test/ui/core/keyboard_insets_test.dart` (ponsel
  360×640, status bar 32, keyboard 300) dan
  `test/ui/core/app_dialog_usage_test.dart`.
- [x] `lib/ui/core/app_dialog.dart`: `showAppDialog`, `AppDialog`
  (SafeArea, keyboard tanpa animasi, `_KeyboardScroll`), `showAppSheet`
  (`_SheetFit`).
- [x] Ganti semua `showFDialog` / `FDialog(` / `showFSheet` (57 dialog,
  4 lembar) dan hapus jarak keyboard manual di lembar kategori.
- [x] `AppShell._body`: hapus `viewInsets` bawah, jarak atas, dan jarak
  bawah di ponsel untuk isi halaman.
- [x] `lib/ui/core/keyboard_inset.dart` untuk setup, login, gabung web,
  login web, sesi web berakhir.
- [x] Setup ponsel: judul ikut digulir; label tombol dibungkus `Flexible`.
- [x] Regresi desktop/tablet: posisi & ukuran dialog sama dengan `FDialog`.
- [x] `dart format`, `flutter analyze --fatal-infos`, semua tes.
- [x] Tangkapan layar simulasi keyboard ponsel (sebelum/sesudah) + desktop.
- [x] Review kode (subagent), perbaiki temuan.
- [x] Versi 0.173.0+176, CHANGELOG, spec + README.
- [x] Perbaiki temuan review: tinggi tanpa keyboard diingat + keyboard
  dibaca reaktif (`WidgetsBindingObserver`), tes buka/tutup bertahap;
  `_ShellBody` terpisah; dokumen dirapikan.
