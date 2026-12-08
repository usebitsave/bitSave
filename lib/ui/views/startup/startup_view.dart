import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';

import '../../common/app_colors.dart';
import '../../components/bitsave_components.dart';
import 'startup_viewmodel.dart';

class StartupView extends StackedView<StartupViewModel> {
  const StartupView({super.key});

  @override
  Widget builder(
    BuildContext context,
    StartupViewModel viewModel,
    Widget? child,
  ) {
    // Blocking states: never show a fake balance or app content.
    if (viewModel.isMaintenance) {
      return _StartupGate(
        icon: Icons.construction_rounded,
        title: 'Under maintenance',
        message: viewModel.maintenanceMessage,
        actionLabel: 'Try again',
        onAction: viewModel.runStartupLogic,
      );
    }

    if (viewModel.requiresUpdate) {
      return _StartupGate(
        icon: Icons.system_update_rounded,
        title: 'Update required',
        message:
            'Your installed version is ${viewModel.currentVersion ?? 'unknown'}, '
            'but bitSave ${viewModel.minimumVersion} or newer is required. '
            'Update the app from your app store, then reopen it.',
        actionLabel: 'Check again',
        onAction: viewModel.runStartupLogic,
      );
    }

    final size = MediaQuery.sizeOf(context);
    // Scale with both width and height so the lockup fits small
    // landscape/short screens as well as tall phones.
    final logoSize = (size.width * 0.44)
        .clamp(140.0, size.height * 0.30)
        .clamp(140.0, 224.0);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            // Slightly up-left focal point keeps the centre calm and dark.
            center: Alignment(-0.2, -0.6),
            radius: 1.1,
            colors: [
              kcPrimaryColor,
              Colors.black,
            ],
            stops: [0.0, 1.0],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ZoomIn(
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  child: Semantics(
                    label: 'bitSave',
                    image: true,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Soft halo behind the mark — a flat tint, no
                        // extra gradient decoration.
                        Container(
                          width: logoSize * 1.32,
                          height: logoSize * 1.32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: kcAccentColor.withValues(alpha: 0.12),
                          ),
                        ),
                        Image.asset(
                          'assets/images/bitsave_logo_mark.png',
                          width: logoSize,
                          height: logoSize,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                FadeInUp(
                  duration: const Duration(milliseconds: 600),
                  delay: const Duration(milliseconds: 150),
                  curve: Curves.easeOutCubic,
                  child: Text.rich(
                    TextSpan(
                      style: GoogleFonts.redHatDisplay(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.2,
                      ),
                      children: const [
                        TextSpan(
                          text: 'bit',
                          style: TextStyle(color: Colors.white),
                        ),
                        TextSpan(
                          text: 'Save',
                          style: TextStyle(color: kcAccentColor),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                FadeInUp(
                  duration: const Duration(milliseconds: 600),
                  delay: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  child: Text(
                    'Save smarter with Bitcoin.',
                    style: GoogleFonts.redHatDisplay(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withValues(alpha: 0.65),
                    ),
                  ),
                ),
                const SizedBox(height: 36),
                // Reserve the loader's space so its appearance/disappearance
                // never shifts the lockup above it.
                SizedBox(
                  height: 24,
                  width: 24,
                  child: AnimatedOpacity(
                    opacity: viewModel.isBusy ? 1 : 0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: kcAccentColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  StartupViewModel viewModelBuilder(BuildContext context) => StartupViewModel();

  @override
  void onViewModelReady(StartupViewModel viewModel) =>
      SchedulerBinding.instance.addPostFrameCallback(
        (timeStamp) => viewModel.runStartupLogic(),
      );
}

/// Full-screen blocking state used for maintenance and forced updates.
class _StartupGate extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _StartupGate({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.2, -0.6),
            radius: 1.1,
            colors: [kcPrimaryColor, Colors.black],
            stops: [0.0, 1.0],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/bitsave_logo_mark.png',
                      width: 84,
                      height: 84,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(height: 24),
                    Icon(icon, color: kcAccentColor, size: 36),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.redHatDisplay(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.redHatDisplay(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 24),
                    BitSavePrimaryButton(
                      label: actionLabel,
                      onPressed: onAction,
                      backgroundColor: kcAccentColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
