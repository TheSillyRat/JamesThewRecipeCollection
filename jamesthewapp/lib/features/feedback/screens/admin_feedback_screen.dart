import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/widgets/editorial_widgets.dart';
import '../models/feedback_models.dart';
import '../providers/feedback_provider.dart';

class AdminFeedbackScreen extends StatefulWidget {
  const AdminFeedbackScreen({super.key});

  @override
  State<AdminFeedbackScreen> createState() => _AdminFeedbackScreenState();
}

class _AdminFeedbackScreenState extends State<AdminFeedbackScreen> {
  String _lastKey = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final lang = context.watch<LocaleProvider>().lang;
    final key = '${auth.currentUserId}_${auth.isAdmin}_$lang';
    if (_lastKey != key) {
      _lastKey = key;
      if (auth.isAdmin) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.read<AdminFeedbackProvider>().load();
        });
      }
    }
  }

  Future<void> _openReplyDialog(FeedbackItemModel item) async {
    final ctrl = TextEditingController(text: item.chefReply ?? '');
    final isVi = context.read<LocaleProvider>().s.isVi;
    final submitted = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgSurface,
        title: Text(isVi ? 'Phản hồi của Chef' : 'Chef Reply', style: AppTypography.serifLg()),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: isVi ? 'Nhập câu trả lời...' : 'Write your response...',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(isVi ? 'Hủy' : 'Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(isVi ? 'Lưu' : 'Save Reply'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (submitted == null || submitted.length < 2 || !mounted) return;
    try {
      await context.read<AdminFeedbackProvider>().reply(item.id, submitted);
      if (mounted) showSnack(context, isVi ? 'Đã lưu phản hồi.' : 'Reply saved.');
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  Future<void> _confirmDelete(FeedbackItemModel item) async {
    final s = context.read<LocaleProvider>().s;
    final ok = await showEditorialDeleteDialog(
      context: context,
      title: s.isVi ? 'Xóa phản hồi?' : 'Delete Feedback?',
      itemName: item.authorName,
      message: item.comment,
      cancelLabel: s.cancel,
      deleteLabel: s.delete,
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<AdminFeedbackProvider>().delete(item.id);
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final state = context.watch<AdminFeedbackProvider>();
    final isVi = context.watch<LocaleProvider>().s.isVi;
    final fmt = DateFormat('MMM d, yyyy');

    if (!auth.isAdmin) {
      return EditorialEmptyState(
        icon: Icons.lock_outline_rounded,
        title: isVi ? 'Chỉ dành cho Admin' : 'Admin Access Required',
        message: isVi ? 'Đăng nhập bằng tài khoản Admin để quản lý phản hồi.' : 'Sign in as Admin to manage feedback.',
      );
    }

    final sum = state.summary;
    return RefreshIndicator(
      color: AppColors.brandTerracotta,
      onRefresh: state.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
        children: [
          Text('FEEDBACK MANAGEMENT', style: AppTypography.kicker()),
          const SizedBox(height: 4),
          Text(isVi ? 'Quản Trị Phản Hồi' : 'Feedback Dashboard', style: AppTypography.serifXl()),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.bgGoldCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderGoldSoft),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    _Kpi(label: isVi ? 'Tổng' : 'Total', value: '${sum.totalCount}'),
                    _Kpi(label: isVi ? 'Điểm TB' : 'Avg', value: sum.averageRating.toStringAsFixed(1)),
                    _Kpi(label: 'Recipe', value: '${sum.recipeFeedbackCount}'),
                    _Kpi(label: 'Site', value: '${sum.siteFeedbackCount}'),
                    _Kpi(label: isVi ? 'Chưa TL' : 'Open', value: '${sum.unrepliedCount}'),
                  ],
                ),
                const SizedBox(height: 10),
                ...List.generate(5, (idx) {
                  final star = 5 - idx;
                  final count = sum.ratingBreakdown[star] ?? 0;
                  final ratio = sum.totalCount == 0 ? 0.0 : count / sum.totalCount;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        SizedBox(width: 28, child: Text('$star★', style: AppTypography.mono(fontSize: 10.5))),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: ratio,
                            color: AppColors.accentBrass,
                            backgroundColor: AppColors.bgParchment,
                            minHeight: 6,
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(width: 22, child: Text('$count', textAlign: TextAlign.right, style: AppTypography.mono(fontSize: 10.5))),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final t in [('all', isVi ? 'Tất cả' : 'All'), ('recipe', 'Recipe'), ('site', 'Site')])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(t.$2),
                      selected: state.targetType == t.$1,
                      selectedColor: AppColors.brandTerracotta,
                      labelStyle: AppTypography.uiLabel(color: state.targetType == t.$1 ? Colors.white : AppColors.textSecondary),
                      onSelected: (_) => state.load(targetType: t.$1),
                    ),
                  ),
                const SizedBox(width: 6),
                for (final r in [5, 4, 3, 2, 1])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text('$r★'),
                      selected: state.ratingFilter == r,
                      selectedColor: AppColors.accentBrass,
                      labelStyle: AppTypography.uiLabel(color: state.ratingFilter == r ? Colors.white : AppColors.textSecondary),
                      onSelected: (_) => state.load(
                        rating: state.ratingFilter == r ? null : r,
                        clearRating: state.ratingFilter == r,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (state.isLoading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator(color: AppColors.brandTerracotta)),
            )
          else if (state.error != null)
            EditorialEmptyState(
              icon: Icons.error_outline_rounded,
              title: isVi ? 'Không tải được phản hồi' : 'Unable to load feedback',
              message: state.error!,
              action: ElevatedButton(onPressed: state.load, child: Text(isVi ? 'Thử lại' : 'Retry')),
            )
          else if (state.items.isEmpty)
            EditorialEmptyState(
              icon: Icons.forum_outlined,
              title: isVi ? 'Chưa có phản hồi' : 'No feedback matching filters',
              message: isVi ? 'Thay đổi bộ lọc để xem các mục khác.' : 'Adjust filters to see more entries.',
            )
          else
            ...state.items.map((item) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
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
                        children: [
                          EditorialBadge(
                            label: item.targetType.toUpperCase(),
                            tone: item.targetType == 'Site' ? EditorialBadgeTone.paid : EditorialBadgeTone.terracotta,
                          ),
                          const SizedBox(width: 6),
                          if (item.isGuest)
                            const EditorialBadge(label: 'GUEST', tone: EditorialBadgeTone.neutral),
                          const Spacer(),
                          Text('${item.rating}/5', style: AppTypography.mono(color: AppColors.accentBrass)),
                        ],
                      ),
                      if (item.recipeTitle != null) ...[
                        const SizedBox(height: 6),
                        Text(item.recipeTitle!, style: AppTypography.uiLabel(color: AppColors.brandTerracotta)),
                      ],
                      const SizedBox(height: 4),
                      Text(item.authorName, style: AppTypography.uiBody(fontWeight: FontWeight.w700)),
                      if (item.authorEmail != null)
                        Text(item.authorEmail!, style: AppTypography.mono(color: AppColors.textMuted, fontSize: 10.5)),
                      const SizedBox(height: 6),
                      Text(item.comment, style: AppTypography.uiBody(fontSize: 13)),
                      const SizedBox(height: 6),
                      Text(fmt.format(item.createdAt.toLocal()), style: AppTypography.mono(color: AppColors.textMuted, fontSize: 10)),
                      if (item.chefReply != null && item.chefReply!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.bgGoldCard,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('Chef: ${item.chefReply}', style: AppTypography.uiBody(fontSize: 12.5)),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => _openReplyDialog(item),
                            child: Text(item.chefReply == null ? (isVi ? 'Trả lời' : 'Reply') : (isVi ? 'Sửa trả lời' : 'Edit Reply')),
                          ),
                          TextButton(
                            onPressed: () => _confirmDelete(item),
                            child: Text(
                              isVi ? 'Xóa' : 'Delete',
                              style: const TextStyle(color: AppColors.statusDanger),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  final String label;
  final String value;
  const _Kpi({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: AppTypography.serifLg(color: AppColors.brandTerracotta).copyWith(fontSize: 18)),
          Text(label, style: AppTypography.mono(color: AppColors.textMuted, fontSize: 9.5)),
        ],
      ),
    );
  }
}
