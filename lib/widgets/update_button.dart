import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../l10n/l10n.dart';
import '../utils/app_logger.dart';

const _latestRelease =
    'https://api.github.com/repos/gblanchard77-beep/MeshAmigo/releases/latest';

/// Release "build-N" is installed with build number 1000 + N.
const _buildOffset = 1000;

/// Checks GitHub for a newer MeshAmigo, downloads it and opens Android's
/// installer. Settings and messages are kept.
class UpdateButton extends StatefulWidget {
  const UpdateButton({super.key});

  @override
  State<UpdateButton> createState() => _UpdateButtonState();
}

class _UpdateButtonState extends State<UpdateButton> {
  /// Download link of a newer build, when there is one.
  static String? _url;
  static bool _checked = false;
  bool _busy = false;
  double? _progress;

  @override
  void initState() {
    super.initState();
    if (!_checked) _check(quiet: true);
  }

  Future<void> _check({required bool quiet}) async {
    _checked = true;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final l10n = context.mounted && !quiet ? context.l10n : null;
    try {
      final response = await http
          .get(Uri.parse(_latestRelease))
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw HttpException('update check');
      final release = jsonDecode(response.body) as Map<String, dynamic>;
      final number = int.parse(
        (release['tag_name'] as String).replaceFirst('build-', ''),
      );
      final installed = int.parse((await PackageInfo.fromPlatform()).buildNumber);
      final assets = release['assets'] as List<dynamic>;
      _url = number + _buildOffset > installed && assets.isNotEmpty
          ? (assets.first as Map<String, dynamic>)['browser_download_url']
                as String
          : null;
      if (mounted) setState(() {});
      if (_url == null && l10n != null) {
        messenger?.showSnackBar(SnackBar(content: Text(l10n.quick_upToDate)));
      }
    } catch (e) {
      appLogger.warn('Update check failed: $e');
      if (l10n != null) {
        messenger?.showSnackBar(
          SnackBar(content: Text(l10n.quick_updateFailed)),
        );
      }
    }
  }

  Future<void> _install() async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.quick_updateFailed;
    setState(() => _busy = true);
    final client = http.Client();
    try {
      final response = await client.send(http.Request('GET', Uri.parse(_url!)));
      if (response.statusCode != 200) throw HttpException('download');
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/MeshAmigo.apk');
      final sink = file.openWrite();
      final total = response.contentLength;
      var received = 0;
      var shown = 0;
      try {
        await for (final chunk in response.stream) {
          sink.add(chunk);
          received += chunk.length;
          if (total == null || total == 0) continue;
          final percent = received * 100 ~/ total;
          if (percent != shown && mounted) {
            shown = percent;
            setState(() => _progress = percent / 100);
          }
        }
      } finally {
        await sink.close();
      }
      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done) throw HttpException(result.message);
    } catch (e) {
      appLogger.warn('Update failed: $e');
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      client.close();
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (_busy) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: LinearProgressIndicator(value: _progress),
      );
    }
    if (_url == null) {
      return TextButton.icon(
        onPressed: () => _check(quiet: false),
        icon: const Icon(Icons.refresh),
        label: Text(l10n.quick_checkUpdate),
      );
    }
    return FilledButton.icon(
      onPressed: _install,
      icon: const Icon(Icons.system_update),
      label: Text(l10n.quick_update),
    );
  }
}
