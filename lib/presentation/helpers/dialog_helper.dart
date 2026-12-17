import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../features/mobile/common.dart';

class DialogHelper {
  static String _sanitizeMessage(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'အချက်အလက် ရယူရာတွင် အမှားအယွင်း ဖြစ်ပွားပါသည်။ ထပ်မံ ကြိုးစားပေးပါ။';
    }
    // Never leak multi-line technical stack traces or SQL/connector exceptions.
    if (trimmed.contains('Exception') ||
        trimmed.contains('MySql') ||
        trimmed.contains('StackTrace') ||
        trimmed.contains('\n   at ')) {
      return friendlyError(Exception(trimmed));
    }
    return trimmed;
  }

  /// Show error dialog
  static void showErrorDialog({
    String title = 'Error',
    String description = 'Something went wrong',
  }) {
    Get.dialog(
      AlertDialog(
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () {
              if (Get.isDialogOpen ?? false) Get.back();
            },
            child: const Text('OK'),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  /// Show loading dialog
  static void showLoading([String message = 'Loading...']) {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(message, style: const TextStyle(fontSize: 16)),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

  /// Hide loading dialog
  static void hideLoading() {
    if (Get.isDialogOpen ?? false) {
      Get.back();
    }
  }

  /// Show confirmation / prompt dialog
  static void showPromptDialog({
    required String title,
    required String description,
    required VoidCallback onConfirm,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    bool destructive = false,
  }) {
    final scheme = Get.theme.colorScheme;
    Get.dialog(
      AlertDialog(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(description),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(
            onPressed: () {
              Get.key.currentState?.pop();
            },
            child: Text(
              cancelText,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Get.key.currentState?.pop();
              onConfirm();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: destructive ? scheme.error : scheme.primary,
              foregroundColor: destructive ? scheme.onError : scheme.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(confirmText),
          ),
        ],
      ),
    );
  }

  /// Show success snackbar
  static void showSuccessSnackbar({
    required String title,
    required String message,
  }) {
    if (Get.testMode && Get.overlayContext == null) return;
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF15803D),
      colorText: Colors.white,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      borderRadius: 12,
      icon: const Icon(Icons.check_circle_outline, color: Colors.white),
      messageText: Text(
        message,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white),
      ),
      duration: const Duration(seconds: 3),
    );
  }

  /// Show error snackbar
  static void showErrorSnackbar({
    required String title,
    required String message,
  }) {
    if (Get.testMode && Get.overlayContext == null) return;
    final safeMessage = _sanitizeMessage(message);
    Get.snackbar(
      title,
      safeMessage,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFFA8123C),
      colorText: Colors.white,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      borderRadius: 12,
      icon: const Icon(Icons.error_outline, color: Colors.white),
      messageText: Text(
        safeMessage,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white),
      ),
      duration: const Duration(seconds: 4),
    );
  }
}
