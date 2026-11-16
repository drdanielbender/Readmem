import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Buchcover im Format 2:3 mit weichem Schatten. Ohne Bild (oder wenn es nicht
/// lädt) erscheint ein farbiger Einband mit dem Titel.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.title,
    this.authors = '',
    this.coverUrl,
    this.radius = 8,
    this.elevated = true,
  });

  final String title;
  final String authors;

  /// http(s)-Adresse oder lokaler Dateipfad.
  final String? coverUrl;
  final double radius;
  final bool elevated;

  static const _clothColors = [
    Color(0xFF3D5A80),
    Color(0xFF7A4B5E),
    Color(0xFF4A6B3A),
    Color(0xFF9A5B2A),
    Color(0xFF4F5D95),
    Color(0xFF2F6F6F),
    Color(0xFF8C4343),
    Color(0xFF5E5184),
  ];

  @override
  Widget build(BuildContext context) {
    final url = coverUrl;
    final Widget image;
    if (url == null || url.isEmpty) {
      image = _placeholder();
    } else if (url.startsWith('http')) {
      image = CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 150),
        placeholder: (_, _) => ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerHigh),
        errorWidget: (_, _, _) => _placeholder(),
      );
    } else {
      image = Image.file(File(url), fit: BoxFit.cover, errorBuilder: (_, _, _) => _placeholder());
    }

    return AspectRatio(
      aspectRatio: 2 / 3,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: elevated
              ? const [
                  BoxShadow(color: Color(0x40000000), blurRadius: 14, offset: Offset(0, 6)),
                  BoxShadow(color: Color(0x1F000000), blurRadius: 3, offset: Offset(0, 1)),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: image,
        ),
      ),
    );
  }

  Widget _placeholder() {
    // Farbe fest aus dem Titel ableiten, damit ein Buch immer gleich aussieht.
    final seed = title.codeUnits.fold<int>(0, (sum, unit) => (sum * 31 + unit) & 0x7fffffff);
    final color = _clothColors[seed % _clothColors.length];
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 90;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color, Color.lerp(color, Colors.black, 0.35)!],
            ),
          ),
          child: Padding(
            padding: EdgeInsets.all(compact ? 6 : 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: compact ? 3 : 5,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Georgia',
                      fontFamilyFallback: const ['serif'],
                      fontWeight: FontWeight.w600,
                      fontSize: compact ? 9 : 15,
                      height: 1.2,
                    ),
                  ),
                ),
                if (!compact && authors.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    authors,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
