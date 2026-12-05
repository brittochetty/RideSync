import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/mpin_screen.dart';
import 'features/auth/presentation/reset_password_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: RideSyncApp(),
    ),
  );
}

class RideSyncApp extends ConsumerStatefulWidget {
  const RideSyncApp({super.key});

  @override
  ConsumerState<RideSyncApp> createState() => _RideSyncAppState();
}

class _RideSyncAppState extends ConsumerState<RideSyncApp> {
  String? _resetToken;

  @override
  void initState() {
    super.initState();
    _resetToken = _extractResetToken();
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
    if (_resetToken != null) {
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
      homeScreen = const CockpitHomeScreen();
    }

    return MaterialApp(
      title: 'RideSync',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: homeScreen,
    );
  }
}

class CockpitHomeScreen extends ConsumerStatefulWidget {
  const CockpitHomeScreen({super.key});

  @override
  ConsumerState<CockpitHomeScreen> createState() => _CockpitHomeScreenState();
}

class _CockpitHomeScreenState extends ConsumerState<CockpitHomeScreen> {
  String _selectedMode = 'Bike';

  final List<Map<String, dynamic>> _modes = [
    {'name': 'Cycle', 'icon': Icons.pedal_bike_rounded, 'straggler': '>1 km'},
    {'name': 'Bike', 'icon': Icons.two_wheeler_rounded, 'straggler': '>5 km'},
    {'name': 'Car', 'icon': Icons.directions_car_rounded, 'straggler': '>8 km'},
  ];

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final riderName = authState.user?['name'] ?? 'Rider';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'RIDESYNC',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Hi, $riderName',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          if (authState.hasMpin)
            IconButton(
              tooltip: 'Lock Cockpit (Test MPIN)',
              icon: const Icon(Icons.lock_outline_rounded, color: AppColors.primary),
              onPressed: () {
                ref.read(authProvider.notifier).lockCockpit();
              },
            ),
          IconButton(
            tooltip: 'Setup Cockpit MPIN',
            icon: const Icon(Icons.dialpad_rounded, color: AppColors.primary),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => MpinScreen(
                    mode: MpinMode.setup,
                    onUnlocked: () => Navigator.of(context).pop(),
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded, color: AppColors.textSecondary),
            onPressed: () {
              ref.read(authProvider.notifier).logout();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Client Theme Banner Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.cardSurface,
                      AppColors.primary.withValues(alpha: 0.12),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.palette_rounded, color: AppColors.primary, size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'CATERPILLAR YELLOW THEME',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'High-Contrast Outdoor Cockpit',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Signed in as ${authState.user?['email'] ?? 'User'} • Token Active',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // HUDLE-Inspired Circular Mode Selector
              const Text(
                'CHOOSE TRANSPORT PRESET',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: _modes.map((mode) {
                  final isSelected = _selectedMode == mode['name'];
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedMode = mode['name'];
                      });
                    },
                    child: Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected ? AppColors.primary : AppColors.cardSurface,
                            border: Border.all(
                              color: isSelected ? AppColors.primary : AppColors.border,
                              width: isSelected ? 2.5 : 1.2,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(alpha: 0.35),
                                      blurRadius: 14,
                                      spreadRadius: 2,
                                    )
                                  ]
                                : [],
                          ),
                          child: Icon(
                            mode['icon'] as IconData,
                            size: 32,
                            color: isSelected ? Colors.black : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          mode['name'] as String,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected ? AppColors.primary : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Alert ${mode['straggler']}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textDisabled,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 32),

              // Active Convoy Demo Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'READY TO RIDE',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.success,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Mode: $_selectedMode',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Mumbai Coast Riders • Convoy #5829',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Destination: Lonavala Tiger Point (84 km)',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Glove-Friendly Glove CTAs
              ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.add_road_rounded, color: Colors.black),
                label: const Text('CREATE CONVOY RIDE'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  side: const BorderSide(color: AppColors.border, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
                label: const Text(
                  'JOIN VIA 6-DIGIT CODE',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
