import 'package:material_ui/material_ui.dart';

/// Standard [Image.network] implementation for mobile and desktop platforms.
Widget buildAvatarNetworkImage({
  required String url,
  required double size,
  required Widget fallback,
}) {
  return Image.network(
    url,
    fit: BoxFit.cover,
    width: size,
    height: size,
    errorBuilder: (_, _, _) => fallback,
  );
}
