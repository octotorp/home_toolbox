import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Універсальний віджет відображення зображень з мережі (через [CachedNetworkImage])
/// або з локального DataURL / байтів памʼяті.
class RemoteImageBox extends StatelessWidget {
  final String? imageUrl;
  final Uint8List? memoryBytes;
  final Widget fallback;
  final BoxFit fit;
  final double? width;
  final double? height;

  const RemoteImageBox({
    super.key,
    this.imageUrl,
    this.memoryBytes,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    if (memoryBytes != null) {
      return Image.memory(
        memoryBytes!,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => fallback,
      );
    }

    final url = imageUrl?.trim();
    if (url == null || url.isEmpty) {
      return fallback;
    }

    if (url.startsWith('data:image/')) {
      final commaIdx = url.indexOf(',');
      if (commaIdx != -1) {
        try {
          final bytes = base64Decode(url.substring(commaIdx + 1));
          return Image.memory(
            bytes,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, __, ___) => fallback,
          );
        } catch (_) {
          return fallback;
        }
      }
      return fallback;
    }

    if (url.startsWith('http://') || url.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: url,
        width: width,
        height: height,
        fit: fit,
        placeholder: (_, __) => const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        errorWidget: (_, __, ___) => fallback,
      );
    }

    return fallback;
  }
}
