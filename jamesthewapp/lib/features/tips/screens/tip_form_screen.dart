import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/services/media_upload_service.dart';
import '../../../shared/widgets/editorial_widgets.dart';
import '../models/tip_model.dart';
import '../providers/tips_provider.dart';

class TipFormScreen extends StatefulWidget {
  final TipModel? existingTip;
  const TipFormScreen({super.key, this.existingTip});

  @override
  State<TipFormScreen> createState() => _TipFormScreenState();
}

class _TipFormScreenState extends State<TipFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleEnCtrl = TextEditingController();
  final _contentEnCtrl = TextEditingController();
  final _titleViCtrl = TextEditingController();
  final _contentViCtrl = TextEditingController();

  String? _imageUrl;
  bool _isFree = true;
  bool _isUploading = false;
  int _langTab = 0;

  bool get _isEdit => widget.existingTip != null;

  static const _presetImages = [
    '/uploads/seed/recipe-cavatelli.jpg',
    '/uploads/seed/recipe-cauliflower.jpg',
    '/uploads/seed/recipe-risotto.jpg',
    '/uploads/seed/recipe-carrot-tonic.jpg',
  ];

  @override
  void initState() {
    super.initState();
    final tip = widget.existingTip;
    if (tip == null) return;

    final en = tip.translationFor('en');
    final vi = tip.translationFor('vi');
    _titleEnCtrl.text =
        en?.title ?? (tip.resolvedLanguage == 'en' ? tip.title : '');
    _contentEnCtrl.text =
        en?.content ??
        (tip.resolvedLanguage == 'en' ? (tip.content ?? '') : '');
    _titleViCtrl.text =
        vi?.title ?? (tip.resolvedLanguage == 'vi' ? tip.title : '');
    _contentViCtrl.text =
        vi?.content ??
        (tip.resolvedLanguage == 'vi' ? (tip.content ?? '') : '');
    _imageUrl = tip.imageUrl;
    _isFree = tip.isFree;
  }

  @override
  void dispose() {
    _titleEnCtrl.dispose();
    _contentEnCtrl.dispose();
    _titleViCtrl.dispose();
    _contentViCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;

      setState(() => _isUploading = true);
      final url = await sl<MediaUploadService>().uploadImage(
        picked,
        folder: 'tips',
      );
      if (!mounted) return;
      setState(() => _imageUrl = url);
      showSnack(context, 'Image uploaded successfully.');
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _submit() async {
    final s = context.read<LocaleProvider>().s;
    final hasTitleEn = _titleEnCtrl.text.trim().isNotEmpty;
    final hasContentEn = _contentEnCtrl.text.trim().isNotEmpty;
    final hasTitleVi = _titleViCtrl.text.trim().isNotEmpty;
    final hasContentVi = _contentViCtrl.text.trim().isNotEmpty;
    final hasEn = hasTitleEn && hasContentEn;
    final hasVi = hasTitleVi && hasContentVi;

    if (!hasEn && !hasVi) {
      showSnack(
        context,
        s.isVi
            ? 'Vui lòng nhập đầy đủ Tiêu đề và Nội dung cho ít nhất 1 ngôn ngữ (EN hoặc VI).'
            : 'Please enter both Title and Content in at least one language (English or Vietnamese).',
      );
      return;
    }
    if (hasTitleEn != hasContentEn) {
      showSnack(
        context,
        s.isVi
            ? 'Bản Tiếng Anh cần đủ cả Tiêu đề và Nội dung.'
            : 'English tab requires both Title and Content.',
      );
      return;
    }
    if (hasTitleVi != hasContentVi) {
      showSnack(
        context,
        s.isVi
            ? 'Bản Tiếng Việt cần đủ cả Tiêu đề và Nội dung.'
            : 'Vietnamese tab requires both Title and Content.',
      );
      return;
    }

    final payload = UpsertTipPayload(
      titleEn: hasEn ? _titleEnCtrl.text.trim() : null,
      contentEn: hasEn ? _contentEnCtrl.text.trim() : null,
      titleVi: hasVi ? _titleViCtrl.text.trim() : null,
      contentVi: hasVi ? _contentViCtrl.text.trim() : null,
      imageUrl: _imageUrl,
      isFree: _isFree,
    );

    final provider = context.read<TipsProvider>();
    try {
      if (_isEdit) {
        await provider.updateTip(widget.existingTip!.id, payload);
      } else {
        await provider.createTip(payload);
      }
      if (!mounted) return;
      showSnack(
        context,
        _isEdit
            ? (s.isVi ? 'Đã cập nhật mẹo nấu ăn.' : 'Cooking tip updated.')
            : (s.isVi ? 'Đã đăng mẹo nấu ăn mới.' : 'Cooking tip published.'),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final auth = context.watch<AuthProvider>();
    final mutating = context.watch<TipsProvider>().isMutating;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(_isEdit ? s.editTip : s.newTip),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: EditorialBadge(
                label: auth.isAdmin ? 'CHEF TIP' : 'COMMUNITY',
                tone: EditorialBadgeTone.neutral,
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            // Figma M09 pill toggle bar
            EditorialSegmentedPill(
              labels: const ['English (EN)', 'Tiếng Việt (VI)'],
              selectedIndex: _langTab,
              onChanged: (idx) => setState(() => _langTab = idx),
            ),
            const SizedBox(height: 16),
            // Figma M09 Dish / Cover Photo warm cream box with floating Change pill
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.bgGoldCard,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderGoldSoft),
              ),
              child: Column(
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: _imageUrl != null
                            ? EditorialImage(
                                imageUrl: _imageUrl,
                                width: double.infinity,
                                height: 168,
                              )
                            : Container(
                                width: double.infinity,
                                height: 150,
                                color: AppColors.bgSurface,
                                alignment: Alignment.center,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.add_photo_alternate_outlined,
                                      size: 30,
                                      color: AppColors.accentBrass,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      s.isVi
                                          ? 'Chưa chọn ảnh minh họa'
                                          : 'No cover photo selected',
                                      style: AppTypography.uiBody(
                                        color: AppColors.textMuted,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: Row(
                          children: [
                            if (_imageUrl != null) ...[
                              Material(
                                color: Colors.white.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(999),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => setState(() => _imageUrl = null),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    child: Text(
                                      s.isVi ? 'Gỡ' : 'Clear',
                                      style: AppTypography.uiLabel(
                                        color: AppColors.statusDanger,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Material(
                              color: Colors.white.withValues(alpha: 0.95),
                              borderRadius: BorderRadius.circular(999),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: _isUploading
                                    ? null
                                    : () => _pickAndUploadImage(
                                        ImageSource.gallery,
                                      ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.camera_alt_outlined,
                                        size: 14,
                                        color: AppColors.textPrimary,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        _isUploading
                                            ? (s.isVi
                                                  ? 'Đang tải...'
                                                  : 'Uploading...')
                                            : (s.isVi ? 'Đổi ảnh' : 'Change'),
                                        style: AppTypography.uiLabel(
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.image_outlined,
                        size: 13,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        s.isVi
                            ? 'Tải ảnh mẹo bếp (JPG, PNG) hoặc chọn ảnh mẫu'
                            : 'Upload cover photo (JPG, PNG) or quick-pick',
                        style: AppTypography.uiBody(
                          color: AppColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 52,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _presetImages.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) {
                        final url = _presetImages[idx];
                        final selected = _imageUrl == url;
                        return InkWell(
                          onTap: () => setState(() => _imageUrl = url),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected
                                    ? AppColors.brandTerracotta
                                    : AppColors.borderHairline,
                                width: selected ? 2 : 1,
                              ),
                            ),
                            child: EditorialImage(
                              imageUrl: url,
                              width: 68,
                              height: 50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Figma M09 Basic Info carded section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _langTab == 0
                          ? 'Basic Info (English)'
                          : 'Nội Dung Mẹo Bếp (Tiếng Việt)',
                      style: AppTypography.serifLg(),
                    ),
                    const SizedBox(height: 14),
                    if (_langTab == 0) ...[
                      const EditorialFieldLabel('Tip Title (English) *'),
                      TextFormField(
                        controller: _titleEnCtrl,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Why Salting Onions Early Changes Your Sauce',
                        ),
                      ),
                      const SizedBox(height: 14),
                      const EditorialFieldLabel('Tip Content (English) *'),
                      TextFormField(
                        controller: _contentEnCtrl,
                        maxLines: 6,
                        decoration: const InputDecoration(
                          hintText: 'Explain the technique, temperature, and why it works...',
                        ),
                      ),
                    ] else ...[
                      const EditorialFieldLabel(
                        'Tiêu đề Mẹo bếp (Tiếng Việt) *',
                      ),
                      TextFormField(
                        controller: _titleViCtrl,
                        decoration: const InputDecoration(
                          hintText:
                              'VD: Mẹo giữ thớt gỗ không trượt khi thái nhanh',
                        ),
                      ),
                      const SizedBox(height: 14),
                      const EditorialFieldLabel(
                        'Nội dung chi tiết (Tiếng Việt) *',
                      ),
                      TextFormField(
                        controller: _contentViCtrl,
                        maxLines: 6,
                        decoration: const InputDecoration(
                          hintText:
                              'Chia sẻ bí quyết thực tế từ gian bếp của bạn...',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (auth.isAdmin) ...[
              const SizedBox(height: 14),
              Card(
                child: SwitchListTile(
                  activeThumbColor: AppColors.accentSage,
                  title: Text(
                    _isFree
                        ? 'FREE TIP (Public)'
                        : 'MEMBERS ONLY (Paywall Protected)',
                    style: AppTypography.uiLabel(),
                  ),
                  subtitle: Text(
                    s.isVi
                        ? 'Quyền Admin: quyết định mẹo này mở miễn phí hay chỉ dành cho thành viên.'
                        : 'Admin privilege: control whether this tip is public or Members-Only.',
                    style: AppTypography.uiBody(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  value: _isFree,
                  onChanged: (v) => setState(() => _isFree = v),
                ),
              ),
            ],
            const SizedBox(height: 22),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: mutating || _isUploading ? null : _submit,
                child: mutating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(_isEdit ? '${s.save} →' : '${s.newTip} →'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
