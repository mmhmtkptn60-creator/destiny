import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:destiny/models/answer_category.dart';
import 'package:destiny/services/analytics_service.dart';
import 'package:destiny/services/review_service.dart';
import 'package:destiny/widgets/share_card_widget.dart';

class ShareService {
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.kaptan.destiny';
  /// Renders a 1080×1080 branded share card and opens the native share sheet.
  ///
  /// Always call from a widget that provides a [BuildContext] — the context is
  /// used to inherit the app's theme so fonts render identically to the UI.
  ///
  /// Silently swallows all errors so a share failure never breaks the app.
  static Future<void> shareAnswer({
    required BuildContext context,
    required String answer,
    String? question,
    AnswerCategory? category,
  }) async {
    try {
      final controller = ScreenshotController();

      // captureFromWidget renders off-screen at 540×540 logical px × pixelRatio
      // 2.0 → 1080×1080 physical pixels in the output PNG.
      final bytes = await controller.captureFromWidget(
        // InheritedTheme.captureAll propagates the app's fonts/theme into the
        // off-screen widget tree so Nunito and colours match the live UI.
        InheritedTheme.captureAll(
          context,
          Material(
            color: Colors.transparent,
            child: ShareCardWidget(
              answer: answer,
              question: question,
              category: category,
            ),
          ),
        ),
        delay: const Duration(milliseconds: 80),
        pixelRatio: 2.0,
        targetSize: const Size(540, 540),
      );

      // Write to a temp file — no storage permissions needed on either platform.
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/destiny_reading.png');
      await file.writeAsBytes(bytes);

      // Open the native share sheet.
      final result = await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        subject: 'My Destiny Reading',
        text: 'Ask Destiny your own question: $playStoreUrl',
      );

      // Track after the sheet is dismissed (non-blocking).
      AnalyticsService().logAnswerShared(
        category: category,
        answerLength: answer.length,
      );

      if (result.status != ShareResultStatus.dismissed) {
        ReviewService.requestReviewOnce(trigger: 'share');
      }
    } catch (e) {
      debugPrint('❌ ShareService.shareAnswer failed: $e');
      // Never propagate — share is non-critical.
    }
  }
}
