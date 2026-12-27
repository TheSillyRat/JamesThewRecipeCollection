import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/widgets/editorial_widgets.dart';
import '../models/announcement_model.dart';
import '../providers/announcements_provider.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  String _lastLang = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = context.watch<LocaleProvider>().lang;
    if (_lastLang != lang) {
      _lastLang = lang;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<AnnouncementsProvider>().loadAnnouncements();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final state = context.watch<AnnouncementsProvider>();

    return RefreshIndicator(
      color: AppColors.brandTerracotta,
      onRefresh: state.loadAnnouncements,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.announcementsKicker, style: AppTypography.kicker(color: AppColors.accentBrass)),
                  const SizedBox(height: 4),
                  Text(s.announcementsTitle, style: AppTypography.serifXl()),
                  if (state.justPublished != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.accentSageTint,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.accentSage),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.bolt_rounded, size: 18, color: AppColors.accentSage),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${s.liveWinnerSynced} ${state.justPublished!.winnerDisplayName}',
                              style: AppTypography.uiLabel(color: AppColors.accentSage),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.accentSage),
                            onPressed: state.dismissLiveBanner,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (state.isLoading && state.items.isEmpty)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator(color: AppColors.brandTerracotta)),
            )
          else if (state.error != null && state.items.isEmpty)
            SliverFillRemaining(
              child: EditorialEmptyState(
                icon: Icons.error_outline_rounded,
                title: s.isVi ? 'Không tải được thông báo' : 'Could not load announcements',
                message: state.error!,
                action: ElevatedButton(onPressed: state.loadAnnouncements, child: Text(s.retry)),
              ),
            )
          else if (state.items.isEmpty)
            SliverFillRemaining(
              child: EditorialEmptyState(
                icon: Icons.emoji_events_outlined,
                title: s.isVi ? 'Chưa có kết quả cuộc thi nào' : 'No winners announced yet',
                message: s.isVi
                    ? 'Khi Chef James công bố quán quân mới, kết quả sẽ hiển thị tức thì tại đây.'
                    : 'Once Chef James publishes an official contest winner, it appears here immediately.',
              ),
            )
          else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                child: _WinnerSpotlightCard(item: state.items.first),
              ),
            ),
            if (state.items.length > 1) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: Text(s.previousEditions, style: AppTypography.serifLg()),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                sliver: SliverList.builder(
                  itemCount: state.items.length - 1,
                  itemBuilder: (_, idx) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ArchiveWinnerCard(item: state.items[idx + 1]),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _WinnerSpotlightCard extends StatelessWidget {
  final AnnouncementModel item;
  const _WinnerSpotlightCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final dateStr = DateFormat('MMM dd, yyyy').format(item.publishedAt.toLocal());

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.accentBrassTint,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.accentBrass, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              EditorialImage(imageUrl: item.winningDishImageUrl, width: double.infinity, height: 200),
              Positioned(
                top: 12,
                left: 12,
                child: EditorialBadge(
                  label: s.firstPlaceBadge,
                  tone: EditorialBadgeTone.paid,
                  icon: Icons.emoji_events_outlined,
                ),
              ),
              if (item.totalScore != null)
                Positioned(
                  top: 12,
                  right: 12,
                  child: EditorialBadge(label: '${item.totalScore}/30', tone: EditorialBadgeTone.terracotta),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.contestTitle.toUpperCase()} · $dateStr',
                  style: AppTypography.mono(color: AppColors.accentBrass, fontSize: 10.5),
                ),
                const SizedBox(height: 6),
                Text('${item.winnerDisplayName} — ${item.winningDishTitle}', style: AppTypography.serifLg()),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      item.isGuestWinner ? Icons.public_rounded : Icons.verified_user_outlined,
                      size: 14,
                      color: AppColors.accentSage,
                    ),
                    const SizedBox(width: 6),
                    Expanded(child: Text(item.winnerRoleLabel, style: AppTypography.uiLabel(color: AppColors.accentSage))),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.bgSurface.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(6),
                    border: const Border(left: BorderSide(color: AppColors.accentBrass, width: 3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('"${item.chefNotes}"', style: AppTypography.chefQuote(fontSize: 14)),
                      const SizedBox(height: 6),
                      Text('— CHEF JAMES THEW · HEAD CHEF', style: AppTypography.mono(color: AppColors.accentBrass, fontSize: 10)),
                    ],
                  ),
                ),
                if (item.contestPrize != null && item.contestPrize!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    '${s.isVi ? 'Giải thưởng' : 'Prize'}: ${item.contestPrize}',
                    style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 12.5),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchiveWinnerCard extends StatelessWidget {
  final AnnouncementModel item;
  const _ArchiveWinnerCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('MMM yyyy').format(item.publishedAt.toLocal());

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                EditorialImage(
                  imageUrl: item.winningDishImageUrl,
                  width: 68,
                  height: 68,
                  borderRadius: BorderRadius.circular(6),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$dateStr · ${item.contestTitle}', style: AppTypography.mono(color: AppColors.textMuted, fontSize: 10.5)),
                      const SizedBox(height: 4),
                      Text(item.winningDishTitle, style: AppTypography.serifMd()),
                      const SizedBox(height: 4),
                      Text(
                        '${item.winnerDisplayName} (${item.isGuestWinner ? 'Guest' : 'Member'})',
                        style: AppTypography.uiLabel(color: AppColors.accentSage),
                      ),
                    ],
                  ),
                ),
                if (item.totalScore != null) EditorialBadge(label: '${item.totalScore}/30', tone: EditorialBadgeTone.paid),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '"${item.chefNotes}"',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.chefQuote(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
