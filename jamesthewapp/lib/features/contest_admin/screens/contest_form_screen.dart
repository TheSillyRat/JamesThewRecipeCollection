import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/widgets/editorial_widgets.dart';
import '../models/contest_admin_models.dart';
import '../providers/contest_admin_provider.dart';

class ContestFormScreen extends StatefulWidget {
  final ContestAdminModel? existingContest;
  const ContestFormScreen({super.key, this.existingContest});

  @override
  State<ContestFormScreen> createState() => _ContestFormScreenState();
}

class _ContestFormScreenState extends State<ContestFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleEnCtrl = TextEditingController();
  final _descEnCtrl = TextEditingController();
  final _prizeEnCtrl = TextEditingController();
  final _titleViCtrl = TextEditingController();
  final _descViCtrl = TextEditingController();
  final _prizeViCtrl = TextEditingController();

  String _entryType = 'Recipe';
  String _status = 'Upcoming';
  late DateTime _startAt;
  late DateTime _endAt;

  bool get _isEdit => widget.existingContest != null;

  @override
  void initState() {
    super.initState();
    final c = widget.existingContest;
    if (c != null) {
      final en = c.translationFor('en');
      final vi = c.translationFor('vi');
      _titleEnCtrl.text = en?.title ?? c.title;
      _descEnCtrl.text = en?.description ?? c.description;
      _prizeEnCtrl.text = en?.prizeInfo ?? (c.prizeInfo ?? '');
      _titleViCtrl.text = vi?.title ?? '';
      _descViCtrl.text = vi?.description ?? '';
      _prizeViCtrl.text = vi?.prizeInfo ?? '';
      _entryType = c.entryType;
      _status = c.status;
      _startAt = c.submissionStartAt.toLocal();
      _endAt = c.submissionEndAt.toLocal();
    } else {
      final now = DateTime.now();
      _startAt = now.add(const Duration(hours: 2));
      _endAt = now.add(const Duration(days: 10));
    }
  }

  @override
  void dispose() {
    _titleEnCtrl.dispose();
    _descEnCtrl.dispose();
    _prizeEnCtrl.dispose();
    _titleViCtrl.dispose();
    _descViCtrl.dispose();
    _prizeViCtrl.dispose();
    super.dispose();
  }

  String? _validateDeadlines() {
    if (!_endAt.isAfter(_startAt))
      return 'Submission deadline (End) must be strictly after Start date.';
    if (_endAt.difference(_startAt).inMinutes < 60)
      return 'Contest window must be at least 1 hour long.';
    final mustBeFuture =
        _status == 'Open' || (!_isEdit && _status == 'Upcoming');
    if (mustBeFuture && !_endAt.isAfter(DateTime.now())) {
      return 'Submission deadline must be in the future for $_status contests.';
    }
    return null;
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final initial = isStart ? _startAt : _endAt;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;

    final combined = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() => isStart ? _startAt = combined : _endAt = combined);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final deadlineErr = _validateDeadlines();
    if (deadlineErr != null) {
      showSnack(context, deadlineErr);
      return;
    }

    String? trimOrNull(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();

    final payload = UpsertContestPayload(
      entryType: _entryType,
      status: _status,
      submissionStartAtUtc: _startAt.toUtc(),
      submissionEndAtUtc: _endAt.toUtc(),
      titleEn: _titleEnCtrl.text.trim(),
      descriptionEn: _descEnCtrl.text.trim(),
      prizeInfoEn: trimOrNull(_prizeEnCtrl),
      titleVi: trimOrNull(_titleViCtrl),
      descriptionVi: trimOrNull(_descViCtrl),
      prizeInfoVi: trimOrNull(_prizeViCtrl),
    );

    final provider = context.read<ContestAdminProvider>();
    try {
      if (_isEdit) {
        await provider.updateContest(widget.existingContest!.id, payload);
      } else {
        await provider.createContest(payload);
      }
      if (!mounted) return;
      showSnack(context, _isEdit ? 'Contest updated.' : 'Contest created.');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final mutating = context.watch<ContestAdminProvider>().isMutating;
    final dateFmt = DateFormat('dd MMM yyyy, HH:mm');
    final deadlineErr = _validateDeadlines();

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(_isEdit ? s.editContest : s.createContest),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 14),
            child: Center(
              child: EditorialBadge(
                label: 'ADMIN',
                tone: EditorialBadgeTone.terracotta,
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
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CONTEST CONFIGURATION',
                      style: AppTypography.kicker(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const EditorialFieldLabel('Entry Type'),
                              DropdownButtonFormField<String>(
                                initialValue: _entryType,
                                items: const [
                                  DropdownMenuItem(
                                    value: 'Recipe',
                                    child: Text('Recipe'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Tip',
                                    child: Text('Cooking Tip'),
                                  ),
                                ],
                                onChanged: (v) =>
                                    setState(() => _entryType = v ?? 'Recipe'),
                              ),
                            ],
                          ),
                        ),
                        if (!_isEdit) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const EditorialFieldLabel('Initial State'),
                                DropdownButtonFormField<String>(
                                  initialValue: _status,
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'Upcoming',
                                      child: Text('Upcoming'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Open',
                                      child: Text('Open Now'),
                                    ),
                                  ],
                                  onChanged: (v) =>
                                      setState(() => _status = v ?? 'Upcoming'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _DateTile(
                            label: 'Submission Start',
                            value: dateFmt.format(_startAt),
                            onTap: () => _pickDateTime(isStart: true),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DateTile(
                            label: 'Submission Deadline',
                            value: dateFmt.format(_endAt),
                            onTap: () => _pickDateTime(isStart: false),
                          ),
                        ),
                      ],
                    ),
                    if (deadlineErr != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.statusDangerTint,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borderRoseSoft),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 16,
                              color: AppColors.statusDanger,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                deadlineErr,
                                style: AppTypography.uiBody(
                                  color: AppColors.statusDanger,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ENGLISH DETAILS (REQUIRED)',
                      style: AppTypography.kicker(),
                    ),
                    const SizedBox(height: 12),
                    const EditorialFieldLabel('Contest Title (EN) *'),
                    TextFormField(
                      controller: _titleEnCtrl,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Summer Citrus & Herb Showcase',
                      ),
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? 'English title is required.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    const EditorialFieldLabel('Rules & Description (EN) *'),
                    TextFormField(
                      controller: _descEnCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText:
                            'Describe contest theme, criteria, and rules...',
                      ),
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? 'English description is required.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    const EditorialFieldLabel('Prize Summary (EN)'),
                    TextFormField(
                      controller: _prizeEnCtrl,
                      decoration: const InputDecoration(
                        hintText: 'e.g. \$200 + Signed Cookbook',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TIẾNG VIỆT (TÙY CHỌN)',
                      style: AppTypography.kicker(color: AppColors.accentSage),
                    ),
                    const SizedBox(height: 12),
                    const EditorialFieldLabel('Tên cuộc thi (VI)'),
                    TextFormField(
                      controller: _titleViCtrl,
                      decoration: const InputDecoration(
                        hintText: 'VD: Cuộc thi Đồ uống Mùa Hè',
                      ),
                    ),
                    const SizedBox(height: 12),
                    const EditorialFieldLabel('Thể lệ & Mô tả (VI)'),
                    TextFormField(
                      controller: _descViCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Mô tả chủ đề & tiêu chí chấm điểm...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    const EditorialFieldLabel('Giải thưởng (VI)'),
                    TextFormField(
                      controller: _prizeViCtrl,
                      decoration: const InputDecoration(
                        hintText: 'VD: 5.000.000đ + Sách có chữ ký',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: mutating || deadlineErr != null ? null : _submit,
                child: mutating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(_isEdit ? '${s.save} →' : '${s.createContest} →'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _DateTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.bgInputFill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderHairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTypography.uiLabel(color: AppColors.textMuted),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTypography.mono(
                color: AppColors.textPrimary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
