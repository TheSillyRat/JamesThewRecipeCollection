import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/widgets/editorial_widgets.dart';
import '../models/feedback_models.dart';
import '../services/feedback_service.dart';

class RecipeFeedbackSection extends StatefulWidget {
  final int recipeId;
  const RecipeFeedbackSection({super.key, required this.recipeId});

  @override
  State<RecipeFeedbackSection> createState() => _RecipeFeedbackSectionState();
}

class _RecipeFeedbackSectionState extends State<RecipeFeedbackSection> {
  final _formKey = GlobalKey<FormState>();
  final _commentCtrl = TextEditingController();
  final _guestNameCtrl = TextEditingController();
  final _guestEmailCtrl = TextEditingController();

  FeedbackSummaryModel _summary = FeedbackSummaryModel.empty();
  List<FeedbackItemModel> _items = [];
  bool _loading = true;
  bool _submitting = false;
  int _rating = 5;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    _guestNameCtrl.dispose();
    _guestEmailCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final (sum, page) = await sl<FeedbackApiService>().getRecipeFeedback(widget.recipeId);
      if (!mounted) return;
      setState(() {
        _summary = sum;
        _items = page.items;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final isVi = context.read<LocaleProvider>().s.isVi;
    setState(() => _submitting = true);

    try {
      await sl<FeedbackApiService>().createFeedback(
        CreateFeedbackPayload(
          targetType: 'Recipe',
          recipeId: widget.recipeId,
          rating: _rating,
          comment: _commentCtrl.text.trim(),
          guestName: auth.isGuest ? _guestNameCtrl.text.trim() : null,
          guestEmail: auth.isGuest ? _guestEmailCtrl.text.trim() : null,
        ),
      );
      _commentCtrl.clear();
      if (mounted) {
        showSnack(context, isVi ? 'Cảm ơn bạn đã đánh giá.' : 'Thank you for your feedback.');
      }
      await _load();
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
    final fmt = DateFormat('MMM d, yyyy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(isVi ? 'Đánh giá & Nhận xét' : 'Ratings & Feedback', style: AppTypography.serifLg()),
            ),
            if (_summary.totalCount > 0)
              EditorialBadge(
                label: '${_summary.averageRating.toStringAsFixed(1)} / 5 (${_summary.totalCount})',
                tone: EditorialBadgeTone.paid,
                icon: Icons.star_rounded,
              ),
          ],
        ),
        const SizedBox(height: 12),
        Form(
          key: _formKey,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderHairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: List.generate(5, (i) {
                    final star = i + 1;
                    return IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                      icon: Icon(
                        star <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: star <= _rating ? AppColors.accentBrass : AppColors.textMuted,
                      ),
                      onPressed: () => setState(() => _rating = star),
                    );
                  }),
                ),
                if (auth.isGuest) ...[
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _guestNameCtrl,
                    decoration: InputDecoration(labelText: isVi ? 'Tên của bạn *' : 'Your Name *'),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? (isVi ? 'Nhập tên (tối thiểu 2 ký tự).' : 'Min 2 characters.')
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
                ],
                const SizedBox(height: 8),
                TextFormField(
                  controller: _commentCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: isVi ? 'Nhận xét món ăn *' : 'Your Comment *',
                  ),
                  validator: (v) => (v == null || v.trim().length < 5)
                      ? (isVi ? 'Nhận xét tối thiểu 5 ký tự.' : 'Min 5 characters.')
                      : null,
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    child: Text(_submitting
                        ? (isVi ? 'Đang gửi...' : 'Posting...')
                        : (isVi ? 'Gửi đánh giá' : 'Post Review')),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator(color: AppColors.brandTerracotta)),
          )
        else if (_error != null)
          Text(_error!, style: AppTypography.uiBody(color: AppColors.statusDanger, fontSize: 12.5))
        else if (_items.isEmpty)
          Text(
            isVi ? 'Chưa có đánh giá nào cho công thức này.' : 'No reviews yet for this recipe.',
            style: AppTypography.uiBody(color: AppColors.textMuted, fontSize: 13),
          )
        else
          ..._items.map((f) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderHairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(f.authorName, style: AppTypography.uiBody(fontWeight: FontWeight.w700, fontSize: 13)),
                        if (f.isGuest) ...[
                          const SizedBox(width: 6),
                          const EditorialBadge(label: 'GUEST', tone: EditorialBadgeTone.neutral),
                        ],
                        const Spacer(),
                        Text('${f.rating}/5', style: AppTypography.mono(color: AppColors.accentBrass, fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(f.comment, style: AppTypography.uiBody(fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(fmt.format(f.createdAt.toLocal()), style: AppTypography.mono(color: AppColors.textMuted, fontSize: 10)),
                    if (f.chefReply != null && f.chefReply!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.bgGoldCard,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Chef James: ${f.chefReply}',
                          style: AppTypography.uiBody(fontSize: 12.5, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ],
                ),
              )),
      ],
    );
  }
}
