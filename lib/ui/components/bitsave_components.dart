import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../common/app_theme.dart';

/// Standard BitSave App Header for secondary screens.
class BitSaveAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final VoidCallback? onBack;
  final bool showBack;

  const BitSaveAppBar({
    super.key,
    required this.title,
    this.actions,
    this.onBack,
    this.showBack = true,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return AppBar(
      backgroundColor: bs.background,
      elevation: 0,
      centerTitle: true,
      automaticallyImplyLeading: false,
      leading: showBack && Navigator.of(context).canPop()
          ? IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded,
                  color: bs.textPrimary, size: 20),
              tooltip: 'Back',
              onPressed: onBack ?? () => Navigator.of(context).pop(),
            )
          : null,
      title: Text(title, style: AppTextStyles.heading3(color: bs.textPrimary)),
      actions: actions,
    );
  }
}

/// Primary CTA button with minimum 48dp height and built-in loading state.
class BitSavePrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final Color? backgroundColor;

  const BitSavePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final enabled = onPressed != null && !isLoading;
    final bg = backgroundColor ??
        (bs.isDark ? AppColors.primaryLight : AppColors.primary);
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          disabledBackgroundColor: bg.withValues(alpha: 0.35),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: Colors.white),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.heading3(color: Colors.white)
                          .copyWith(fontSize: 15),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Secondary outlined button with minimum 48dp height.
class BitSaveSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? borderColor;
  final Color? textColor;

  const BitSaveSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.borderColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final fg = textColor ?? bs.textPrimary;
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: borderColor ?? bs.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: AppSpacing.sm),
            ],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium(color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Consistent dark-surface text input.
class BitSaveInputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final bool readOnly;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;

  const BitSaveInputField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.readOnly = false,
    this.maxLines = 1,
    this.onChanged,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption(color: bs.textSecondary)),
        const SizedBox(height: AppSpacing.xs + 2),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          obscureText: obscureText,
          readOnly: readOnly,
          maxLines: maxLines,
          onChanged: onChanged,
          onTap: onTap,
          style: AppTextStyles.body(color: bs.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.body(color: bs.textMuted),
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: bs.surfaceElevated,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.base,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: bs.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: bs.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: bs.isDark ? AppColors.primaryLight : AppColors.primary,
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.error),
            ),
          ),
        ),
      ],
    );
  }
}

/// Password input with built-in visibility toggle.
class BitSavePasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  const BitSavePasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.validator,
    this.onChanged,
  });

  @override
  State<BitSavePasswordField> createState() => _BitSavePasswordFieldState();
}

class _BitSavePasswordFieldState extends State<BitSavePasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return BitSaveInputField(
      controller: widget.controller,
      label: widget.label,
      hint: widget.hint ?? 'Enter password',
      obscureText: _obscure,
      validator: widget.validator,
      onChanged: widget.onChanged,
      suffixIcon: IconButton(
        icon: Icon(
          _obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
          color: bs.textMuted,
          size: 20,
        ),
        tooltip: _obscure ? 'Show password' : 'Hide password',
        onPressed: () => setState(() => _obscure = !_obscure),
      ),
    );
  }
}

/// Transaction status badge supporting all v1.0 states.
class BitSaveStatusBadge extends StatelessWidget {
  final String status;

  const BitSaveStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim().toLowerCase();
    Color color;
    String label;
    IconData icon;

    switch (normalized) {
      case 'completed':
      case 'settled':
      case 'confirmed':
        color = AppColors.success;
        label = 'Completed';
        icon = Icons.check_circle_rounded;
        break;
      case 'created':
        color = AppColors.info;
        label = 'Created';
        icon = Icons.fiber_new_rounded;
        break;
      case 'pending':
      case 'awaiting_payment':
      case 'payment_received':
      case 'buying_bitcoin':
      case 'delivering_bitcoin':
      case 'bitcoin_pending':
      case 'conversion_pending':
      case 'payout_pending':
        color = AppColors.warning;
        label = _formatPendingLabel(normalized);
        icon = Icons.schedule_rounded;
        break;
      case 'expired':
        color = Colors.orangeAccent;
        label = 'Expired';
        icon = Icons.timer_off_rounded;
        break;
      case 'cancelled':
      case 'canceled':
        color = Colors.grey;
        label = 'Cancelled';
        icon = Icons.cancel_rounded;
        break;
      case 'refund_pending':
        color = AppColors.warning;
        label = 'Refund Pending';
        icon = Icons.replay_rounded;
        break;
      case 'refunded':
        color = AppColors.info;
        label = 'Refunded';
        icon = Icons.assignment_return_rounded;
        break;
      case 'failed':
        color = AppColors.error;
        label = 'Failed';
        icon = Icons.error_rounded;
        break;
      default:
        color = context.bsTheme.textMuted;
        label = status.isEmpty ? 'Unknown' : status;
        icon = Icons.info_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.label(color: color).copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }

