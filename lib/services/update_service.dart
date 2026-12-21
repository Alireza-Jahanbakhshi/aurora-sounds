import 'dart:convert';

import 'package:http/http.dart' as http;

import '../app/app_info.dart';

class UpdateCheckException implements Exception {
  UpdateCheckException(this.message);

  final String message;

  @override
  String toString() => message;
}

class UpdateChecker {
  static Future<Map<String, dynamic>?> checkForUpdate({
    String? currentVersion,
  }) async {
    final current = currentVersion ?? AppInfo.version;
    try {
      final response = await http
          .get(
            Uri.parse(AppInfo.latestReleaseApi),
            headers: {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'AuroraSounds/$current',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 404) {
        throw UpdateCheckException(
          'The release feed was not found. Check that the GitHub repository is available.',
        );
      }
      if (response.statusCode == 403) {
        throw UpdateCheckException(
          'GitHub rate limit reached. Please try again later.',
        );
      }
      if (response.statusCode != 200) {
        throw UpdateCheckException(
          'GitHub returned error ${response.statusCode}.',
        );
      }

      final data = json.decode(response.body) as Map<String, dynamic>;
      final latest = (data['tag_name']?.toString() ?? '')
          .replaceFirst(RegExp(r'^v'), '')
          .trim();
      if (latest.isEmpty) {
        throw UpdateCheckException('The latest release has no version tag.');
      }

      if (!isNewerVersion(latest, current)) return null;

      String? downloadUrl;
      final assets = data['assets'];
      if (assets is List) {
        for (final asset in assets) {
          if (asset is Map) {
            final name = asset['name']?.toString().toLowerCase() ?? '';
            if (name.endsWith('.exe')) {
              downloadUrl = asset['browser_download_url']?.toString();
              break;
            }
          }
        }
      }

      return {
        'version': latest,
        'url': data['html_url'] ?? AppInfo.releasesUrl,
        'download_url': downloadUrl,
        'body': data['body'] ?? '',
        'name': data['name'] ?? '',
        'published_at': data['published_at'] ?? '',
      };
    } on UpdateCheckException {
      rethrow;
    } catch (_) {
      throw UpdateCheckException(
        'Could not reach GitHub. Check your internet connection and try again.',
      );
    }
  }

  static bool isNewerVersion(String latest, String current) {
    final latestParts = _parts(latest);
    final currentParts = _parts(current);
    if (latestParts.isEmpty) return false;

    final length = latestParts.length > currentParts.length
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
