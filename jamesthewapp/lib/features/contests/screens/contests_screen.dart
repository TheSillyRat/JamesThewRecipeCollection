import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/widgets/editorial_widgets.dart';
import '../../contest_admin/screens/contest_admin_screen.dart';
import '../../feedback/screens/admin_feedback_screen.dart';
import '../models/contest_user_models.dart';
import '../providers/contest_user_provider.dart';
import 'contest_entry_form_screen.dart';

class ContestsHubScreen extends StatefulWidget {
  const ContestsHubScreen({super.key});

  @override
  State<ContestsHubScreen> createState() => _ContestsHubScreenState();
}

class _ContestsHubScreenState extends State<ContestsHubScreen> {
  String _mode = 'public'; // public | manage | feedback
  String _lastContextKey = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final locale = context.watch<LocaleProvider>();
    final key = '${auth.currentUserId}_${auth.isAdmin}_${locale.lang}';
    if (_lastContextKey != key) {
      _lastContextKey = key;
      if (!auth.isAdmin && _mode != 'public') {
        _mode = 'public';
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final provider = context.read<ContestUserProvider>();
        provider.loadContests();
        if (auth.isAuthenticated) provider.loadMyEntries();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isVi = context.watch<LocaleProvider>().s.isVi;

    if (!auth.isAdmin) {
      return const _PublicContestsView();
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _ModeChip(
                  label: isVi ? 'Cuộc thi' : 'Contests',
                  selected: _mode == 'public',
                  onTap: () => setState(() => _mode = 'public'),
                ),
                const SizedBox(width: 8),
                _ModeChip(
                  label: isVi ? 'Quản trị cuộc thi' : 'Manage Contests',
                  selected: _mode == 'manage',
                  onTap: () => setState(() => _mode = 'manage'),
                ),
                const SizedBox(width: 8),
                _ModeChip(
                  label: isVi ? 'Quản trị phản hồi' : 'Feedback',
                  selected: _mode == 'feedback',
                  onTap: () => setState(() => _mode = 'feedback'),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: switch (_mode) {
            'manage' => const ContestAdminScreen(),
            'feedback' => const AdminFeedbackScreen(),
            _ => const _PublicContestsView(),
          },
        ),
      ],
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ModeChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.brandTerracottaTint,
      labelStyle: AppTypography.uiLabel(color: selected ? AppColors.brandTerracotta : AppColors.textSecondary),
      onSelected: (_) => onTap(),
    );
  }
}

class _PublicContestsView extends StatelessWidget {
  const _PublicContestsView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ContestUserProvider>();
    final auth = context.watch<AuthProvider>();
    final isVi = context.watch<LocaleProvider>().s.isVi;
    final statuses = const ['all', 'Open', 'Upcoming', 'Reviewing', 'Announced'];

    return RefreshIndicator(
      color: AppColors.brandTerracotta,
      onRefresh: () async {
        await provider.loadContests();
        if (auth.isAuthenticated) await provider.loadMyEntries();
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
        children: [
          Text('CULINARY COMPETITIONS', style: AppTypography.kicker()),
          const SizedBox(height: 4),
          Text(isVi ? 'Cuộc Thi Nấu Ăn' : 'Cooking Contests', style: AppTypography.serifXl()),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: statuses.map((st) {
                final selected = provider.statusFilter.toLowerCase() == st.toLowerCase();
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(st == 'all' ? (isVi ? 'Tất cả' : 'All') : st),
                    selected: selected,
                    selectedColor: AppColors.brandTerracotta,
                    labelStyle: AppTypography.uiLabel(color: selected ? Colors.white : AppColors.textSecondary),
                    onSelected: (_) => provider.loadContests(status: st),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          if (provider.isLoading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator(color: AppColors.brandTerracotta)),
            )
          else if (provider.error != null)
            EditorialEmptyState(
              icon: Icons.error_outline_rounded,
              title: isVi ? 'Không tải được cuộc thi' : 'Unable to load contests',
              message: provider.error!,
              action: ElevatedButton(
                onPressed: provider.loadContests,
                child: Text(isVi ? 'Thử lại' : 'Retry'),
              ),
            )
          else if (provider.contests.isEmpty)
            EditorialEmptyState(
              icon: Icons.emoji_events_outlined,
              title: isVi ? 'Chưa có cuộc thi phù hợp' : 'No contests found',
              message: isVi ? 'Hãy thử chọn trạng thái khác.' : 'Try another status filter.',
            )
          else
            ...provider.contests.map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ContestCard(contest: c),
                )),
          if (auth.isAuthenticated && provider.myEntries.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(isVi ? 'Bài dự thi của tôi' : 'My Submitted Entries', style: AppTypography.serifLg()),
            const SizedBox(height: 8),
            ...provider.myEntries.map((e) => Container(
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
                          EditorialBadge(label: e.entryType.toUpperCase(), tone: EditorialBadgeTone.neutral),
                          const SizedBox(width: 6),
                          if (e.isWinner)
                            const EditorialBadge(label: 'WINNER', tone: EditorialBadgeTone.paid),
                          const Spacer(),
                          if (e.totalScore != null)
                            Text('${e.totalScore}/30', style: AppTypography.mono(color: AppColors.brandTerracotta)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(e.title, style: AppTypography.uiBody(fontWeight: FontWeight.w700)),
                      Text(
                        e.contestTitle,
                        style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

class _ContestCard extends StatelessWidget {
  final PublicContestModel contest;
  const _ContestCard({required this.contest});

  @override
  Widget build(BuildContext context) {
    final isVi = context.watch<LocaleProvider>().s.isVi;
    final fmt = DateFormat('MMM d, yyyy');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EditorialBadge.contestStatus(contest.status),
              const SizedBox(width: 6),
              EditorialBadge(label: contest.entryType.toUpperCase(), tone: EditorialBadgeTone.neutral),
              const Spacer(),
              Text(
                '${contest.entryCount} ${isVi ? 'bài' : 'entries'}',
                style: AppTypography.mono(color: AppColors.textMuted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(contest.title, style: AppTypography.serifLg().copyWith(fontSize: 19)),
          const SizedBox(height: 6),
          Text(
            contest.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Text(
            '${fmt.format(contest.submissionStartAt.toLocal())} — ${fmt.format(contest.submissionEndAt.toLocal())}',
            style: AppTypography.mono(color: AppColors.textMuted, fontSize: 10.5),
          ),
          if (contest.prizeInfo != null && contest.prizeInfo!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '${isVi ? 'Giải thưởng:' : 'Prize:'} ${contest.prizeInfo}',
              style: AppTypography.uiBody(color: AppColors.accentBrass, fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ],
          if (contest.winnerAnnouncement != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.bgGoldCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderGoldSoft),
              ),
              child: Text(
                '${isVi ? 'Người thắng:' : 'Winner:'} ${contest.winnerAnnouncement!.winnerDisplayName} — ${contest.winnerAnnouncement!.winningDishTitle}',
                style: AppTypography.uiBody(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
          if (contest.canSubmit) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: contest.hasUserSubmitted
                  ? OutlinedButton(
                      onPressed: null,
                      child: Text(isVi ? 'Bạn đã nộp bài' : 'Entry Already Submitted'),
                    )
                  : ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ContestEntryFormScreen(contest: contest),
                          ),
                        );
                      },
                      child: Text(isVi ? 'Nộp bài dự thi' : 'Submit Entry'),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}