  String _formatPendingLabel(String s) {
    switch (s) {
      case 'awaiting_payment':
        return 'Awaiting Payment';
      case 'payment_received':
        return 'Payment Received';
      case 'buying_bitcoin':
        return 'Buying Bitcoin';
      case 'delivering_bitcoin':
        return 'Delivering Bitcoin';
      case 'conversion_pending':
        return 'Converting';
      case 'payout_pending':
        return 'Payout Pending';
      default:
        return 'Pending';
    }
  }
}

/// Reusable card container matching BitSave dark aesthetic.
class BitSaveCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final Border? border;
  final VoidCallback? onTap;

  const BitSaveCard({
    super.key,
    required this.child,
    this.padding,
    this.color,
    this.border,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final box = Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(AppSpacing.base),
      decoration: BoxDecoration(
        color: color ?? bs.surface,
        borderRadius: BorderRadius.circular(18),
        border: border ?? Border.all(color: bs.border),
        boxShadow: bs.isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF130E29).withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: child,
    );

    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: box,
      ),
    );
  }
}

/// Copy-to-clipboard action row with feedback.
class BitSaveCopyRow extends StatelessWidget {
  final String label;
  final String value;
  final String? displayValue;

  const BitSaveCopyRow({
    super.key,
    required this.label,
    required this.value,
    this.displayValue,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bs.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bs.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: AppTextStyles.caption(color: bs.textSecondary)),
                const SizedBox(height: 2),
                Text(
                  displayValue ?? value,
                  style: AppTextStyles.bodyMedium(color: bs.textPrimary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.copy_rounded, color: accent, size: 20),
            tooltip: 'Copy $label',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$label copied'),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// QR code display card with crisp white padding for reliable camera scanning.
class BitSaveQrCard extends StatelessWidget {
  final String data;
  final double size;
  final String? caption;

  const BitSaveQrCard({
    super.key,
    required this.data,
    this.size = 200,
    this.caption,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: QrImageView(
            data: data,
            version: QrVersions.auto,
            size: size,
            backgroundColor: Colors.white,
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            caption!,
            textAlign: TextAlign.center,
            style: AppTextStyles.caption(),
          ),
        ],
      ],
    );
  }
}

/// Network selector (Lightning Network vs Bitcoin On-Chain).
class BitSaveNetworkSelector extends StatelessWidget {
  final bool isLightning;
  final ValueChanged<bool> onChanged;

  const BitSaveNetworkSelector({
    super.key,
    required this.isLightning,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _NetworkOption(
            title: 'Lightning Network',
            subtitle: 'Instant, low fees',
            icon: Icons.bolt_rounded,
            accentColor: AppColors.bitcoinOrange,
            selected: isLightning,
            onTap: () => onChanged(true),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _NetworkOption(
            title: 'Bitcoin On-Chain',
            subtitle: 'Standard Bitcoin network',
            icon: Icons.currency_bitcoin_rounded,
            accentColor: AppColors.primaryLight,
            selected: !isLightning,
            onTap: () => onChanged(false),
          ),
        ),
      ],
    );
  }
}

class _NetworkOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;

  const _NetworkOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? accentColor.withValues(alpha: 0.14)
              : bs.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? accentColor : bs.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon,
                color: selected ? accentColor : bs.textSecondary, size: 22),
            const SizedBox(height: 8),
            Text(title,
                style: AppTextStyles.heading3(color: bs.textPrimary)
                    .copyWith(fontSize: 13)),
            const SizedBox(height: 2),
            Text(subtitle,
                style: AppTextStyles.caption(color: bs.textSecondary)),
          ],
        ),
      ),
    );
  }
}

/// Informational / warning / offline banner.
class BitSaveInfoBanner extends StatelessWidget {
  final String message;
  final IconData icon;
  final Color color;
  final VoidCallback? onAction;
  final String? actionLabel;

  const BitSaveInfoBanner({
    super.key,
    required this.message,
    this.icon = Icons.info_outline_rounded,
    this.color = AppColors.info,
    this.onAction,
    this.actionLabel,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: bs.isDark ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.caption(color: bs.textPrimary),
            ),
          ),
          if (onAction != null && actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(44, 32),
              ),
              child: Text(
                actionLabel!,
                style: AppTextStyles.caption(color: color).copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Reusable empty / unavailable / error state widget.
class BitSaveStatePlaceholder extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color iconColor;

  const BitSaveStatePlaceholder({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.iconColor = AppColors.primaryLight,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: iconColor),
            ),
            const SizedBox(height: AppSpacing.base),
            Text(title,
                textAlign: TextAlign.center,
                style: AppTextStyles.heading2(color: bs.textPrimary)),
            const SizedBox(height: AppSpacing.sm),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: AppTextStyles.caption(color: bs.textSecondary)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: 220,
                child: BitSavePrimaryButton(
                  label: actionLabel!,
                  onPressed: onAction,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Key-value row used inside quotes and receipts.
class BitSaveKeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  const BitSaveKeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(label,
                style: AppTextStyles.caption(color: bs.textSecondary)),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: (bold ? AppTextStyles.heading3() : AppTextStyles.bodyMedium())
                .copyWith(
              color: valueColor ?? bs.textPrimary,
              fontSize: bold ? 15 : 14,
            ),
          ),
        ],
      ),
    );
  }
}
