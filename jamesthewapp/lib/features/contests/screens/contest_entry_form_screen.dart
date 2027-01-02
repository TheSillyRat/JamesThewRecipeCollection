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
import '../models/contest_user_models.dart';
import '../providers/contest_user_provider.dart';

class ContestEntryFormScreen extends StatefulWidget {
  final PublicContestModel contest;
  const ContestEntryFormScreen({super.key, required this.contest});

  @override
  State<ContestEntryFormScreen> createState() => _ContestEntryFormScreenState();
}

class _ContestEntryFormScreenState extends State<ContestEntryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _tipContentCtrl = TextEditingController();
  final _guestNameCtrl = TextEditingController();
  final _guestEmailCtrl = TextEditingController();
  final _guestPhoneCtrl = TextEditingController();

  final List<TextEditingController> _ingredientCtrls = [];
  final List<TextEditingController> _stepCtrls = [];

  String? _imageUrl;
  bool _uploadingImage = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    if (widget.contest.isRecipeContest) {
      _ingredientCtrls.add(TextEditingController());
      _stepCtrls.add(TextEditingController());
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _tipContentCtrl.dispose();
    _guestNameCtrl.dispose();
    _guestEmailCtrl.dispose();
    _guestPhoneCtrl.dispose();
    for (final c in _ingredientCtrls) {
      c.dispose();
    }
    for (final c in _stepCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _addIngredient() => setState(() => _ingredientCtrls.add(TextEditingController()));

  void _removeIngredient(int index) {
    if (_ingredientCtrls.length <= 1) return;
    setState(() {
      final removed = _ingredientCtrls.removeAt(index);
      removed.dispose();
    });
  }

  void _addStep() => setState(() => _stepCtrls.add(TextEditingController()));

  void _removeStep(int index) {
    if (_stepCtrls.length <= 1) return;
    setState(() {
      final removed = _stepCtrls.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 85);
      if (picked == null) return;
      setState(() => _uploadingImage = true);
      final url = await sl<MediaUploadService>().uploadImage(picked, folder: 'contests');
      if (mounted) setState(() => _imageUrl = url);
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final provider = context.read<ContestUserProvider>();
    final isVi = context.read<LocaleProvider>().s.isVi;
    setState(() => _submitError = null);

    final isRecipe = widget.contest.isRecipeContest;
    final ingredients = isRecipe
        ? _ingredientCtrls.map((c) => c.text.trim()).where((s) => s.isNotEmpty).toList()
        : null;
    final steps = isRecipe
        ? _stepCtrls.map((c) => c.text.trim()).where((s) => s.isNotEmpty).toList()
        : null;

    if (isRecipe && (ingredients!.isEmpty || steps!.isEmpty)) {
      setState(() => _submitError = isVi
          ? 'Cần ít nhất 1 nguyên liệu và 1 bước thực hiện.'
          : 'Provide at least one ingredient and one cooking step.');
      return;
    }

    try {
      await provider.submitEntry(
        widget.contest.id,
        SubmitContestEntryPayload(
          title: _titleCtrl.text.trim(),
          ingredients: ingredients,
          steps: steps,
          tipContent: isRecipe ? null : _tipContentCtrl.text.trim(),
          imageUrl: _imageUrl,
          guestName: auth.isGuest ? _guestNameCtrl.text.trim() : null,
          guestEmail: auth.isGuest ? _guestEmailCtrl.text.trim() : null,
          guestPhone: auth.isGuest && _guestPhoneCtrl.text.trim().isNotEmpty ? _guestPhoneCtrl.text.trim() : null,
        ),
        isAuthenticated: auth.isAuthenticated,
      );
      if (mounted) {
        showSnack(context, isVi ? 'Đã gửi bài dự thi thành công.' : 'Contest entry submitted.');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) setState(() => _submitError = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<ContestUserProvider>();
    final isVi = context.watch<LocaleProvider>().s.isVi;
    final isRecipe = widget.contest.isRecipeContest;

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        title: Text(isVi ? 'Nộp Bài Dự Thi' : 'Submit Contest Entry', style: AppTypography.serifLg()),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.bgGoldCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderGoldSoft),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EditorialBadge(
                    label: isRecipe ? 'RECIPE CONTEST' : 'COOKING TIP CONTEST',
                    tone: EditorialBadgeTone.terracotta,
                  ),
                  const SizedBox(height: 8),
                  Text(widget.contest.title, style: AppTypography.serifLg().copyWith(fontSize: 18)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (auth.isGuest) ...[
              Text(isVi ? 'Thông tin thí sinh (Khách)' : 'Guest Participant Details', style: AppTypography.uiLabel()),
              const SizedBox(height: 8),
              TextFormField(
                controller: _guestNameCtrl,
                decoration: InputDecoration(labelText: isVi ? 'Họ và tên *' : 'Full Name *'),
                validator: (v) => (v == null || v.trim().length < 2)
                    ? (isVi ? 'Nhập họ tên (tối thiểu 2 ký tự).' : 'Enter your name (min 2 chars).')
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _guestEmailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: isVi ? 'Email *' : 'Email *'),
                validator: (v) {
                  final s = (v ?? '').trim();
                  return (s.isEmpty || !s.contains('@'))
                      ? (isVi ? 'Nhập email hợp lệ.' : 'Enter a valid email.')
                      : null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _guestPhoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: isVi ? 'Số điện thoại (tùy chọn)' : 'Phone (optional)'),
              ),
              const SizedBox(height: 18),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.accentSageTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isVi
                      ? 'Nộp bài với tư cách Thành viên: ${auth.currentUser!.fullName} (${auth.currentUser!.email})'
                      : 'Submitting as Member: ${auth.currentUser!.fullName} (${auth.currentUser!.email})',
                  style: AppTypography.uiBody(color: AppColors.accentSage, fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 18),
            ],
            TextFormField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: isRecipe
                    ? (isVi ? 'Tên món ăn *' : 'Dish Title *')
                    : (isVi ? 'Tiêu đề mẹo nấu ăn *' : 'Tip Title *'),
              ),
              validator: (v) => (v == null || v.trim().length < 3)
                  ? (isVi ? 'Tiêu đề tối thiểu 3 ký tự.' : 'Title must be at least 3 characters.')
                  : null,
            ),
            const SizedBox(height: 16),
            if (isRecipe) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(isVi ? 'Nguyên liệu' : 'Ingredients', style: AppTypography.uiLabel()),
                  TextButton.icon(
                    onPressed: _addIngredient,
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(isVi ? 'Thêm dòng' : 'Add'),
                  ),
                ],
              ),
              ...List.generate(_ingredientCtrls.length, (i) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _ingredientCtrls[i],
                          decoration: InputDecoration(
                            hintText: isVi ? 'Nguyên liệu ${i + 1}' : 'Ingredient ${i + 1}',
                          ),
                        ),
                      ),
                      if (_ingredientCtrls.length > 1)
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline_rounded, color: AppColors.statusDanger),
                          onPressed: () => _removeIngredient(i),
                        ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(isVi ? 'Các bước thực hiện' : 'Cooking Steps', style: AppTypography.uiLabel()),
                  TextButton.icon(
                    onPressed: _addStep,
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(isVi ? 'Thêm bước' : 'Add'),
                  ),
                ],
              ),
              ...List.generate(_stepCtrls.length, (i) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _stepCtrls[i],
                          maxLines: 2,
                          decoration: InputDecoration(
                            hintText: isVi ? 'Bước ${i + 1}' : 'Step ${i + 1}',
                          ),
                        ),
                      ),
                      if (_stepCtrls.length > 1)
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline_rounded, color: AppColors.statusDanger),
                          onPressed: () => _removeStep(i),
                        ),
                    ],
                  ),
                );
              }),
            ] else ...[
              TextFormField(
                controller: _tipContentCtrl,
                maxLines: 6,
                decoration: InputDecoration(
                  labelText: isVi ? 'Nội dung mẹo nấu ăn *' : 'Cooking Tip Content *',
                  hintText: isVi ? 'Tối thiểu 20 ký tự...' : 'At least 20 characters...',
                ),
                validator: (v) => (v == null || v.trim().length < 20)
                    ? (isVi ? 'Nội dung tối thiểu 20 ký tự.' : 'Content must be at least 20 characters.')
                    : null,
              ),
            ],
            const SizedBox(height: 14),
            if (auth.isAuthenticated)
              OutlinedButton.icon(
                onPressed: _uploadingImage ? null : _pickImage,
                icon: Icon(_imageUrl != null ? Icons.check_circle_outline : Icons.image_outlined, size: 18),
                label: Text(
                  _uploadingImage
                      ? (isVi ? 'Đang tải ảnh...' : 'Uploading photo...')
                      : _imageUrl != null
                          ? (isVi ? 'Đã đính kèm ảnh (chọn lại)' : 'Photo attached (change)')
                          : (isVi ? 'Đính kèm ảnh minh họa' : 'Attach Entry Photo'),
                ),
              )
            else
              Text(
                isVi
                    ? 'Đăng nhập để đính kèm ảnh minh họa cho bài dự thi.'
                    : 'Sign in if you want to attach a photo to your entry.',
                style: AppTypography.uiBody(color: AppColors.textMuted, fontSize: 12),
              ),
            if (_submitError != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.statusDangerTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _submitError!,
                  style: AppTypography.uiBody(color: AppColors.statusDanger, fontSize: 12.5),
                ),
              ),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: provider.isSubmitting ? null : _submit,
              child: Text(
                provider.isSubmitting
                    ? (isVi ? 'Đang gửi...' : 'Submitting...')
                    : (isVi ? 'Gửi bài dự thi' : 'Submit Entry'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
