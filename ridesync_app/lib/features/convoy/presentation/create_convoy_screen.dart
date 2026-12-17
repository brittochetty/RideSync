import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../garage/domain/vehicle_repository.dart';
import '../../garage/presentation/add_vehicle_screen.dart';
import '../../garage/presentation/vehicle_controller.dart';
import 'convoy_controller.dart';
import 'convoy_lobby_screen.dart';

/// Screen for creating a convoy: requires selecting a registered vehicle
/// (or adding one inline if the user's garage is empty), then entering destination.
class CreateConvoyScreen extends ConsumerStatefulWidget {
  const CreateConvoyScreen({super.key});

  @override
  ConsumerState<CreateConvoyScreen> createState() => _CreateConvoyScreenState();
}

class _CreateConvoyScreenState extends ConsumerState<CreateConvoyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _destCtrl = TextEditingController();
  String? _selectedVehicleId;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final vState = ref.read(vehicleProvider);
      if (vState.vehicles.isEmpty) {
        await ref.read(vehicleProvider.notifier).loadVehicles();
      }
      if (mounted) {
        final active = ref.read(vehicleProvider).activeVehicle;
        setState(() => _selectedVehicleId = active?.id);
      }
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  Future<void> _openAddVehicleInline() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddVehicleScreen()),
    );
    if (added == true && mounted) {
      final active = ref.read(vehicleProvider).activeVehicle;
      setState(() => _selectedVehicleId = active?.id);
    }
  }

  Future<void> _submit(List<Vehicle> vehicles) async {
    if (!_formKey.currentState!.validate()) return;

    Vehicle? chosen;
    for (final v in vehicles) {
      if (v.id == _selectedVehicleId) {
        chosen = v;
        break;
      }
    }
    if (chosen == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please register or select a vehicle first.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    final ride = await ref.read(convoyProvider.notifier).createRide(
          title: _titleCtrl.text.trim(),
          destinationName: _destCtrl.text.trim(),
          mode: chosen.type,
          vehicleId: chosen.id,
        );

    if (ride != null && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ConvoyLobbyScreen(initialRide: ride)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicleState = ref.watch(vehicleProvider);
    final convoyState = ref.watch(convoyProvider);
    final vehicles = vehicleState.vehicles;

    if (_selectedVehicleId == null && vehicles.isNotEmpty) {
      _selectedVehicleId = vehicleState.activeVehicle?.id ?? vehicles.first.id;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Create Convoy'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.primary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (convoyState.errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.danger),
                    ),
                    child: Text(
                      convoyState.errorMessage!,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Step 1: Select Registered Vehicle
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '1. SELECT YOUR VEHICLE',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    InkWell(
                      onTap: _openAddVehicleInline,
                      child: const Text(
                        '+ Add Vehicle',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (vehicles.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.5)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.two_wheeler_rounded,
                            color: AppColors.primary, size: 34),
                        const SizedBox(height: 8),
                        const Text(
                          'No vehicles registered yet',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Register your bike, car, or cycle now to start a convoy.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 12),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          onPressed: _openAddVehicleInline,
                          icon: const Icon(Icons.add_rounded,
                              color: Colors.black),
                          label: const Text('REGISTER VEHICLE FIRST'),
                        ),
                      ],
                    ),
                  )
                else
                  SizedBox(
                    height: 112,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: vehicles.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 14),
                      itemBuilder: (ctx, i) {
                        final v = vehicles[i];
                        final selected = v.id == _selectedVehicleId;
                        final icon = v.type == 'car'
                            ? Icons.directions_car_rounded
                            : (v.type == 'cycle'
                                ? Icons.pedal_bike_rounded
                                : Icons.two_wheeler_rounded);
                        return GestureDetector(
                          onTap: () =>
                              setState(() => _selectedVehicleId = v.id),
                          child: SizedBox(
                            width: 82,
                            child: Column(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.cardSurface,
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.border,
                                      width: selected ? 2.5 : 1.2,
                                    ),
                                  ),
                                  child: Icon(
                                    icon,
                                    color: selected
                                        ? Colors.black
                                        : AppColors.textSecondary,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  v.model,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: selected
                                        ? AppColors.primary
                                        : Colors.white,
                                    fontSize: 12,
                                    fontWeight: selected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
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
                      },
                    ),
                  ),

                const SizedBox(height: 24),
                const Text(
                  '2. CONVOY DETAILS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _titleCtrl,
                  validator: (v) =>
                      Validators.validateRequiredText(v, 'Convoy Title'),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Convoy Title (e.g. Sunday Coast Ride)',
                    prefixIcon:
                        Icon(Icons.title_rounded, color: AppColors.primary),
                  ),
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _destCtrl,
                  validator: (v) =>
                      Validators.validateRequiredText(v, 'Destination'),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Destination (e.g. Lonavala Tiger Point)',
                    prefixIcon: Icon(Icons.flag_outlined,
                        color: AppColors.primary),
                  ),
                ),

                const SizedBox(height: 26),

                ElevatedButton.icon(
                  onPressed:
                      convoyState.isSubmitting ? null : () => _submit(vehicles),
                  icon: convoyState.isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Icon(Icons.add_road_rounded, color: Colors.black),
                  label: Text(convoyState.isSubmitting
                      ? 'CREATING...'
                      : 'CREATE CONVOY & GET CODE'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
