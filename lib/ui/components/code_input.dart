import 'package:flutter/material.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

import '../common/app_theme.dart';

class CodeInputWidget extends StatelessWidget {
  final TextEditingController codeController;
  final Function(String) onCompleted;

  /// Number of boxes. Defaults to 4 (transaction PIN).
  final int length;

  const CodeInputWidget({
    super.key,
    required this.codeController,
    required this.onCompleted,
    this.length = 4,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return PinCodeTextField(
      appContext: context,
      length: length,
      obscureText: false,
      animationType: AnimationType.fade,
      textStyle: AppTextStyles.heading2(color: bs.textPrimary),
      keyboardType: TextInputType.number,
      pinTheme: PinTheme(
        shape: PinCodeFieldShape.box,
        borderRadius: BorderRadius.circular(12),
        fieldHeight: 54,
        fieldWidth: 48,
        activeFillColor: bs.surfaceElevated,
        inactiveFillColor: bs.surface,
        selectedFillColor: bs.surfaceElevated,
        activeColor: accent.withValues(alpha: 0.6),
        selectedColor: accent,
        inactiveColor: bs.border,
      ),
      animationDuration: const Duration(milliseconds: 300),
      backgroundColor: Colors.transparent,
      enableActiveFill: true,
      controller: codeController,
      onCompleted: onCompleted,
      onChanged: (value) {},
      beforeTextPaste: (text) => true,
    );
  }
}
