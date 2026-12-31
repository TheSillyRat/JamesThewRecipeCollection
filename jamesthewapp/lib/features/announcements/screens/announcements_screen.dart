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
  final Set<int> _collapsedYears = {};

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

  void _openWinnerDetailSheet(AnnouncementModel item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCanvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _WinnerDetailSheet(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final state = context.watch<AnnouncementsProvider>();

    final archiveItems = state.items.length > 1
        ? state.items.sublist(1)
        : const <AnnouncementModel>[];
    final groupedArchive = <int, List<AnnouncementModel>>{};
    for (final item in archiveItems) {
      groupedArchive
          .putIfAbsent(item.publishedAt.toLocal().year, () => [])
          .add(item);
    }
    final sortedYears = groupedArchive.keys.toList()
      ..sort((a, b) => b.compareTo(a));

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
                  Text(
                    s.announcementsKicker,
                    style: AppTypography.kicker(color: AppColors.accentBrass),
                  ),
                  const SizedBox(height: 4),
                  Text(s.announcementsTitle, style: AppTypography.serifXl()),
                  if (state.justPublished != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentSageTint,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.accentSage),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.bolt_rounded,
                            size: 18,
                            color: AppColors.accentSage,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${s.liveWinnerSynced} ${state.justPublished!.winnerDisplayName}',
                              style: AppTypography.uiLabel(
                                color: AppColors.accentSage,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: AppColors.accentSage,
                            ),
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
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.brandTerracotta,
                ),
              ),
            )
          else if (state.error != null && state.items.isEmpty)
            SliverFillRemaining(
              child: EditorialEmptyState(
                icon: Icons.error_outline_rounded,
                title: s.isVi
                    ? 'Không tải được thông báo'
                    : 'Could not load announcements',
                message: state.error!,
                action: ElevatedButton(
                  onPressed: state.loadAnnouncements,
                  child: Text(s.retry),
                ),
              ),
            )
          else if (state.items.isEmpty)
            SliverFillRemaining(
              child: EditorialEmptyState(
                icon: Icons.emoji_events_outlined,
                title: s.isVi
                    ? 'Chưa có kết quả cuộc thi nào'
                    : 'No winners announced yet',
                message: s.isVi
                    ? 'Khi Chef James công bố quán quân mới, kết quả sẽ hiển thị tức thì tại đây.'
                    : 'Once Chef James publishes an official contest winner, it appears here immediately.',
              ),
            )
          else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
                child: _WinnerSpotlightSection(
                  item: state.items.first,
                  onViewDetails: () =>
                      _openWinnerDetailSheet(state.items.first),
                ),
              ),
            ),
            if (sortedYears.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Text(
                    s.isVi ? 'Lưu Trữ Quán Quân Trước' : 'Past Winners Archive',
                    style: AppTypography.serifLg(),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                sliver: SliverList.builder(
                  itemCount: sortedYears.length,
                  itemBuilder: (_, idx) {
                    final year = sortedYears[idx];
                    final items = groupedArchive[year]!;
                    final expanded = !_collapsedYears.contains(year);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _YearArchiveAccordion(
                        year: year,
                        items: items,
                        expanded: expanded,
                        onToggle: () => setState(() {
                          if (expanded) {
                            _collapsedYears.add(year);
                          } else {
                            _collapsedYears.remove(year);
                          }
                        }),
                        onSelectItem: _openWinnerDetailSheet,
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _WinnerSpotlightSection extends StatelessWidget {
  final AnnouncementModel item;
  final VoidCallback onViewDetails;

  const _WinnerSpotlightSection({
    required this.item,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final dateStr = DateFormat('MMM dd, yyyy')
        .format(item.publishedAt.toLocal());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Figma M06 Hero photo + floating white Winner pill overlapping bottom edge
        Stack(
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: EditorialImage(
                imageUrl: item.winningDishImageUrl,
                width: double.infinity,
                height: 215,
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: EditorialBadge(
                label: s.isVi
                    ? 'GIẢI NHẤT · QUÁN QUÂN MỚI NHẤT'
                    : 'FIRST PLACE · LATEST WINNER',
                tone: EditorialBadgeTone.terracottaSolid,
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: -20,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.borderHairline),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.textPrimary.withValues(alpha: 0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.brandTerracottaTint,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.brandTerracotta.withValues(
                            alpha: 0.25,
                          ),
                        ),
                      ),
                      child: const Icon(
                        Icons.emoji_events_outlined,
                        size: 17,
                        color: AppColors.brandTerracotta,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${s.isVi ? 'Quán quân' : 'Winner'}: ${item.winnerDisplayName} (${item.isGuestWinner ? 'Guest' : 'Member'})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.uiBody(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '${item.contestTitle} · $dateStr',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.uiBody(
                              color: AppColors.textMuted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),
        Text(
          item.winningDishTitle,
          style: AppTypography.serifLg().copyWith(fontSize: 22),
        ),
        const SizedBox(height: 10),
        // Figma M06 horizontal score / metadata chips
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _MetaChip(label: '${s.isVi ? 'Loại' : 'Type'} · ${item.entryType}'),
            _MetaChip(
              label: item.isGuestWinner
                  ? (s.isVi ? 'Khách dự thi' : 'Guest Entrant')
                  : (s.isVi ? 'Thành viên' : 'Site Member'),
            ),
            if (item.totalScore != null)
              _MetaChip(
                label: 'Total ${item.totalScore}/30',
                highlighted: true,
              ),
          ],
        ),
        const SizedBox(height: 14),
        // Figma M06 Chef James's Note warm gold bordered card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.bgGoldCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.accentBrass, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.bgSurface,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.accentBrass),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'JT',
                      style: AppTypography.serifMd().copyWith(
                        fontSize: 12,
                        color: AppColors.brandTerracotta,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.isVi
                              ? 'Nhận xét của Chef James'
                              : "Chef James's Note",
                          style: AppTypography.uiBody(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          s.isVi
                              ? 'Đánh giá chính thức từ Ban giám khảo'
                              : 'Official Judge Commentary',
                          style: AppTypography.uiBody(
                            color: AppColors.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '"${item.chefNotes}"',
                style: AppTypography.chefQuote(fontSize: 14.5),
              ),
              if (item.contestPrize != null &&
                  item.contestPrize!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  '${s.isVi ? 'Giải thưởng' : 'Prize'}: ${item.contestPrize}',
                  style: AppTypography.uiLabel(color: AppColors.accentBrass),
                ),
              ],
              const SizedBox(height: 14),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                ),
                onPressed: onViewDetails,
                child: Text(
                  s.isVi
                      ? 'Xem chi tiết bài thắng giải →'
                      : 'View Winning Entry →',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  final String label;
  final bool highlighted;

  const _MetaChip({required this.label, this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.accentSageTint : AppColors.bgSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlighted
              ? AppColors.accentSage.withValues(alpha: 0.45)
              : AppColors.borderHairline,
        ),
      ),
      child: Text(
        label,
        style: AppTypography.mono(
          color: highlighted ? AppColors.accentSage : AppColors.textSecondary,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _YearArchiveAccordion extends StatelessWidget {
  final int year;
  final List<AnnouncementModel> items;
  final bool expanded;
  final VoidCallback onToggle;
  final ValueChanged<AnnouncementModel> onSelectItem;

  const _YearArchiveAccordion({
    required this.year,
    required this.items,
    required this.expanded,
    required this.onToggle,
    required this.onSelectItem,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$year ${s.isVi ? 'Lưu trữ' : 'Archive'} · ${items.length}',
                      style: AppTypography.serifMd().copyWith(fontSize: 16.5),
                    ),
                  ),
                  Icon(
                    expanded ? Icons.remove_rounded : Icons.add_rounded,
                    size: 20,
                    color: AppColors.brandTerracotta,
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.96,
                ),
                itemCount: items.length,
                itemBuilder: (_, idx) {
                  final item = items[idx];
                  return _ArchivePhotoTile(
                    item: item,
                    onTap: () => onSelectItem(item),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ArchivePhotoTile extends StatelessWidget {
  final AnnouncementModel item;
  final VoidCallback onTap;

  const _ArchivePhotoTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            EditorialImage(
              imageUrl: item.winningDishImageUrl,
              width: double.infinity,
              height: double.infinity,
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.15),
                    Colors.black.withValues(alpha: 0.78),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.iconChipBg.withValues(alpha: 0.95),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.emoji_events_outlined,
                  size: 15,
                  color: AppColors.brandTerracotta,
                ),
              ),
            ),
            if (item.totalScore != null)
              Positioned(
                top: 8,
                right: 8,
                child: EditorialBadge(
                  label: '${item.totalScore}/30',
                  tone: EditorialBadgeTone.overlayLight,
                ),
              ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.winningDishTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.serifMd(color: Colors.white)
                        .copyWith(fontSize: 14, height: 1.2),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.winnerDisplayName} · ${item.isGuestWinner ? 'Guest' : 'Member'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.uiBody(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WinnerDetailSheet extends StatelessWidget {
  final AnnouncementModel item;
  const _WinnerDetailSheet({required this.item});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final dateStr = DateFormat('MMM dd, yyyy')
        .format(item.publishedAt.toLocal());

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetDragHandle(),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: EditorialImage(
                imageUrl: item.winningDishImageUrl,
                width: double.infinity,
                height: 200,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                EditorialBadge(
                  label: s.firstPlaceBadge,
                  tone: EditorialBadgeTone.terracottaSolid,
                  icon: Icons.emoji_events_outlined,
                ),
                if (item.totalScore != null)
                  EditorialBadge(
                    label: 'TOTAL ${item.totalScore}/30',
                    tone: EditorialBadgeTone.paid,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(item.winningDishTitle, style: AppTypography.serifXl()),
            const SizedBox(height: 4),
            Text(
              '${item.contestTitle} · $dateStr',
              style: AppTypography.mono(
                color: AppColors.accentBrass,
                fontSize: 10.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${s.isVi ? 'Quán quân' : 'Winner'}: ${item.winnerDisplayName} (${item.winnerRoleLabel})',
              style: AppTypography.uiBody(
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.bgGoldCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.accentBrass),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '"${item.chefNotes}"',
                    style: AppTypography.chefQuote(fontSize: 14.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '— CHEF JAMES THEW · HEAD CHEF',
                    style: AppTypography.mono(
                      color: AppColors.accentBrass,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            if (item.contestPrize != null && item.contestPrize!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                '${s.isVi ? 'Giải thưởng' : 'Prize'}: ${item.contestPrize}',
                style: AppTypography.uiBody(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
