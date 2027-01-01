import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/network/api_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';

enum EditorialBadgeTone {
  free,
  paid,
  terracotta,
  terracottaSolid,
  overlayLight,
  neutral,
  danger,
  warning,
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class SheetDragHandle extends StatelessWidget {
  const SheetDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.borderStrong.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

class EditorialBadge extends StatelessWidget {
  final String label;
  final EditorialBadgeTone tone;
  final IconData? icon;

  const EditorialBadge({
    super.key,
    required this.label,
    this.tone = EditorialBadgeTone.free,
    this.icon,
  });

  factory EditorialBadge.contestStatus(String status) =>
      switch (status.toLowerCase()) {
        'open' => const EditorialBadge(
          label: 'OPEN',
          tone: EditorialBadgeTone.free,
        ),
        'reviewing' => const EditorialBadge(
          label: 'REVIEWING',
          tone: EditorialBadgeTone.terracotta,
        ),
        'announced' => const EditorialBadge(
          label: 'ANNOUNCED',
          tone: EditorialBadgeTone.paid,
        ),
        'cancelled' => const EditorialBadge(
          label: 'CANCELLED',
          tone: EditorialBadgeTone.danger,
        ),
        _ => const EditorialBadge(
          label: 'UPCOMING',
          tone: EditorialBadgeTone.neutral,
        ),
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (tone) {
      EditorialBadgeTone.free => (
        AppColors.accentSageTint,
        AppColors.accentSage,
        Colors.transparent,
      ),
      EditorialBadgeTone.paid => (
        AppColors.accentBrassTint,
        AppColors.accentBrass,
        AppColors.accentBrass.withValues(alpha: 0.35),
      ),
      EditorialBadgeTone.terracotta => (
        AppColors.brandTerracottaTint,
        AppColors.brandTerracotta,
        AppColors.brandTerracotta.withValues(alpha: 0.25),
      ),
      EditorialBadgeTone.terracottaSolid => (
        AppColors.brandTerracotta,
        Colors.white,
        Colors.transparent,
      ),
      EditorialBadgeTone.overlayLight => (
        Colors.white.withValues(alpha: 0.94),
        AppColors.textPrimary,
        AppColors.borderHairline,
      ),
      EditorialBadgeTone.danger => (
        AppColors.statusDangerTint,
        AppColors.statusDanger,
        Colors.transparent,
      ),
      EditorialBadgeTone.warning => (
        AppColors.statusWarningTint,
        AppColors.statusWarning,
        Colors.transparent,
      ),
      EditorialBadgeTone.neutral => (
        AppColors.bgParchment,
        AppColors.textSecondary,
        AppColors.borderHairline,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(label, style: AppTypography.mono(color: fg, fontSize: 10)),
        ],
      ),
    );
  }
}

class EditorialSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;
  final VoidCallback? onFilterTap;

  const EditorialSearchBar({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    this.onClear,
    this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: AppTypography.uiBody(fontSize: 13.5),
        decoration: InputDecoration(
          hintText: hintText,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 19,
            color: AppColors.textMuted,
          ),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                    onClear?.call();
                  },
                )
              : onFilterTap != null
              ? IconButton(
                  icon: const Icon(
                    Icons.tune_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: onFilterTap,
                )
              : null,
        ),
      ),
    );
  }
}

