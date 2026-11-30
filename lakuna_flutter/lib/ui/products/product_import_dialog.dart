import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:lakuna_data/lakuna_data.dart';
import 'package:lakuna_domain/lakuna_domain.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../data/repositories/catalog_repository.dart';
import '../../data/services/spreadsheet_exporter.dart';
import '../../data/services/table_file.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../utils/result.dart';
import '../core/format.dart';
import '../core/import_template.dart';
import '../customers/customer_import_view_model.dart' show ImportFileProblem;
import '../reports/report_labels.dart' show qtyLabel;
import 'product_form_view.dart' show productErrorMessage;
import 'product_import_view_model.dart';
import '../core/app_dialog.dart';

/// Dialog import produk (1.15, F1-07b). Hasil `true` bila ada import tersimpan.
Future<bool> showProductImport(
  BuildContext context,
  CatalogRepository repository, {
  required TableFilePicker picker,
  SpreadsheetExporter exporter = const PlatformSpreadsheetExporter(),
}) async {
  // Hasil dari callback: dialog bisa ditutup lewat latar setelah tersimpan.
  var saved = false;
  await showAppDialog<void>(
    context: context,
    builder: (context, style, animation) => AppDialog(
      animation: animation,
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 560),
      builder: (context, style) => ProductImportDialog(
        repository: repository,
        picker: picker,
        exporter: exporter,
        onSaved: () => saved = true,
      ),
    ),
  );
  return saved;
}

String productImportReasonLabel(
  AppLocalizations l10n,
  ProductImportRejectReason reason,
) => switch (reason) {
  ProductImportRejectReason.name => l10n.importReasonName,
  ProductImportRejectReason.price => l10n.productImportReasonPrice,
  ProductImportRejectReason.cost => l10n.productImportReasonCost,
  ProductImportRejectReason.stock => l10n.productImportReasonStock,
  ProductImportRejectReason.kind => l10n.productImportReasonKind,
  ProductImportRejectReason.text => l10n.importReasonText,
  ProductImportRejectReason.sample => l10n.importReasonSample,
  ProductImportRejectReason.duplicateCode => l10n.productImportReasonCode,
  ProductImportRejectReason.duplicateName => l10n.productImportReasonName,
};

/// Paling banyak baris perubahan yang ditampilkan di pratinjau (F1-07m).
const productImportPreviewLimit = 30;

/// Nomor baris ringkas: sepuluh pertama lalu "…".
String _lines(List<int> lines) =>
    lines.length <= 10 ? lines.join(', ') : '${lines.take(10).join(', ')}, …';

class ProductImportDialog extends StatefulWidget {
  const ProductImportDialog({
    super.key,
    required this.repository,
    required this.picker,
    this.onSaved,
    this.exporter = const PlatformSpreadsheetExporter(),
  });

  final CatalogRepository repository;
  final TableFilePicker picker;
  final VoidCallback? onSaved;
  final SpreadsheetExporter exporter;

  @override
  State<ProductImportDialog> createState() => _ProductImportDialogState();
}

