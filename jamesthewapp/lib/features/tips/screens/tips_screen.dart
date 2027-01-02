import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/widgets/editorial_widgets.dart';
import '../models/tip_model.dart';
import '../providers/tips_provider.dart';
import 'tip_form_screen.dart';

class TipsScreen extends StatefulWidget {
  const TipsScreen({super.key});

  @override
  State<TipsScreen> createState() => _TipsScreenState();
}

class _TipsScreenState extends State<TipsScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  String _lastContextKey = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final locale = context.watch<LocaleProvider>();
    final key = '${auth.currentUserId}_${auth.hasPremiumAccess}_${locale.lang}';
    if (_lastContextKey != key) {
      _lastContextKey = key;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final provider = context.read<TipsProvider>();
        provider.loadInitial(
          overrideScope: auth.isGuest && provider.scope == 'mine'
              ? 'all'
              : null,
        );
      });
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<TipsProvider>().loadNextPage();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateTip() async {
    final auth = context.read<AuthProvider>();
    final s = context.read<LocaleProvider>().s;
    if (auth.isGuest) {
      showSnack(context, s.signInToPostTip);
      await showDevRoleSwitcherSheet(context);
      return;
    }
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const TipFormScreen()));
  }

  Future<void> _openEditTip(TipModel tip) async {
    try {
      final full = await context.read<TipsProvider>().fetchFullTip(tip.id);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TipFormScreen(existingTip: full),
        ),
      );
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  Future<void> _confirmDeleteTip(TipModel tip) async {
    final s = context.read<LocaleProvider>().s;
    final confirmed = await showEditorialDeleteDialog(
      context: context,
      title: s.deleteTipTitle,
      itemName: tip.title,
      message: s.deleteTipConfirm,
      cancelLabel: s.cancel,
      deleteLabel: s.delete,
    );
    if (confirmed != true || !mounted) return;

    try {
      await context.read<TipsProvider>().deleteTip(tip.id);
      if (mounted)
        showSnack(
          context,
          s.isVi ? 'Đã xóa mẹo nấu ăn.' : 'Cooking tip deleted.',
        );
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  Future<void> _openTipReader(TipModel tip) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCanvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _TipReaderSheet(
        tip: tip,
        onEdit: () {
          Navigator.pop(ctx);
          _openEditTip(tip);
        },
        onDelete: () {
          Navigator.pop(ctx);
          _confirmDeleteTip(tip);
        },
        onUpgrade: () {
          Navigator.pop(ctx);
          showDevRoleSwitcherSheet(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final auth = context.watch<AuthProvider>();
    final state = context.watch<TipsProvider>();

    final scopes = [
      ('all', s.all),
      ('free', s.filterFreeOnly),
      ('premium', s.filterPremiumOnly),
      if (auth.isAuthenticated) ('mine', s.myTipsTab),
    ];

    final freeCount = state.tips.where((t) => t.isFree).length;
    final memberCount = state.tips.where((t) => !t.isFree).length;

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.brandTerracotta,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        onPressed: _openCreateTip,
        icon: const Icon(Icons.add_rounded, size: 19),
        label: Text(
          s.newTip,
          style: AppTypography.uiLabel(color: Colors.white),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.brandTerracotta,
        onRefresh: state.loadInitial,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.tipsKicker, style: AppTypography.kicker()),
                    const SizedBox(height: 4),
                    Text(s.tipsTitle, style: AppTypography.serifXl()),
                    const SizedBox(height: 12),
                    // Figma M10 warm cream summary metrics strip
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.bgGoldCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderGoldSoft),
                      ),
                      child: Row(
                        children: [
                          _SummaryMetric(
                            count: '${state.totalCount}',
                            label: s.isVi ? 'Bài viết' : 'Published',
                          ),
                          Container(
                            width: 1,
                            height: 18,
                            color: AppColors.borderGoldSoft,
                          ),
                          _SummaryMetric(
                            count: '$freeCount',
                            label: s.isVi ? 'Miễn phí' : 'Free',
                          ),
                          Container(
                            width: 1,
                            height: 18,
                            color: AppColors.borderGoldSoft,
                          ),
                          _SummaryMetric(
                            count: '$memberCount',
                            label: s.isVi ? 'Thành viên' : 'Members',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    EditorialSearchBar(
                      controller: _searchController,
                      hintText: s.isVi
                          ? 'Tìm mẹo nấu ăn...'
                          : 'Search culinary tips...',
                      onChanged: (v) {
                        state.setSearchQuery(v);
                        setState(() {});
                      },
                      onClear: () => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: scopes
                            .map(
                              (sc) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: _ScopeChip(
                                  label: sc.$2,
                                  selected: state.scope == sc.$1,
                                  onTap: () => state.setScope(sc.$1),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (state.isLoading && state.tips.isNotEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: LinearProgressIndicator(
                    color: AppColors.brandTerracotta,
                    minHeight: 2,
                  ),
                ),
              ),
            if (state.error != null && state.tips.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.statusDangerTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.statusDanger),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            state.error!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.uiBody(color: AppColors.statusDanger, fontSize: 12),
                          ),
                        ),
                        TextButton(
                          onPressed: state.loadNextPage,
                          child: Text(s.retry),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (state.isLoading && state.tips.isEmpty)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.brandTerracotta,
                  ),
                ),
              )
            else if (state.error != null && state.tips.isEmpty)
              SliverFillRemaining(
                child: EditorialEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: s.isVi
                      ? 'Không tải được mẹo bếp'
                      : 'Unable to load cooking tips',
                  message: state.error!,
                  action: ElevatedButton(
                    onPressed: state.loadInitial,
                    child: Text(s.retry),
                  ),
                ),
              )
            else if (state.tips.isEmpty)
              SliverFillRemaining(
                child: state.searchQuery.trim().isNotEmpty
                    ? EditorialEmptyState(
                        icon: Icons.search_off_rounded,
                        title: s.isVi ? 'Không tìm thấy mẹo nấu ăn' : 'No matching cooking tips',
                        message: s.isVi
                            ? 'Hãy thử thay đổi từ khóa hoặc bộ lọc phạm vi.'
                            : 'Try adjusting your search keyword or scope filter.',
                      )
                    : EditorialEmptyState(
                        icon: Icons.lightbulb_outline_rounded,
                        title: s.isVi ? 'Chưa có mẹo nấu ăn nào' : 'No cooking tips yet',
                        message: s.isVi
                            ? 'Hãy chia sẻ mẹo bếp đầu tiên của bạn với cộng đồng.'
                            : 'Share your first kitchen shortcut with the community.',
                        action: ElevatedButton.icon(
                          onPressed: _openCreateTip,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(s.newTip),
                        ),
                      ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                sliver: SliverList.builder(
                  itemCount: state.tips.length,
                  itemBuilder: (_, index) {
                    final tip = state.tips[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _TipCard(
                        tip: tip,
                        isOwnedByMe:
                            auth.currentUserId != null &&
                            tip.authorId == auth.currentUserId,
                        onTap: () => _openTipReader(tip),
                        onEdit: () => _openEditTip(tip),
                        onDelete: () => _confirmDeleteTip(tip),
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

class _SummaryMetric extends StatelessWidget {
  final String count;
  final String label;

  const _SummaryMetric({required this.count, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            count,
            style: AppTypography.uiLabel(color: AppColors.brandTerracotta),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.uiBody(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  final TipModel tip;
  final bool isOwnedByMe;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TipCard({
    required this.tip,
    required this.isOwnedByMe,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final dateStr = DateFormat('MMM dd').format(tip.createdAt.toLocal());
    final showActionsBar = tip.canEdit || tip.canDelete;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Figma M02 / M10 left rounded thumbnail
                  Stack(
                    children: [
                      EditorialImage(
                        imageUrl: tip.imageUrl,
                        width: 74,
                        height: 74,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      if (tip.isLocked)
                        Positioned(
                          right: 4,
                          bottom: 4,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: AppColors.textPrimary.withValues(
                                alpha: 0.78,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.lock_outline_rounded,
                              size: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            EditorialBadge(
                              label: tip.isFree ? 'FREE' : 'MEMBERS ONLY',
                              tone: tip.isFree
                                  ? EditorialBadgeTone.free
                                  : EditorialBadgeTone.paid,
                            ),
                            Text(
                              'TIP · ${tip.readTimeMinutes} MIN',
                              style: AppTypography.mono(
                                color: AppColors.textMuted,
                                fontSize: 10,
                              ),
                            ),
                            if (isOwnedByMe)
                              EditorialBadge(
                                label: s.ownershipBadge.toUpperCase(),
                                tone: EditorialBadgeTone.terracotta,
                              ),
                            if (tip.isFallback)
                              EditorialBadge(
                                label: tip.resolvedLanguage == 'en'
                                    ? s.fallbackEn
                                    : s.fallbackVi,
                                tone: EditorialBadgeTone.neutral,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tip.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.serifMd().copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tip.summary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.uiBody(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${tip.authorName} · $dateStr',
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
          // Figma M10 bottom View | Edit | Delete bar for owned/manageable tips
          if (showActionsBar) ...[
            const Divider(height: 1),
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _CardActionCell(
                      icon: Icons.visibility_outlined,
                      label: s.isVi ? 'Xem' : 'View',
                      color: AppColors.textSecondary,
                      onTap: onTap,
                    ),
                  ),
                  if (tip.canEdit) ...[
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: _CardActionCell(
                        icon: Icons.edit_outlined,
                        label: s.edit,
                        color: AppColors.textPrimary,
                        onTap: onEdit,
                      ),
                    ),
                  ],
                  if (tip.canDelete) ...[
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: _CardActionCell(
                        icon: Icons.delete_outline_rounded,
                        label: s.delete,
                        color: AppColors.statusDanger,
                        onTap: onDelete,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CardActionCell extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _CardActionCell({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(label, style: AppTypography.uiLabel(color: color)),
          ],
        ),
      ),
    );
  }
}

class _TipReaderSheet extends StatelessWidget {
  final TipModel tip;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onUpgrade;

  const _TipReaderSheet({
    required this.tip,
    required this.onEdit,
    required this.onDelete,
    required this.onUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      maxChildSize: 0.94,
      minChildSize: 0.5,
      expand: false,
      builder: (_, sc) => ListView(
        controller: sc,
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          const SheetDragHandle(),
          const SizedBox(height: 14),
          if (tip.imageUrl != null) ...[
            EditorialImage(
              imageUrl: tip.imageUrl,
              width: double.infinity,
              height: 195,
              borderRadius: BorderRadius.circular(16),
            ),
            const SizedBox(height: 14),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              EditorialBadge(
                label: tip.isFree ? 'FREE TIP' : 'MEMBERS ONLY',
                tone: tip.isFree
                    ? EditorialBadgeTone.free
                    : EditorialBadgeTone.paid,
                icon: tip.isLocked
                    ? Icons.lock_outline_rounded
                    : Icons.lightbulb_outline_rounded,
              ),
              if (tip.isFallback)
                EditorialBadge(
                  label: tip.resolvedLanguage == 'en'
                      ? s.fallbackEn
                      : s.fallbackVi,
                  tone: EditorialBadgeTone.neutral,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(tip.title, style: AppTypography.serifXl()),
          const SizedBox(height: 6),
          Text(
            'By ${tip.authorName} · ${tip.readTimeMinutes} MIN READ',
            style: AppTypography.mono(color: AppColors.textMuted, fontSize: 11),
          ),
          const SizedBox(height: 16),
          if (tip.isLocked) ...[
            Text(
              tip.summary,
              style: AppTypography.uiBody(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            PaywallUnlockCard(
              title: s.isVi
                  ? 'Mở khóa mẹo bếp 5 sao'
                  : 'Unlock Five-Star Kitchen Wisdom',
              subtitle: s.isVi
                  ? 'Mẹo chuyên sâu này chỉ dành cho thành viên đang hoạt động.'
                  : 'This chef technique is reserved for active subscribers.',
              onUpgradePressed: onUpgrade,
            ),
          ] else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  tip.content ?? tip.summary,
                  style: AppTypography.uiBody(fontSize: 15),
                ),
              ),
            ),
          if (tip.canEdit || tip.canDelete) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                if (tip.canEdit)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: Text(s.edit),
                    ),
                  ),
                if (tip.canEdit && tip.canDelete) const SizedBox(width: 10),
                if (tip.canDelete)
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.statusDanger,
                        backgroundColor: AppColors.bgRoseSoft,
                        side: const BorderSide(color: AppColors.borderRoseSoft),
                      ),
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 16),
                      label: Text(s.delete),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ScopeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ScopeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.brandTerracotta : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? AppColors.brandTerracotta
                : AppColors.borderHairline,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.uiLabel(
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
