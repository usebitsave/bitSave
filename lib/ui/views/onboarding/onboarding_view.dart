import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';

import '../../common/app_theme.dart';
import 'onboarding_viewmodel.dart';

// Dark & Light theme gradients for the onboarding canvas.
const List<Color> _darkGradient = [
  Color(0xFF2C1977),
  Color(0xFF130B30),
  Color(0xFF06030A),
];
const List<Color> _lightGradient = [
  Color(0xFFECE6FB),
  Color(0xFFF7F6FB),
  Color(0xFFFFFFFF),
];

/// Page content for the onboarding flow.
///
/// [cropFactor] is the fraction of the source image height that is artwork:
/// `save_smarter_btc.png` has its title/subtitle baked into the lower part
/// of the image (artwork ends at ~65% of its height), so page 1 is cropped
/// to the coins artwork instead of rendering the text twice.
const _pages = <({
  String imagePath,
  double cropFactor,
  double imageAspect,
  String semanticLabel,
  String normalText,
  String highlightedText,
  String subtitle,
})>[
  (
    imagePath: 'assets/images/save_smarter_btc.png',
    // Artwork occupies y=41…229 of 354px; text starts at y=264.
    // Cropping at 69% shows only the coins.
    cropFactor: 0.69,
    imageAspect: 320 / 354,
    semanticLabel: 'Nigerian naira coins turning into Bitcoin coins',
    normalText: 'Save smarter with ',
    highlightedText: 'Bitcoin.',
    subtitle:
        'Turn your local currency into Bitcoin and build your savings for the long term.',
  ),
  (
    imagePath: 'assets/images/sats_growth.png',
    cropFactor: 1.0,
    imageAspect: 280 / 278,
    semanticLabel: 'A stack of Bitcoin and sats coins with a growth arrow',
    normalText: 'Save Today.\n',
    highlightedText: 'Grow for Tomorrow.',
    subtitle:
        'Start small, stay consistent, and watch your Bitcoin grow over time.',
  ),
  (
    imagePath: 'assets/images/bitsave_logo_mark.png',
    cropFactor: 1.0,
    imageAspect: 1.0,
    semanticLabel: 'A shield with a padlock and a piggy bank',
    normalText: 'Lock & Build\n',
    highlightedText: 'Your Wealth.',
    subtitle:
        'Secure your assets with confidence and track your portfolio growth effortlessly.',
  ),
];

class OnboardingView extends StackedView<OnboardingViewModel> {
  const OnboardingView({super.key});

  @override
  Widget builder(
    BuildContext context,
    OnboardingViewModel viewModel,
    Widget? child,
  ) {
    final isLastPage = viewModel.currentIndex == _pages.length - 1;
    final bs = context.bsTheme;

    return Scaffold(
      backgroundColor: bs.background,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.0, 0.45, 0.85],
            colors: bs.isDark ? _darkGradient : _lightGradient,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: viewModel.pageController,
                  onPageChanged: viewModel.setIndex,
                  children: _pages.indexed
                      .map(
                        (entry) => OnboardingPageItem(
                          imagePath: entry.$2.imagePath,
                          imageCropFactor: entry.$2.cropFactor,
                          imageAspect: entry.$2.imageAspect,
                          semanticLabel: entry.$2.semanticLabel,
                          normalText: entry.$2.normalText,
                          highlightedText: entry.$2.highlightedText,
                          subtitle: entry.$2.subtitle,
                          isActive: entry.$1 == viewModel.currentIndex,
                        ),
                      )
                      .toList(),
                ),
              ),
              // Bottom bar: secondary action left, page indicator centred,
              // circular primary action right.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: isLastPage
                              ? viewModel.navigateToLogin
                              : viewModel.skip,
                          style: TextButton.styleFrom(
                            foregroundColor: bs.textSecondary,
                            minimumSize: const Size(64, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: GoogleFonts.redHatDisplay(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: AnimatedSwitcher(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                            child: Text(
                              isLastPage ? 'Log In' : 'Skip',
                              key: ValueKey(isLastPage),
                            ),
                          ),
                        ),
                      ),
                    ),
                    _PageIndicator(
                      count: _pages.length,
                      currentIndex: viewModel.currentIndex,
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          onPressed: isLastPage
                              ? viewModel.navigateToSignup
                              : viewModel.nextPage,
                          tooltip: isLastPage ? 'Get Started' : 'Next',
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            fixedSize: const Size(56, 56),
                            shape: const CircleBorder(),
                          ),
                          icon: const Icon(
                            Icons.chevron_right_rounded,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  OnboardingViewModel viewModelBuilder(BuildContext context) =>
      OnboardingViewModel();
}

