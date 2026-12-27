import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/widgets/editorial_widgets.dart';
import '../models/contest_admin_models.dart';
import '../providers/contest_admin_provider.dart';
import 'contest_entries_review_screen.dart';
import 'contest_form_screen.dart';

class ContestAdminScreen extends StatefulWidget {
  const ContestAdminScreen({super.key});

  @override
  State<ContestAdminScreen> createState() => _ContestAdminScreenState();
}

class _ContestAdminScreenState extends State<ContestAdminScreen> {
  static const _statusFilters = ['all', 'Reviewing', 'Open', 'Upcoming', 'Announced'];
  String _lastContextKey = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final locale = context.watch<LocaleProvider>();
    final key = '${auth.currentUserId}_${auth.isAdmin}_${locale.lang}';
    if (_lastContextKey != key) {
      _lastContextKey = key;
      if (auth.isAdmin) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.read<ContestAdminProvider>().loadContests();
        });
      }
    }
  }

  Future<void> _transitionContest(ContestAdminModel contest, String targetStatus) async {
    final s = context.read<LocaleProvider>().s;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCanvas,
        title: Text(s.isVi ? 'Chuyển trạng thái cuộc thi?' : 'Confirm State Transition?', style: AppTypography.serifMd()),
        content: Text(
          '${contest.title}\n\n${contest.status.toUpperCase()}  ->  ${targetStatus.toUpperCase()}',
          style: AppTypography.uiBody(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.isVi ? 'Xác nhận' : 'Confirm')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await context.read<ContestAdminProvider>().transitionStatus(contest.id, targetStatus);
      if (mounted) showSnack(context, 'Contest moved to $targetStatus.');
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  Future<void> _confirmDelete(ContestAdminModel contest) async {
    final s = context.read<LocaleProvider>().s;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCanvas,
        title: Text(s.isVi ? 'Xóa cuộc thi?' : 'Delete Contest?', style: AppTypography.serifMd()),
        content: Text(
          '${contest.title}\n\n${s.isVi ? 'Toàn bộ bản dịch và bài dự thi liên quan sẽ bị xóa vĩnh viễn.' : 'All translations and submitted entries for this contest will be permanently removed.'}',
          style: AppTypography.uiBody(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusDanger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await context.read<ContestAdminProvider>().deleteContest(contest.id);
      if (mounted) showSnack(context, s.isVi ? 'Đã xóa cuộc thi.' : 'Contest deleted.');
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final auth = context.watch<AuthProvider>();
    final state = context.watch<ContestAdminProvider>();

    if (!auth.isAdmin) {
      return EditorialEmptyState(
        icon: Icons.admin_panel_settings_outlined,
        title: s.adminOnlyTitle,
        message: s.adminOnlyDesc,
        action: ElevatedButton.icon(
          onPressed: auth.switchToAdmin,
          icon: const Icon(Icons.verified_user_outlined, size: 18),
          label: Text(s.switchToAdminCta),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.brandTerracotta,
        foregroundColor: Colors.white,
        elevation: 1,
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ContestFormScreen())),
        icon: const Icon(Icons.add_rounded, size: 20),
        label: Text(s.createContest, style: AppTypography.uiLabel(color: Colors.white)),
      ),
      body: RefreshIndicator(
        color: AppColors.brandTerracotta,
        onRefresh: state.loadContests,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.contestAdminKicker, style: AppTypography.kicker(color: AppColors.accentBrass)),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(child: Text(s.contestAdminTitle, style: AppTypography.serifXl())),
                        Text('${state.contests.length} total', style: AppTypography.mono(color: AppColors.textMuted)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _statusFilters.map((st) {
                          final selected = state.statusFilter.toLowerCase() == st.toLowerCase();
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InkWell(
                              onTap: () => state.setStatusFilter(st),
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                                decoration: BoxDecoration(
                                  color: selected ? AppColors.textPrimary : AppColors.bgSurface,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: selected ? AppColors.textPrimary : AppColors.borderHairline),
                                ),
                                child: Text(
                                  st == 'all' ? s.all : st,
                                  style: AppTypography.uiLabel(color: selected ? AppColors.bgCanvas : AppColors.textSecondary),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (state.isLoading && state.contests.isEmpty)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator(color: AppColors.brandTerracotta)),
              )
            else if (state.error != null && state.contests.isEmpty)
              SliverFillRemaining(
                child: EditorialEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: s.isVi ? 'Không tải được cuộc thi' : 'Failed to load contests',
                  message: state.error!,
                  action: ElevatedButton(onPressed: state.loadContests, child: Text(s.retry)),
                ),
              )
            else if (state.contests.isEmpty)
              SliverFillRemaining(
                child: EditorialEmptyState(
                  icon: Icons.emoji_events_outlined,
                  title: s.isVi ? 'Chưa có cuộc thi nào' : 'No contests found',
                  message: s.isVi ? 'Nhấn nút Tạo cuộc thi để khởi tạo mùa thi mới.' : 'Tap New Contest to launch a culinary challenge.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                sliver: SliverList.builder(
                  itemCount: state.contests.length,
                  itemBuilder: (_, idx) {
                    final contest = state.contests[idx];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _AdminContestCard(
                        contest: contest,
                        onReviewEntries: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => ContestEntriesReviewScreen(contest: contest)),
                        ),
                        onEdit: contest.isAnnounced
                            ? null
                            : () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(builder: (_) => ContestFormScreen(existingContest: contest)),
                                ),
                        onDelete: contest.isAnnounced ? null : () => _confirmDelete(contest),
                        onTransition: (next) => _transitionContest(contest, next),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AdminContestCard extends StatelessWidget {
  final ContestAdminModel contest;
  final VoidCallback onReviewEntries;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final void Function(String targetStatus) onTransition;

  const _AdminContestCard({
    required this.contest,
    required this.onReviewEntries,
    required this.onEdit,
    required this.onDelete,
    required this.onTransition,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final dateFmt = DateFormat('dd MMM yyyy, HH:mm');

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: contest.status == 'Reviewing'
              ? AppColors.brandTerracotta
              : contest.isAnnounced
                  ? AppColors.accentBrass
                  : AppColors.borderHairline,
          width: contest.status == 'Reviewing' ? 1.4 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                EditorialBadge.contestStatus(contest.status),
                EditorialBadge(label: contest.entryType.toUpperCase(), tone: EditorialBadgeTone.neutral),
                if (contest.isDeadlinePassed && !contest.isAnnounced)
                  const EditorialBadge(label: 'DEADLINE PASSED', tone: EditorialBadgeTone.warning, icon: Icons.schedule_rounded),
              ],
            ),
            const SizedBox(height: 10),
            Text(contest.title, style: AppTypography.serifMd()),
            const SizedBox(height: 5),
            Text(
              contest.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.bgParchment,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.borderHairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WINDOW: ${dateFmt.format(contest.submissionStartAt.toLocal())}  ->  ${dateFmt.format(contest.submissionEndAt.toLocal())}',
                    style: AppTypography.mono(color: AppColors.textSecondary, fontSize: 10.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ENTRIES: ${contest.totalEntries} submitted · ${contest.scoredEntries}/${contest.totalEntries} scored',
                    style: AppTypography.mono(color: AppColors.brandTerracotta, fontSize: 11),
                  ),
                  if (contest.prizeInfo != null && contest.prizeInfo!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${s.isVi ? 'Giải thưởng' : 'Prize'}: ${contest.prizeInfo}',
                      style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            if (contest.isAnnounced && contest.winnerName != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: AppColors.accentBrassTint,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.accentBrass),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.emoji_events_outlined, size: 16, color: AppColors.accentBrass),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Winner: ${contest.winnerName} — ${contest.winnerDishTitle ?? ''}',
                        style: AppTypography.uiLabel(color: AppColors.accentBrass),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (contest.allowedNextStatuses.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                s.isVi ? 'CHUYỂN TRẠNG THÁI (STATE MACHINE):' : 'STATE MACHINE TRANSITIONS:',
                style: AppTypography.mono(color: AppColors.textMuted, fontSize: 10),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: contest.allowedNextStatuses.map((next) {
                  final isCancel = next.toLowerCase() == 'cancelled';
                  return ActionChip(
                    backgroundColor: isCancel ? AppColors.statusDangerTint : AppColors.bgSurface,
                    side: BorderSide(color: isCancel ? AppColors.statusDanger : AppColors.borderStrong),
                    label: Text(
                      '-> $next',
                      style: AppTypography.mono(color: isCancel ? AppColors.statusDanger : AppColors.textPrimary, fontSize: 11),
                    ),
                    onPressed: () => onTransition(next),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onReviewEntries,
                    icon: const Icon(Icons.rate_review_outlined, size: 16),
                    label: Text('${s.reviewEntries} (${contest.totalEntries})'),
                  ),
                ),
                if (onEdit != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: s.edit,
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, color: AppColors.textSecondary),
                  ),
                ],
                if (onDelete != null)
                  IconButton(
                    tooltip: s.delete,
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.statusDanger),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
