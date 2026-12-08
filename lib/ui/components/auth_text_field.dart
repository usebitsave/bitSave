import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../common/app_theme.dart';

/// Shared text field for the login / registration flow.
///
/// Presentation only: the caller owns the [controller], validation and
/// obscure-state (via [onToggleObscure], which toggles the visibility eye icon).
/// Adapts automatically to Light and Dark themes via [BitSaveThemeContext].
class AuthTextField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<String>? autofillHints;
  final bool obscureText;
  final VoidCallback? onToggleObscure;
  final String? Function(String?)? validator;

  const AuthTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.obscureText = false,
    this.onToggleObscure,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    final fillColor =
        bs.isDark ? Colors.white.withValues(alpha: 0.06) : bs.surface;
    final borderColor =
        bs.isDark ? Colors.white.withValues(alpha: 0.12) : bs.border;
    final labelColor =
        bs.isDark ? Colors.white.withValues(alpha: 0.80) : bs.textSecondary;
    final hintColor =
        bs.isDark ? Colors.white.withValues(alpha: 0.38) : bs.textMuted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.redHatDisplay(
            color: labelColor,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          obscureText: obscureText,
          cursorColor: accent,
          style: GoogleFonts.redHatDisplay(
            color: bs.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w400,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: fillColor,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            hintText: hint,
            hintStyle: GoogleFonts.redHatDisplay(
              color: hintColor,
              fontSize: 15,
              fontWeight: FontWeight.w400,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: accent, width: 1.4),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: AppColors.error.withValues(alpha: 0.75),
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.error, width: 1.4),
            ),
            errorStyle: GoogleFonts.redHatDisplay(fontSize: 12),
            suffixIcon: onToggleObscure == null
                ? null
                : IconButton(
                    onPressed: onToggleObscure,
                    tooltip: obscureText ? 'Show password' : 'Hide password',
                    icon: Icon(
                      obscureText
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      size: 20,
                      color: obscureText ? bs.textMuted : accent,
                    ),
                  ),
          ),
          validator: validator,
        ),
      ],
    );
  }
}
