import 'dart:io';

import 'package:flutter/material.dart';

import '../../state.dart';
import '../common/app_theme.dart';

/// The one shared user avatar: shows the profile picture from the global
/// [profile] user (local file path or remote URL), falling back to the
/// user's initial on a tinted circle when there is no usable picture.
///
/// Rebuilds automatically whenever [profile] changes, so saving/removing a
/// picture in Profile updates every avatar (dashboard, profile, edit) at
/// once. Pass [imageUrl] to override the global picture for this instance.
class ProfilePicture extends StatelessWidget {
  final double size;

  /// Explicit picture (http(s) URL or local file path). When null, the
  /// global profile picture is used.
  final String? imageUrl;

  /// Name used for the fallback initial when no picture is available.
  /// Defaults to the global profile's name/email.
  final String? fallbackLabel;

  const ProfilePicture({
    super.key,
    this.size = 50,
    this.imageUrl,
    this.fallbackLabel,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return ValueListenableBuilder(
      valueListenable: profile,
      builder: (context, user, _) {
        final url = imageUrl ?? user.picture?.url;
        final label = fallbackLabel ??
            (user.firstName?.isNotEmpty == true
                ? user.firstName!
                : user.username?.isNotEmpty == true
                    ? user.username!
                    : user.email?.isNotEmpty == true
                        ? user.email!.split('@').first
                        : 'B');
        final initial = label.isNotEmpty ? label[0].toUpperCase() : 'B';

        Widget fallback() => Center(
              child: Text(
                initial,
                style: TextStyle(
                  color: accent,
                  fontSize: size * 0.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
            );

        final ImageProvider? image = (url == null || url.isEmpty)
            ? null
            : (url.startsWith('http://') || url.startsWith('https://'))
                ? NetworkImage(url)
                : FileImage(File(url));

        return Container(
          width: size,
          height: size,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: image == null
              ? fallback()
              : Image(
                  key: ValueKey(url),
                  image: image,
                  fit: BoxFit.cover,
                  width: size,
                  height: size,
                  errorBuilder: (_, __, ___) => fallback(),
                ),
        );
      },
    );
  }
}
