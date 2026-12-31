import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../services/sandbox_payment_service.dart';

class SandboxOtpSheet extends StatefulWidget {
  final Future<void> Function() onSuccess;

  const SandboxOtpSheet({super.key, required this.onSuccess});

  @override
  State<SandboxOtpSheet> createState() => _SandboxOtpSheetState();
}

class _SandboxOtpSheetState extends State<SandboxOtpSheet> {
  final _otpCtrl = TextEditingController();
  final _service = SandboxPaymentService();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final val = _otpCtrl.text.trim();
    if (val.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final success = await _service.simulateWalletOtp(val);

    if (!mounted) return;

    if (success) {
      await widget.onSuccess();
      if (mounted) Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isLoading = false;
        _error = 'Invalid OTP. Try 123456 for success.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        top: 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'E-Wallet Authentication',
            style: AppTypography.serifLg(),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Enter the 6-digit OTP sent to your simulated device.',
            style: AppTypography.uiBody(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _otpCtrl,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: AppTypography.serifXl().copyWith(letterSpacing: 8),
            decoration: InputDecoration(
              hintText: '000000',
              errorText: _error,
              counterText: '',
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: () {
                _otpCtrl.text = '123456';
              },
              child: const Text('Auto-fill 123456 (Sandbox)'),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _isLoading ? null : _verify,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Verify & Pay'),
          ),
        ],
      ),
    );
  }
}
