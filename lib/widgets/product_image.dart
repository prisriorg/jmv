import 'package:flutter/material.dart';

/// Renders either a live Cloudflare R2 URL or a bundled local asset image.
Widget productImage(
  String path, {
  Key? key,
  BoxFit fit = BoxFit.cover,
  double? width,
  double? height,
  Alignment alignment = Alignment.center,
  bool gaplessPlayback = false,
}) {
  if (path.startsWith('http://') || path.startsWith('https://')) {
    return Image.network(
      path,
      key: key,
      fit: fit,
      width: width,
      height: height,
      alignment: alignment,
      gaplessPlayback: gaplessPlayback,
      errorBuilder: (_, _, _) => Container(
        width: width,
        height: height,
        color: const Color(0xFFF5E6D8),
        alignment: Alignment.center,
        child: const Icon(Icons.image_not_supported_outlined, size: 22),
      ),
    );
  }
  return Image.asset(
    path,
    key: key,
    fit: fit,
    width: width,
    height: height,
    alignment: alignment,
    gaplessPlayback: gaplessPlayback,
  );
}
