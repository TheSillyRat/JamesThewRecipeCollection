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
    _titleEnCtrl.text = en?.title ?? (tip.resolvedLanguage == 'en' ? tip.title : '');
    _contentEnCtrl.text = en?.content ?? (tip.resolvedLanguage == 'en' ? (tip.content ?? '') : '');
    _titleViCtrl.text = vi?.title ?? (tip.resolvedLanguage == 'vi' ? tip.title : '');
    _contentViCtrl.text = vi?.content ?? (tip.resolvedLanguage == 'vi' ? (tip.content ?? '') : '');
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
      final picked = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 85);
      if (picked == null) return;

      setState(() => _isUploading = true);
      final url = await sl<MediaUploadService>().uploadImage(picked, folder: 'tips');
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
      showSnack(context, s.isVi ? 'Bản Tiếng Anh cần đủ cả Tiêu đề và Nội dung.' : 'English tab requires both Title and Content.');
      return;
    }
    if (hasTitleVi != hasContentVi) {
      showSnack(context, s.isVi ? 'Bản Tiếng Việt cần đủ cả Tiêu đề và Nội dung.' : 'Vietnamese tab requires both Title and Content.');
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
      appBar: AppBar(title: Text(_isEdit ? s.editTip : s.newTip)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.bgParchment,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderHairline),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TabPill(label: 'English (EN)', selected: _langTab == 0, onTap: () => setState(() => _langTab = 0)),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _TabPill(label: 'Tiếng Việt (VI)', selected: _langTab == 1, onTap: () => setState(() => _langTab = 1)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_langTab == 0) ...[
              TextFormField(
                controller: _titleEnCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tip Title (English)',
                  hintText: 'e.g. Why Salting Onions Early Changes Your Sauce',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contentEnCtrl,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Tip Content (English)',
                  hintText: 'Explain the technique, temperature, and why it works...',
                  alignLabelWithHint: true,
                ),
              ),
            ] else ...[
              TextFormField(
                controller: _titleViCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tiêu đề Mẹo bếp (Tiếng Việt)',
                  hintText: 'VD: Mẹo giữ thớt gỗ không trượt khi thái nhanh',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contentViCtrl,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Nội dung chi tiết (Tiếng Việt)',
                  hintText: 'Chia sẻ bí quyết thực tế từ gian bếp của bạn...',
                  alignLabelWithHint: true,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.isVi ? 'Ảnh minh họa (Tùy chọn)' : 'Cover Photo (Optional)', style: AppTypography.uiLabel()),
                    const SizedBox(height: 10),
                    if (_imageUrl != null) ...[
                      EditorialImage(
                        imageUrl: _imageUrl,
                        width: double.infinity,
                        height: 155,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isUploading ? null : () => _pickAndUploadImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined, size: 17),
                            label: Text(_isUploading ? 'Uploading...' : (s.isVi ? 'Chọn từ máy' : 'Upload Photo')),
                          ),
                        ),
                        if (_imageUrl != null) ...[
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () => setState(() => _imageUrl = null),
                            child: Text(s.isVi ? 'Gỡ ảnh' : 'Remove'),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      s.isVi ? 'Hoặc chọn nhanh ảnh bếp mẫu:' : 'Or quick-pick editorial kitchen photo:',
                      style: AppTypography.uiBody(color: AppColors.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 54,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _presetImages.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) {
                          final url = _presetImages[idx];
                          final selected = _imageUrl == url;
                          return InkWell(
                            onTap: () => setState(() => _imageUrl = url),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: selected ? AppColors.brandTerracotta : AppColors.borderHairline,
                                  width: selected ? 2 : 1,
                                ),
                              ),
                              child: EditorialImage(
                                imageUrl: url,
                                width: 68,
                                height: 52,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (auth.isAdmin) ...[
              const SizedBox(height: 14),
              Card(
                child: SwitchListTile(
                  activeThumbColor: AppColors.accentSage,
                  title: Text(_isFree ? 'FREE TIP (Public)' : 'MEMBERS ONLY (Paywall Protected)', style: AppTypography.uiLabel()),
                  subtitle: Text(
                    s.isVi
                        ? 'Quyền Admin: quyết định mẹo này mở miễn phí hay chỉ dành cho thành viên.'
                        : 'Admin privilege: control whether this tip is public or Members-Only.',
                    style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  value: _isFree,
                  onChanged: (v) => setState(() => _isFree = v),
                ),
              ),
            ],
            const SizedBox(height: 22),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: mutating || _isUploading ? null : _submit,
                child: mutating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(_isEdit ? s.save : s.newTip),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabPill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.bgSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(label, style: AppTypography.uiLabel(color: selected ? AppColors.brandTerracotta : AppColors.textSecondary)),
      ),
    );
  }
}
