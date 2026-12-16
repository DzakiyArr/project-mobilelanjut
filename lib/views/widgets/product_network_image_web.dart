import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

final Set<String> _registeredProductImageTypes = <String>{};

/// Renders a remote product image (raster or `.svg`) via HTML `<img>` on
/// Flutter Web so `/storage/...` assets display cleanly even without CORS
/// headers.
Widget buildProductNetworkImage({
  required String url,
  required bool isSvg,
  required Widget fallback,
}) {
  final viewType = 'mola-product-${url.hashCode}-${url.length}';
  if (_registeredProductImageTypes.add(viewType)) {
    ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
      final img = web.HTMLImageElement()
        ..src = url
        ..alt = ''
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'cover'
        ..style.display = 'block'
        ..style.pointerEvents = 'none';

      img.onLoad.listen((_) {
        img.style.backgroundColor = '#F3F7F0';
      });
      img.onError.listen((_) {
        img.style.display = 'none';
      });
      return img;
    });
  }

  return SizedBox.expand(
    child: Stack(
      fit: StackFit.expand,
      children: [
        fallback,
        IgnorePointer(
          child: HtmlElementView(viewType: viewType),
        ),
      ],
    ),
  );
}
