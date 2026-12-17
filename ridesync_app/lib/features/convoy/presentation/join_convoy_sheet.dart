import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../garage/presentation/add_vehicle_screen.dart';
import '../../garage/presentation/vehicle_controller.dart';
import 'convoy_controller.dart';
import 'convoy_lobby_screen.dart';

/// Bottom sheet for joining an existing convoy using a 6-digit ride code.
class JoinConvoySheet extends ConsumerStatefulWidget {
  final String? prefilledCode;

  const JoinConvoySheet({super.key, this.prefilledCode});

  @override
  ConsumerState<JoinConvoySheet> createState() => _JoinConvoySheetState();
}

class _JoinConvoySheetState extends ConsumerState<JoinConvoySheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeCtrl;
  String? _selectedVehicleId;

  @override
  void initState() {
    super.initState();
    _codeCtrl = TextEditingController(text: widget.prefilledCode ?? '');
    _selectedVehicleId = ref.read(vehicleProvider).activeVehicle?.id;
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final ride = await ref.read(convoyProvider.notifier).joinRide(
          rideCode: _codeCtrl.text.trim().toUpperCase(),
          vehicleId: _selectedVehicleId,
        );

    if (ride != null && mounted) {
      Navigator.of(context).pop();
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ConvoyLobbyScreen(initialRide: ride)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final convoyState = ref.watch(convoyProvider);
    final vehicles = ref.watch(vehicleProvider).vehicles;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: const BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Join Convoy',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Enter the 6-digit code shared by your convoy leader.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 16),

              if (convoyState.errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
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
                const SizedBox(height: 12),
              ],

              TextFormField(
                controller: _codeCtrl,
                textCapitalization: TextCapitalization.characters,
                maxLength: 6,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 4,
                ),
                validator: (v) {
                  if (v == null || v.trim().length < 6) {
                    return 'Enter a valid 6-character code';
                  }
                  return null;
                },
                decoration: const InputDecoration(
                  labelText: '6-Digit Ride Code',
                  counterText: '',
                  prefixIcon: Icon(Icons.qr_code_rounded,
                      color: AppColors.primary),
                ),
              ),
              const SizedBox(height: 14),

              if (vehicles.isEmpty)
                OutlinedButton.icon(
                  onPressed: () async {
                    final added = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                          builder: (_) => const AddVehicleScreen()),
                    );
                    if (added == true && mounted) {
                      setState(() {
                        _selectedVehicleId =
                            ref.read(vehicleProvider).activeVehicle?.id;
                      });
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  icon: const Icon(Icons.add_rounded, color: AppColors.primary),
                  label: const Text(
                    'Optional: Register a Vehicle First',
                    style: TextStyle(color: AppColors.primary),
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: _selectedVehicleId,
                  dropdownColor: AppColors.cardSurface,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Select Your Vehicle',
                    prefixIcon: Icon(Icons.two_wheeler_rounded,
                        color: AppColors.primary),
                  ),
                  items: vehicles
                      .map((v) => DropdownMenuItem(
                            value: v.id,
                            child: Text(
                              v.registrationNumber.isNotEmpty
                                  ? '${v.make} ${v.model} (${v.registrationNumber})'
                                  : '${v.make} ${v.model}',
                            ),
                          ))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedVehicleId = val),
                ),

              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: convoyState.isSubmitting ? null : _submit,
                child: convoyState.isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.black,
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Text('JOIN CONVOY'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
