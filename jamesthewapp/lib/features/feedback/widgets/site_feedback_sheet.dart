import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/widgets/editorial_widgets.dart';
import '../models/feedback_models.dart';
import '../services/feedback_service.dart';

Future<void> showSiteFeedbackSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.bgCanvas,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (_) => const _SiteFeedbackSheetBody(),
  );
}

class _SiteFeedbackSheetBody extends StatefulWidget {
  const _SiteFeedbackSheetBody();

  @override
  State<_SiteFeedbackSheetBody> createState() => _SiteFeedbackSheetBodyState();
}

class _SiteFeedbackSheetBodyState extends State<_SiteFeedbackSheetBody> {
  final _formKey = GlobalKey<FormState>();
  final _commentCtrl = TextEditingController();
  final _guestNameCtrl = TextEditingController();
  final _guestEmailCtrl = TextEditingController();
  int _rating = 5;
  bool _submitting = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    _guestNameCtrl.dispose();
    _guestEmailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final isVi = context.read<LocaleProvider>().s.isVi;
    setState(() => _submitting = true);

    try {
      await sl<FeedbackApiService>().createFeedback(
        CreateFeedbackPayload(
          targetType: 'Site',
          rating: _rating,
          comment: _commentCtrl.text.trim(),
          guestName: auth.isGuest ? _guestNameCtrl.text.trim() : null,
          guestEmail: auth.isGuest ? _guestEmailCtrl.text.trim() : null,
        ),
      );
      if (mounted) {
        Navigator.pop(context);
        showSnack(context, isVi ? 'Đã gửi góp ý website.' : 'Site feedback submitted.');
      }
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isVi = context.watch<LocaleProvider>().s.isVi;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetDragHandle(),
              const SizedBox(height: 14),
              Text('SITE FEEDBACK', style: AppTypography.kicker()),
              const SizedBox(height: 4),
              Text(isVi ? 'Góp ý chung cho website' : 'Share General Feedback', style: AppTypography.serifLg()),
              const SizedBox(height: 10),
              Row(
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return IconButton(
                    icon: Icon(
                      star <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: star <= _rating ? AppColors.accentBrass : AppColors.textMuted,
                    ),
                    onPressed: () => setState(() => _rating = star),
                  );
                }),
              ),
              if (auth.isGuest) ...[
                TextFormField(
                  controller: _guestNameCtrl,
                  decoration: InputDecoration(labelText: isVi ? 'Họ và tên *' : 'Full Name *'),
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? (isVi ? 'Tối thiểu 2 ký tự.' : 'Min 2 characters.')
                      : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _guestEmailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(labelText: isVi ? 'Email *' : 'Email *'),
                  validator: (v) => (v == null || !v.contains('@'))
                      ? (isVi ? 'Nhập email hợp lệ.' : 'Valid email required.')
                      : null,
                ),
                const SizedBox(height: 8),
              ],
              TextFormField(
                controller: _commentCtrl,
                maxLines: 3,
                decoration: InputDecoration(labelText: isVi ? 'Nội dung góp ý *' : 'Your Feedback *'),
                validator: (v) => (v == null || v.trim().length < 5)
                    ? (isVi ? 'Tối thiểu 5 ký tự.' : 'Min 5 characters.')
                    : null,
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  child: Text(_submitting
                      ? (isVi ? 'Đang gửi...' : 'Sending...')
                      : (isVi ? 'Gửi góp ý' : 'Send Feedback')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
