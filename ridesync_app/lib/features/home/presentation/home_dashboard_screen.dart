import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/location/location_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../convoy/presentation/convoy_controller.dart';
import '../../convoy/presentation/convoy_lobby_screen.dart';
import '../../convoy/presentation/create_convoy_screen.dart';
import '../../convoy/presentation/join_convoy_sheet.dart';
import '../../garage/domain/vehicle_repository.dart';
import '../../garage/presentation/add_vehicle_screen.dart';
import '../../garage/presentation/vehicle_controller.dart';
import '../../garage/presentation/vehicle_detail_sheet.dart';
import '../../profile/domain/profile_repository.dart';
import '../../profile/presentation/profile_controller.dart';
import '../../profile/presentation/profile_screen.dart';

/// Main Home Cockpit Dashboard featuring live auto-updating GPS location,
/// rider stats strip, Create Vehicle categories, and nearby rides.
class HomeDashboardScreen extends ConsumerStatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  ConsumerState<HomeDashboardScreen> createState() =>
      _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends ConsumerState<HomeDashboardScreen> {
  String _selectedCategory = 'Bike';

  final List<Map<String, dynamic>> _vehicleCategories = [
    {'name': 'Bike', 'icon': Icons.two_wheeler_rounded, 'subtitle': '2-Wheeler'},
    {'name': 'Car', 'icon': Icons.directions_car_rounded, 'subtitle': '4-Wheeler'},
    {'name': 'Cycle', 'icon': Icons.pedal_bike_rounded, 'subtitle': 'Bicycle'},
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(profileProvider.notifier).loadProfile();
      ref.read(vehicleProvider.notifier).loadVehicles();
      ref.read(convoyProvider.notifier).loadAvailableRides();
    });
  }

  void _showLocationDetailsDialog(LocationState locState) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Row(
          children: [
            Icon(Icons.my_location_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Live GPS Status', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              locState.displayName,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            if (locState.latitude != null && locState.longitude != null) ...[
              Text(
                'Coordinates: ${locState.latitude!.toStringAsFixed(5)}, ${locState.longitude!.toStringAsFixed(5)}',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                'Accuracy: ±${locState.accuracyMeters?.toStringAsFixed(0) ?? "--"} meters',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 4),
              const Text(
                'Auto-updates every 300m of movement',
                style: TextStyle(color: AppColors.success, fontSize: 12),
              ),
            ] else
              const Text(
                'Allow location access in your browser/device settings for automatic live updates.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('CLOSE', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(locationProvider.notifier).refreshNow();
            },
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(120, 40),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 18, color: Colors.black),
            label: const Text('REFRESH', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final profileState = ref.watch(profileProvider);
    final locState = ref.watch(locationProvider);
    final vehicleState = ref.watch(vehicleProvider);
    final convoyState = ref.watch(convoyProvider);

    final selectedTypeKey = _selectedCategory.toLowerCase();
    final filteredVehicles = vehicleState.vehicles
        .where((v) => v.type == selectedTypeKey)
        .toList();

    final profile = profileState.profile ??
        RiderProfileData.fromJson(authState.user ?? {});
    final riderInitial =
        profile.name.isNotEmpty ? profile.name[0].toUpperCase() : 'R';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. TOP BAR: Live Location (Left) + Profile Avatar (Right)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _showLocationDetailsDialog(locState),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: locState.isTracking
                                    ? AppColors.success
                                    : (locState.permissionDenied
                                        ? AppColors.danger
                                        : AppColors.primary),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.location_on_rounded,
                                color: AppColors.primary, size: 20),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                locState.displayName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(Icons.keyboard_arrow_down_rounded,
                                color: AppColors.textSecondary, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      if (authState.hasMpin)
                        IconButton(
                          tooltip: 'Lock Cockpit',
                          icon: const Icon(Icons.lock_outline_rounded,
                              color: AppColors.textSecondary, size: 22),
                          onPressed: () {
                            ref.read(authProvider.notifier).lockCockpit();
                          },
                        ),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ProfileScreen(),
                            ),
                          );
                        },
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: AppColors.primary,
                              child: Text(
                                riderInitial,
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            if (profile.isIceIncomplete)
                              Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: AppColors.danger,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.background,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 2. RIDER STATS STRIP (Underneath Location)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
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
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    _statColumn(
                      icon: Icons.flag_rounded,
                      value: '${profile.totalRidesCount}',
                      label: 'Completed',
                    ),
                    _verticalDivider(),
                    _statColumn(
                      icon: Icons.route_rounded,
                      value: '${profile.longestRideKm.toStringAsFixed(0)} km',
                      label: 'Longest Ride',
                    ),
                    _verticalDivider(),
                    _statColumn(
                      icon: Icons.event_available_rounded,
                      value: '${convoyState.availableRides.length}',
                      label: 'Active Rides',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              // 3. CREATE VEHICLE SECTION (Replaces "Select Your Ride")
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'CREATE VEHICLE',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              AddVehicleScreen(initialType: selectedTypeKey),
                        ),
                      );
                    },
                    child: Text(
                      '+ Register $_selectedCategory',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: _vehicleCategories.map((cat) {
                  final isSelected = _selectedCategory == cat['name'];
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedCategory = cat['name'] as String);
                    },
                    child: Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 74,
                          height: 74,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.cardSurface,
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: isSelected ? 2.5 : 1.2,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.35),
                                      blurRadius: 14,
                                      spreadRadius: 2,
                                    ),
                                  ]
                                : [],
                          ),
                          child: Icon(
                            cat['icon'] as IconData,
                            size: 32,
                            color: isSelected
                                ? Colors.black
                                : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          cat['name'] as String,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          cat['subtitle'] as String,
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

              const SizedBox(height: 24),

              // 3B. MY GARAGE — SAVED VEHICLES IN CIRCULAR FORMAT
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'MY ${_selectedCategory.toUpperCase()}S (${filteredVehicles.length})',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (vehicleState.isLoading)
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              SizedBox(
                height: 118,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: filteredVehicles.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 16),
                  itemBuilder: (ctx, index) {
                    if (index == filteredVehicles.length) {
                      return _buildAddVehicleCircle(selectedTypeKey);
                    }
                    final v = filteredVehicles[index];
                    final isActive = vehicleState.activeVehicle?.id == v.id;
                    return _buildSavedVehicleCircle(v, isActive);
                  },
                ),
              ),

              const SizedBox(height: 20),

              // 3C. CONVOY ACTIONS (Create Convoy / Join via 6-Digit Code)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CreateConvoyScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add_road_rounded,
                          color: Colors.black, size: 20),
                      label: const Text('CREATE CONVOY',
                          style: TextStyle(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          backgroundColor: Colors.transparent,
                          isScrollControlled: true,
                          builder: (_) => const JoinConvoySheet(),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        side: const BorderSide(
                            color: AppColors.primary, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.qr_code_rounded,
                          color: AppColors.primary, size: 20),
                      label: const Text(
                        'JOIN CODE',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 26),

              // 4. AVAILABLE RIDES NEAR YOU
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'AVAILABLE RIDES NEAR YOU',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  InkWell(
                    onTap: () =>
                        ref.read(convoyProvider.notifier).loadAvailableRides(),
                    child: Text(
                      convoyState.isLoading ? 'Refreshing...' : 'Refresh',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (convoyState.availableRides.isEmpty)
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
                      const Text(
                        'No active convoys right now',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Be the first to start a ride near ${locState.displayName}!',
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                )
              else
                ...convoyState.availableRides.take(4).map((ride) => Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ConvoyLobbyScreen(initialRide: ride),
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${ride.title} • #${ride.rideCode}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.15),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          ride.mode.toUpperCase(),
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'To: ${ride.destinationName} • ${ride.riders.length} rider(s)',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Icon(Icons.chevron_right_rounded,
                                color: AppColors.primary),
                          ],
                        ),
                      ),
                    )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statColumn({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 40,
      color: AppColors.border,
    );
  }

  Widget _buildSavedVehicleCircle(Vehicle v, bool isActive) {
    final icon = v.type == 'car'
        ? Icons.directions_car_rounded
        : (v.type == 'cycle'
            ? Icons.pedal_bike_rounded
            : Icons.two_wheeler_rounded);
    final hasAlert = v.hasInsuranceAlert || v.hasPucAlert;

    return GestureDetector(
      onTap: () {
        ref.read(vehicleProvider.notifier).selectVehicle(v.id);
        showModalBottomSheet(
          context: context,
          backgroundColor: Colors.transparent,
          isScrollControlled: true,
          builder: (_) => VehicleDetailSheet(vehicle: v),
        );
      },
      child: SizedBox(
        width: 82,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isActive
                        ? AppColors.primary.withValues(alpha: 0.16)
                        : AppColors.cardSurface,
                    border: Border.all(
                      color: isActive ? AppColors.primary : AppColors.border,
                      width: isActive ? 2.5 : 1.2,
                    ),
                  ),
                  child: Icon(
                    icon,
                    color: isActive ? AppColors.primary : AppColors.textSecondary,
                    size: 28,
                  ),
                ),
                if (v.isPrimary)
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.star_rounded,
                          size: 12, color: Colors.black),
                    ),
                  ),
                if (hasAlert)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: AppColors.warning,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: AppColors.background, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              v.model,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isActive ? AppColors.primary : Colors.white,
                fontSize: 12,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              ),
            ),
            if (v.registrationNumber.isNotEmpty)
              Text(
                v.registrationNumber,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textDisabled,
                  fontSize: 10,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddVehicleCircle(String selectedTypeKey) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AddVehicleScreen(initialType: selectedTypeKey),
          ),
        );
      },
      child: SizedBox(
        width: 82,
        child: Column(
          children: [
            Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceSubtle,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.6),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.add_rounded,
                color: AppColors.primary,
                size: 30,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Add $_selectedCategory',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
