import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../convoy/presentation/convoy_controller.dart';
import '../../convoy/presentation/convoy_lobby_screen.dart';
import '../../convoy/presentation/create_convoy_screen.dart';
import '../../convoy/presentation/join_convoy_sheet.dart';
import '../../garage/presentation/add_vehicle_screen.dart';
import '../../garage/presentation/vehicle_controller.dart';
import '../../garage/presentation/vehicle_detail_sheet.dart';
import '../../profile/presentation/profile_screen.dart';
import 'home_dashboard_screen.dart';

/// Root 5-tab navigation shell keeping every RideSync service 1 tap away.
class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomeDashboardScreen(),
      const _ConvoyTabView(),
      const _AssistTabView(),
      const _GarageTabView(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.cardSurface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (idx) => setState(() => _currentIndex = idx),
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.cardSurface,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textSecondary,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.route_rounded),
              label: 'Convoy',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.sos_rounded),
              label: 'Assist',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.garage_rounded),
              label: 'Garage',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class _ConvoyTabView extends ConsumerWidget {
  const _ConvoyTabView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convoyState = ref.watch(convoyProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Convoys'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () =>
                ref.read(convoyProvider.notifier).loadAvailableRides(),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const CreateConvoyScreen()),
                    ),
                    icon: const Icon(Icons.add_road_rounded,
                        color: Colors.black),
                    label: const Text('CREATE'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => showModalBottomSheet(
                      context: context,
                      backgroundColor: Colors.transparent,
                      isScrollControlled: true,
                      builder: (_) => const JoinConvoySheet(),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.qr_code_rounded,
                        color: AppColors.primary),
                    label: const Text(
                      'JOIN CODE',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'ACTIVE & WAITING CONVOYS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: convoyState.availableRides.isEmpty
                  ? const Center(
                      child: Text(
                        'No active convoys yet. Tap CREATE to start one!',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      itemCount: convoyState.availableRides.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (ctx, i) {
                        final ride = convoyState.availableRides[i];
                        return ListTile(
                          tileColor: AppColors.cardSurface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(color: AppColors.border),
                          ),
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.primary,
                            child: Icon(Icons.two_wheeler_rounded,
                                color: Colors.black),
                          ),
                          title: Text(
                            '${ride.title} • #${ride.rideCode}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            'To: ${ride.destinationName} (${ride.riders.length} riders)',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded,
                              color: AppColors.primary),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ConvoyLobbyScreen(initialRide: ride),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GarageTabView extends ConsumerWidget {
  const _GarageTabView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicleState = ref.watch(vehicleProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Garage'),
        actions: [
          IconButton(
            tooltip: 'Add Vehicle',
            icon: const Icon(Icons.add_circle_outline_rounded,
                color: AppColors.primary),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AddVehicleScreen()),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: vehicleState.vehicles.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.garage_rounded,
                        color: AppColors.primary, size: 48),
                    const SizedBox(height: 12),
                    const Text(
                      'Your Garage is Empty',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Register your Bike, Car, or Cycle to track insurance, PUC & rides.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const AddVehicleScreen()),
                      ),
                      icon: const Icon(Icons.add_rounded, color: Colors.black),
                      label: const Text('REGISTER VEHICLE'),
                    ),
                  ],
                ),
              )
            : ListView.separated(
                itemCount: vehicleState.vehicles.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (ctx, i) {
                  final v = vehicleState.vehicles[i];
                  return ListTile(
                    tileColor: AppColors.cardSurface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: v.isPrimary
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: v.isPrimary
                          ? AppColors.primary
                          : AppColors.surfaceSubtle,
                      child: Icon(
                        v.type == 'car'
                            ? Icons.directions_car_rounded
                            : (v.type == 'cycle'
                                ? Icons.pedal_bike_rounded
                                : Icons.two_wheeler_rounded),
                        color: v.isPrimary ? Colors.black : Colors.white,
                      ),
                    ),
                    title: Text(
                      '${v.make} ${v.model}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      v.registrationNumber.isNotEmpty
                          ? '${v.registrationNumber} • ${v.fuelType.toUpperCase()}'
                          : v.type.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    trailing: v.hasInsuranceAlert || v.hasPucAlert
                        ? const Icon(Icons.warning_amber_rounded,
                            color: AppColors.warning)
                        : const Icon(Icons.chevron_right_rounded,
                            color: AppColors.primary),
                    onTap: () => showModalBottomSheet(
                      context: context,
                      backgroundColor: Colors.transparent,
                      isScrollControlled: true,
                      builder: (_) => VehicleDetailSheet(vehicle: v),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _AssistTabView extends StatelessWidget {
  const _AssistTabView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('RideAssist & SOS')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.danger),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.emergency_rounded, color: AppColors.danger),
                      SizedBox(width: 8),
                      Text(
                        'EMERGENCY HELPLINES (INDIA)',
                        style: TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Police: 112   •   Ambulance: 108   •   Highway: 1033',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _assistCard(
              icon: Icons.build_rounded,
              title: 'Nearby Mechanic',
              subtitle: 'Roadside breakdown support (Coming in Module 8)',
              color: AppColors.primary,
            ),
            const SizedBox(height: 12),
            _assistCard(
              icon: Icons.swap_horiz_rounded,
              title: 'Bike Swap & Rentals',
              subtitle: 'Temporary replacement rides (Coming in Module 8)',
              color: AppColors.success,
            ),
          ],
        ),
      ),
    );
  }

  Widget _assistCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.16),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