class _ProductImportDialogState extends State<ProductImportDialog> {
  late final _vm = ProductImportViewModel(
    repository: widget.repository,
    picker: widget.picker,
    onSaved: widget.onSaved,
    exporter: widget.exporter,
  );

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _vm,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context);
      final theme = context.theme;
      final vm = _vm;
      final muted = theme.typography.body.sm.copyWith(
        color: theme.colors.mutedForeground,
      );
      final problem = switch (vm.problem) {
        ImportFileProblem.tooLarge => l10n.importTooLarge,
        ImportFileProblem.unreadable => l10n.importUnreadable,
        ImportFileProblem.missingName => l10n.productImportMissingColumns,
        ImportFileProblem.empty => l10n.productImportEmpty,
        null => null,
      };
      final done = switch (vm.run.result) {
        Ok(:final value) => value,
        _ => null,
      };
      final rejected = vm.rejected;
      final previewed = done == null ? vm.previewed : null;
      final busy = vm.run.running || vm.preview.running;
      // Selama menyimpan, dialog tidak bisa ditutup (tombol, latar, atau
      // tombol kembali): transaksi tetap berjalan dan ringkasan harus tampil.
      return PopScope(
        canPop: !busy,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              key: const ValueKey('product-import'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Text(
                  l10n.productImportTitle,
                  style: theme.typography.display.lg.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(l10n.productImportIntro, style: muted),
                ImportFileActions(
                  pick: FButton(
                    key: const ValueKey('product-import-pick'),
                    variant: .outline,
                    mainAxisSize: .min,
                    onPress: vm.pick.running || busy ? null : vm.pick.execute,
                    prefix: const Icon(TablerIcons.fileSpreadsheet),
                    child: Flexible(child: Text(l10n.importPick)),
                  ),
                  kind: ImportTemplateKind.products,
                  exporter: widget.exporter,
                  enabled: !busy,
                ),
                if (vm.fileName case final name?)
                  Text(
                    name,
                    key: const ValueKey('product-import-file'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.body.sm.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (problem != null)
                  FAlert(
                    key: const ValueKey('product-import-problem'),
                    variant: .destructive,
                    title: Text(problem),
                  ),
                if (vm.result != null && vm.problem == null) ...[
                  Text(
                    l10n.importReady(vm.rows.length),
                    key: const ValueKey('product-import-ready'),
                    style: theme.typography.body.sm.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  FSwitch(
                    key: const ValueKey('product-import-update'),
                    label: Text(l10n.productImportUpdate),
                    value: vm.updateExisting,
                    onChange: done == null && !busy
                        ? vm.setUpdateExisting
                        : null,
                  ),
                  Text(
                    vm.updateExisting
                        ? l10n.productImportUpdateNote
                        : l10n.productImportSkipNote,
                    key: const ValueKey('product-import-note'),
                    style: muted,
                  ),
                ],
                if (rejected.isNotEmpty &&
                    vm.problem != ImportFileProblem.missingName)
                  Column(
                    key: const ValueKey('product-import-rejected'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        l10n.importRejected(rejected.length),
                        style: theme.typography.body.sm.copyWith(
                          color: theme.colors.destructive,
                        ),
                      ),
                      for (final r in rejected.take(20))
                        Text(
                          l10n.importRejectLine(
                            r.line,
                            productImportReasonLabel(l10n, r.reason),
                          ),
                          style: muted,
                        ),
                      if (rejected.length > 20)
                        Text(
                          l10n.importMoreRejected(rejected.length - 20),
                          style: muted,
                        ),
                    ],
                  ),
                if (previewed != null)
                  _PreviewList(
                    summary: previewed,
                    muted: muted,
                    exporting: vm.export.running,
                    onExport: vm.canExport
                        ? () => vm.export.execute(
                            () => productImportPreviewWorkbook(l10n, previewed),
                          )
                        : null,
                  ),
                if (previewed != null &&
                    vm.export.completed &&
                    vm.exportPath != null)
                  FAlert(
                    key: const ValueKey('product-import-export-saved'),
                    title: Text(l10n.historyExportSaved(vm.exportPath!)),
                  )
                else if (previewed != null && vm.export.error)
                  FAlert(
                    key: const ValueKey('product-import-export-failed'),
                    variant: .destructive,
                    title: Text(l10n.historyExportFailed),
                  ),
                if (vm.preview.result case Error(:final error))
                  Text(
                    productErrorMessage(l10n, error),
                    key: const ValueKey('product-import-preview-error'),
                    style: theme.typography.body.sm.copyWith(
                      color: theme.colors.destructive,
                    ),
                  ),
                if (done != null)
                  FAlert(
                    key: const ValueKey('product-import-done'),
                    title: Text(
                      vm.updateExisting
                          ? l10n.productImportDoneUpdate(
                              done.created,
                              done.updated,
                              done.unchanged,
                              done.skippedLines.length,
                            )
                          : l10n.productImportDone(
                              done.created,
                              done.skippedLines.length,
                            ),
                    ),
                    subtitle: done.skippedLines.isEmpty
                        ? null
                        : Text(
                            vm.updateExisting
                                ? l10n.productImportSkippedUnclear(
                                    _lines(done.skippedLines),
                                  )
                                : l10n.productImportSkippedLines(
                                    _lines(done.skippedLines),
                                  ),
                          ),
                  ),
                if (vm.run.result case Error(:final error))
                  Text(
                    productErrorMessage(l10n, error),
                    key: const ValueKey('product-import-error'),
                    style: theme.typography.body.sm.copyWith(
                      color: theme.colors.destructive,
                    ),
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    FButton(
                      key: const ValueKey('product-import-close'),
                      variant: .outline,
                      mainAxisSize: .min,
                      onPress: busy ? null : () => Navigator.of(context).pop(),
                      child: Text(
                        done != null
                            ? l10n.importClose
                            : l10n.productImportCancel,
                      ),
                    ),
                    if (done == null && vm.needsPreview)
                      FButton(
                        key: const ValueKey('product-import-preview'),
                        mainAxisSize: .min,
                        onPress: vm.canPreview ? vm.preview.execute : null,
                        child: Flexible(child: Text(l10n.productImportPreview)),
                      )
                    else if (done == null)
                      FButton(
                        key: const ValueKey('product-import-run'),
                        mainAxisSize: .min,
                        onPress: vm.canRun ? vm.run.execute : null,
                        child: Flexible(
                          child: Text(
                            vm.updateExisting
                                ? l10n.productImportSave
                                : l10n.productImportRun(vm.rows.length),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Excel pratinjau import (F1-07u): semua perubahan (tanpa batas 30
/// baris di layar) dan baris yang dilewati, urut nomor baris berkas.
Uint8List productImportPreviewWorkbook(
  AppLocalizations l10n,
  ProductImportSummary summary,
) {
  final rows = <(int, List<Object?>)>[
    for (final c in summary.changes)
      (
        c.line,
        [
          c.line,
          c.productName,
          c.variantName,
          XlsxNumber(c.oldSell.value),
          XlsxNumber(c.newSell.value),
          if ((c.oldCost, c.newCost) case (final old?, final value?)) ...[
            XlsxNumber(old.value),
            XlsxNumber(value.value),
          ] else ...[
            null,
            null,
          ],
          if ((c.oldMinStock, c.newMinStock) case (
            final old?,
            final value?,
          )) ...[
            qtyLabel(l10n, old),
            qtyLabel(l10n, value),
            c.unit,
          ] else ...[
            null,
            null,
            null,
          ],
          l10n.productImportXlsxUpdated,
        ],
      ),
    for (final line in summary.skippedLines)
      (
        line,
        [
          line,
          for (var i = 0; i < 9; i++) null,
          l10n.productImportXlsxSkipped,
        ],
      ),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return buildXlsx(
    l10n.productImportXlsxSheet,
    [
      [
        l10n.productImportColLine,
        l10n.productImportColProduct,
        l10n.productImportColVariant,
        l10n.productImportColOldSell,
        l10n.productImportColNewSell,
        l10n.productImportColOldCost,
        l10n.productImportColNewCost,
        l10n.productImportColOldMin,
        l10n.productImportColNewMin,
        l10n.productImportColUnit,
        l10n.productImportColNote,
      ],
      for (final (_, cells) in rows) cells,
    ],
    widths: const [8, 30, 16, 16, 16, 16, 16, 18, 18, 10, 26],
  );
}

String _label(ProductPriceChange c) => c.variantName.isEmpty
    ? c.productName
    : '${c.productName} (${c.variantName})';

/// Pratinjau perubahan sebelum simpan (F1-07m).
class _PreviewList extends StatelessWidget {
  const _PreviewList({
    required this.summary,
    required this.muted,
    required this.exporting,
    required this.onExport,
  });

  final ProductImportSummary summary;
  final TextStyle muted;
  final bool exporting;

  /// `null` = tombol Unduh Excel nonaktif.
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = context.theme;
    final changes = summary.changes;
    final nothing = summary.created + summary.updated == 0;
    String money(Money m) => formatMoney(context, m);
    return FCard(
      key: const ValueKey('product-import-changes'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(
              l10n.productImportPreviewSummary(
                summary.created,
                summary.updated,
                summary.unchanged,
                summary.skippedLines.length,
              ),
              style: theme.typography.body.sm.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              nothing
                  ? l10n.productImportPreviewNone
                  : l10n.productImportPreviewNote,
              style: muted,
            ),
            for (final c in changes.take(productImportPreviewLimit))
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    // Hanya stok minimum/harga beli yang berubah: harga jual
                    // tidak ditulis "Rp X → Rp X".
                    c.oldSell == c.newSell
                        ? _label(c)
                        : '${_label(c)} · ${money(c.oldSell)} → '
                              '${money(c.newSell)}',
                    style: theme.typography.body.sm,
                  ),
                  if ((c.oldCost, c.newCost) case (final old?, final value?))
                    Text(
                      l10n.productImportPreviewCost(money(old), money(value)),
                      style: muted,
                    ),
                  if ((c.oldMinStock, c.newMinStock) case (
                    final old?,
                    final value?,
                  ))
                    Text(
                      l10n.productImportPreviewMinStock(
                        formatQty(context, old),
                        '${formatQty(context, value)} ${c.unit}'.trim(),
                      ),
                      style: muted,
                    ),
                ],
              ),
            if (changes.length > productImportPreviewLimit)
              Text(
                l10n.productImportPreviewMore(
                  changes.length - productImportPreviewLimit,
                ),
                style: muted,
              ),
            if (summary.skippedLines.isNotEmpty)
              Text(
                l10n.productImportSkippedUnclear(_lines(summary.skippedLines)),
                style: muted,
              ),
            // Daftar panjang diperiksa di Excel (F1-07u).
            if (changes.isNotEmpty || summary.skippedLines.isNotEmpty)
              FButton(
                key: const ValueKey('product-import-preview-export'),
                variant: .outline,
                size: .sm,
                mainAxisSize: .min,
                onPress: exporting ? null : onExport,
                prefix: exporting
                    ? const SizedBox.square(
                        dimension: 16,
                        child: FCircularProgress(),
                      )
                    : const Icon(TablerIcons.fileSpreadsheet),
                child: Flexible(child: Text(l10n.productImportPreviewExport)),
              ),
          ],
        ),
      ),
    );
  }
}
