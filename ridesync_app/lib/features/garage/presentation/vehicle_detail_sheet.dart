import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/vehicle_repository.dart';
import 'add_vehicle_screen.dart';
import 'vehicle_controller.dart';

/// Bottom sheet displaying saved vehicle details, insurance/PUC alerts, and quick actions.
class VehicleDetailSheet extends ConsumerWidget {
  final Vehicle vehicle;

  const VehicleDetailSheet({super.key, required this.vehicle});

  String _formatDate(DateTime? d) {
    if (d == null) return 'Not set';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSaving = ref.watch(vehicleProvider).isSaving;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      decoration: const BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primary,
                child: Icon(
                  vehicle.type == 'car'
                      ? Icons.directions_car_rounded
                      : (vehicle.type == 'cycle'
                          ? Icons.pedal_bike_rounded
                          : Icons.two_wheeler_rounded),
                  color: Colors.black,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${vehicle.make} ${vehicle.model}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      vehicle.registrationNumber.isNotEmpty
                          ? '${vehicle.registrationNumber} • ${vehicle.fuelType.toUpperCase()}'
                          : vehicle.type.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (vehicle.isPrimary)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: const Text(
                    'PRIMARY',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _detailRow(
                  'Insurance',
                  vehicle.insuranceProvider.isNotEmpty
                      ? '${vehicle.insuranceProvider} (Exp: ${_formatDate(vehicle.insuranceExpiryDate)})'
                      : 'Exp: ${_formatDate(vehicle.insuranceExpiryDate)}',
                  alert: vehicle.hasInsuranceAlert,
                ),
                if (vehicle.type != 'cycle') ...[
                  const Divider(color: AppColors.border, height: 16),
                  _detailRow(
                    'PUC Validity',
                    _formatDate(vehicle.pucExpiryDate),
                    alert: vehicle.hasPucAlert,
                  ),
                ],
                if (vehicle.engineCc != null && vehicle.engineCc! > 0) ...[
                  const Divider(color: AppColors.border, height: 16),
                  _detailRow('Engine', '${vehicle.engineCc} cc'),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              if (!vehicle.isPrimary)
                Expanded(
                  child: ElevatedButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                            final promoted = Vehicle(
                              id: vehicle.id,
                              type: vehicle.type,
                              make: vehicle.make,
                              model: vehicle.model,
                              year: vehicle.year,
                              registrationNumber: vehicle.registrationNumber,
                              engineCc: vehicle.engineCc,
                              fuelType: vehicle.fuelType,
                              insuranceProvider: vehicle.insuranceProvider,
                              insurancePolicyNumber:
                                  vehicle.insurancePolicyNumber,
                              insuranceExpiryDate: vehicle.insuranceExpiryDate,
                              pucExpiryDate: vehicle.pucExpiryDate,
                              isPrimary: true,
                            );
                            final ok = await ref
                                .read(vehicleProvider.notifier)
                                .updateVehicle(vehicle.id, promoted);
                            if (ok && context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                    child: const Text('SET PRIMARY', style: TextStyle(fontSize: 13)),
                  ),
                ),
              if (!vehicle.isPrimary) const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.of(context).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  AddVehicleScreen(existingVehicle: vehicle),
                            ),
                          );
                        },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.edit_rounded,
                      color: AppColors.primary, size: 18),
                  label: const Text('EDIT',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                tooltip: 'Delete Vehicle',
                onPressed: isSaving
                    ? null
                    : () async {
                        final ok = await ref
                            .read(vehicleProvider.notifier)
                            .deleteVehicle(vehicle.id);
                        if (ok && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                icon: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.danger),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool alert = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        Row(
          children: [
            if (alert)
              const Padding(
                padding: EdgeInsets.only(right: 6),
                child: Icon(Icons.warning_amber_rounded,
                    color: AppColors.warning, size: 16),
              ),
            Text(
              value,
              style: TextStyle(
                color: alert ? AppColors.warning : Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
