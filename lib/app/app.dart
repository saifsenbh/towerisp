import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../ui/core/theme/app_theme.dart';
import '../ui/features/auth/login_screen.dart';
import '../ui/features/auth/splash_screen.dart';
import '../ui/features/shell/main_shell.dart';
import 'app_controller.dart';

class TowerIspApp extends StatefulWidget {
  final AppController? controller;

  const TowerIspApp({super.key, this.controller});

  @override
  State<TowerIspApp> createState() => _TowerIspAppState();
}

class _TowerIspAppState extends State<TowerIspApp> {
  late final AppController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AppController();
    _controller.initialize();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: _controller,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return MaterialApp(
            title: 'TowerISP',
            debugShowCheckedModeBanner: false,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: _controller.themeMode,
            home: AnimatedSwitcher(
              duration: const Duration(milliseconds: 480),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.985, end: 1.0).animate(animation),
                    child: child,
                  ),
                );
              },
              child: switch (_controller.authStatus) {
                AuthStatus.checking => const SplashScreen(key: ValueKey('splash')),
                AuthStatus.unauthenticated => const LoginScreen(key: ValueKey('login')),
                AuthStatus.authenticated => const MainShell(key: ValueKey('shell')),
              },
            ),
          );
        },
      ),
    );
  }
}
