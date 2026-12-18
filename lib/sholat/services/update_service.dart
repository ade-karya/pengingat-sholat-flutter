import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/version.dart';

class AvailableUpdate {
  const AvailableUpdate({
    required this.versionName,
    required this.tagName,
    required this.releaseUrl,
    required this.notes,
    required this.publishedAt,
    required this.sizeBytes,
  });

  final String versionName;
  final String tagName;

  /// Halaman rilis resmi di GitHub — unduhan dilakukan lewat browser pengguna.
  final String releaseUrl;
  final String notes;
  final String publishedAt;
  final int sizeBytes;
}

sealed class UpdateCheck {
  const UpdateCheck();
}

class UpdateAvailable extends UpdateCheck {
  const UpdateAvailable(this.update);

  final AvailableUpdate update;
}

class UpdateUpToDate extends UpdateCheck {
  const UpdateUpToDate();
}

class UpdateFailed extends UpdateCheck {
  const UpdateFailed(this.message);

  final String message;
}

/// Informasi versi aplikasi. Nilai ini mengikuti versi konten Pengingat Sholat
/// yang diporting (pubspec proyek Flutter tetap memakai versinya sendiri).
class AppInfo {
  AppInfo._();

  static const String name = 'Pengingat Sholat';
  static const String version = '1.3.5';
  static const int versionCode = 135;
}

/// Pemeriksa rilis GitHub. Aplikasi **tidak** mengunduh dan memasang APK
/// sendiri: tombol pembaruan hanya membuka halaman rilis resmi di browser.
class Updater {
  Updater._();

  static const String repo = 'ade-karya/pengingat-sholat';
  static const String apiUrl =
      'https://api.github.com/repos/ade-karya/pengingat-sholat/releases/latest';
  static const String _userAgent = 'PengingatSholat-Updater';

  static Future<UpdateCheck> checkForUpdate({
    String currentVersion = AppInfo.version,
    http.Client? client,
  }) async {
    final httpClient = client ?? http.Client();
    try {
      final response = await httpClient.get(
        Uri.parse(apiUrl),
        headers: const <String, String>{
          'Accept': 'application/vnd.github+json',
          'X-GitHub-Api-Version': '2022-11-28',
          'User-Agent': _userAgent,
        },
      ).timeout(const Duration(seconds: 12));

      if (response.statusCode == 403 || response.statusCode == 429) {
        return const UpdateFailed(
          'Batas pemeriksaan GitHub tercapai. Coba lagi beberapa saat.',
        );
      }
      if (response.statusCode != 200) {
        return UpdateFailed(
          'GitHub membalas HTTP ${response.statusCode}. Coba lagi nanti.',
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return const UpdateFailed('Gagal memeriksa pembaruan.');
      }
      if (decoded['draft'] == true || decoded['prerelease'] == true) {
        return const UpdateUpToDate();
      }
      final tag = (decoded['tag_name'] ?? '').toString().trim();
      var remoteVersion = tag;
      if (remoteVersion.startsWith('v') || remoteVersion.startsWith('V')) {
        remoteVersion = remoteVersion.substring(1);
      }
      if (remoteVersion.isEmpty) {
        remoteVersion = (decoded['name'] ?? '').toString().trim();
        if (remoteVersion.startsWith('v') || remoteVersion.startsWith('V')) {
          remoteVersion = remoteVersion.substring(1);
        }
      }
      if (remoteVersion.isEmpty ||
          !Version.isNewer(remoteVersion, currentVersion)) {
        return const UpdateUpToDate();
      }

      // Ukuran APK hanya untuk info tampilan; APK tidak diunduh aplikasi.
      var apkSize = 0;
      final assets = decoded['assets'];
      if (assets is List) {
        for (final asset in assets) {
          if (asset is Map &&
              asset['name'].toString().toLowerCase().endsWith('.apk')) {
            apkSize = (asset['size'] as num?)?.toInt() ?? 0;
            break;
          }
        }
      }

      var releaseUrl = (decoded['html_url'] ?? '').toString().trim();
      if (releaseUrl.isEmpty && tag.isNotEmpty) {
        releaseUrl = 'https://github.com/$repo/releases/tag/$tag';
      }
      if (releaseUrl.isEmpty) {
        return const UpdateFailed('Alamat halaman rilis tidak ditemukan.');
      }
      return UpdateAvailable(
        AvailableUpdate(
          versionName: remoteVersion,
          tagName: tag,
          releaseUrl: releaseUrl,
          notes: (decoded['body'] ?? '').toString().trim(),
          publishedAt: (decoded['published_at'] ?? '').toString(),
          sizeBytes: apkSize,
        ),
      );
    } on TimeoutException {
      return const UpdateFailed(
        'Tidak dapat membuka koneksi. Periksa internet lalu coba lagi.',
      );
    } on SocketException {
      return const UpdateFailed(
        'Tidak dapat membuka koneksi. Periksa internet lalu coba lagi.',
      );
    } catch (error) {
      final message = error.toString().trim();
      return UpdateFailed(
        message.isEmpty ? 'Gagal memeriksa pembaruan.' : message,
      );
    } finally {
      if (client == null) httpClient.close();
    }
  }
}
