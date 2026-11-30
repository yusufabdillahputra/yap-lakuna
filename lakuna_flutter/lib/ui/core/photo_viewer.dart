import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import 'app_dialog.dart';

/// Foto (nota, faktur) layar penuh yang bisa diperbesar. Kunci widget:
/// `<keyPrefix>-full` dan `<keyPrefix>-full-close`. [title] (mis. *Foto 2
/// dari 3*) tampil di atas foto.
Future<void> showPhotoViewer(
  BuildContext context, {
  required Uint8List bytes,
  required String keyPrefix,
  required String closeLabel,
  String? title,
}) => showAppDialog<void>(
  context: context,
  builder: (context, style, animation) => AppDialog(
    animation: animation,
    constraints: const BoxConstraints(minWidth: 280, maxWidth: 900),
    builder: (context, style) => Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        key: ValueKey('$keyPrefix-full'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (title != null)
            Text(
              title,
              key: ValueKey('$keyPrefix-full-title'),
              style: context.theme.typography.body.sm.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          Flexible(
            child: InteractiveViewer(
              maxScale: 5,
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FButton(
              key: ValueKey('$keyPrefix-full-close'),
              mainAxisSize: .min,
              onPress: () => Navigator.of(context).pop(),
              child: Text(closeLabel),
            ),
          ),
        ],
      ),
    ),
  ),
);
