import 'package:flutter/material.dart';
import 'package:stacked_services/stacked_services.dart';

/// Drop-in replacement for Stacked's [SnackbarService] with the same API.
///
/// The stock implementation forwards to GetX (`Get.snackbar`), which crashes
/// with "No Overlay widget found" in this app because the root widget is a
/// plain `MaterialApp` (Stacked navigator), not a `GetMaterialApp`. This
/// override shows a standard Material [SnackBar] via `ScaffoldMessenger`
/// using the Stacked navigator key instead.
///
/// Registered for the [SnackbarService] type in `main.dart` after
/// `setupLocator()`. When the locator is next regenerated with
/// build_runner, re-check that registration still resolves to this class.
class AppSnackbarService extends SnackbarService {
  @override
  void showSnackbar({
    String title = '',
    required String message,
    Function(dynamic)? onTap,
    Duration? duration,
    String? mainButtonTitle,
    void Function()? onMainButtonTapped,
  }) {
    final context = StackedService.navigatorKey?.currentContext;
    if (context == null || !context.mounted) return;

    final text = [title, message].where((s) => s.isNotEmpty).join('\n');
    if (text.isEmpty) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        duration: duration ?? const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
