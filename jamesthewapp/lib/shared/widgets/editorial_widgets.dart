import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';

enum EditorialBadgeTone { free, paid, terracotta, neutral, danger, warning }

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class SheetDragHandle extends StatelessWidget {
  const SheetDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 42,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.borderStrong,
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

  factory EditorialBadge.contestStatus(String status) => switch (status.toLowerCase()) {
        'open' => const EditorialBadge(label: 'OPEN', tone: EditorialBadgeTone.free),
        'reviewing' => const EditorialBadge(label: 'REVIEWING', tone: EditorialBadgeTone.terracotta),
        'announced' => const EditorialBadge(label: 'ANNOUNCED', tone: EditorialBadgeTone.paid),
        'cancelled' => const EditorialBadge(label: 'CANCELLED', tone: EditorialBadgeTone.danger),
        _ => const EditorialBadge(label: 'UPCOMING', tone: EditorialBadgeTone.neutral),
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (tone) {
      EditorialBadgeTone.free => (AppColors.accentSageTint, AppColors.accentSage, Colors.transparent),
      EditorialBadgeTone.paid => (
          AppColors.accentBrassTint,
          AppColors.accentBrass,
          AppColors.accentBrass.withValues(alpha: 0.35),
        ),
      EditorialBadgeTone.terracotta => (AppColors.brandTerracottaTint, AppColors.brandTerracotta, Colors.transparent),
      EditorialBadgeTone.danger => (AppColors.statusDangerTint, AppColors.statusDanger, Colors.transparent),
      EditorialBadgeTone.warning => (AppColors.statusWarningTint, AppColors.statusWarning, Colors.transparent),
      EditorialBadgeTone.neutral => (AppColors.bgParchment, AppColors.textSecondary, AppColors.borderHairline),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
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
          Text(label, style: AppTypography.mono(color: fg, fontSize: 10.5)),
        ],
      ),
    );
  }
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
    for (final name in ['cauliflower', 'risotto', 'carrot-tonic', 'duck-breast']) {
      if (lower.contains(name.split('-').first)) return 'assets/images/recipe-$name.jpg';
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
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brandTerracotta),
                ),
              );
            },
            errorBuilder: (_, _, _) => Image.asset(fallback, width: width, height: height, fit: fit),
          );

    return borderRadius != null ? ClipRRect(borderRadius: borderRadius!, child: img) : img;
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

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.accentBrassTint,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.accentBrass, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lock_outline_rounded, size: 15, color: AppColors.accentBrass),
              const SizedBox(width: 6),
              Text(
                s.isVi ? 'MỞ KHÓA THÀNH VIÊN' : 'UNLOCK WITH MEMBERSHIP',
                style: AppTypography.mono(color: AppColors.accentBrass, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(title, style: AppTypography.serifLg()),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(subtitle!, style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 13.5)),
          ],
          const SizedBox(height: 14),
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
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.accentBrass, foregroundColor: Colors.white),
              onPressed: onUpgradePressed ?? () => showDevRoleSwitcherSheet(context),
              icon: const Icon(Icons.workspace_premium_outlined, size: 17),
              label: Text(
                auth.isGuest
                    ? (s.isVi ? 'Nâng cấp / Thử tài khoản Thành viên' : 'Unlock or Test Active Member')
                    : (s.isVi ? 'Gia hạn gói Thành viên (\$10 / \$100)' : 'Renew Membership (\$10 / \$100)'),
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

  const _PlanTile({required this.kicker, required this.price, required this.sub, required this.highlighted});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(6),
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
            style: AppTypography.mono(color: highlighted ? AppColors.accentBrass : AppColors.textMuted, fontSize: 10),
          ),
          const SizedBox(height: 3),
          Text(price, style: AppTypography.serifMd()),
          Text(sub, style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 11.5)),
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
          color: AppColors.bgParchment,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.borderHairline),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(title, style: AppTypography.serifMd(), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              message,
              style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 13.5),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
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
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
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
                  style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                _RoleTile(
                  title: s.guestLabel,
                  subtitle: s.isVi ? 'Chưa đăng nhập · Chỉ xem món FREE' : 'Unauthenticated · FREE items only, Paywall active',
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
                      child: CircularProgressIndicator(color: AppColors.brandTerracotta),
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
                        badge: isAdmin ? 'ADMIN' : p.isActiveMember ? 'ACTIVE' : 'EXPIRED',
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
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.brandTerracottaTint : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? AppColors.brandTerracotta : AppColors.borderHairline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.uiBody(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 12)),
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
