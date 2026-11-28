import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';
import '../../common/app_theme.dart';
import 'home_viewmodel.dart';

class HomeView extends StackedView<HomeViewModel> {
  const HomeView({super.key});

  @override
  Widget builder(BuildContext context, HomeViewModel viewModel, Widget? child) {
    final bs = context.bsTheme;
    return Scaffold(
      backgroundColor: bs.background,
      extendBody: true,
      body: IndexedStack(
        index: viewModel.selectedIndex,
        children: viewModel.pages,
      ),
      bottomNavigationBar: _buildFloatingBottomBar(context, viewModel),
    );
  }

  Widget _buildFloatingBottomBar(
      BuildContext context, HomeViewModel viewModel) {
    final bs = context.bsTheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            color: bs.navBarBackground,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: bs.border),
            boxShadow: [
              BoxShadow(
                color: bs.navBarShadow,
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildNavItem(context, Icons.home_rounded, 'Home', 0, viewModel),
              _buildNavItem(
                  context, Icons.savings_rounded, 'Save', 1, viewModel),
              _buildNavItem(
                  context, Icons.receipt_long_rounded, 'Activity', 2, viewModel),
              _buildNavItem(context, Icons.account_balance_wallet_rounded,
                  'Wallet', 3, viewModel),
              _buildNavItem(
                  context, Icons.person_rounded, 'Profile', 4, viewModel),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    IconData icon,
    String label,
    int index,
    HomeViewModel viewModel,
  ) {
    final bs = context.bsTheme;
    final isSelected = viewModel.selectedIndex == index;
    final activeColor = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    final color = isSelected ? activeColor : bs.textMuted;

    return Expanded(
      child: GestureDetector(
        onTap: () => viewModel.changeSelectedPage(index),
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 56,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 23),
              const SizedBox(height: 3),
              Text(
                label,
                style: GoogleFonts.redHatDisplay(
                  fontSize: 11,
                  color: color,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 3),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: isSelected ? 16 : 0,
                height: 3,
                decoration: BoxDecoration(
                  color: activeColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  HomeViewModel viewModelBuilder(BuildContext context) => HomeViewModel();
}
