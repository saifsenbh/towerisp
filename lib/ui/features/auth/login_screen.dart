import 'package:flutter/material.dart';
import '../../../app/app_controller.dart';
import '../../../core/utils/formatters.dart';
import '../../core/animations/app_animations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final app = AppScope.of(context);
    try {
      await app.login(
        username: _usernameCtrl.text.trim(),
        password: _passwordCtrl.text,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = AppFormatters.errorMessage(e);
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final notice = app.sessionExpiredNotice;

    return Scaffold(
      body: TowerSignalBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: 12,
                left: 16,
                child: IconButton.filledTonal(
                  tooltip: context.isDark ? 'الوضع النهاري' : 'الوضع الليلي',
                  onPressed: app.toggleTheme,
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    child: Icon(
                      context.isDark
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                      key: ValueKey(context.isDark),
                    ),
                  ),
                ),
              ),
              Center(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isSplit = constraints.maxWidth >= 880;
                    final formCard = _buildLoginCard(context, app, notice);

                    if (!isSplit) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 28,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const StaggeredFadeSlide(
                                index: 0,
                                child: TowerBrandMark(size: 76),
                              ),
                              const SizedBox(height: 18),
                              StaggeredFadeSlide(
                                index: 1,
                                child: Text(
                                  'مرحباً بك في TowerISP',
                                  style: context.textTheme.headlineMedium,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(height: 6),
                              StaggeredFadeSlide(
                                index: 2,
                                child: Text(
                                  'نظام متكامل لإدارة الأبراج، المشتركين، الجباية والتقارير المالية',
                                  style: context.textTheme.bodySmall,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(height: 24),
                              formCard,
                            ],
                          ),
                        ),
                      );
                    }

                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 36,
                        vertical: 32,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1040),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 6,
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(end: 40),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const StaggeredFadeSlide(
                                      index: 0,
                                      child: TowerBrandMark(size: 84),
                                    ),
                                    const SizedBox(height: 24),
                                    StaggeredFadeSlide(
                                      index: 1,
                                      child: Text(
                                        'مرحباً بك في TowerISP',
                                        style: context.textTheme.headlineLarge
                                            ?.copyWith(fontSize: 32),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    StaggeredFadeSlide(
                                      index: 2,
                                      child: Text(
                                        'نظام متكامل لإدارة الأبراج، المشتركين، الجباية والتقارير المالية بدقة فورية وتجربة سلسة على جميع الأجهزة.',
                                        style: context.textTheme.bodyLarge
                                            ?.copyWith(
                                          color: context.subtleText,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 28),
                                    const StaggeredFadeSlide(
                                      index: 3,
                                      child: _LoginFeatureTile(
                                        icon: Icons.cell_tower_rounded,
                                        color: AppColors.cyan,
                                        title: 'إدارة الأبراج والسكترات والباقات',
                                        subtitle:
                                            'تحكم كامل بتوزيع المشتركين والسرعات والأسعار.',
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const StaggeredFadeSlide(
                                      index: 4,
                                      child: _LoginFeatureTile(
                                        icon: Icons.account_balance_wallet_rounded,
                                        color: AppColors.emerald,
                                        title: 'الجباية والعهد المالية',
                                        subtitle:
                                            'تفعيل فوري للاشتراكات، تحصيل الدفعات، وتسوية عهد الجباة.',
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const StaggeredFadeSlide(
                                      index: 5,
                                      child: _LoginFeatureTile(
                                        icon: Icons.analytics_rounded,
                                        color: AppColors.violet,
                                        title: 'تقارير الأرباح والدعم الفني',
                                        subtitle:
                                            'رؤية لحظية لصافي الربح والديون وتذاكر الصيانة.',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 5,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 440),
                                child: formCard,
                              ),
                            ),
                          ],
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
    );
  }

  Widget _buildLoginCard(
    BuildContext context,
    AppController app,
    String? notice,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notice != null) ...[
          StaggeredFadeSlide(
            index: 2,
            child: GlassCard(
              accentColor: AppColors.amber,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.amber,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      notice,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: AppColors.amber,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: app.clearSessionExpiredNotice,
                    icon: const Icon(Icons.close_rounded, size: 16),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        StaggeredFadeSlide(
          index: 3,
          child: GlassCard(
            padding: const EdgeInsets.all(24),
            radius: 24,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('تسجيل الدخول', style: context.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    'أدخل بيانات حسابك للمتابعة إلى لوحة التحكم',
                    style: context.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 22),
                  TextFormField(
                    controller: _usernameCtrl,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.username],
                    decoration: const InputDecoration(
                      labelText: 'اسم المستخدم',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'يرجى إدخال اسم المستخدم';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'كلمة المرور',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return 'يرجى إدخال كلمة المرور';
                      }
                      return null;
                    },
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    child: _errorText == null
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.rose.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.rose.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: AppColors.rose,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorText!,
                                      style: const TextStyle(
                                        color: AppColors.rose,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 52,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppColors.brandGradient,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.cyan.withValues(alpha: 0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: _isSubmitting
                              ? const SizedBox(
                                  key: ValueKey('loading'),
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : const Row(
                                  key: ValueKey('label'),
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'دخول إلى النظام',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Icon(Icons.arrow_forward_rounded, size: 20),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LoginFeatureTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _LoginFeatureTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      radius: 18,
      accentColor: color,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(subtitle, style: context.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
