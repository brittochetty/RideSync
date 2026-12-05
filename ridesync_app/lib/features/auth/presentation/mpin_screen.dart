import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import 'auth_controller.dart';

/// Screen mode for the MPIN component.
enum MpinMode {
  /// Prompting user to set up their 4-digit MPIN for the first time.
  setup,

  /// Prompting user to enter their existing 4-digit MPIN to unlock cockpit.
  unlock,
}

/// Glove-friendly 4-digit numeric keypad screen for rapid cockpit access.
/// Designed for high visibility and easy touch on handlebar-mounted devices.
class MpinScreen extends ConsumerStatefulWidget {
  final MpinMode mode;
  final VoidCallback? onUnlocked;

  const MpinScreen({
    super.key,
    this.mode = MpinMode.unlock,
    this.onUnlocked,
  });

  @override
  ConsumerState<MpinScreen> createState() => _MpinScreenState();
}

class _MpinScreenState extends ConsumerState<MpinScreen> {
  final List<String> _enteredDigits = [];
  String? _errorMessage;
  bool _isProcessing = false;

  void _onKeyPressed(String value) {
    if (_isProcessing || _enteredDigits.length >= 4) return;

    setState(() {
      _errorMessage = null;
      _enteredDigits.add(value);
    });

    if (_enteredDigits.length == 4) {
      _handleMpinComplete();
    }
  }

  void _onBackspace() {
    if (_isProcessing || _enteredDigits.isEmpty) return;
    setState(() {
      _errorMessage = null;
      _enteredDigits.removeLast();
    });
  }

  void _onClear() {
    if (_isProcessing || _enteredDigits.isEmpty) return;
    setState(() {
      _errorMessage = null;
      _enteredDigits.clear();
    });
  }

  Future<void> _handleMpinComplete() async {
    final pin = _enteredDigits.join();

    // Security: Validate 4 numeric digits format
    final validationError = Validators.validateMpin(pin);
    if (validationError != null) {
      setState(() {
        _errorMessage = validationError;
        _enteredDigits.clear();
      });
      return;
    }

    setState(() => _isProcessing = true);
    final controller = ref.read(authProvider.notifier);

    if (widget.mode == MpinMode.setup) {
      await controller.saveMpin(pin);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cockpit MPIN successfully created!'),
            backgroundColor: AppColors.success,
          ),
        );
        widget.onUnlocked?.call();
      }
    } else {
      final isValid = await controller.verifyMpin(pin);
      if (!isValid) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Incorrect PIN. Please try again.';
            _enteredDigits.clear();
            _isProcessing = false;
          });
        }
        return;
      }

      if (mounted) {
        widget.onUnlocked?.call();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final riderName = authState.user?['name'] ?? 'Rider';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Top Brand Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 12,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: const Text(
                    'RIDESYNC COCKPIT',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                      letterSpacing: 2,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Greeting & Prompt
                Text(
                  widget.mode == MpinMode.setup
                      ? 'Set Up Cockpit MPIN'
                      : 'Welcome back, $riderName',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.mode == MpinMode.setup
                      ? 'Create a 4-digit PIN for quick glove-friendly unlock'
                      : 'Enter your 4-digit PIN to access cockpit',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 32),

                // 4 Circular Digit Indicators
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (index) {
                    final isFilled = index < _enteredDigits.length;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isFilled ? AppColors.primary : Colors.transparent,
                        border: Border.all(
                          color: isFilled ? AppColors.primary : AppColors.border,
                          width: 2,
                        ),
                        boxShadow: isFilled
                            ? [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.5),
                                  blurRadius: 10,
                                  spreadRadius: 1,
                                ),
                              ]
                            : null,
                      ),
                    );
                  }),
                ),

                const SizedBox(height: 20),

                // Error Message Banner
                if (_errorMessage != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.danger),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),

                const SizedBox(height: 16),

                // Glove-Friendly Keypad (3x4 Grid)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Column(
                    children: [
                      _buildKeypadRow(['1', '2', '3']),
                      const SizedBox(height: 14),
                      _buildKeypadRow(['4', '5', '6']),
                      const SizedBox(height: 14),
                      _buildKeypadRow(['7', '8', '9']),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildActionButton(
                            icon: Icons.clear_all_rounded,
                            label: 'Clear',
                            onTap: _onClear,
                          ),
                          _buildNumberKey('0'),
                          _buildActionButton(
                            icon: Icons.backspace_outlined,
                            label: 'Back',
                            onTap: _onBackspace,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Fallback: Login with Password instead
                if (widget.mode == MpinMode.unlock)
                  TextButton.icon(
                    onPressed: () {
                      ref.read(authProvider.notifier).logout();
                    },
                    icon: const Icon(Icons.lock_open_rounded, color: AppColors.primary, size: 18),
                    label: const Text(
                      'Sign in with Password instead',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadRow(List<String> keys) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: keys.map((key) => _buildNumberKey(key)).toList(),
    );
  }

  Widget _buildNumberKey(String number) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onKeyPressed(number),
        borderRadius: BorderRadius.circular(34),
        splashColor: AppColors.primary.withValues(alpha: 0.3),
        child: Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.cardSurface,
            border: Border.all(color: AppColors.border, width: 1.5),
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(34),
        child: Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceSubtle,
            border: Border.all(color: AppColors.border, width: 1.2),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: AppColors.textSecondary, size: 22),
        ),
      ),
    );
  }
}
