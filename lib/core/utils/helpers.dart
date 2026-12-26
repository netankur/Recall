import 'package:flutter/material.dart';

class IconUtils {
  static const List<IconData> folderIcons = [
    Icons.folder_rounded,
    Icons.work_outline_rounded,
    Icons.person_outline_rounded,
    Icons.lightbulb_outline_rounded,
    Icons.bookmark_border_rounded,
    Icons.school_outlined,
    Icons.favorite_border_rounded,
    Icons.flight_takeoff_rounded,
    Icons.shopping_bag_outlined,
    Icons.fitness_center_rounded,
    Icons.code_rounded,
    Icons.music_note_rounded,
  ];

  static IconData fromCodePoint(int codePoint) {
    for (final icon in folderIcons) {
      if (icon.codePoint == codePoint) return icon;
    }
    return Icons.folder_rounded;
  }
}

class UrlUtils {
  static bool isValidUrl(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return false;
    final withScheme =
        trimmed.startsWith('http://') || trimmed.startsWith('https://')
            ? trimmed
            : 'https://$trimmed';
    final uri = Uri.tryParse(withScheme);
    return uri != null &&
        uri.hasAuthority &&
        uri.host.contains('.') &&
        uri.host.length > 3;
  }

  static String normalizeUrl(String input) {
    final trimmed = input.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return 'https://$trimmed';
  }
}
