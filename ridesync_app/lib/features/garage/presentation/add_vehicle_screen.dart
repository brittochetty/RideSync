import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../domain/vehicle_repository.dart';
import 'vehicle_controller.dart';

/// Screen for registering a new vehicle or editing an existing one.
/// Includes quick-pick catalog suggestions and optional Insurance/PUC tracking.
class AddVehicleScreen extends ConsumerStatefulWidget {
  final String initialType;
  final Vehicle? existingVehicle;

  const AddVehicleScreen({
    super.key,
    this.initialType = 'bike',
    this.existingVehicle,
  });

  @override
  ConsumerState<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends ConsumerState<AddVehicleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _makeCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _regCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();
  final _ccCtrl = TextEditingController();
  final _insProviderCtrl = TextEditingController();
  final _insPolicyCtrl = TextEditingController();

  late String _selectedType;
  String _fuelType = 'petrol';
  bool _isPrimary = false;
  DateTime? _insuranceExpiry;
  DateTime? _pucExpiry;
  List<VehicleSpec> _catalog = [];

  bool get _isEditing => widget.existingVehicle != null;
  bool get _isCycle => _selectedType == 'cycle';

  @override
  void initState() {
    super.initState();
    final existing = widget.existingVehicle;
    _selectedType = existing?.type ?? widget.initialType.toLowerCase();
    if (existing != null) {
      _makeCtrl.text = existing.make;
      _modelCtrl.text = existing.model;
      _regCtrl.text = existing.registrationNumber;
      if (existing.year != null) _yearCtrl.text = '${existing.year}';
      if (existing.engineCc != null) _ccCtrl.text = '${existing.engineCc}';
      _fuelType = existing.fuelType;
      _isPrimary = existing.isPrimary;
      _insProviderCtrl.text = existing.insuranceProvider;
      _insPolicyCtrl.text = existing.insurancePolicyNumber;
      _insuranceExpiry = existing.insuranceExpiryDate;
      _pucExpiry = existing.pucExpiryDate;
    } else if (_selectedType == 'cycle') {
      _fuelType = 'manual_pedal';
    }
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    final specs =
        await ref.read(vehicleProvider.notifier).getSpecsCatalog(_selectedType);
    if (mounted) {
      setState(() => _catalog = specs);
    }
  }

