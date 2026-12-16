import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the user's mail app with a pre-filled support e-mail.
class SupportService {
  static const String email = 'destinyapp@gmail.com';
  static const String _subject = 'Destiny Support';

  static Future<void> contactSupport(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final body = await _body();

    // Encoded by hand: mailto needs %20 for spaces, not '+'.
    final uri = Uri.parse(
      'mailto:$email'
      '?subject=${Uri.encodeComponent(_subject)}'
      '&body=${Uri.encodeComponent(body)}',
    );

    bool opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('⚠️ mailto launch failed: $e');
    }
    if (opened) return;

    // No mail app: copy the address instead.
    await Clipboard.setData(const ClipboardData(text: email));
    messenger.showSnackBar(
      const SnackBar(
        content: Text('No email app found. $email was copied to your clipboard.'),
      ),
    );
  }

  static Future<String> _body() async {
    String version = 'unknown';
    String device = 'unknown';
    try {
      final info = await PackageInfo.fromPlatform();
      version = '${info.version} (${info.buildNumber})';
    } catch (_) {}
    try {
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await deviceInfo.androidInfo;
        device = '${a.manufacturer} ${a.model}, Android ${a.version.release}';
      } else if (Platform.isIOS) {
        final i = await deviceInfo.iosInfo;
        device = '${i.utsname.machine}, iOS ${i.systemVersion}';
      }
    } catch (_) {}

    return '\n\n\n---\nApp version: $version\nDevice: $device';
  }
}
