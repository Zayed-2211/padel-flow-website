import 'package:flutter/material.dart';
import '../app_theme.dart';

/// Reusable loading dialog with consistent styling
/// 
/// Usage:
/// ```dart
/// // Show loading
/// LoadingDialog.show(context, message: 'Creating tournament...');
/// 
/// // Hide loading
/// LoadingDialog.hide(context);
/// ```
class LoadingDialog extends StatelessWidget {
  final String message;

  const LoadingDialog({
    super.key,
    this.message = 'Loading...',
  });

  /// Show the loading dialog
  static void show(BuildContext context, {String message = 'Loading...'}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => LoadingDialog(message: message),
    );
  }

  /// Hide the loading dialog
  static void hide(BuildContext context) {
    if (Navigator.canPop(context)) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Center(
        child: Card(
          color: AppTheme.surfaceDark,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingLarge),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(
                  color: AppTheme.primaryTeal,
                  strokeWidth: 3,
                ),
                const SizedBox(height: AppTheme.spacingMedium),
                Text(
                  message,
                  style: AppTheme.bodyText,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