class EditorialSegmentedPill extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const EditorialSegmentedPill({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.bgGoldCard,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final selected = i == selectedIndex;
          return Expanded(
            child: InkWell(
              onTap: () => onChanged(i),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.brandTerracotta
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  labels[i],
                  style: AppTypography.uiLabel(
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class EditorialFieldLabel extends StatelessWidget {
  final String text;
  const EditorialFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: AppTypography.uiLabel(color: AppColors.textSecondary),
      ),
    );
  }
}

class EditorialActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? trailingCount;
  final VoidCallback? onTap;

  const EditorialActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailingCount,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.iconChipBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.borderGoldSoft.withValues(alpha: 0.65),
                ),
              ),
              child: Icon(icon, size: 18, color: AppColors.accentBrass),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.uiBody(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: AppTypography.uiBody(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (trailingCount != null) ...[
              const SizedBox(width: 8),
              Text(
                trailingCount!,
                style: AppTypography.mono(
                  color: AppColors.brandTerracotta,
                  fontSize: 11.5,
                ),
              ),
            ],
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 19,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool?> showEditorialDeleteDialog({
  required BuildContext context,
  required String title,
  required String itemName,
  required String message,
  required String cancelLabel,
  required String deleteLabel,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.borderHairline),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.statusDangerTint,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderRoseSoft),
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.statusDanger,
                size: 24,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: AppTypography.serifLg(),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                style: AppTypography.uiBody(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
                children: [
                  TextSpan(
                    text: '"$itemName"\n\n',
                    style: AppTypography.uiBody(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                  TextSpan(text: message),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(cancelLabel),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.statusDanger,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(deleteLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class EditorialImage extends StatelessWidget {
  final String? imageUrl;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  const EditorialImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.borderRadius,
    this.fit = BoxFit.cover,
  });

  String _fallbackAsset(String? path) {
    final lower = (path ?? '').toLowerCase();
    for (final name in [
      'cauliflower',
      'risotto',
      'carrot-tonic',
      'duck-breast',
    ]) {
      if (lower.contains(name.split('-').first))
        return 'assets/images/recipe-$name.jpg';
    }
    return 'assets/images/recipe-cavatelli.jpg';
  }

  @override
  Widget build(BuildContext context) {
    final resolved = ApiConfig.resolveMediaUrl(imageUrl);
    final fallback = _fallbackAsset(imageUrl);

    final img = resolved == null
        ? Image.asset(fallback, width: width, height: height, fit: fit)
        : Image.network(
            resolved,
            width: width,
            height: height,
            fit: fit,
            loadingBuilder: (_, child, progress) {
              if (progress == null) return child;
              return Container(
                width: width,
                height: height,
                color: AppColors.bgParchment,
                alignment: Alignment.center,
                child: const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.brandTerracotta,
                  ),
                ),
              );
            },
            errorBuilder: (_, _, _) =>
                Image.asset(fallback, width: width, height: height, fit: fit),
          );

    return borderRadius != null
        ? ClipRRect(borderRadius: borderRadius!, child: img)
        : img;
  }
}

class PaywallUnlockCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onUpgradePressed;

  const PaywallUnlockCard({
    super.key,
    required this.title,
    this.subtitle,
    this.onUpgradePressed,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final auth = context.watch<AuthProvider>();

    final bullets = s.isVi
        ? const [
            'Chi tiết nhiệt độ, thời gian nấu & công thức sốt chuẩn 5 sao',
            'Mở khóa toàn bộ công thức & mẹo bếp cộng đồng',
            'Gói minh bạch: \$10/tháng hoặc \$100/năm (Tiết kiệm \$20)',
          ]
        : const [
            'Step-by-step temperatures, timings & pan-sauce reductions',
            'Access all community recipes & tips shared by members',
            'Simple pricing: \$10/month or \$100/year (Save \$20)',
          ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgGoldCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accentBrass, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 14,
                color: AppColors.accentBrass,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  s.isVi
                      ? 'CÔNG THỨC THÀNH VIÊN · MỞ KHÓA THÀNH VIÊN'
                      : 'MEMBERS-ONLY FORMULA · UNLOCK WITH MEMBERSHIP',
                  style: AppTypography.mono(
                    color: AppColors.accentBrass,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(title, style: AppTypography.serifLg()),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              style: AppTypography.uiBody(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: 10),
          ...bullets.map(
            (b) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '•  ',
                    style: AppTypography.uiBody(
                      color: AppColors.accentBrass,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      b,
                      style: AppTypography.uiBody(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _PlanTile(
                  kicker: '(A) MONTHLY',
                  price: '\$10 / mo',
                  sub: s.isVi ? '30 ngày toàn quyền' : '30 days full access',
                  highlighted: false,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PlanTile(
                  kicker: '(B) SAVE \$20',
                  price: '\$100 / yr',
                  sub: s.isVi ? '365 ngày tiết kiệm' : '365 days best value',
                  highlighted: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentBrass,
                foregroundColor: Colors.white,
              ),
              onPressed:
                  onUpgradePressed ?? () => showDevRoleSwitcherSheet(context),
              icon: const Icon(Icons.workspace_premium_outlined, size: 17),
              label: Text(
                auth.isGuest
                    ? (s.isVi
                          ? 'Mở khóa · \$10/tháng hoặc \$100/năm'
                          : 'Unlock · \$10/mo or \$100/yr')
                    : (s.isVi
                          ? 'Gia hạn gói Thành viên (\$10 / \$100)'
                          : 'Renew Membership (\$10 / \$100)'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  final String kicker;
  final String price;
  final String sub;
  final bool highlighted;

  const _PlanTile({
    required this.kicker,
    required this.price,
    required this.sub,
    required this.highlighted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlighted ? AppColors.accentBrass : AppColors.borderHairline,
          width: highlighted ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            kicker,
            style: AppTypography.mono(
              color: highlighted ? AppColors.accentBrass : AppColors.textMuted,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 3),
          Text(price, style: AppTypography.serifMd()),
          Text(
            sub,
            style: AppTypography.uiBody(
              color: AppColors.textSecondary,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class EditorialEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EditorialEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderHairline),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.iconChipBg,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderGoldSoft),
              ),
              child: Icon(icon, size: 24, color: AppColors.accentBrass),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: AppTypography.serifMd(),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: AppTypography.uiBody(
                color: AppColors.textSecondary,
                fontSize: 13.5,
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

Future<void> showDevRoleSwitcherSheet(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  if (auth.devPersonas.isEmpty && !auth.isLoadingPersonas) {
    await auth.init();
  }
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.bgCanvas,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => Consumer2<AuthProvider, LocaleProvider>(
      builder: (_, authState, localeState, _) {
        final s = localeState.s;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SheetDragHandle(),
                const SizedBox(height: 14),
                Text('DEV ROLE SWITCHER', style: AppTypography.kicker()),
                const SizedBox(height: 4),
                Text(s.roleSwitcher, style: AppTypography.serifLg()),
                const SizedBox(height: 6),
                Text(
                  s.isVi
                      ? 'Chuyển vai trò nhanh để kiểm thử Paywall (Guest/Hết hạn), Quyền sở hữu Mẹo (2 Thành viên), và Cổng Quản trị Cuộc thi (Admin).'
                      : 'Switch roles instantly to test Server Paywall (Guest/Expired), Tip Ownership (2 Members), and Contest Admin.',
                  style: AppTypography.uiBody(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 14),
                _RoleTile(
                  title: s.guestLabel,
                  subtitle: s.isVi
                      ? 'Chưa đăng nhập · Chỉ xem món FREE'
                      : 'Unauthenticated · FREE items only, Paywall active',
                  badge: 'GUEST',
                  tone: EditorialBadgeTone.neutral,
                  selected: authState.isGuest,
                  onTap: () async {
                    await authState.switchToGuest();
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 8),
                if (authState.isLoadingPersonas)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(
                        color: AppColors.brandTerracotta,
                      ),
                    ),
                  )
                else
                  ...authState.devPersonas.map((p) {
                    final isAdmin = p.role.toLowerCase() == 'admin';
                    final tone = isAdmin
                        ? EditorialBadgeTone.terracotta
                        : p.isActiveMember
                        ? EditorialBadgeTone.free
                        : EditorialBadgeTone.warning;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _RoleTile(
                        title: p.fullName,
                        subtitle: '${p.email} · ${p.label}',
                        badge: isAdmin
                            ? 'ADMIN'
                            : p.isActiveMember
                            ? 'ACTIVE'
                            : 'EXPIRED',
                        tone: tone,
                        selected: authState.currentUserId == p.id,
                        onTap: () async {
                          await authState.switchToUser(p);
                          await localeState.setLanguage(p.preferredLang);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _RoleTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badge;
  final EditorialBadgeTone tone;
  final bool selected;
  final VoidCallback onTap;

  const _RoleTile({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.tone,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.brandTerracottaTint : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? AppColors.brandTerracotta
                : AppColors.borderHairline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.uiBody(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.uiBody(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            EditorialBadge(label: badge, tone: tone),
          ],
        ),
      ),
    );
  }
}
