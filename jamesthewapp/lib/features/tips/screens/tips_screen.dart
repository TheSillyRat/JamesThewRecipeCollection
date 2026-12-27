import 'package:flutter/material.dart';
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
        provider.loadInitial(overrideScope: auth.isGuest && provider.scope == 'mine' ? 'all' : null);
      });
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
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
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TipFormScreen()));
  }

  Future<void> _openEditTip(TipModel tip) async {
    try {
      final full = await context.read<TipsProvider>().fetchFullTip(tip.id);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TipFormScreen(existingTip: full)));
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  Future<void> _confirmDeleteTip(TipModel tip) async {
    final s = context.read<LocaleProvider>().s;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCanvas,
        title: Text(s.deleteTipTitle, style: AppTypography.serifMd()),
        content: Text('${tip.title}\n\n${s.deleteTipConfirm}', style: AppTypography.uiBody()),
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
      await context.read<TipsProvider>().deleteTip(tip.id);
      if (mounted) showSnack(context, s.isVi ? 'Đã xóa mẹo nấu ăn.' : 'Cooking tip deleted.');
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  Future<void> _openTipReader(TipModel tip) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCanvas,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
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

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.brandTerracotta,
        foregroundColor: Colors.white,
        elevation: 1,
        onPressed: _openCreateTip,
        icon: const Icon(Icons.add_rounded, size: 20),
        label: Text(s.newTip, style: AppTypography.uiLabel(color: Colors.white)),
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
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(child: Text(s.tipsTitle, style: AppTypography.serifXl())),
                        Text('${state.totalCount} tips', style: AppTypography.mono(color: AppColors.textMuted)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      onChanged: state.setSearchQuery,
                      decoration: InputDecoration(
                        hintText: s.isVi ? 'Tìm mẹo nấu ăn...' : 'Search culinary tips...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textMuted),
                      ),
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
            if (state.isLoading && state.tips.isEmpty)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator(color: AppColors.brandTerracotta)),
              )
            else if (state.error != null && state.tips.isEmpty)
              SliverFillRemaining(
                child: EditorialEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: s.isVi ? 'Không tải được mẹo bếp' : 'Unable to load cooking tips',
                  message: state.error!,
                  action: ElevatedButton(onPressed: state.loadInitial, child: Text(s.retry)),
                ),
              )
            else if (state.tips.isEmpty)
              SliverFillRemaining(
                child: EditorialEmptyState(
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
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                sliver: SliverList.builder(
                  itemCount: state.tips.length,
                  itemBuilder: (_, index) {
                    final tip = state.tips[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _TipCard(
                        tip: tip,
                        isOwnedByMe: auth.currentUserId != null && tip.authorId == auth.currentUserId,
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
    final compactStyle = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      minimumSize: Size.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            EditorialBadge(
                              label: tip.isFree ? 'FREE TIP' : 'MEMBERS ONLY',
                              tone: tip.isFree ? EditorialBadgeTone.free : EditorialBadgeTone.paid,
                              icon: tip.isLocked ? Icons.lock_outline_rounded : null,
                            ),
                            if (isOwnedByMe)
                              EditorialBadge(label: s.ownershipBadge.toUpperCase(), tone: EditorialBadgeTone.terracotta),
                            if (tip.isFallback)
                              EditorialBadge(
                                label: tip.resolvedLanguage == 'en' ? s.fallbackEn : s.fallbackVi,
                                tone: EditorialBadgeTone.neutral,
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(tip.title, style: AppTypography.serifMd()),
                        const SizedBox(height: 5),
                        Text(
                          tip.summary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  if (tip.imageUrl != null) ...[
                    const SizedBox(width: 12),
                    EditorialImage(
                      imageUrl: tip.imageUrl,
                      width: 82,
                      height: 82,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${tip.authorName} · ${tip.readTimeMinutes} min read',
                      style: AppTypography.mono(color: AppColors.textMuted, fontSize: 10.5),
                    ),
                  ),
                  if (tip.canEdit)
                    TextButton.icon(
                      style: compactStyle.copyWith(foregroundColor: const WidgetStatePropertyAll(AppColors.brandTerracotta)),
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 15),
                      label: Text(s.edit),
                    ),
                  if (tip.canDelete) ...[
                    const SizedBox(width: 4),
                    TextButton.icon(
                      style: compactStyle.copyWith(foregroundColor: const WidgetStatePropertyAll(AppColors.statusDanger)),
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 15),
                      label: Text(s.delete),
                    ),
                  ],
                ],
              ),
            ],
          ),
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
      initialChildSize: 0.78,
      maxChildSize: 0.94,
      minChildSize: 0.45,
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
              height: 190,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 14),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              EditorialBadge(
                label: tip.isFree ? 'FREE TIP' : 'MEMBERS ONLY',
                tone: tip.isFree ? EditorialBadgeTone.free : EditorialBadgeTone.paid,
                icon: tip.isLocked ? Icons.lock_outline_rounded : Icons.lightbulb_outline_rounded,
              ),
              if (tip.isFallback)
                EditorialBadge(
                  label: tip.resolvedLanguage == 'en' ? s.fallbackEn : s.fallbackVi,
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
            Text(tip.summary, style: AppTypography.uiBody(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            PaywallUnlockCard(
              title: s.isVi ? 'Mở khóa mẹo bếp 5 sao' : 'Unlock Five-Star Kitchen Wisdom',
              subtitle: s.isVi
                  ? 'Mẹo chuyên sâu này chỉ dành cho thành viên đang hoạt động.'
                  : 'This chef technique is reserved for active subscribers.',
              onUpgradePressed: onUpgrade,
            ),
          ] else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderHairline),
              ),
              child: Text(tip.content ?? tip.summary, style: AppTypography.uiBody(fontSize: 15)),
            ),
          if (tip.canEdit || tip.canDelete) ...[
            const SizedBox(height: 16),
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
                        side: const BorderSide(color: AppColors.statusDanger),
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

  const _ScopeChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.brandTerracotta : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? AppColors.brandTerracotta : AppColors.borderHairline),
        ),
        child: Text(label, style: AppTypography.uiLabel(color: selected ? Colors.white : AppColors.textSecondary)),
      ),
    );
  }
}
