import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/widgets/premium_cta_button.dart';
import '../models/subscription_models.dart';
import '../services/sandbox_payment_service.dart';
import '../widgets/sandbox_otp_sheet.dart';
import '../widgets/membership_activated_dialog.dart';

class BecomeMemberScreen extends StatefulWidget {
  const BecomeMemberScreen({super.key});

  @override
  State<BecomeMemberScreen> createState() => _BecomeMemberScreenState();
}

class _BecomeMemberScreenState extends State<BecomeMemberScreen> {
  SubscriptionPlan _selectedPlan = SubscriptionPlan.yearly;
  PaymentMethod _paymentMethod = PaymentMethod.creditCard;

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  final _cardCtrl = TextEditingController();
  final _mmYyCtrl = TextEditingController();
  final _cvvCtrl = TextEditingController();

  bool _obscurePass = true;
  bool _isProcessing = false;

  final _paymentService = SandboxPaymentService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.isAuthenticated && auth.currentUser != null) {
        _nameCtrl.text = auth.currentUser!.fullName;
        _emailCtrl.text = auth.currentUser!.email;
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _cardCtrl.dispose();
    _mmYyCtrl.dispose();
    _cvvCtrl.dispose();
    super.dispose();
  }

  double get _amountDue =>
      _selectedPlan == SubscriptionPlan.yearly ? 100.0 : 10.0;

  void _showError(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Payment Failed'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Try Another Card'),
          ),
        ],
      ),
    );
  }

  Future<void> _processPayment() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isProcessing = true);

    if (_paymentMethod == PaymentMethod.creditCard) {
      final error = await _paymentService.simulateCardPayment(
        cardNumber: _cardCtrl.text,
        mmYy: _mmYyCtrl.text,
        cvv: _cvvCtrl.text,
      );

      if (!mounted) return;

      if (error != null) {
        setState(() => _isProcessing = false);
        _showError(error);
        return;
      }

      await _activateMembership();
    } else {
      // E-Wallet
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.bgSurface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => SandboxOtpSheet(
          onSuccess: () async {
            await _activateMembership();
          },
        ),
      ).then((_) {
        if (mounted) setState(() => _isProcessing = false);
      });
    }
  }

  Future<void> _activateMembership() async {
    final auth = context.read<AuthProvider>();

    final tx = PaymentTransaction(
      receiptId:
          'JT-REC-${DateTime.now().toIso8601String().replaceAll(RegExp(r'[^0-9]'), '').substring(0, 8)}-${(1000 + DateTime.now().millisecond % 9000)}',
      plan: _selectedPlan,
      amount: _amountDue,
      method: _paymentMethod,
      maskedSource: _paymentMethod == PaymentMethod.creditCard
          ? '**** ${_cardCtrl.text.trim().substring(_cardCtrl.text.trim().length > 4 ? _cardCtrl.text.trim().length - 4 : 0)}'
          : 'E-Wallet',
      status: 'success',
      paidAt: DateTime.now(),
      validUntil: DateTime.now().add(
        _selectedPlan == SubscriptionPlan.yearly
            ? const Duration(days: 365)
            : const Duration(days: 30),
      ),
    );

    await auth.activateMembership(
      plan: _selectedPlan,
      transaction: tx,
      fullName: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
    );

    if (!mounted) return;

    setState(() => _isProcessing = false);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          MembershipActivatedDialog(user: auth.currentUser!, transaction: tx),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        title: Text(
          'Become a Member',
          style: AppTypography.serifXl().copyWith(fontSize: 22),
        ),
      ),
      body: _isProcessing
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.brandTerracotta,
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildStepHeader('STEP 1 · CHOOSE YOUR PLAN'),
                    const SizedBox(height: 12),
                    _buildPlanSelector(),
                    const SizedBox(height: 16),
                    _buildBenefitsAccordion(),

                    const SizedBox(height: 32),
                    _buildStepHeader('STEP 2 · ACCOUNT INFO'),
                    const SizedBox(height: 12),
                    _buildAccountInfo(auth.isAuthenticated),

                    const SizedBox(height: 32),
                    _buildStepHeader('STEP 3 · SIMULATED PAYMENT'),
                    const SizedBox(height: 12),
                    _buildPaymentSection(),

                    const SizedBox(height: 32),
                    PremiumCtaButton(
                      label:
                          'Pay \$${_amountDue.toStringAsFixed(0)} & Activate Membership →',
                      subText: 'Simulated sandbox checkout · Instant access · Cancel anytime',
                      onPressed: _processPayment,
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStepHeader(String title) {
    return Text(
      title,
      style: AppTypography.mono(
        color: AppColors.brandTerracotta,
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ).copyWith(letterSpacing: 1.5),
    );
  }

  Widget _buildPlanSelector() {
    return Row(
      children: [
        Expanded(child: _buildPlanCard(SubscriptionPlan.monthly)),
        const SizedBox(width: 12),
        Expanded(child: _buildPlanCard(SubscriptionPlan.yearly)),
      ],
    );
  }

  Widget _buildPlanCard(SubscriptionPlan plan) {
    final isSelected = _selectedPlan == plan;
    final isYearly = plan == SubscriptionPlan.yearly;

    return GestureDetector(
      onTap: () => setState(() => _selectedPlan = plan),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.bgSurface : AppColors.bgParchment,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.brandTerracotta
                : AppColors.borderHairline,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.brandTerracotta.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isYearly ? 'YEARLY' : 'MONTHLY',
                  style: AppTypography.mono(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isYearly ? '\$100' : '\$10',
                      style: AppTypography.serifXl().copyWith(
                        fontSize: 28,
                        height: 1,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4, left: 4),
                      child: Text(
                        isYearly ? '/ year' : '/ month',
                        style: AppTypography.uiBody(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  isYearly
                      ? '~\$8.33/mo · Best value'
                      : 'Flexible monthly access',
                  style: AppTypography.uiBody(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
            if (isYearly)
              Positioned(
                top: -24,
                right: -8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFC58322),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'SAVE \$20',
                    style: AppTypography.mono(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBenefitsAccordion() {
    return Card(
      color: AppColors.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.borderHairline),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: Text(
            'Compare Guest vs. Member Benefits',
            style: AppTypography.uiBody(fontWeight: FontWeight.w600),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            _buildBenefitRow('All Members-Only Recipes & Tips'),
            _buildBenefitRow('Publish & Manage Your Own Posts'),
            _buildBenefitRow('Full Community Access'),
          ],
        ),
      ),
    );
  }

  Widget _buildBenefitRow(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: AppColors.accentSage,
            size: 18,
          ),
          const SizedBox(width: 8),
          Text(text, style: AppTypography.uiBody(fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildAccountInfo(bool isAuthenticated) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel('Full Name'),
          TextFormField(
            controller: _nameCtrl,
            enabled: !isAuthenticated,
            validator: (v) => v!.trim().isEmpty ? 'Required' : null,
            decoration: const InputDecoration(hintText: 'Minh Anh Tran'),
          ),
          const SizedBox(height: 16),
          _buildLabel('Email Address'),
          TextFormField(
            controller: _emailCtrl,
            enabled: !isAuthenticated,
            validator: (v) => v!.trim().isEmpty || !v.contains('@')
                ? 'Valid email required'
                : null,
            decoration: const InputDecoration(hintText: 'minhanh@example.com'),
          ),
          if (!isAuthenticated) ...[
            const SizedBox(height: 16),
            _buildLabel('Password'),
            TextFormField(
              controller: _passwordCtrl,
              obscureText: _obscurePass,
              validator: (v) => v!.trim().length < 6 ? 'Min 6 chars' : null,
              decoration: InputDecoration(
                hintText: 'Create a strong password',
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePass
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _obscurePass = !_obscurePass),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: AppTypography.uiLabel()),
    );
  }

  Widget _buildPaymentSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.bgInputFill,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildTabButton(
                    'Credit Card',
                    PaymentMethod.creditCard,
                  ),
                ),
                Expanded(
                  child: _buildTabButton('E-Wallet', PaymentMethod.eWallet),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (_paymentMethod == PaymentMethod.creditCard)
            _buildCreditCardForm()
          else
            _buildEWalletForm(),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total due today:',
                style: AppTypography.uiBody(fontWeight: FontWeight.w600),
              ),
              Text(
                '\$${_amountDue.toStringAsFixed(2)}',
                style: AppTypography.serifLg().copyWith(
                  color: AppColors.brandTerracotta,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String title, PaymentMethod method) {
    final isSelected = _paymentMethod == method;
    return GestureDetector(
      onTap: () => setState(() => _paymentMethod = method),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.brandTerracotta : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          style: AppTypography.uiBody(
            color: isSelected ? Colors.white : AppColors.textSecondary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildCreditCardForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildLabel('Card Number'),
            Row(
              children: [
                GestureDetector(
                  onTap: () => _cardCtrl.text = '4242 4242 4242 4242',
                  child: Text(
                    'Test Success',
                    style: AppTypography.uiLabel(color: AppColors.accentSage),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _cardCtrl.text = '4000 0000 0000 0002',
                  child: Text(
                    'Test Declined',
                    style: AppTypography.uiLabel(color: AppColors.statusDanger),
                  ),
                ),
              ],
            ),
          ],
        ),
        TextFormField(
          controller: _cardCtrl,
          keyboardType: TextInputType.number,
          validator: (v) {
            if (_paymentMethod != PaymentMethod.creditCard) return null;
            if (v!.trim().isEmpty) return 'Required';
            return null;
          },
          decoration: const InputDecoration(hintText: '0000 0000 0000 0000'),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('MM / YY'),
                  TextFormField(
                    controller: _mmYyCtrl,
                    keyboardType: TextInputType.datetime,
                    validator: (v) {
                      if (_paymentMethod != PaymentMethod.creditCard)
                        return null;
                      if (v!.trim().isEmpty) return 'Required';
                      return null;
                    },
                    decoration: const InputDecoration(hintText: '12/28'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('CVV'),
                  TextFormField(
                    controller: _cvvCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 3,
                    validator: (v) {
                      if (_paymentMethod != PaymentMethod.creditCard)
                        return null;
                      if (v!.trim().isEmpty) return 'Required';
                      return null;
                    },
                    decoration: const InputDecoration(
                      hintText: '123',
                      counterText: '',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEWalletForm() {
    return Column(
      children: [
        Container(
          width: 160,
          height: 160,
          decoration: BoxDecoration(
            color: AppColors.bgInputFill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderHairline),
          ),
          child: const Icon(
            Icons.qr_code_2_rounded,
            size: 100,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Scan QR or approve in your E-Wallet app',
          style: AppTypography.uiBody(),
        ),
        const SizedBox(height: 8),
        Text(
          'Order ID: SIM-9981-EW',
          style: AppTypography.mono(
            color: AppColors.textSecondary,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Expires in 05:00',
          style: AppTypography.mono(
            color: AppColors.brandTerracotta,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
