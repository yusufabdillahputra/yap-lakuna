import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lakuna_domain/lakuna_domain.dart';
import 'package:lakuna_flutter/routing/routes.dart';
import 'package:lakuna_flutter/ui/core/app_dialog.dart';
import 'package:lakuna_flutter/ui/customers/customer_form_dialog.dart';

import '../../testing/app_harness.dart';
import '../../testing/fake_customers_repository.dart';
import '../../testing/fake_session_repository.dart';
import '../../testing/fake_shifts_repository.dart';
import '../../testing/fake_store_repository.dart';

/// Ponsel kecil Android (edge-to-edge): 360×640 dp, status bar 32 dp.
const _phone = Size(360, 640);
const _statusBar = 32.0;
const _keyboard = 300.0;

/// Batas atas keyboard: semua isian dan tombol harus di atas garis ini.
const _keyboardTop = 640 - _keyboard;

void _statusBarOnly(WidgetTester tester) {
  tester.view.padding = const FakeViewPadding(top: _statusBar);
  tester.view.viewPadding = const FakeViewPadding(top: _statusBar);
}

/// Keyboard muncul: Android melaporkan tinggi keyboard sebagai viewInsets.
Future<void> _openKeyboard(WidgetTester tester) async {
  tester.view.viewInsets = const FakeViewPadding(bottom: _keyboard);
  await tester.pumpAndSettle();
}

Finder _input(String key) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.byType(EditableText),
);

Future<void> _focus(WidgetTester tester, String key) async {
  await tester.ensureVisible(_input(key));
  await tester.pumpAndSettle();
  await tester.showKeyboard(_input(key));
  await tester.pumpAndSettle();
}

/// Tidak ada isi yang meluap (dialog terpotong).
void _expectNoOverflow(WidgetTester tester) {
  final error = tester.takeException();
  expect(
    error,
    isNull,
    reason: error is FlutterError ? error.toStringDeep() : '$error',
  );
}

void _expectAboveKeyboard(WidgetTester tester, Finder finder) {
  final rect = tester.getRect(finder);
  expect(
    rect.bottom,
    lessThanOrEqualTo(_keyboardTop + 0.5),
    reason: '$finder tertutup keyboard ($rect)',
  );
  expect(
    rect.top,
    greaterThanOrEqualTo(_statusBar - 0.5),
    reason: '$finder tertutup status bar ($rect)',
  );
}

Future<void> _type(WidgetTester tester, SetupField field, String text) async {
  await tester.ensureVisible(_input('field-${field.name}'));
  await tester.enterText(_input('field-${field.name}'), text);
  await tester.pump();
}

Future<void> _next(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('onboarding-next')));
  await tester.pumpAndSettle();
}

/// Dialog uji di atas Beranda ponsel.
Future<void> _openDialog(
  WidgetTester tester,
  Widget Function(BuildContext context) content, {
  Size size = _phone,
  BoxConstraints constraints = const BoxConstraints(
    minWidth: 280,
    maxWidth: 420,
  ),
}) async {
  await pumpLakuna(tester, size: size);
  if (size == _phone) _statusBarOnly(tester);
  await tester.pumpAndSettle();
  final context = tester.element(find.byKey(const ValueKey('home-greeting')));
  showAppDialog<void>(
    context: context,
    builder: (context, style, animation) => AppDialog(
      animation: animation,
      constraints: constraints,
      builder: (context, style) => content(context),
    ),
  );
  await tester.pumpAndSettle();
}

Widget _field(int i) => FTextField(
  key: ValueKey('t-$i'),
  label: Text('Isian $i'),
  control: const .managed(),
);

/// Form biasa tanpa gulir (pola dialog shift/kategori).
Widget _plainForm(BuildContext context) => Padding(
  padding: const EdgeInsets.all(20),
  child: Column(
    key: const ValueKey('t-dialog'),
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      const Text('Judul'),
      for (var i = 0; i < 3; i++) _field(i),
      FButton(
        key: const ValueKey('t-save'),
        onPress: () {},
        child: const Text('Simpan'),
      ),
    ],
  ),
);

