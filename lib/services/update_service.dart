import 'dart:convert';

import 'package:http/http.dart' as http;

import '../app/app_info.dart';

class UpdateChecker {
  static Future<Map<String, dynamic>?> checkForUpdate() async {
    try {
      final response = await http
          .get(
            Uri.parse(AppInfo.latestReleaseApi),
            headers: const {'Accept': 'application/vnd.github+json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) return null;

      final data = json.decode(response.body) as Map<String, dynamic>;
      final latest = (data['tag_name']?.toString() ?? '')
          .replaceFirst(RegExp(r'^v'), '')
          .trim();

      if (!isNewerVersion(latest, AppInfo.version)) return null;

      return {
        'version': latest,
        'url': data['html_url'] ?? '',
        'body': data['body'] ?? '',
        'name': data['name'] ?? '',
        'published_at': data['published_at'] ?? '',
      };
    } catch (_) {
      return null;
    }
  }

  static bool isNewerVersion(String latest, String current) {
    final latestParts = _parts(latest);
    final currentParts = _parts(current);
    if (latestParts.isEmpty) return false;

    final length =
        latestParts.length > currentParts.length
            ? latestParts.length
            : currentParts.length;
    for (var i = 0; i < length; i++) {
      final a = i < latestParts.length ? latestParts[i] : 0;
      final b = i < currentParts.length ? currentParts[i] : 0;
      if (a > b) return true;
      if (a < b) return false;
    }
    return false;
  }

  static List<int> _parts(String version) {
    final cleaned = version.replaceFirst(RegExp(r'^v'), '').trim();
    if (cleaned.isEmpty) return const [];
    return cleaned
        .split(RegExp(r'[.+-]'))
        .map((part) => int.tryParse(part) ?? 0)
        .toList();
  }
}
