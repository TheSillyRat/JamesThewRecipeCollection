import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/services/media_upload_service.dart';
import '../../../shared/widgets/editorial_widgets.dart';
import '../../../shared/widgets/premium_cta_button.dart';
import '../../feedback/widgets/site_feedback_sheet.dart';
import '../models/profile_model.dart';
import '../providers/profile_provider.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onOpenMyTips;
  final VoidCallback? onOpenContestAdmin;

  const ProfileScreen({super.key, this.onOpenMyTips, this.onOpenContestAdmin});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();

  String _preferredLang = 'en';
  String? _avatarUrl;
  bool _uploadingAvatar = false;
  int? _hydratedProfileId;
  String _lastContextKey = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final locale = context.watch<LocaleProvider>();
    final key = '${auth.currentUserId}_${locale.lang}';
    if (_lastContextKey != key) {
      _lastContextKey = key;
      _hydratedProfileId = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<ProfileProvider>().loadProfile();
      });
    }
  }

  void _hydrateForm(UserProfileModel profile, {bool force = false}) {
    if (!force && _hydratedProfileId == profile.id) return;
    _hydratedProfileId = profile.id;
    _nameCtrl.text = profile.fullName;
    _emailCtrl.text = profile.email;
    _phoneCtrl.text = profile.phone ?? '';
    _cityCtrl.text = profile.city ?? '';
    _bioCtrl.text = profile.bio ?? '';
    _preferredLang = profile.preferredLang;
    _avatarUrl = profile.avatarUrl;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'JT';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _pickAvatar() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 85,
      );
      if (picked == null) return;
      setState(() => _uploadingAvatar = true);
      final uploaded = await sl<MediaUploadService>().uploadImage(
        picked,
        folder: 'avatars',
      );
      if (mounted) setState(() => _avatarUrl = uploaded);
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    final s = context.read<LocaleProvider>().s;
    final provider = context.read<ProfileProvider>();

    String? trimOrNull(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();

    try {
      await provider.saveProfile(
        UpdateProfilePayload(
          fullName: _nameCtrl.text.trim(),
          phone: trimOrNull(_phoneCtrl),
          city: trimOrNull(_cityCtrl),
          bio: trimOrNull(_bioCtrl),
          avatarUrl: _avatarUrl,
          preferredLang: _preferredLang,
        ),
      );
      if (mounted) showSnack(context, s.profileSaved);
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final auth = context.watch<AuthProvider>();
    final state = context.watch<ProfileProvider>();

    // Figma M12 Guest Hub View
    if (auth.isGuest) {
      return _buildGuestProfileHub(context, s);
    }

    if (state.isLoading && state.profile == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.brandTerracotta),
      );
    }

    if (state.error != null && state.profile == null) {
      return EditorialEmptyState(
        icon: Icons.error_outline_rounded,
        title: s.isVi ? 'Không tải được hồ sơ' : 'Unable to load profile',
        message: state.error!,
        action: ElevatedButton(
          onPressed: state.loadProfile,
          child: Text(s.retry),
        ),
      );
    }

    final profile = state.profile;
    if (profile == null) return const SizedBox.shrink();
    _hydrateForm(profile);

    final dateFmt = DateFormat('MMM dd, yyyy');

    return RefreshIndicator(
      color: AppColors.brandTerracotta,
      onRefresh: () async {
        _hydratedProfileId = null;
        await state.loadProfile();
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(s.profileTitle, style: AppTypography.serifXl()),
              ),
              IconButton(
                tooltip: s.roleSwitcher,
                onPressed: () => showDevRoleSwitcherSheet(context),
                icon: const Icon(
                  Icons.settings_outlined,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Figma M12 Member unified identity + membership badge ribbon card
          _buildIdentityCard(profile, auth.isAdmin, dateFmt, s.isVi),
          const SizedBox(height: 14),
          // Figma M12 Personal Details inline edit card
          _buildEditForm(profile, state.isSaving, s),
          const SizedBox(height: 14),
          // Figma M12 Action List Card
          Card(
            child: Column(
              children: [
                EditorialActionTile(
                  icon: Icons.description_outlined,
                  title: s.isVi
                      ? 'Bài viết của tôi (${profile.myTipsCount + profile.myRecipesCount})'
                      : 'My Submissions (${profile.myTipsCount + profile.myRecipesCount})',
                  subtitle: s.isVi
                      ? '${profile.myRecipesCount} Công thức · ${profile.myTipsCount} Mẹo bếp — Xem, Sửa, Xóa'
                      : '${profile.myRecipesCount} Recipes · ${profile.myTipsCount} Tips — View, Edit, Delete',
                  onTap: widget.onOpenMyTips,
                ),
                const Divider(height: 1),
                EditorialActionTile(
                  icon: Icons.emoji_events_outlined,
                  title: s.isVi
                      ? 'Thông Báo Cuộc Thi'
                      : 'Contest Announcements',
                  subtitle: s.isVi
                      ? 'Quán quân mới nhất & lưu trữ'
                      : 'Latest & archived winners',
                  onTap: () => context.go('/announcements'),
                ),
                if (auth.isAdmin) ...[
                  const Divider(height: 1),
                  EditorialActionTile(
                    icon: Icons.gavel_outlined,
                    title: s.isVi
                        ? 'Cổng Quản Trị Cuộc Thi'
                        : 'Chef James Admin Portal',
                    subtitle: s.isVi
                        ? 'Quản lý cuộc thi, chấm bài & công bố quán quân'
                        : 'Manage contests, score entries & publish winners',
                    onTap: widget.onOpenContestAdmin,
                  ),
                ],
                if (auth.isMember) ...[
                  const Divider(height: 1),
                  EditorialActionTile(
                    icon: Icons.card_membership_outlined,
                    title: s.isVi
                        ? 'Gói thành viên & Lịch sử thanh toán'
                        : 'My Subscription & Billing History',
                    subtitle: s.isVi
                        ? 'Xem biên lai và gia hạn gói'
                        : 'View receipts & renew plan',
                    onTap: () => context.push('/membership/manage'),
                  ),
                ],
                const Divider(height: 1),
                EditorialActionTile(
                  icon: Icons.feedback_outlined,
                  title: s.isVi ? 'Góp ý cho website' : 'Send Site Feedback',
                  subtitle: s.isVi ? 'Gửi nhận xét và đề xuất cải thiện' : 'Share ideas or report issues',
                  onTap: () => showSiteFeedbackSheet(context),
                ),
                const Divider(height: 1),
                EditorialActionTile(
                  icon: Icons.switch_account_outlined,
                  title: s.roleSwitcher,
                  subtitle: s.isVi
                      ? 'Đổi vai trò kiểm thử (Guest / Member / Admin)'
                      : 'Switch demo role (Guest / Member / Admin)',
                  onTap: () => showDevRoleSwitcherSheet(context),
                ),
              ],
            ),
          ),
          if (profile.paymentHistory.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(s.billingHistory, style: AppTypography.serifMd()),
            const SizedBox(height: 8),
            ...profile.paymentHistory.map(
              (tx) => _buildPaymentCard(tx, dateFmt),
            ),
          ],
          const SizedBox(height: 18),
          // Figma M12 soft-rose Sign Out pill button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.bgRoseSoft,
                foregroundColor: AppColors.statusDanger,
                side: const BorderSide(color: AppColors.borderRoseSoft),
              ),
              onPressed: () async {
                await auth.logout();
                if (context.mounted) {
                  showSnack(
                    context,
                    s.isVi
                        ? 'Đã đăng xuất về chế độ Khách.'
                        : 'Signed out to Guest mode.',
                  );
                }
              },
              child: Text(s.isVi ? 'Đăng xuất' : 'Sign Out'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuestProfileHub(BuildContext context, AppStrings s) {
    final rows = [
      (
        s.isVi ? 'Công thức & Mẹo miễn phí' : 'Free Recipes & Tips',
        s.isVi ? 'Có' : 'Yes',
        s.isVi ? 'Có' : 'Yes',
      ),
      (
        s.isVi ? 'Dự thi & Gửi nhận xét' : 'Enter Contests & Feedback',
        s.isVi ? 'Có' : 'Yes',
        s.isVi ? 'Có' : 'Yes',
      ),
      (
        s.isVi ? 'Công thức Thành viên' : 'Members-Only Formulas',
        '—',
        s.isVi ? 'Tất cả' : 'All',
      ),
      (
        s.isVi ? 'Đăng & Sửa bài viết' : 'Publish / Edit Own Posts',
        '—',
        s.isVi ? 'Có' : 'Yes',
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text(s.profileTitle, style: AppTypography.serifXl()),
        const SizedBox(height: 14),
        // Figma M12 Guest hero white card
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.iconChipBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.borderGoldSoft),
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    size: 28,
                    color: AppColors.accentBrass,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  s.isVi ? 'Nấu Ăn Cùng Chef James' : 'Cook With Chef James',
                  style: AppTypography.serifLg().copyWith(fontSize: 22),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  s.isVi
                      ? 'Mở khóa toàn bộ công thức khách sạn 5 sao, xem món cộng đồng và chia sẻ mẹo bếp của riêng bạn.'
                      : 'Unlock every hotel formula, browse community dishes, and publish your own recipes & tips.',
                  style: AppTypography.uiBody(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                PremiumCtaButton(
                  label: s.isVi
                      ? 'Mở Khóa Kho Công Thức →'
                      : 'Unlock Chef\'s Secret Vault →',
                  badgeText: 'SAVE \$20',
                  subText: s.isVi
                      ? 'Công thức khách sạn 5 sao · Từ \$8.33/tháng · Hủy bất kỳ lúc nào'
                      : '5-star hotel formulas · From \$8.33/mo · Cancel anytime',
                  onPressed: () => context.push('/membership/checkout'),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => showDevRoleSwitcherSheet(context),
                    child: Text(
                      s.isVi
                          ? 'Đăng nhập tài khoản có sẵn'
                          : 'Sign In to Existing Account',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        // Figma M12 Guest vs Registered Member comparison table card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.bgGoldCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderGoldSoft),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.isVi
                    ? 'SO SÁNH KHÁCH & THÀNH VIÊN'
                    : 'GUEST VS REGISTERED MEMBER',
                style: AppTypography.kicker(color: AppColors.brandTerracotta),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      s.isVi ? 'TÍNH NĂNG' : 'FEATURE',
                      style: AppTypography.mono(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      s.isVi ? 'KHÁCH' : 'GUEST',
                      textAlign: TextAlign.center,
                      style: AppTypography.mono(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      s.isVi ? 'THÀNH VIÊN' : 'MEMBER',
                      textAlign: TextAlign.center,
                      style: AppTypography.mono(
                        color: AppColors.brandTerracotta,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Divider(height: 1),
              ...rows.asMap().entries.map((entry) {
                final row = entry.value;
                final isLast = entry.key == rows.length - 1;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: Text(
                              row.$1,
                              style: AppTypography.uiBody(fontSize: 12.5),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              row.$2,
                              textAlign: TextAlign.center,
                              style: AppTypography.uiLabel(
                                color: row.$2 == '—'
                                    ? AppColors.textMuted
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              row.$3,
                              textAlign: TextAlign.center,
                              style: AppTypography.uiLabel(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isLast)
                      Divider(
                        height: 1,
                        color: AppColors.borderGoldSoft.withValues(alpha: 0.7),
                      ),
                  ],
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              EditorialActionTile(
                icon: Icons.emoji_events_outlined,
                title: s.isVi ? 'Thông Báo Cuộc Thi' : 'Contest Announcements',
                subtitle: s.isVi
                    ? 'Xem quán quân chính thức & lưu trữ'
                    : 'View official winners & archive',
                onTap: () => context.go('/announcements'),
              ),
              const Divider(height: 1),
              EditorialActionTile(
                icon: Icons.feedback_outlined,
                title: s.isVi ? 'Góp ý cho website' : 'Send Site Feedback',
                subtitle: s.isVi ? 'Gửi nhận xét và đề xuất cải thiện' : 'Share ideas or report issues',
                onTap: () => showSiteFeedbackSheet(context),
              ),
              const Divider(height: 1),
              EditorialActionTile(
                icon: Icons.switch_account_outlined,
                title: s.roleSwitcher,
                subtitle: s.isVi
                    ? 'Chuyển nhanh tài khoản Thành viên hoặc Admin'
                    : 'Switch to Member or Admin demo account',
                onTap: () => showDevRoleSwitcherSheet(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIdentityCard(
    UserProfileModel profile,
    bool isAdmin,
    DateFormat dateFmt,
    bool isVi,
  ) {
    final sub = profile.currentSubscription;
    final hasAvatar = (_avatarUrl ?? profile.avatarUrl)?.isNotEmpty ?? false;

    final String ribbonBadge;
    final String ribbonSub;
    final Color ribbonBg;
    final Color ribbonBorder;
    final Color pillColor;

    if (isAdmin) {
      ribbonBadge = 'CHEF JAMES · ADMIN';
      ribbonSub = isVi
          ? 'Toàn quyền quản trị & chấm giải'
          : 'Full Studio & Contest Admin Access';
      ribbonBg = AppColors.brandTerracottaTint;
      ribbonBorder = AppColors.brandTerracotta.withValues(alpha: 0.35);
      pillColor = AppColors.brandTerracotta;
    } else if (sub != null) {
      final isYearly = sub.planCode.toLowerCase().contains('year');
      ribbonBadge = sub.isExpired
          ? 'EXPIRED'
          : isYearly
          ? 'YEARLY · \$${sub.priceUsd.toStringAsFixed(0)}/YR'
          : 'MONTHLY · \$${sub.priceUsd.toStringAsFixed(0)}/MO';
      ribbonSub =
          '${isVi ? 'Hiệu lực đến' : 'Valid until'} ${dateFmt.format(sub.endDate.toLocal())}';
      ribbonBg = sub.isExpired
          ? AppColors.statusWarningTint
          : AppColors.bgGoldCard;
      ribbonBorder = sub.isExpired
          ? AppColors.statusWarning
          : AppColors.borderGoldSoft;
      pillColor = sub.isExpired
          ? AppColors.statusWarning
          : AppColors.brandTerracotta;
    } else {
      ribbonBadge = profile.role.toUpperCase();
      ribbonSub =
          '${profile.myTipsCount} ${isVi ? 'mẹo' : 'tips'} · ${profile.myRecipesCount} ${isVi ? 'công thức' : 'recipes'}';
      ribbonBg = AppColors.bgGoldCard;
      ribbonBorder = AppColors.borderGoldSoft;
      pillColor = AppColors.accentSage;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Stack(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: AppColors.iconChipBg,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.brandTerracotta,
                          width: 1.8,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      alignment: Alignment.center,
                      child: hasAvatar
                          ? EditorialImage(
                              imageUrl: _avatarUrl ?? profile.avatarUrl,
                              width: 60,
                              height: 60,
                            )
                          : Text(
                              _initials(profile.fullName),
                              style: AppTypography.serifLg(
                                color: AppColors.brandTerracotta,
                              ),
                            ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: InkWell(
                        onTap: _uploadingAvatar ? null : _pickAvatar,
                        child: Container(
                          padding: const EdgeInsets.all(4.5),
                          decoration: BoxDecoration(
                            color: AppColors.brandTerracotta,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: Icon(
                            _uploadingAvatar
                                ? Icons.hourglass_top_rounded
                                : Icons.camera_alt_outlined,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.fullName,
                        style: AppTypography.serifLg().copyWith(fontSize: 20),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          profile.email,
                          if (profile.city != null && profile.city!.isNotEmpty)
                            profile.city!,
                        ].join(' · '),
                        style: AppTypography.uiBody(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Figma M12 integrated subscription status ribbon
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                color: ribbonBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ribbonBorder),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: pillColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      ribbonBadge,
                      style: AppTypography.mono(
                        color: Colors.white,
                        fontSize: 9.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      ribbonSub,
                      textAlign: TextAlign.right,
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditForm(UserProfileModel profile, bool isSaving, AppStrings s) {
    final isVi = s.isVi;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isVi ? 'Thông Tin Cá Nhân' : 'Personal Details',
                      style: AppTypography.serifLg(),
                    ),
                  ),
                  EditorialBadge(
                    label: isVi ? 'SỬA TRỰC TIẾP' : 'EDITING INLINE',
                    tone: EditorialBadgeTone.terracotta,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              EditorialFieldLabel(isVi ? 'Họ và tên *' : 'Full Name *'),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(hintText: 'Minh Anh Tran'),
                validator: (v) {
                  final val = (v ?? '').trim();
                  if (val.isEmpty)
                    return isVi
                        ? 'Họ và tên không được để trống.'
                        : 'Full name is required.';
                  if (val.length < 2)
                    return isVi
                        ? 'Tối thiểu 2 ký tự.'
                        : 'Must be at least 2 characters.';
                  if (val.length > 150)
                    return isVi
                        ? 'Tối đa 150 ký tự.'
                        : 'Maximum 150 characters.';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              EditorialFieldLabel(
                isVi ? 'Email (Chỉ đọc)' : 'Email Address (Read-only)',
              ),
              TextFormField(
                controller: _emailCtrl,
                readOnly: true,
                enabled: false,
                decoration: const InputDecoration(
                  fillColor: AppColors.bgReadOnlyFill,
                ),
              ),
              const SizedBox(height: 12),
              // Figma M12 2-column Phone & City row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        EditorialFieldLabel(isVi ? 'Số điện thoại' : 'Phone'),
                        TextFormField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            hintText: '+84 908 112 233',
                          ),
                          validator: (v) {
                            final val = (v ?? '').trim();
                            if (val.isEmpty) return null;
                            if (!RegExp(r'^[0-9+\-\s()]{7,20}$')
                                .hasMatch(val)) {
                              return isVi
                                  ? 'SĐT không hợp lệ.'
                                  : 'Invalid phone.';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        EditorialFieldLabel(isVi ? 'Thành phố' : 'City'),
                        TextFormField(
                          controller: _cityCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Ho Chi Minh City',
                          ),
                          validator: (v) => (v ?? '').trim().length > 100
                              ? (isVi ? 'Tối đa 100 ký tự.' : 'Max 100 chars.')
                              : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              EditorialFieldLabel(isVi ? 'Giới thiệu gian bếp' : 'Kitchen Bio'),
              TextFormField(
                controller: _bioCtrl,
                maxLines: 3,
                maxLength: 500,
                decoration: InputDecoration(
                  hintText: isVi
                      ? 'Chia sẻ phong cách nấu ăn của bạn...'
                      : 'Weekend baker obsessed with hand-rolled pasta...',
                ),
              ),
              const SizedBox(height: 6),
              EditorialFieldLabel(
                isVi
                    ? 'Ngôn ngữ ưu tiên (EN / VI)'
                    : 'Preferred Language (EN / VI)',
              ),
              EditorialSegmentedPill(
                labels: const ['English (EN)', 'Tiếng Việt (VI)'],
                selectedIndex: _preferredLang == 'vi' ? 1 : 0,
                onChanged: (idx) =>
                    setState(() => _preferredLang = idx == 1 ? 'vi' : 'en'),
              ),
              const SizedBox(height: 18),
              // Figma M12 Cancel + Save Changes pill row
              Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: OutlinedButton(
                      onPressed: isSaving
                          ? null
                          : () {
                              setState(
                                () => _hydrateForm(profile, force: true),
                              );
                              showSnack(
                                context,
                                isVi
                                    ? 'Đã hoàn tác thay đổi.'
                                    : 'Changes discarded.',
                              );
                            },
                      child: Text(s.cancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 6,
                    child: ElevatedButton(
                      onPressed: isSaving ? null : _saveProfile,
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(isVi ? 'Lưu thay đổi' : 'Save Changes'),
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

  Widget _buildPaymentCard(PaymentHistoryModel tx, DateFormat dateFmt) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx.receiptCode,
                      style: AppTypography.mono(color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${tx.method}${tx.cardLast4 != null ? ' •••• ${tx.cardLast4}' : ''} · ${dateFmt.format(tx.createdAt.toLocal())}',
                      style: AppTypography.uiBody(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '\$${tx.amountUsd.toStringAsFixed(2)}',
                    style: AppTypography.mono(
                      color: AppColors.brandTerracotta,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  EditorialBadge(
                    label: tx.status.toUpperCase(),
                    tone: EditorialBadgeTone.free,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
