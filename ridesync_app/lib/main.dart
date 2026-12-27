import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/mpin_screen.dart';
import 'features/auth/presentation/reset_password_screen.dart';
import 'features/convoy/presentation/family_watch_screen.dart';
import 'features/home/presentation/main_shell_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: RideSyncApp(),
    ),
  );
}

/// Root widget coordinating authentication state, MPIN lock, and deep-link reset tokens.
class RideSyncApp extends ConsumerStatefulWidget {
  const RideSyncApp({super.key});

  @override
  ConsumerState<RideSyncApp> createState() => _RideSyncAppState();
}

class _RideSyncAppState extends ConsumerState<RideSyncApp> {
  String? _resetToken;
  String? _watchCode;

  @override
  void initState() {
    super.initState();
    _resetToken = _extractResetToken();
    _watchCode = _extractWatchCode();
  }

  String? _extractWatchCode() {
    final code = Uri.base.queryParameters['watch'];
    if (code != null && code.trim().isNotEmpty) {
      return code.trim().toUpperCase();
    }
    return null;
  }

  String? _extractResetToken() {
    final queryToken = Uri.base.queryParameters['resetToken'];
    if (queryToken != null && queryToken.isNotEmpty) {
      return queryToken;
    }
    final fragment = Uri.base.fragment;
    if (fragment.startsWith('/reset-password/')) {
      final token = fragment.replaceFirst('/reset-password/', '').trim();
      if (token.isNotEmpty) return token;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    Widget homeScreen;
    if (_watchCode != null) {
      homeScreen = FamilyWatchScreen(
        rideCode: _watchCode!,
        onExitWatch: () => setState(() => _watchCode = null),
      );
    } else if (_resetToken != null) {
      homeScreen = ResetPasswordScreen(
        token: _resetToken!,
        onResetComplete: () {
          setState(() => _resetToken = null);
        },
      );
    } else if (authState.isLoading && authState.token == null) {
      homeScreen = const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    } else if (!authState.isAuthenticated) {
      homeScreen = const LoginScreen();
    } else if (authState.hasMpin && !authState.isUnlocked) {
      homeScreen = MpinScreen(
        mode: MpinMode.unlock,
        onUnlocked: () => ref.read(authProvider.notifier).unlockCockpit(),
      );
    } else {
      homeScreen = const MainShellScreen();
    }

    return MaterialApp(
      title: 'RideSync',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: homeScreen,
    );
  }
}