class _PageIndicator extends StatelessWidget {
  final int count;
  final int currentIndex;

  const _PageIndicator({
    required this.count,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final activeColor = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    final inactiveColor = bs.isDark
        ? Colors.white.withValues(alpha: 0.35)
        : AppColors.primary.withValues(alpha: 0.22);

    return Semantics(
      container: true,
      label: 'Page ${currentIndex + 1} of $count',
      child: ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: List.generate(count, (index) {
            final isActive = currentIndex == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              height: 6,
              width: isActive ? 28 : 6,
              decoration: BoxDecoration(
                color: isActive ? activeColor : inactiveColor,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class OnboardingPageItem extends StatelessWidget {
  final String imagePath;

  /// Fraction of the source image height to display, counted from the top.
  /// Use < 1.0 for images that contain baked-in text in their lower part.
  final double imageCropFactor;

  /// Full source image aspect ratio (width / height).
  final double imageAspect;
  final String? semanticLabel;
  final String normalText;
  final String highlightedText;
  final String subtitle;

  /// Whether this page is the currently visible one. Drives the entrance
  /// animation, which replays each time the page becomes active.
  final bool isActive;

  const OnboardingPageItem({
    super.key,
    required this.imagePath,
    this.imageCropFactor = 1.0,
    this.imageAspect = 1.0,
    this.semanticLabel,
    required this.normalText,
    required this.highlightedText,
    required this.subtitle,
    this.isActive = true,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        children: [
          // Flexible image area: on short screens the image shrinks
          // instead of overflowing the title/subtitle below it.
          Flexible(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final visibleAspect = imageAspect / imageCropFactor;
                final displayHeight = min(
                  min(constraints.maxHeight, 300.0),
                  constraints.maxWidth / visibleAspect,
                );
                return Center(
                  child: _EntranceTransition(
                    isActive: isActive,
                    duration: const Duration(milliseconds: 550),
                    offsetY: 18,
                    child: _CroppedImage(
                      imagePath: imagePath,
                      cropFactor: imageCropFactor,
                      displayHeight: displayHeight,
                      semanticLabel: semanticLabel,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          _EntranceTransition(
            isActive: isActive,
            duration: const Duration(milliseconds: 500),
            offsetY: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: GoogleFonts.redHatDisplay(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      height: 1.25,
                    ),
                    children: [
                      TextSpan(
                        text: normalText,
                        style: TextStyle(color: bs.textPrimary),
                      ),
                      TextSpan(
                        text: highlightedText,
                        style: TextStyle(color: accent),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.redHatDisplay(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: bs.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

/// Shows the top [cropFactor] of an image, cropping the remainder.
class _CroppedImage extends StatelessWidget {
  final String imagePath;
  final double cropFactor;
  final double displayHeight;
  final String? semanticLabel;

  const _CroppedImage({
    required this.imagePath,
    required this.cropFactor,
    required this.displayHeight,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: cropFactor,
        child: Image.asset(
          imagePath,
          height: displayHeight / cropFactor,
          fit: BoxFit.contain,
          semanticLabel: semanticLabel,
        ),
      ),
    );
  }
}

/// Fades and rises [child] into place whenever [isActive] flips to true.
/// Honors the system "disable animations" setting.
class _EntranceTransition extends StatelessWidget {
  final bool isActive;
  final Duration duration;
  final double offsetY;
  final Widget child;

  const _EntranceTransition({
    required this.isActive,
    required this.duration,
    required this.offsetY,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      key: ValueKey(isActive),
      tween: Tween(begin: 0, end: 1),
      duration: reduceMotion ? Duration.zero : duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * offsetY),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
