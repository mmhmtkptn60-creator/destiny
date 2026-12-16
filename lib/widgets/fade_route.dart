import 'package:flutter/material.dart';

/// Cross-fades to the next screen. Used from the loading sparkles to the
/// answer, where a sliding page would break the mood.
class FadeRoute<T> extends PageRouteBuilder<T> {
  FadeRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (context, _, __) => builder(context),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        );
}
