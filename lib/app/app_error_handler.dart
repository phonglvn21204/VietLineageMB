import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../shared_ui/constants/app_colors.dart';
import '../shared_ui/constants/app_sizes.dart';
import '../shared_ui/constants/app_strings.dart';

/// Installs global Flutter and platform error boundaries so unexpected runtime
/// failures never surface raw technical stack traces or blank screens to users.
void installGlobalErrorHandlers() {
  ErrorWidget.builder = buildSafeErrorWidget;
  FlutterError.onError = (FlutterErrorDetails details) {
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    if (kDebugMode) {
      // The type and the stack are enough to find it; the message may hold private data.
      debugPrintStack(
        label: 'Unhandled async error: ${error.runtimeType}',
        stackTrace: stack,
      );
    }
    return true;
  };
}

/// Safe Vietnamese fallback widget rendered whenever a subtree throws during build.
/// It shrinks to fit, so a small broken area never draws over what is around it.
Widget buildSafeErrorWidget(FlutterErrorDetails details) => Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: AppColors.paper,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.small),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 296),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(AppSizes.medium),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: AppColors.danger,
                          size: 32,
                        ),
                        SizedBox(height: AppSizes.small),
                        Text(
                          AppStrings.unexpectedScreenError,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
