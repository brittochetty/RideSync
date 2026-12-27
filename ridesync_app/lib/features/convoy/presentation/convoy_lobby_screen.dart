import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/convoy_repository.dart';
import 'convoy_controller.dart';
import 'live_convoy_hud_screen.dart';

/// Live Convoy Lobby displaying the shareable 6-digit ride code, destination,
/// straggler alert threshold, joined riders, and leader controls.
class ConvoyLobbyScreen extends ConsumerWidget {
  final ConvoyRide initialRide;

  const ConvoyLobbyScreen({super.key, required this.initialRide});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convoyState = ref.watch(convoyProvider);
    final currentUserId = ref.watch(authProvider).user?['id']?.toString() ??
        ref.watch(authProvider).user?['_id']?.toString() ??
        '';
    final ride = (convoyState.activeRide?.rideCode == initialRide.rideCode)
        ? convoyState.activeRide!
        : initialRide;

    final isLeader = ride.createdBy == currentUserId ||
        ride.riders.any((r) => r.userId == currentUserId && r.role == 'leader');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(ride.title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.primary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Riders',
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () =>
                ref.read(convoyProvider.notifier).refreshRide(ride.rideCode),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Shareable 6-Digit Ride Code Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.cardSurface,
                      AppColors.primary.withValues(alpha: 0.14),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.5)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '6-DIGIT RIDE CODE',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        _statusBadge(ride.status),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          ride.rideCode,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 6,
                          ),
                        ),
                        const SizedBox(width: 12),
                        IconButton(
                          tooltip: 'Copy Ride Code',
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: ride.rideCode));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content:
                                    Text('Copied code ${ride.rideCode}!'),
                                backgroundColor: AppColors.success,
                              ),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded,
                              color: AppColors.primary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Destination: ${ride.destinationName}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Mode: ${ride.mode.toUpperCase()} • Straggler Alert > ${ride.stragglerThresholdKm.toStringAsFixed(0)} km',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              Text(
                'CONVOY RIDERS (${ride.riders.length})',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),

              ...ride.riders.map((rider) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: rider.role == 'leader'
                              ? AppColors.primary
                              : AppColors.surfaceSubtle,
                          child: Text(
                            rider.name.isNotEmpty
                                ? rider.name[0].toUpperCase()
                                : 'R',
                            style: TextStyle(
                              color: rider.role == 'leader'
                                  ? Colors.black
                                  : Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                rider.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              if (rider.vehicleLabel.isNotEmpty)
                                Text(
                                  rider.vehicleLabel,
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            rider.role.toUpperCase(),
                            style: TextStyle(
                              color: rider.role == 'leader'
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),

              const SizedBox(height: 24),

              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => LiveConvoyHudScreen(ride: ride),
                    ),
                  );
                },
                icon: const Icon(Icons.map_rounded, color: Colors.black),
                label: const Text('OPEN LIVE CONVOY HUD'),
              ),
              const SizedBox(height: 12),

              if (isLeader && ride.status == 'waiting')
                OutlinedButton.icon(
                  onPressed: convoyState.isSubmitting
                      ? null
                      : () => ref
                          .read(convoyProvider.notifier)
                          .updateStatus(ride.rideCode, 'active'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded,
                      color: AppColors.primary),
                  label: const Text(
                    'START CONVOY',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

              if (isLeader && ride.status == 'active')
                OutlinedButton.icon(
                  onPressed: convoyState.isSubmitting
                      ? null
                      : () => ref
                          .read(convoyProvider.notifier)
                          .updateStatus(ride.rideCode, 'completed'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    side: const BorderSide(color: AppColors.success),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.flag_rounded, color: AppColors.success),
                  label: const Text(
                    'COMPLETE CONVOY',
                    style: TextStyle(
                      color: AppColors.success,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(String status) {
    final isActive = status == 'active';
    final isDone = status == 'completed';
    final color = isActive
        ? AppColors.success
        : (isDone ? AppColors.textSecondary : AppColors.primary);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
