import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/mpin_screen.dart';
import '../domain/profile_repository.dart';
import 'profile_controller.dart';

/// User Profile, Emergency Medical Card (ICE), Rider Portfolio, and QR Screen.
/// Supports a clean read-only View Mode by default and an explicit Edit Mode.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _ecNameCtrl = TextEditingController();
  final _ecPhoneCtrl = TextEditingController();
  final _ecRelationCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();

  String _gender = 'Prefer not to say';
  String _bloodGroup = 'Unknown';
  String _experienceLevel = 'intermediate';
  bool _isEditing = false;
  bool _populated = false;

  static const _genders = ['Male', 'Female', 'Other', 'Prefer not to say'];
  static const _bloodGroups = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-', 'Unknown'
  ];
  static const _experienceLevels = [
    'beginner', 'intermediate', 'expert', 'road_captain'
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(profileProvider.notifier).loadProfile();
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _ecNameCtrl.dispose();
    _ecPhoneCtrl.dispose();
    _ecRelationCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  void _syncControllersFrom(RiderProfileData p) {
    _nameCtrl.text = p.name;
    _phoneCtrl.text = p.phone;
    _addressCtrl.text = p.address;
    _ecNameCtrl.text = p.emergencyName;
    _ecPhoneCtrl.text = p.emergencyPhone;
    _ecRelationCtrl.text = p.emergencyRelation;
    _bioCtrl.text = p.bio;
    _gender = _genders.contains(p.gender) ? p.gender : 'Prefer not to say';
    _bloodGroup = _bloodGroups.contains(p.bloodGroup) ? p.bloodGroup : 'Unknown';
    _experienceLevel = _experienceLevels.contains(p.experienceLevel)
        ? p.experienceLevel
        : 'intermediate';
  }

  void _enterEditMode(RiderProfileData current) {
    _syncControllersFrom(current);
    setState(() => _isEditing = true);
  }

  void _cancelEditMode(RiderProfileData current) {
    _syncControllersFrom(current);
    _formKey.currentState?.reset();
    setState(() => _isEditing = false);
  }

  Future<void> _saveProfile(RiderProfileData current) async {
    if (!_formKey.currentState!.validate()) return;

    final updated = RiderProfileData(
      id: current.id,
      name: _nameCtrl.text.trim(),
      email: current.email,
      phone: _phoneCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      gender: _gender,
      bloodGroup: _bloodGroup,
      emergencyName: _ecNameCtrl.text.trim(),
      emergencyPhone: _ecPhoneCtrl.text.trim(),
      emergencyRelation: _ecRelationCtrl.text.trim(),
      bio: _bioCtrl.text.trim(),
      experienceLevel: _experienceLevel,
      totalRidesCount: current.totalRidesCount,
      totalDistanceKm: current.totalDistanceKm,
      longestRideKm: current.longestRideKm,
    );

    final ok = await ref.read(profileProvider.notifier).saveProfile(updated);
    if (ok && mounted) {
      setState(() => _isEditing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile & Emergency Card saved!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  void _showQrModal(RiderProfileData p) {
    final qrPayload = jsonEncode({
      'app': 'RideSync',
      'id': p.id,
      'name': p.name,
      'bloodGroup': p.bloodGroup,
      'iceName': p.emergencyName,
      'icePhone': p.emergencyPhone,
    });

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        title: const Row(
          children: [
            Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Rider Safety QR', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: QrImageView(
                data: qrPayload,
                version: QrVersions.auto,
                size: 190,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              p.name,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Blood Group: ${p.bloodGroup} • ICE: ${p.emergencyPhone.isEmpty ? "Not set" : p.emergencyPhone}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('CLOSE', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileProvider);
    final authState = ref.watch(authProvider);

    final fallbackUser = RiderProfileData.fromJson(authState.user ?? {});
    final profile = profileState.profile ?? fallbackUser;
    if (profileState.profile != null && !_populated) {
      _syncControllersFrom(profileState.profile!);
      _populated = true;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Profile' : 'Rider Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (!_isEditing)
            TextButton.icon(
              onPressed: () => _enterEditMode(profile),
              icon: const Icon(Icons.edit_rounded, color: AppColors.primary, size: 18),
              label: const Text(
                'Edit Profile',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          IconButton(
            tooltip: 'Rider QR Code',
            icon: const Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
            onPressed: () => _showQrModal(profile),
          ),
        ],
      ),
      body: profileState.isLoading && profileState.profile == null
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Profile Header Card
                      _buildProfileHeader(profile),

                      if (profileState.errorMessage != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.danger.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.danger),
                          ),
                          child: Text(
                            profileState.errorMessage!,
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ),
                      ],

                      const SizedBox(height: 22),
                      _sectionHeader('PERSONAL DETAILS'),
                      const SizedBox(height: 10),

                      if (_isEditing)
                        _buildPersonalEditFields()
                      else
                        _buildPersonalViewCard(profile),

                      const SizedBox(height: 24),
                      _sectionHeader('EMERGENCY MEDICAL CARD (ICE)'),
                      const SizedBox(height: 10),

                      if (_isEditing)
                        _buildIceEditCard(profile)
                      else
                        _buildIceViewCard(profile),

                      const SizedBox(height: 24),
                      _sectionHeader('RIDER PORTFOLIO'),
                      const SizedBox(height: 10),

                      if (_isEditing)
                        _buildPortfolioEditFields()
                      else
                        _buildPortfolioViewCard(profile),

                      const SizedBox(height: 26),

                      // Action Buttons
                      if (_isEditing) ...[
                        ElevatedButton.icon(
                          onPressed: profileState.isSaving
                              ? null
                              : () => _saveProfile(profile),
                          icon: profileState.isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    color: Colors.black,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : const Icon(Icons.check_rounded, color: Colors.black),
                          label: Text(
                              profileState.isSaving ? 'SAVING...' : 'SAVE CHANGES'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: profileState.isSaving
                              ? null
                              : () => _cancelEditMode(profile),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.close_rounded,
                              color: AppColors.textSecondary),
                          label: const Text(
                            'CANCEL',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ] else ...[
                        OutlinedButton.icon(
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
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.dialpad_rounded,
                              color: AppColors.primary),
                          label: Text(
                            authState.hasMpin
                                ? 'CHANGE COCKPIT MPIN'
                                : 'SETUP COCKPIT MPIN',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () async {
                            Navigator.of(context).pop();
                            await ref.read(authProvider.notifier).logout();
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            side: const BorderSide(color: AppColors.danger),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.logout_rounded,
                              color: AppColors.danger),
                          label: const Text(
                            'LOGOUT',
                            style: TextStyle(
                              color: AppColors.danger,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildProfileHeader(RiderProfileData profile) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _isEditing
              ? AppColors.primary.withValues(alpha: 0.6)
              : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.primary,
            child: Text(
              profile.name.isNotEmpty ? profile.name[0].toUpperCase() : 'R',
              style: const TextStyle(
                color: Colors.black,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  profile.email,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${profile.totalRidesCount} Rides • ${profile.totalDistanceKm.toStringAsFixed(0)} km',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          if (!_isEditing)
            IconButton(
              tooltip: 'Show Rider QR',
              onPressed: () => _showQrModal(profile),
              icon: const Icon(Icons.qr_code_scanner_rounded,
                  color: AppColors.primary, size: 28),
            ),
        ],
      ),
    );
  }

  Widget _buildPersonalViewCard(RiderProfileData profile) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _infoRow(Icons.person_outline, 'Full Name', profile.name),
          _divider(),
          _infoRow(Icons.email_outlined, 'Email', profile.email),
          _divider(),
          _infoRow(Icons.phone_outlined, 'Phone', profile.phone),
          _divider(),
          _infoRow(Icons.home_outlined, 'Address', profile.address),
          _divider(),
          _infoRow(Icons.wc_outlined, 'Gender', profile.gender),
        ],
      ),
    );
  }

  Widget _buildPersonalEditFields() {
    return Column(
      children: [
        TextFormField(
          controller: _nameCtrl,
          validator: Validators.validateName,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Full Name',
            prefixIcon: Icon(Icons.person_outline, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          validator: Validators.validateOptionalPhone,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Phone Number',
            prefixIcon: Icon(Icons.phone_outlined, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _addressCtrl,
          maxLines: 2,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Address',
            prefixIcon: Icon(Icons.home_outlined, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _gender,
          dropdownColor: AppColors.cardSurface,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Gender',
            prefixIcon: Icon(Icons.wc_outlined, color: AppColors.primary),
          ),
          items: _genders
              .map((g) => DropdownMenuItem(value: g, child: Text(g)))
              .toList(),
          onChanged: (val) => setState(() => _gender = val ?? _gender),
        ),
      ],
    );
  }

  Widget _buildIceViewCard(RiderProfileData profile) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: profile.isIceIncomplete
              ? AppColors.danger.withValues(alpha: 0.7)
              : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          _infoRow(Icons.bloodtype_outlined, 'Blood Group', profile.bloodGroup,
              iconColor: AppColors.danger),
          _divider(),
          _infoRow(Icons.contact_emergency_outlined, 'Emergency Contact',
              profile.emergencyName,
              iconColor: AppColors.danger),
          _divider(),
          _infoRow(Icons.phone_in_talk_outlined, 'Emergency Phone',
              profile.emergencyPhone,
              iconColor: AppColors.danger),
          _divider(),
          _infoRow(Icons.people_outline, 'Relation', profile.emergencyRelation,
              iconColor: AppColors.danger),
        ],
      ),
    );
  }

  Widget _buildIceEditCard(RiderProfileData profile) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: profile.isIceIncomplete
              ? AppColors.danger.withValues(alpha: 0.7)
              : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          DropdownButtonFormField<String>(
            initialValue: _bloodGroup,
            dropdownColor: AppColors.cardSurface,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Blood Group',
              prefixIcon: Icon(Icons.bloodtype_outlined, color: AppColors.danger),
            ),
            items: _bloodGroups
                .map((bg) => DropdownMenuItem(value: bg, child: Text(bg)))
                .toList(),
            onChanged: (val) => setState(() => _bloodGroup = val ?? _bloodGroup),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _ecNameCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Emergency Contact Name',
              prefixIcon:
                  Icon(Icons.contact_emergency_outlined, color: AppColors.danger),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _ecPhoneCtrl,
            keyboardType: TextInputType.phone,
            validator: Validators.validateOptionalPhone,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Emergency Contact Phone',
              prefixIcon:
                  Icon(Icons.phone_in_talk_outlined, color: AppColors.danger),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _ecRelationCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Relation (e.g. Father, Spouse)',
              prefixIcon: Icon(Icons.people_outline, color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortfolioViewCard(RiderProfileData profile) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _infoRow(Icons.workspace_premium_outlined, 'Experience Level',
              profile.experienceLevel.toUpperCase()),
          _divider(),
          _infoRow(Icons.edit_note_rounded, 'Rider Bio', profile.bio),
        ],
      ),
    );
  }

  Widget _buildPortfolioEditFields() {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          initialValue: _experienceLevel,
          dropdownColor: AppColors.cardSurface,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Experience Level',
            prefixIcon:
                Icon(Icons.workspace_premium_outlined, color: AppColors.primary),
          ),
          items: _experienceLevels
              .map((lvl) =>
                  DropdownMenuItem(value: lvl, child: Text(lvl.toUpperCase())))
              .toList(),
          onChanged: (val) =>
              setState(() => _experienceLevel = val ?? _experienceLevel),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _bioCtrl,
          maxLines: 3,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Rider Bio',
            prefixIcon: Icon(Icons.edit_note_rounded, color: AppColors.primary),
          ),
        ),
      ],
    );
  }

  Widget _infoRow(IconData icon, String label, String value,
      {Color iconColor = AppColors.primary}) {
    final isEmpty = value.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isEmpty ? 'Not provided' : value,
                  style: TextStyle(
                    color: isEmpty ? AppColors.textDisabled : Colors.white,
                    fontSize: 14,
                    fontWeight: isEmpty ? FontWeight.normal : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return const Divider(color: AppColors.border, height: 1);
  }

  Widget _sectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
        color: AppColors.textSecondary,
      ),
    );
  }
}
