import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

/// Dialog dan lembar bawah bersama Lakuna. Semua dialog dan lembar lewat
/// sini (dijaga `test/ui/core/app_dialog_usage_test.dart`) agar status bar
/// dan keyboard ponsel ditangani di satu tempat.
///
/// Pembuka dialog bersama, pengganti [showFDialog].
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required Widget Function(
    BuildContext context,
    FDialogStyle style,
    Animation<double> animation,
  )
  builder,
  bool useRootNavigator = false,
  bool barrierDismissible = true,
  RouteSettings? routeSettings,
}) => showFDialog<T>(
  context: context,
  builder: builder,
  useRootNavigator: useRootNavigator,
  barrierDismissible: barrierDismissible,
  routeSettings: routeSettings,
);

/// Dialog bersama Lakuna, pengganti [FDialog] dengan parameter yang sama.
///
/// * Tidak masuk ke bawah status bar / poni kamera: Android 15+ selalu
///   edge-to-edge, sedangkan [FDialog] hanya memberi jarak 24 px.
/// * Keyboard ponsel: [FDialog] mengecilkan dialog ke ruang di atas
///   keyboard, sehingga isi yang tidak bisa digulir terpotong. Di sini isi
///   tetap ditata setinggi ruang tanpa keyboard lalu digulir di dalam
///   dialog; isian berfokus otomatis digulir ke tampilan. Dialog pendek
///   tetap utuh di atas keyboard.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.builder,
    this.animation,
    this.constraints = const BoxConstraints(minWidth: 280, maxWidth: 560),
  });

  final Widget Function(BuildContext context, FDialogStyle style) builder;
  final Animation<double>? animation;
  final BoxConstraints constraints;

  @override
  Widget build(BuildContext context) {
    // Keyboard disisihkan di sini tanpa animasi, bukan oleh AnimatedPadding
    // FDialog: isian berfokus digulir ke tampilan pada frame yang sama
    // dengan perubahan keyboard, jadi ukuran dialog harus sudah final.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        child: SafeArea(
          child: FDialog(
            animation: animation,
            constraints: constraints,
            builder: (context, style) =>
                _KeyboardScroll(child: builder(context, style)),
          ),
        ),
      ),
    );
  }
}

/// Isi dialog ditata setinggi ruang tanpa keyboard dan digulir bila ruang
/// di atas keyboard lebih pendek. Isi berbentuk `Column` biasa maupun
/// `Column` dengan `Flexible` sama-sama mendapat tinggi terbatas, jadi
/// keduanya tetap jalan.
///
/// Tinggi tanpa keyboard diingat saat keyboard tertutup, bukan dihitung
/// dari tinggi keyboard: di dalam menu ponsel kerangka halaman hanya
/// kehilangan `keyboard - navigasi bawah`, jadi menambah tinggi keyboard
/// penuh membuat isi terlalu tinggi.
///
/// Keyboard dibaca langsung dari jendela (di dalam menu `AppShell` dan
/// `FDialog` menghapus viewInsets dari MediaQuery) dan setiap perubahannya
/// membangun ulang widget ini, supaya tidak ada nilai basi saat keyboard
/// ditutup bertahap.
///
/// Struktur pohon selalu sama dengan atau tanpa keyboard: mengganti
/// pembungkus di sekitar isian membuat fokus isian hilang.
class _KeyboardScroll extends StatefulWidget {
  const _KeyboardScroll({required this.child});

  final Widget child;

  @override
  State<_KeyboardScroll> createState() => _KeyboardScrollState();
}

class _KeyboardScrollState extends State<_KeyboardScroll>
    with WidgetsBindingObserver {
  /// Tinggi ruang dialog terakhir saat keyboard tertutup.
  double? _restHeight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final view = View.of(context);
    final keyboard = view.viewInsets.bottom / view.devicePixelRatio;
    return LayoutBuilder(
      builder: (context, constraints) {
        final double height;
        if (!constraints.hasBoundedHeight) {
          height = double.infinity;
        } else if (keyboard <= 0) {
          height = _restHeight = constraints.maxHeight;
        } else {
          // Dibuka saat keyboard sudah tampil: perkiraan dari tinggi
          // keyboard (paling banyak sedikit lebih tinggi, tetap digulir).
          final rest = _restHeight ?? constraints.maxHeight + keyboard;
          height = rest > constraints.maxHeight ? rest : constraints.maxHeight;
        }
        return SingleChildScrollView(
          key: const ValueKey('app-dialog-scroll'),
          primary: false,
          // Tanpa keyboard tidak ada yang digulir; jangan memotong isi.
          clipBehavior: keyboard > 0 ? Clip.hardEdge : Clip.none,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: height),
            child: widget.child,
          ),
        );
      },
    );
  }
}

/// Lembar bawah/samping bersama Lakuna, pengganti [showFSheet].
///
/// Forui menggeser lembar bawah ke atas keyboard tanpa mengecilkannya,
/// jadi lembar yang tinggi naik ke bawah status bar dan bagian bawahnya
/// tertutup keyboard. Di sini tinggi lembar dibatasi ke ruang di antara
/// status bar dan keyboard; isi lembar menggulir sendiri. Jangan
/// menambah jarak keyboard sendiri di dalam [builder].
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  required FLayout side,
  double? mainAxisMaxRatio = 9 / 16,
}) {
  // Di dalam lembar, jarak status bar sudah dihapus Forui.
  final top = MediaQuery.viewPaddingOf(context).top;
  return showFSheet<T>(
    context: context,
    side: side,
    mainAxisMaxRatio: mainAxisMaxRatio,
    builder: (context) => _SheetFit(
      top: side == FLayout.btt ? top : 0,
      child: builder(context),
    ),
  );
}

class _SheetFit extends StatelessWidget {
  const _SheetFit({required this.top, required this.child});

  final double top;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final room =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom -
        top;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: room < 0 ? 0 : room),
      child: child,
    );
  }
}
