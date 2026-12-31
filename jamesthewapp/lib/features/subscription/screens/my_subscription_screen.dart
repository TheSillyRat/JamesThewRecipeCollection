import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/auth_provider.dart';
import '../models/subscription_models.dart';

class MySubscriptionScreen extends StatelessWidget {
  const MySubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    final history = auth.billingHistory;

    if (user == null || (!auth.isMember && !auth.isAdmin)) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Subscription')),
        body: const Center(child: Text('You are not an active member.')),
      );
    }

    final isYearly = user.subscriptionPlan == SubscriptionPlan.yearly.name;
    final expiresAt = user.subscriptionExpiresAt;
    final isExpired = auth.isExpiredMember;
    final dateFormat = DateFormat('MMM dd, yyyy');

    int remainingDays = 0;
    if (expiresAt != null && !isExpired) {
      remainingDays = expiresAt.difference(DateTime.now()).inDays;
    }

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        title: Text(
          'My Subscription',
          style: AppTypography.serifXl().copyWith(fontSize: 22),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'CURRENT PLAN',
            style: AppTypography.kicker(color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isExpired
                  ? AppColors.statusWarningTint
                  : AppColors.bgGoldCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isExpired
                    ? AppColors.statusWarning
                    : AppColors.borderGoldSoft,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      user.subscriptionPlan?.toUpperCase() ?? 'NONE',
                      style: AppTypography.serifLg().copyWith(fontSize: 20),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isExpired
                            ? AppColors.statusWarning
                            : AppColors.accentSage,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isExpired ? 'EXPIRED' : 'ACTIVE',
                        style: AppTypography.mono(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  expiresAt != null
                      ? 'Valid until ${dateFormat.format(expiresAt.toLocal())} ($remainingDays days left)'
                      : 'Lifetime / Demo Access',
                  style: AppTypography.uiBody(color: AppColors.textSecondary),
                ),
                if (!isYearly && !isExpired) ...[
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => context.push('/membership/checkout'),
                      child: const Text('Upgrade to Yearly (Save \$20)'),
                    ),
                  ),
                ],
                if (isExpired) ...[
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => context.push('/membership/checkout'),
                      child: const Text('Renew Membership'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'BILLING HISTORY',
            style: AppTypography.kicker(color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          if (history.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  'No billing history found.',
                  style: AppTypography.uiBody(color: AppColors.textMuted),
                ),
              ),
            )
          else
            ...history.map((tx) => _buildTxCard(tx, dateFormat)),
        ],
      ),
    );
  }

  Widget _buildTxCard(PaymentTransaction tx, DateFormat format) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tx.plan == SubscriptionPlan.yearly
                      ? 'Yearly Plan'
                      : 'Monthly Plan',
                  style: AppTypography.uiBody(fontWeight: FontWeight.w600),
                ),
                Text(
                  '\$${tx.amount.toStringAsFixed(2)}',
                  style: AppTypography.mono(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  format.format(tx.paidAt),
                  style: AppTypography.uiBody(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                Text(
                  '${tx.method == PaymentMethod.creditCard ? 'Card' : 'E-Wallet'} ${tx.maskedSource}',
                  style: AppTypography.uiBody(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  'Receipt ID: ',
                  style: AppTypography.uiBody(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
                Text(
                  tx.receiptId,
                  style: AppTypography.mono(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