void main() {
  group('dialog bersama (AppDialog)', () {
    testWidgets(
      'form tinggi tidak terpotong: isian aktif dan Simpan terjangkau',
      (
        tester,
      ) async {
        await _openDialog(tester, _plainForm);
        await _focus(tester, 't-2');
        await _openKeyboard(tester);
        _expectNoOverflow(tester);
        _expectAboveKeyboard(tester, _input('t-2'));
        await tester.ensureVisible(find.byKey(const ValueKey('t-save')));
        await tester.pumpAndSettle();
        _expectAboveKeyboard(tester, find.byKey(const ValueKey('t-save')));
        await tester.ensureVisible(find.text('Judul'));
        await tester.pumpAndSettle();
        _expectAboveKeyboard(tester, find.text('Judul'));
      },
    );

    testWidgets('dialog daftar dengan Flexible tetap bisa dipakai', (
      tester,
    ) async {
      await _openDialog(
        tester,
        (context) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              const Text('Judul'),
              _field(0),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (var i = 0; i < 40; i++) Text('Baris $i'),
                  ],
                ),
              ),
              FButton(
                key: const ValueKey('t-save'),
                onPress: () {},
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      );
      await _focus(tester, 't-0');
      await _openKeyboard(tester);
      _expectNoOverflow(tester);
      _expectAboveKeyboard(tester, _input('t-0'));
    });

    testWidgets(
      'keyboard dibuka lalu ditutup bertahap: dialog kembali seperti semula',
      (tester) async {
        // Dialog di navigator menu (di bawah header, di atas navigasi
        // bawah); Android menggerakkan keyboard per frame.
        await _openDialog(
          tester,
          (context) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                _field(0),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (var i = 0; i < 40; i++) Text('Baris $i'),
                    ],
                  ),
                ),
                FButton(
                  key: const ValueKey('t-save'),
                  onPress: () {},
                  child: const Text('Simpan'),
                ),
              ],
            ),
          ),
        );
        final save = find.byKey(const ValueKey('t-save'));
        final before = tester.getRect(save);
        await _focus(tester, 't-0');
        for (var kb = 10.0; kb <= _keyboard; kb += 10) {
          tester.view.viewInsets = FakeViewPadding(bottom: kb);
          await tester.pump();
        }
        await tester.pumpAndSettle();
        _expectAboveKeyboard(tester, _input('t-0'));
        for (var kb = _keyboard - 10; kb >= 0; kb -= 10) {
          tester.view.viewInsets = FakeViewPadding(bottom: kb);
          await tester.pump();
        }
        await tester.pumpAndSettle();
        _expectNoOverflow(tester);
        final scroll = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byKey(const ValueKey('app-dialog-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(scroll.position.maxScrollExtent, 0);
        expect(tester.getRect(save), before);
      },
    );

    testWidgets('dialog pendek utuh di atas keyboard, di bawah status bar', (
      tester,
    ) async {
      await _openDialog(
        tester,
        (context) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            key: const ValueKey('t-dialog'),
            mainAxisSize: MainAxisSize.min,
            children: [const Text('Judul'), _field(0)],
          ),
        ),
      );
      await _focus(tester, 't-0');
      await _openKeyboard(tester);
      _expectAboveKeyboard(tester, find.byKey(const ValueKey('t-dialog')));
    });

    testWidgets('dialog setinggi layar tidak masuk ke bawah status bar', (
      tester,
    ) async {
      await _openDialog(
        tester,
        (context) => const SizedBox(key: ValueKey('t-dialog'), height: 2000),
      );
      _expectNoOverflow(tester);
      expect(
        tester.getRect(find.byKey(const ValueKey('t-dialog'))).top,
        greaterThanOrEqualTo(_statusBar),
      );
    });

    for (final size in const [Size(1280, 800), Size(820, 1180)]) {
      testWidgets(
        '${size.width.toInt()} px: posisi dan ukuran sama dengan FDialog',
        (
          tester,
        ) async {
          await _openDialog(tester, _plainForm, size: size);
          final rect = tester.getRect(find.byKey(const ValueKey('t-dialog')));
          Navigator.of(tester.element(find.byKey(const ValueKey('t-dialog'))))
              .pop();
          await tester.pumpAndSettle();
          final context = tester.element(
            find.byKey(const ValueKey('home-greeting')),
          );
          showFDialog<void>(
            context: context,
            builder: (context, style, animation) => FDialog(
              animation: animation,
              constraints: const BoxConstraints(minWidth: 280, maxWidth: 420),
              builder: (context, style) => _plainForm(context),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.getRect(find.byKey(const ValueKey('t-dialog'))), rect);
        },
      );
    }
  });

  group('dialog dan lembar nyata', () {
    testWidgets('form pelanggan: HP dan Simpan terjangkau saat keyboard', (
      tester,
    ) async {
      await pumpLakuna(tester, size: _phone);
      _statusBarOnly(tester);
      await tester.pumpAndSettle();
      final context = tester.element(
        find.byKey(const ValueKey('home-greeting')),
      );
      showCustomerForm(context, FakeCustomersRepository());
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(CustomerFormDialog),
        matching: find.byType(EditableText),
      );
      final last = fields.last;
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      await tester.showKeyboard(last);
      await _openKeyboard(tester);
      _expectNoOverflow(tester);
      _expectAboveKeyboard(tester, last);
    });

    testWidgets('dialog shift: jam selesai terjangkau saat keyboard', (
      tester,
    ) async {
      await pumpLakuna(
        tester,
        size: _phone,
        initialLocation: Routes.master,
        shifts: FakeShiftsRepository(),
      );
      _statusBarOnly(tester);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('master-pill-shifts')),
      );
      await tester.tap(find.byKey(const ValueKey('master-pill-shifts')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('shifts-new')));
      await tester.pumpAndSettle();
      await _openKeyboard(tester);
      _expectNoOverflow(tester);
      await _focus(tester, 'shift-end');
      _expectAboveKeyboard(tester, _input('shift-end'));
      await tester.ensureVisible(find.byKey(const ValueKey('shift-save')));
      await tester.pumpAndSettle();
      _expectAboveKeyboard(tester, find.byKey(const ValueKey('shift-save')));
    });

    testWidgets('lembar kategori ponsel: nama dan Simpan di atas keyboard', (
      tester,
    ) async {
      await pumpLakuna(tester, size: _phone, initialLocation: Routes.master);
      _statusBarOnly(tester);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('master-pill-categories')),
      );
      await tester.tap(find.byKey(const ValueKey('master-pill-categories')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('master-category-new')),
      );
      await tester.tap(find.byKey(const ValueKey('master-category-new')));
      await tester.pumpAndSettle();
      await _focus(tester, 'master-category-name-1');
      await _openKeyboard(tester);
      _expectNoOverflow(tester);
      _expectAboveKeyboard(tester, _input('master-category-name-1'));
      await tester.ensureVisible(
        find.byKey(const ValueKey('master-category-save')),
      );
      await tester.pumpAndSettle();
      _expectAboveKeyboard(
        tester,
        find.byKey(const ValueKey('master-category-save')),
      );
    });
  });

  group('layar penuh di luar menu', () {
    testWidgets('setup: kolom PIN dan tombol Lanjut tetap di atas keyboard', (
      tester,
    ) async {
      await pumpLakuna(tester, size: _phone, store: FakeStoreRepository());
      _statusBarOnly(tester);
      await tester.pumpAndSettle();
      await _next(tester);
      await tester.tap(find.byKey(const ValueKey('business-retail')));
      await _type(tester, SetupField.businessName, 'Warung Contoh');
      await _type(tester, SetupField.outletName, 'Cabang Pusat');
      await _type(tester, SetupField.outletCode, 'PST');
      await _next(tester);
      expect(find.text('Langkah 3 dari 4'), findsOneWidget);

      await _focus(tester, 'field-pin');
      await _openKeyboard(tester);

      _expectAboveKeyboard(tester, _input('field-pin'));
      _expectAboveKeyboard(
        tester,
        find.byKey(const ValueKey('onboarding-next')),
      );

      // Kolom terakhir juga bisa dicapai dengan menggulir.
      await _focus(tester, 'field-pinConfirm');
      _expectAboveKeyboard(tester, _input('field-pinConfirm'));
    });

    testWidgets('login pemilik: kata sandi tetap di atas keyboard', (
      tester,
    ) async {
      await pumpLakuna(
        tester,
        size: _phone,
        session: FakeSessionRepository(staff: [sampleStaff(name: 'Yusuf')]),
      );
      _statusBarOnly(tester);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('login-owner-link')),
      );
      await tester.tap(find.byKey(const ValueKey('login-owner-link')));
      await tester.pumpAndSettle();

      await _focus(tester, 'login-password');
      await _openKeyboard(tester);
      _expectAboveKeyboard(tester, _input('login-password'));
      await tester.ensureVisible(find.byKey(const ValueKey('login-submit')));
      await tester.pumpAndSettle();
      _expectAboveKeyboard(tester, find.byKey(const ValueKey('login-submit')));
    });
  });
}
