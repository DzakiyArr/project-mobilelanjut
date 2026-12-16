import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../main.dart';

/// Renders a remote product image on mobile and desktop platforms, supporting
/// both raster images (`jpg`, `png`, `webp`) and vector `.svg` assets.
Widget buildProductNetworkImage({
  required String url,
  required bool isSvg,
  required Widget fallback,
}) {
  if (isSvg) {
    return Container(
      color: AppPalette.canvas,
      child: SvgPicture.network(
        url,
        fit: BoxFit.cover,
        placeholderBuilder: (_) => Container(
          color: AppPalette.canvas,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppPalette.inkMuted,
            ),
          ),
        ),
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }

  return Container(
    color: AppPalette.canvas,
    child: Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          color: AppPalette.canvas,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppPalette.inkMuted,
            ),
          ),
        );
      },
    ),
  );
}
