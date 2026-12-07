import 'package:flutter/material.dart';
import 'package:stacked_services/stacked_services.dart';
import 'package:bitSave/ui/common/app_theme.dart';
import 'package:bitSave/ui/components/bitsave_components.dart';
import 'app/app.locator.dart';
import 'app/app.router.dart';
import 'core/services/app_snackbar_service.dart';
import 'services/connectivity_service.dart';
import 'services/theme_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Register services / locator for use in viewmodels
  setupLocator();

  // Swap the GetX-based SnackbarService (crashes without a GetX overlay in
  // this MaterialApp) for the ScaffoldMessenger implementation.
  locator.unregister<SnackbarService>();
  locator.registerLazySingleton<SnackbarService>(() => AppSnackbarService());

  await ThemeService.instance.init();
  await ConnectivityService.instance.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.instance.themeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'BitSave',
        theme: BitSaveThemes.light(),
        darkTheme: BitSaveThemes.dark(),
        themeMode: mode,
        initialRoute: Routes.startupView,
        onGenerateRoute: StackedRouter().onGenerateRoute,
        navigatorKey: StackedService.navigatorKey,
        debugShowCheckedModeBanner: false,
        navigatorObservers: [StackedService.routeObserver],
        builder: (context, child) {
          final bsTheme = context.bsTheme;
          return ColoredBox(
            color: bsTheme.background,
            child: Column(
              children: [
                ValueListenableBuilder<bool>(
                  valueListenable: ConnectivityService.instance.isOffline,
                  builder: (context, offline, _) {
                    if (!offline) return const SizedBox.shrink();
                    return Material(
                      color: bsTheme.background,
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                          child: BitSaveInfoBanner(
                            message:
                                'You are offline. Live prices and transactions are paused until connection returns.',
                            icon: Icons.wifi_off_rounded,
                            color: AppColors.warning,
                            actionLabel: 'Retry',
                            onAction: () =>
                                ConnectivityService.instance.refresh(),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                Expanded(child: child!),
              ],
            ),
          );
        },
      ),
    );
  }
}
