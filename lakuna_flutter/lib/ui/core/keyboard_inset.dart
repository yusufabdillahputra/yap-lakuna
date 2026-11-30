import 'package:flutter/widgets.dart';

/// Layar penuh di luar [FScaffold] (setup, login, web) menyisihkan tinggi
/// keyboard ponsel seperti `resizeToAvoidBottomInset`, sehingga area gulir
/// berakhir di atas keyboard dan isian berfokus digulir ke tampilan.
/// Tanpa ini area gulir memanjang sampai ke bawah keyboard dan isian
/// terakhir (mis. PIN di setup) tertutup.
///
/// Pasang di luar `SafeArea`: saat keyboard terbuka Android melaporkan
/// jarak bawah 0, jadi jarak navigasi tidak terhitung dua kali.
class KeyboardInset extends StatelessWidget {
  const KeyboardInset({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: MediaQuery.removeViewInsets(
      context: context,
      removeBottom: true,
      child: child,
    ),
  );
}
