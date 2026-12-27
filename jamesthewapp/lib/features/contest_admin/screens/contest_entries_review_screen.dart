import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/widgets/editorial_widgets.dart';
import '../models/contest_admin_models.dart';
import '../providers/contest_admin_provider.dart';

class ContestEntriesReviewScreen extends StatefulWidget {
  final ContestAdminModel contest;
  const ContestEntriesReviewScreen({super.key, required this.contest});

  @override
  State<ContestEntriesReviewScreen> createState() => _ContestEntriesReviewScreenState();
}

class _ContestEntriesReviewScreenState extends State<ContestEntriesReviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ContestAdminProvider>().loadEntries(widget.contest.id);
    });
  }

  Future<void> _openJudgingSheet(ContestEntryReviewModel entry, ContestAdminModel latestContest) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCanvas,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
      builder: (_) => _EntryJudgingSheet(
        contest: latestContest,
        entry: entry,
        onPublishedNavigateWinners: () {
          Navigator.of(context).pop();
          context.go('/announcements');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final state = context.watch<ContestAdminProvider>();
    final latestContest = state.contests.where((c) => c.id == widget.contest.id).firstOrNull ?? widget.contest;

    return Scaffold(
      appBar: AppBar(title: Text(s.reviewEntries)),
      body: RefreshIndicator(
        color: AppColors.brandTerracotta,
        onRefresh: () => state.loadEntries(widget.contest.id),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.bgParchment,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderHairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      EditorialBadge.contestStatus(latestContest.status),
                      EditorialBadge(label: '${state.entries.length} ENTRIES', tone: EditorialBadgeTone.neutral),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(latestContest.title, style: AppTypography.serifLg()),
                  if (latestContest.prizeInfo != null) ...[
                    const SizedBox(height: 4),
                    Text(latestContest.prizeInfo!, style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 12.5)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (state.isLoadingEntries)
              const Padding(
                padding: EdgeInsets.all(36),
                child: Center(child: CircularProgressIndicator(color: AppColors.brandTerracotta)),
              )
            else if (state.entries.isEmpty)
              EditorialEmptyState(
                icon: Icons.inbox_outlined,
                title: s.isVi ? 'Chưa có bài dự thi nào' : 'No submitted entries yet',
                message: s.isVi
                    ? 'Bài dự thi từ cả Khách lẫn Thành viên sẽ xuất hiện tại đây để Chef chấm điểm.'
                    : 'Both Guest and Member submissions will appear here for Chef James to score.',
              )
            else
              ...state.entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _EntryRowCard(entry: entry, onTap: () => _openJudgingSheet(entry, latestContest)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EntryRowCard extends StatelessWidget {
  final ContestEntryReviewModel entry;
  final VoidCallback onTap;

  const _EntryRowCard({required this.entry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: entry.isWinner ? AppColors.accentBrass : AppColors.borderHairline,
          width: entry.isWinner ? 1.8 : 1,
        ),
      ),
      color: entry.isWinner ? AppColors.accentBrassTint : AppColors.bgSurface,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EditorialImage(imageUrl: entry.imageUrl, width: 84, height: 84, borderRadius: BorderRadius.circular(6)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        EditorialBadge(
                          label: entry.isGuest ? 'GUEST ENTRANT' : 'SITE MEMBER',
                          tone: entry.isGuest ? EditorialBadgeTone.free : EditorialBadgeTone.neutral,
                        ),
                        if (entry.totalScore != null)
                          EditorialBadge(label: '${entry.totalScore}/30', tone: EditorialBadgeTone.terracotta)
                        else
                          const EditorialBadge(label: 'UNSCORED', tone: EditorialBadgeTone.warning),
                        if (entry.isWinner)
                          const EditorialBadge(
                            label: 'WINNER',
                            tone: EditorialBadgeTone.paid,
                            icon: Icons.emoji_events_outlined,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(entry.title, style: AppTypography.serifMd()),
                    const SizedBox(height: 3),
                    Text(
                      '${entry.participantName}${entry.participantEmail != null ? ' · ${entry.participantEmail}' : ''}',
                      style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryJudgingSheet extends StatefulWidget {
  final ContestAdminModel contest;
  final ContestEntryReviewModel entry;
  final VoidCallback onPublishedNavigateWinners;

  const _EntryJudgingSheet({
    required this.contest,
    required this.entry,
    required this.onPublishedNavigateWinners,
  });

  @override
  State<_EntryJudgingSheet> createState() => _EntryJudgingSheetState();
}

class _EntryJudgingSheetState extends State<_EntryJudgingSheet> {
  late int _taste;
  late int _creativity;
  late int _presentation;
  late final TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    _taste = widget.entry.tasteScore ?? 8;
    _creativity = widget.entry.creativityScore ?? 8;
    _presentation = widget.entry.presentationScore ?? 8;
    _notesCtrl = TextEditingController(text: widget.entry.chefJudgeNotes ?? '');
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  int get _total => _taste + _creativity + _presentation;
  bool get _canJudge => widget.contest.status == 'Reviewing' || widget.contest.status == 'Open';

  JudgeEntryPayload get _scorePayload => JudgeEntryPayload(
        tasteScore: _taste,
        creativityScore: _creativity,
        presentationScore: _presentation,
        chefJudgeNotes: _notesCtrl.text.trim(),
      );

  Future<void> _saveScore() async {
    try {
      await context.read<ContestAdminProvider>().judgeEntry(widget.contest.id, widget.entry.id, _scorePayload);
      if (!mounted) return;
      showSnack(context, 'Score saved ($_total/30).');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  Future<void> _openPublishWinnerDialog() async {
    final headlineEnCtrl = TextEditingController(text: '${widget.entry.participantName} Wins ${widget.contest.title}');
    final notesEnCtrl = TextEditingController(
      text: _notesCtrl.text.trim().isNotEmpty
          ? _notesCtrl.text.trim()
          : 'Outstanding flavor balance, original technique, and five-star presentation. Well-deserved first place.',
    );
    final headlineViCtrl = TextEditingController(text: '${widget.entry.participantName} Giành Giải Nhất ${widget.contest.title}');
    final notesViCtrl = TextEditingController(
      text: 'Hương vị cân bằng xuất sắc, kỹ thuật sáng tạo và trình bày tinh tế chuẩn khách sạn 5 sao. Chiến thắng hoàn toàn xứng đáng.',
    );

    final published = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCanvas,
        title: Text('Publish Official Winner (EN & VI)', style: AppTypography.serifMd()),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: headlineEnCtrl, decoration: const InputDecoration(labelText: 'Announcement Headline (EN) *')),
              const SizedBox(height: 10),
              TextField(controller: notesEnCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Chef James Commentary (EN) *')),
              const SizedBox(height: 10),
              TextField(controller: headlineViCtrl, decoration: const InputDecoration(labelText: 'Tiêu đề công bố (VI)')),
              const SizedBox(height: 10),
              TextField(controller: notesViCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Lời bình của Chef James (VI)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accentBrass),
            onPressed: () async {
              if (headlineEnCtrl.text.trim().isEmpty || notesEnCtrl.text.trim().isEmpty) return;
              final provider = context.read<ContestAdminProvider>();
              try {
                await provider.judgeEntry(widget.contest.id, widget.entry.id, _scorePayload);
                await provider.selectWinnerAndPublish(
                  widget.contest.id,
                  AnnounceWinnerPayload(
                    winnerEntryId: widget.entry.id,
                    headlineEn: headlineEnCtrl.text.trim(),
                    chefNotesEn: notesEnCtrl.text.trim(),
                    headlineVi: headlineViCtrl.text.trim().isEmpty ? null : headlineViCtrl.text.trim(),
                    chefNotesVi: notesViCtrl.text.trim().isEmpty ? null : notesViCtrl.text.trim(),
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) showSnack(ctx, e.toString());
              }
            },
            child: const Text('Confirm & Publish'),
          ),
        ],
      ),
    );

    headlineEnCtrl.dispose();
    notesEnCtrl.dispose();
    headlineViCtrl.dispose();
    notesViCtrl.dispose();

    if (published == true && mounted) {
      Navigator.pop(context);
      showSnack(context, 'Winner published and synced live to Announcements!');
      widget.onPublishedNavigateWinners();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final mutating = context.watch<ContestAdminProvider>().isMutating;
    final e = widget.entry;

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.96,
      minChildSize: 0.55,
      expand: false,
      builder: (_, sc) => ListView(
        controller: sc,
        padding: EdgeInsets.fromLTRB(18, 12, 18, MediaQuery.of(context).viewInsets.bottom + 28),
        children: [
          const SheetDragHandle(),
          const SizedBox(height: 14),
          EditorialImage(imageUrl: e.imageUrl, width: double.infinity, height: 185, borderRadius: BorderRadius.circular(8)),
          const SizedBox(height: 12),
          Text(
            'SELECTED ENTRY #ENTRY-${e.id.toString().padLeft(4, '0')} · ${e.participantRoleLabel}',
            style: AppTypography.mono(color: AppColors.accentBrass, fontSize: 10.5),
          ),
          const SizedBox(height: 4),
          Text(e.title, style: AppTypography.serifLg()),
          const SizedBox(height: 4),
          Text(
            [e.participantName, e.participantEmail, e.participantPhone].whereType<String>().join(' · '),
            style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          if (e.parsedIngredients.isNotEmpty || e.parsedSteps.isNotEmpty || (e.tipContent?.isNotEmpty ?? false))
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (e.parsedIngredients.isNotEmpty) ...[
                      Text('Ingredients', style: AppTypography.uiLabel()),
                      const SizedBox(height: 4),
                      ...e.parsedIngredients.map((i) => Text('• $i', style: AppTypography.uiBody(fontSize: 13))),
                      const SizedBox(height: 10),
                    ],
                    if (e.parsedSteps.isNotEmpty) ...[
                      Text('Procedure', style: AppTypography.uiLabel()),
                      const SizedBox(height: 4),
                      ...e.parsedSteps.asMap().entries.map(
                            (st) => Text('${st.key + 1}. ${st.value}', style: AppTypography.uiBody(fontSize: 13)),
                          ),
                    ],
                    if (e.tipContent != null && e.tipContent!.isNotEmpty) ...[
                      Text('Submitted Tip', style: AppTypography.uiLabel()),
                      const SizedBox(height: 4),
                      Text(e.tipContent!, style: AppTypography.uiBody(fontSize: 13.5)),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.bgParchment,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.borderHairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('JUDGING RUBRIC (3 CRITERIA)', style: AppTypography.kicker()),
                    Text('$_total / 30', style: AppTypography.mono(color: AppColors.accentBrass, fontSize: 18)),
                  ],
                ),
                const SizedBox(height: 10),
                _ScoreSlider(label: 'Taste & Balance', value: _taste, enabled: _canJudge, onChanged: (v) => setState(() => _taste = v)),
                _ScoreSlider(label: 'Creativity', value: _creativity, enabled: _canJudge, onChanged: (v) => setState(() => _creativity = v)),
                _ScoreSlider(label: 'Presentation', value: _presentation, enabled: _canJudge, onChanged: (v) => setState(() => _presentation = v)),
                const SizedBox(height: 8),
                TextField(
                  controller: _notesCtrl,
                  enabled: _canJudge,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Chef Judge Notes',
                    hintText: 'Write constructive culinary commentary...',
                  ),
                ),
                if (_canJudge) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: mutating ? null : _saveScore,
                      child: Text(s.isVi ? 'Lưu điểm chấm ($_total/30)' : 'Save Score ($_total/30)'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_canJudge && !widget.contest.isAnnounced) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.accentBrassTint,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.accentBrass, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PUBLISH WINNER ANNOUNCEMENT (EN & VI)', style: AppTypography.mono(color: AppColors.accentBrass, fontSize: 10.5)),
                  const SizedBox(height: 6),
                  Text(
                    s.isVi
                        ? 'Chọn bài này làm Giải Nhất sẽ chuyển cuộc thi sang Announced và đồng bộ tức thì lên trang Vinh danh.'
                        : 'Selecting this entry transitions the contest to Announced and syncs immediately to Announcements.',
                    style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 12.5),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.accentBrass),
                      onPressed: mutating ? null : _openPublishWinnerDialog,
                      icon: const Icon(Icons.emoji_events_outlined, size: 18),
                      label: Text(s.selectWinnerPublish),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScoreSlider extends StatelessWidget {
  final String label;
  final int value;
  final bool enabled;
  final ValueChanged<int> onChanged;

  const _ScoreSlider({required this.label, required this.value, required this.enabled, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTypography.uiLabel()),
            Text('$value / 10', style: AppTypography.mono(color: AppColors.brandTerracotta)),
          ],
        ),
        Slider(
          value: value.toDouble(),
          min: 1,
          max: 10,
          divisions: 9,
          activeColor: AppColors.brandTerracotta,
          inactiveColor: AppColors.borderHairline,
          onChanged: enabled ? (v) => onChanged(v.round()) : null,
        ),
      ],
    );
  }
}
