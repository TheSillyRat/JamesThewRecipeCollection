import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/subscription_models.dart';
import '../../../shared/providers/auth_provider.dart';

class MembershipActivatedDialog extends StatelessWidget {
  final AuthUser user;
  final PaymentTransaction transaction;

  const MembershipActivatedDialog({
    super.key,
    required this.user,
    required this.transaction,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM dd, yyyy');
    final isMonthly = transaction.plan == SubscriptionPlan.monthly;
    final planText = isMonthly ? 'Monthly (\$10/mo)' : 'Yearly (\$100/yr)';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accentSageTint,
                border: Border.all(color: AppColors.accentSage),
              ),
              child: const Icon(
                Icons.check_rounded,
                color: AppColors.accentSage,
                size: 32,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Membership Activated!',
              style: AppTypography.serifLg().copyWith(fontSize: 22),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Welcome to Chef James\'s Table, ${user.fullName}. Every Members-Only recipe and community post is now unlocked.',
              style: AppTypography.uiBody(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.bgGoldCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderGoldSoft),
              ),
              child: Column(
                children: [
                  _buildReceiptRow('Plan', planText),
                  const SizedBox(height: 8),
                  _buildReceiptRow('Receipt ID', transaction.receiptId),
                  const SizedBox(height: 8),
                  _buildReceiptRow(
                    'Valid until',
                    dateFormat.format(transaction.validUntil),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  context.pop(); // Close dialog
                  context.pop(); // Go back to profile/catalog
                },
                child: const Text('Go to My Kitchen →'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: AppTypography.uiBody(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            value,
            style: AppTypography.mono(
              color: AppColors.textPrimary,
              fontSize: 11,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
