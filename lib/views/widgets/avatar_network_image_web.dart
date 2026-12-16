import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

final Set<String> _registeredViewTypes = <String>{};

/// Renders a remote avatar via HTML `<img>` on Flutter Web so images on
/// `/storage/...` display cleanly even without CORS headers.
Widget buildAvatarNetworkImage({
  required String url,
  required double size,
  required Widget fallback,
}) {
  final viewType = 'mola-avatar-${url.hashCode}-${url.length}';
  if (_registeredViewTypes.add(viewType)) {
    ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
      final img = web.HTMLImageElement()
        ..src = url
        ..alt = ''
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'cover'
        ..style.borderRadius = '50%'
        ..style.display = 'block'
        ..style.pointerEvents = 'none';

      img.onError.listen((_) {
        img.style.display = 'none';
      });
      return img;
    });
  }

  return SizedBox(
    width: size,
    height: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        fallback,
        IgnorePointer(
          child: HtmlElementView(viewType: viewType),
        ),
      ],
    ),
  );
}
