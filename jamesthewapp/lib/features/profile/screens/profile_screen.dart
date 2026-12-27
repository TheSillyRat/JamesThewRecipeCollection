import 'package:flutter/material.dart';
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

  void _hydrateForm(UserProfileModel profile) {
    if (_hydratedProfileId == profile.id) return;
    _hydratedProfileId = profile.id;
    _nameCtrl.text = profile.fullName;
    _phoneCtrl.text = profile.phone ?? '';
    _cityCtrl.text = profile.city ?? '';
    _bioCtrl.text = profile.bio ?? '';
    _preferredLang = profile.preferredLang;
    _avatarUrl = profile.avatarUrl;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 85);
      if (picked == null) return;
      setState(() => _uploadingAvatar = true);
      final uploaded = await sl<MediaUploadService>().uploadImage(picked, folder: 'avatars');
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

    String? trimOrNull(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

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

    if (auth.isGuest) {
      return EditorialEmptyState(
        icon: Icons.person_outline_rounded,
        title: s.guestProfileTitle,
        message: s.guestProfileDesc,
        action: ElevatedButton.icon(
          onPressed: () => showDevRoleSwitcherSheet(context),
          icon: const Icon(Icons.switch_account_outlined, size: 18),
          label: Text(s.roleSwitcher),
        ),
      );
    }

    if (state.isLoading && state.profile == null) {
      return const Center(child: CircularProgressIndicator(color: AppColors.brandTerracotta));
    }

    if (state.error != null && state.profile == null) {
      return EditorialEmptyState(
        icon: Icons.error_outline_rounded,
        title: s.isVi ? 'Không tải được hồ sơ' : 'Unable to load profile',
        message: state.error!,
        action: ElevatedButton(onPressed: state.loadProfile, child: Text(s.retry)),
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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(s.profileKicker, style: AppTypography.kicker()),
          const SizedBox(height: 4),
          Text(s.profileTitle, style: AppTypography.serifXl()),
          const SizedBox(height: 14),
          _buildSummaryCard(profile, auth.isAdmin),
          const SizedBox(height: 12),
          if (profile.currentSubscription != null) ...[
            _buildSubscriptionBanner(profile.currentSubscription!, dateFmt, s.isVi),
            const SizedBox(height: 12),
          ],
          if (auth.isAdmin) ...[
            _buildAdminShortcut(s.isVi),
            const SizedBox(height: 14),
          ],
          _buildEditForm(state.isSaving, s),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lightbulb_outline_rounded, color: AppColors.brandTerracotta),
                  title: Text(
                    s.isVi ? 'Mẹo nấu ăn của tôi (CRUD)' : 'My Cooking Tips (CRUD)',
                    style: AppTypography.uiBody(fontWeight: FontWeight.w600),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${profile.myTipsCount}', style: AppTypography.mono(color: AppColors.brandTerracotta)),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                    ],
                  ),
                  onTap: widget.onOpenMyTips,
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.switch_account_outlined, color: AppColors.textSecondary),
                  title: Text(s.roleSwitcher, style: AppTypography.uiBody(fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                  onTap: () => showDevRoleSwitcherSheet(context),
                ),
              ],
            ),
          ),
          if (profile.paymentHistory.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(s.billingHistory, style: AppTypography.serifMd()),
            const SizedBox(height: 8),
            ...profile.paymentHistory.map((tx) => _buildPaymentCard(tx, dateFmt)),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryCard(UserProfileModel profile, bool isAdmin) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Stack(
              children: [
                ClipOval(child: EditorialImage(imageUrl: _avatarUrl ?? profile.avatarUrl, width: 68, height: 68)),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: InkWell(
                    onTap: _uploadingAvatar ? null : _pickAvatar,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: AppColors.brandTerracotta,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Icon(
                        _uploadingAvatar ? Icons.hourglass_top_rounded : Icons.camera_alt_outlined,
                        size: 13,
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
                  Text(profile.fullName, style: AppTypography.serifMd()),
                  const SizedBox(height: 2),
                  Text(profile.email, style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 12.5)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      EditorialBadge(
                        label: profile.role.toUpperCase(),
                        tone: isAdmin ? EditorialBadgeTone.terracotta : EditorialBadgeTone.free,
                      ),
                      EditorialBadge(label: '${profile.myTipsCount} TIPS', tone: EditorialBadgeTone.neutral),
                      EditorialBadge(label: '${profile.myRecipesCount} RECIPES', tone: EditorialBadgeTone.neutral),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubscriptionBanner(SubscriptionSummaryModel sub, DateFormat dateFmt, bool isVi) {
    final bg = sub.isExpired ? AppColors.statusWarningTint : AppColors.accentBrassTint;
    final accent = sub.isExpired ? AppColors.statusWarning : AppColors.accentBrass;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: accent)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            sub.isExpired ? 'MEMBERSHIP EXPIRED' : 'ACTIVE ${sub.planCode.toUpperCase()} PLAN',
            style: AppTypography.mono(color: accent, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text(sub.planName, style: AppTypography.serifMd()),
          const SizedBox(height: 4),
          Text(
            '${isVi ? 'Hiệu lực đến' : 'Valid until'} ${dateFmt.format(sub.endDate.toLocal())}',
            style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminShortcut(bool isVi) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accentBrassTint,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.accentBrass),
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events_outlined, color: AppColors.accentBrass),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('CHEF JAMES ADMIN PORTAL', style: AppTypography.mono(color: AppColors.accentBrass, fontSize: 10.5)),
                const SizedBox(height: 2),
                Text(
                  isVi
                      ? 'Quản lý cuộc thi, chấm bài dự thi và công bố quán quân.'
                      : 'Manage contests, score entries, and publish winners.',
                  style: AppTypography.uiBody(fontSize: 12.5),
                ),
              ],
            ),
          ),
          if (widget.onOpenContestAdmin != null)
            TextButton(onPressed: widget.onOpenContestAdmin, child: Text(isVi ? 'Mở' : 'Open')),
        ],
      ),
    );
  }

  Widget _buildEditForm(bool isSaving, AppStrings s) {
    final isVi = s.isVi;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.editProfileInline, style: AppTypography.serifLg()),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameCtrl,
                decoration: InputDecoration(labelText: isVi ? 'Họ và tên *' : 'Full Name *'),
                validator: (v) {
                  final val = (v ?? '').trim();
                  if (val.isEmpty) return isVi ? 'Họ và tên không được để trống.' : 'Full name is required.';
                  if (val.length < 2) return isVi ? 'Tối thiểu 2 ký tự.' : 'Must be at least 2 characters.';
                  if (val.length > 150) return isVi ? 'Tối đa 150 ký tự.' : 'Maximum 150 characters.';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: isVi ? 'Số điện thoại' : 'Phone Number',
                  hintText: '+84 908 112 233',
                ),
                validator: (v) {
                  final val = (v ?? '').trim();
                  if (val.isEmpty) return null;
                  if (!RegExp(r'^[0-9+\-\s()]{7,20}$').hasMatch(val)) {
                    return isVi ? 'Số điện thoại không hợp lệ (7-20 ký tự số).' : 'Invalid phone format (7-20 digits).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _cityCtrl,
                decoration: InputDecoration(labelText: isVi ? 'Thành phố' : 'City', hintText: 'Ho Chi Minh City'),
                validator: (v) =>
                    (v ?? '').trim().length > 100 ? (isVi ? 'Tối đa 100 ký tự.' : 'Max 100 characters.') : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bioCtrl,
                maxLines: 3,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: isVi ? 'Giới thiệu gian bếp (Bio)' : 'Kitchen Bio',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 8),
              Text(isVi ? 'Ngôn ngữ ưu tiên (EN / VI)' : 'Preferred Language (EN / VI)', style: AppTypography.uiLabel()),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _LangChoice(
                      label: 'English (EN)',
                      selected: _preferredLang == 'en',
                      onTap: () => setState(() => _preferredLang = 'en'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _LangChoice(
                      label: 'Tiếng Việt (VI)',
                      selected: _preferredLang == 'vi',
                      onTap: () => setState(() => _preferredLang = 'vi'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: isSaving ? null : _saveProfile,
                  child: isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(s.saveProfile),
                ),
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
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tx.receiptCode, style: AppTypography.mono(color: AppColors.textPrimary)),
                    const SizedBox(height: 3),
                    Text(
                      '${tx.method}${tx.cardLast4 != null ? ' •••• ${tx.cardLast4}' : ''} · ${dateFmt.format(tx.createdAt.toLocal())}',
                      style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('\$${tx.amountUsd.toStringAsFixed(2)}', style: AppTypography.mono(color: AppColors.brandTerracotta, fontSize: 13)),
                  const SizedBox(height: 4),
                  EditorialBadge(label: tx.status.toUpperCase(), tone: EditorialBadgeTone.free),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LangChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LangChoice({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.brandTerracottaTint : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? AppColors.brandTerracotta : AppColors.borderHairline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.uiLabel(color: selected ? AppColors.brandTerracotta : AppColors.textSecondary),
        ),
      ),
    );
  }
}
