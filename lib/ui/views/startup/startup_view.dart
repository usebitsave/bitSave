import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';

import '../../common/app_colors.dart';
import 'startup_viewmodel.dart';

class StartupView extends StackedView<StartupViewModel> {
  const StartupView({super.key});

  @override
  Widget builder(
    BuildContext context,
    StartupViewModel viewModel,
    Widget? child,
  ) {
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
