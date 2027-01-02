import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/widgets/editorial_widgets.dart';

class AuthSheetContent extends StatefulWidget {
  final int initialTab;
  const AuthSheetContent({super.key, this.initialTab = 0});

  @override
  State<AuthSheetContent> createState() => _AuthSheetContentState();
}

class _AuthSheetContentState extends State<AuthSheetContent> with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final _loginFormKey = GlobalKey<FormState>();
  final _regFormKey = GlobalKey<FormState>();

  final _loginEmailCtrl = TextEditingController();
  final _loginPasswordCtrl = TextEditingController();
  final _regNameCtrl = TextEditingController();
  final _regEmailCtrl = TextEditingController();
  final _regPasswordCtrl = TextEditingController();

  String? _formError;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this, initialIndex: widget.initialTab);
    _tabCtrl.addListener(() {
      if (mounted && _formError != null) setState(() => _formError = null);
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _loginEmailCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _regNameCtrl.dispose();
    _regEmailCtrl.dispose();
    _regPasswordCtrl.dispose();
    super.dispose();
  }

  String? _validateEmail(String? v, bool isVi) {
    final val = (v ?? '').trim();
    if (val.isEmpty || !val.contains('@') || !val.contains('.')) {
      return isVi ? 'Nhập địa chỉ email hợp lệ.' : 'Enter a valid email address.';
    }
    return null;
  }

  Future<void> _submitLogin() async {
    if (!_loginFormKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final locale = context.read<LocaleProvider>();
    setState(() => _formError = null);

    try {
      final user = await auth.login(
        email: _loginEmailCtrl.text.trim(),
        password: _loginPasswordCtrl.text,
      );
      await locale.setLanguage(user.preferredLang);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _formError = e.toString());
    }
  }

  Future<void> _submitRegister() async {
    if (!_regFormKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final locale = context.read<LocaleProvider>();
    setState(() => _formError = null);

    try {
      await auth.register(
        fullName: _regNameCtrl.text.trim(),
        email: _regEmailCtrl.text.trim(),
        password: _regPasswordCtrl.text,
        preferredLang: locale.lang,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _formError = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final locale = context.watch<LocaleProvider>();
    final isVi = locale.s.isVi;
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + viewInsets),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetDragHandle(),
            const SizedBox(height: 14),
            Text('JAMESTHEW STUDIO ACCOUNT', style: AppTypography.kicker()),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    isVi ? 'Tài khoản & Vai trò' : 'Account & Studio Access',
                    style: AppTypography.serifLg(),
                  ),
                ),
                if (auth.isAuthenticated)
                  TextButton(
                    onPressed: auth.isAuthBusy
                        ? null
                        : () async {
                            await auth.logout();
                            if (context.mounted) Navigator.pop(context);
                          },
                    child: Text(isVi ? 'Đăng xuất' : 'Sign Out'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppColors.bgParchment,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderHairline),
              ),
              child: TabBar(
                controller: _tabCtrl,
                labelColor: AppColors.brandTerracotta,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.brandTerracotta,
                dividerColor: Colors.transparent,
                labelStyle: AppTypography.uiLabel(),
                tabs: [
                  Tab(text: isVi ? 'Đăng nhập' : 'Sign In'),
                  Tab(text: isVi ? 'Đăng ký' : 'Register'),
                  Tab(text: isVi ? 'Vai trò Dev' : 'Dev Roles'),
                ],
              ),
            ),
            if (_formError != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.statusDangerTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _formError!,
                  style: AppTypography.uiBody(color: AppColors.statusDanger, fontSize: 12),
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              height: 310,
              child: TabBarView(
                controller: _tabCtrl,
                children: [
                  // Sign In tab
                  SingleChildScrollView(
                    child: Form(
                      key: _loginFormKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _loginEmailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: isVi ? 'Email' : 'Email',
                              hintText: 'member@jamesthew.com',
                            ),
                            validator: (v) => _validateEmail(v, isVi),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _loginPasswordCtrl,
                            obscureText: true,
                            decoration: InputDecoration(
                              labelText: isVi ? 'Mật khẩu' : 'Password',
                            ),
                            validator: (v) => (v == null || v.isEmpty)
                                ? (isVi ? 'Nhập mật khẩu.' : 'Password is required.')
                                : null,
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: auth.isAuthBusy ? null : _submitLogin,
                              child: Text(
                                auth.isAuthBusy
                                    ? (isVi ? 'Đang đăng nhập...' : 'Signing in...')
                                    : (isVi ? 'Đăng nhập' : 'Sign In'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Register tab
                  SingleChildScrollView(
                    child: Form(
                      key: _regFormKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _regNameCtrl,
                            decoration: InputDecoration(
                              labelText: isVi ? 'Họ và tên' : 'Full Name',
                            ),
                            validator: (v) => (v == null || v.trim().length < 2)
                                ? (isVi ? 'Tên tối thiểu 2 ký tự.' : 'Name must be at least 2 characters.')
                                : null,
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _regEmailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: isVi ? 'Email' : 'Email',
                            ),
                            validator: (v) => _validateEmail(v, isVi),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _regPasswordCtrl,
                            obscureText: true,
                            decoration: InputDecoration(
                              labelText: isVi ? 'Mật khẩu (tối thiểu 8 ký tự)' : 'Password (min 8 characters)',
                            ),
                            validator: (v) => (v == null || v.length < 8)
                                ? (isVi ? 'Mật khẩu tối thiểu 8 ký tự.' : 'Minimum 8 characters.')
                                : null,
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: auth.isAuthBusy ? null : _submitRegister,
                              child: Text(
                                auth.isAuthBusy
                                    ? (isVi ? 'Đang tạo tài khoản...' : 'Creating account...')
                                    : (isVi ? 'Tạo tài khoản' : 'Create Account'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Dev Personas tab
                  SingleChildScrollView(
                    child: Column(
                      children: [
                        _DevPersonaTile(
                          title: locale.s.guestLabel,
                          subtitle: isVi ? 'Chưa đăng nhập · Chỉ xem món FREE' : 'Unauthenticated · FREE items only',
                          badge: 'GUEST',
                          tone: EditorialBadgeTone.neutral,
                          selected: auth.isGuest,
                          onTap: () async {
                            await auth.switchToGuest();
                            if (context.mounted) Navigator.pop(context);
                          },
                        ),
                        const SizedBox(height: 8),
                        if (auth.isLoadingPersonas)
                          const Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator(color: AppColors.brandTerracotta),
                          )
                        else
                          ...auth.devPersonas.map((p) {
                            final isAdmin = p.role.toLowerCase() == 'admin';
                            final tone = isAdmin
                                ? EditorialBadgeTone.terracotta
                                : p.isActiveMember
                                    ? EditorialBadgeTone.free
                                    : EditorialBadgeTone.warning;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _DevPersonaTile(
                                title: p.fullName,
                                subtitle: '${p.email} · ${p.label}',
                                badge: isAdmin ? 'ADMIN' : p.isActiveMember ? 'ACTIVE' : 'EXPIRED',
                                tone: tone,
                                selected: !auth.isJwtSession && auth.currentUserId == p.id,
                                onTap: () async {
                                  await auth.switchToUser(p);
                                  await locale.setLanguage(p.preferredLang);
                                  if (context.mounted) Navigator.pop(context);
                                },
                              ),
                            );
                          }),
                      ],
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
}

class _DevPersonaTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badge;
  final EditorialBadgeTone tone;
  final bool selected;
  final VoidCallback onTap;

  const _DevPersonaTile({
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