  @override
  void dispose() {
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _regCtrl.dispose();
    _yearCtrl.dispose();
    _ccCtrl.dispose();
    _insProviderCtrl.dispose();
    _insPolicyCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isInsurance}) async {
    final now = DateTime.now();
    final initial = (isInsurance ? _insuranceExpiry : _pucExpiry) ??
        now.add(const Duration(days: 180));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) {
      setState(() {
        if (isInsurance) {
          _insuranceExpiry = picked;
        } else {
          _pucExpiry = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final vehicle = Vehicle(
      id: widget.existingVehicle?.id ?? '',
      type: _selectedType,
      make: _makeCtrl.text.trim(),
      model: _modelCtrl.text.trim(),
      year: int.tryParse(_yearCtrl.text.trim()),
      registrationNumber: _isCycle ? '' : _regCtrl.text.trim().toUpperCase(),
      engineCc: _isCycle ? 0 : int.tryParse(_ccCtrl.text.trim()),
      fuelType: _isCycle ? 'manual_pedal' : _fuelType,
      insuranceProvider: _insProviderCtrl.text.trim(),
      insurancePolicyNumber: _insPolicyCtrl.text.trim(),
      insuranceExpiryDate: _insuranceExpiry,
      pucExpiryDate: _pucExpiry,
      isPrimary: _isPrimary,
    );

    final notifier = ref.read(vehicleProvider.notifier);
    final ok = _isEditing
        ? await notifier.updateVehicle(widget.existingVehicle!.id, vehicle)
        : await notifier.addVehicle(vehicle);

    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing
              ? 'Vehicle updated!'
              : '${vehicle.make} ${vehicle.model} added to garage!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicleState = ref.watch(vehicleProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Vehicle' : 'Register Vehicle'),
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
                if (vehicleState.errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.danger),
                    ),
                    child: Text(
                      vehicleState.errorMessage!,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Category Selector
                const Text(
                  'VEHICLE CATEGORY',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _typeChip('bike', 'Bike', Icons.two_wheeler_rounded),
                    const SizedBox(width: 10),
                    _typeChip('car', 'Car', Icons.directions_car_rounded),
                    const SizedBox(width: 10),
                    _typeChip('cycle', 'Cycle', Icons.pedal_bike_rounded),
                  ],
                ),

                // Quick-Pick Popular Models
                if (!_isEditing && _catalog.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'QUICK PICK POPULAR MODELS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _catalog.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (ctx, i) {
                        final spec = _catalog[i];
                        return ActionChip(
                          backgroundColor: AppColors.cardSurface,
                          side: const BorderSide(color: AppColors.border),
                          label: Text(
                            '${spec.make} ${spec.model}',
                            style: const TextStyle(
                                color: AppColors.primary, fontSize: 12),
                          ),
                          onPressed: () {
                            setState(() {
                              _makeCtrl.text = spec.make;
                              _modelCtrl.text = spec.model;
                              if (spec.engineCc > 0) {
                                _ccCtrl.text = '${spec.engineCc}';
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                TextFormField(
                  controller: _makeCtrl,
                  validator: (v) =>
                      Validators.validateRequiredText(v, 'Vehicle Make'),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: _isCycle
                        ? 'Brand (e.g. Trek, Firefox)'
                        : 'Make (e.g. Royal Enfield, Hyundai)',
                    prefixIcon: const Icon(Icons.precision_manufacturing_outlined,
                        color: AppColors.primary),
                  ),
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _modelCtrl,
                  validator: (v) =>
                      Validators.validateRequiredText(v, 'Vehicle Model'),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: _isCycle
                        ? 'Model (e.g. Marlin 7)'
                        : 'Model (e.g. Classic 350, Creta)',
                    prefixIcon: const Icon(Icons.directions_bike_rounded,
                        color: AppColors.primary),
                  ),
                ),

                if (!_isCycle) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _regCtrl,
                    textCapitalization: TextCapitalization.characters,
                    validator: (v) =>
                        Validators.validateRegistration(v, isCycle: false),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Registration Number (e.g. MH02AB1234)',
                      prefixIcon: Icon(Icons.badge_outlined,
                          color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _fuelType == 'manual_pedal' ? 'petrol' : _fuelType,
                    dropdownColor: AppColors.cardSurface,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Fuel Type',
                      prefixIcon: Icon(Icons.local_gas_station_outlined,
                          color: AppColors.primary),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'petrol', child: Text('Petrol')),
                      DropdownMenuItem(value: 'diesel', child: Text('Diesel')),
                      DropdownMenuItem(value: 'electric', child: Text('Electric (EV)')),
                    ],
                    onChanged: (val) =>
                        setState(() => _fuelType = val ?? 'petrol'),
                  ),
                ],

                const SizedBox(height: 14),
                SwitchListTile(
                  value: _isPrimary,
                  activeThumbColor: AppColors.primary,
                  tileColor: AppColors.cardSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  title: const Text(
                    'Set as Primary Vehicle',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Auto-selected for rides & dashboard',
                    style:
                        TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  onChanged: (val) => setState(() => _isPrimary = val),
                ),

                const SizedBox(height: 16),

                // Optional Insurance, PUC & Specs (for Garage & Non-Riders)
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: ExpansionTile(
                    iconColor: AppColors.primary,
                    collapsedIconColor: AppColors.textSecondary,
                    title: const Text(
                      'Insurance, PUC & Specs (Optional)',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: const Text(
                      'Track policy expiry, PUC renewal & engine CC',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 11),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _yearCtrl,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(color: Colors.white),
                              decoration: const InputDecoration(labelText: 'Year'),
                            ),
                          ),
                          if (!_isCycle) ...[
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _ccCtrl,
                                keyboardType: TextInputType.number,
                                style: const TextStyle(color: Colors.white),
                                decoration:
                                    const InputDecoration(labelText: 'Engine CC'),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _insProviderCtrl,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Insurance Provider (e.g. Acko, HDFC)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _insPolicyCtrl,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Policy Number',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _datePickerTile(
                              label: 'Insurance Expiry',
                              date: _insuranceExpiry,
                              onTap: () => _pickDate(isInsurance: true),
                            ),
                          ),
                          if (!_isCycle) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: _datePickerTile(
                                label: 'PUC Expiry',
                                date: _pucExpiry,
                                onTap: () => _pickDate(isInsurance: false),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                ElevatedButton.icon(
                  onPressed: vehicleState.isSaving ? null : _submit,
                  icon: vehicleState.isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Icon(Icons.check_rounded, color: Colors.black),
                  label: Text(vehicleState.isSaving
                      ? 'SAVING...'
                      : (_isEditing ? 'UPDATE VEHICLE' : 'SAVE VEHICLE')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _typeChip(String typeKey, String label, IconData icon) {
    final selected = _selectedType == typeKey;
    return Expanded(
      child: InkWell(
        onTap: _isEditing
            ? null
            : () {
                setState(() {
                  _selectedType = typeKey;
                  if (typeKey == 'cycle') _fuelType = 'manual_pedal';
                });
                _loadCatalog();
              },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.cardSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: selected ? Colors.black : AppColors.textSecondary),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.black : AppColors.textSecondary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _datePickerTile({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    final text = date == null
        ? 'Select date'
        : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 11)),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.calendar_today_rounded,
                    size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(text,
                    style: const TextStyle(color: Colors.white, fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
