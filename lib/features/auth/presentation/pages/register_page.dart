import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/auth/presentation/pages/email_verification_pending_page.dart';
import 'package:mafqud/features/auth/presentation/pages/profile_setup_page.dart';
import 'package:mafqud/features/settings/presentation/pages/privacy_policy_page.dart';
import 'package:mafqud/features/settings/presentation/pages/terms_of_service_page.dart';
import 'package:mafqud/shared/widgets/animated_blob_backdrop.dart';
import 'package:mafqud/shared/widgets/app_button.dart';
import 'package:mafqud/shared/widgets/app_text_field.dart';

enum _PasswordStrength { weak, medium, strong }

class MafqudRegisterPage extends ConsumerStatefulWidget {
  const MafqudRegisterPage({super.key});

  @override
  ConsumerState<MafqudRegisterPage> createState() => _MafqudRegisterPageState();
}

class _MafqudRegisterPageState extends ConsumerState<MafqudRegisterPage> {
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();
  final _pageController = PageController();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  int _step = 0;
  bool _acceptedTerms = false;

  @override
  void dispose() {
    _pageController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  _PasswordStrength _strengthFor(String value) {
    if (value.length < 6) return _PasswordStrength.weak;
    final hasUpper = value.contains(RegExp(r'[A-Z]'));
    final hasDigit = value.contains(RegExp(r'[0-9]'));
    final hasSymbol = value.contains(RegExp(r'[^A-Za-z0-9]'));
    final score = [
      value.length >= 8,
      hasUpper,
      hasDigit,
      hasSymbol,
    ].where((e) => e).length;
    if (score >= 3) return _PasswordStrength.strong;
    if (score >= 1) return _PasswordStrength.medium;
    return _PasswordStrength.weak;
  }

  void _goToStep2(bool isAr) {
    FocusScope.of(context).unfocus();
    if (!(_step1Key.currentState?.validate() ?? false)) return;
    HapticFeedback.selectionClick();
    setState(() => _step = 1);
    _pageController.animateToPage(
      1,
      duration: AppMotion.slow,
      curve: Curves.easeOutCubic,
    );
  }

  void _backToStep1() {
    HapticFeedback.selectionClick();
    setState(() => _step = 0);
    _pageController.animateToPage(
      0,
      duration: AppMotion.slow,
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _submit(bool isAr) async {
    if (ref.read(authFormControllerProvider).isLoading) return;
    FocusScope.of(context).unfocus();
    if (!(_step2Key.currentState?.validate() ?? false)) return;
    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'يجب الموافقة على الشروط للمتابعة.'
                : 'You must accept the terms to continue.',
          ),
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    final fullName =
        '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}'
            .trim();

    final failure = await ref
        .read(authFormControllerProvider.notifier)
        .register(
          fullName: fullName,
          email: _emailController.text,
          phone: _phoneController.text,
          password: _passwordController.text,
        );

    if (!mounted) return;
    if (failure != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message(isAr))));
      return;
    }

    final repo = ref.read(authRepositoryProvider);
    if (!repo.hasActiveSession || !repo.emailVerified) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              EmailVerificationPendingPage(email: _emailController.text.trim()),
        ),
      );
      return;
    }

    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) =>
            MafqudProfileSetupPage(fullName: fullName, onCompleted: () {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final authState = ref.watch(authFormControllerProvider);
    final isLoading = authState.isLoading;

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: PopScope(
        canPop: _step == 0 && !isLoading,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop || isLoading) return;
          if (_step == 1) {
            _backToStep1();
          }
        },
        child: Scaffold(
          body: Stack(
            children: [
              const Positioned.fill(child: AnimatedBlobBackdrop()),
              SafeArea(
                child: Column(
                  children: [
                    _buildHeader(isAr, t, isLoading),
                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          _buildStep1(isAr, t),
                          _buildStep2(isAr, t, isLoading),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isAr, AppColorTokens t, bool isLoading) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: isLoading
                    ? null
                    : () {
                        if (_step == 1) {
                          _backToStep1();
                        } else {
                          Navigator.of(context).maybePop();
                        }
                      },
                icon: Icon(
                  isAr ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                isAr ? 'إنشاء حساب جديد' : 'Create your account',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: t.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _stepBar(active: true, t: t)),
              const SizedBox(width: 8),
              Expanded(
                child: _stepBar(active: _step >= 1, t: t),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _step == 0
                ? (isAr ? 'الخطوة ١ من ٢ — بياناتك' : 'STEP 1 OF 2 — YOUR INFO')
                : (isAr ? 'الخطوة ٢ من ٢ — الأمان' : 'STEP 2 OF 2 — SECURITY'),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: t.textMuted,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepBar({required bool active, required AppColorTokens t}) {
    return AnimatedContainer(
      duration: AppMotion.base,
      height: 5,
      decoration: BoxDecoration(
        color: active ? t.brandPrimary : t.borderStrong,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    );
  }

  Widget _buildStep1(bool isAr, AppColorTokens t) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Form(
        key: _step1Key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: isAr ? 'الاسم الأول' : 'First name',
                    controller: _firstNameController,
                    prefixIcon: Icons.person_outline,
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? (isAr ? 'مطلوب' : 'Required')
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppTextField(
                    label: isAr ? 'الاسم الأخير' : 'Last name',
                    controller: _lastNameController,
                    prefixIcon: Icons.badge_outlined,
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? (isAr ? 'مطلوب' : 'Required')
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: isAr ? 'البريد الإلكتروني' : 'Email address',
              controller: _emailController,
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) {
                  return isAr ? 'أدخل البريد الإلكتروني' : 'Enter your email';
                }
                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                  return isAr
                      ? 'بريد إلكتروني غير صالح'
                      : 'Invalid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: isAr ? 'رقم الهاتف' : 'Phone number',
              controller: _phoneController,
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              validator: (value) {
                final raw = value?.trim() ?? '';
                if (raw.isEmpty) {
                  return isAr ? 'أدخل رقم الهاتف' : 'Enter phone number';
                }
                final normalized = raw.replaceAll(RegExp(r'[\s\-()]'), '');
                if (!RegExp(r'^\+?[0-9]{8,15}$').hasMatch(normalized)) {
                  return isAr ? 'رقم هاتف غير صالح' : 'Invalid phone number';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: isAr ? 'متابعة' : 'Continue',
              icon: isAr
                  ? Icons.arrow_back_rounded
                  : Icons.arrow_forward_rounded,
              onPressed: () => _goToStep2(isAr),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2(bool isAr, AppColorTokens t, bool isLoading) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Form(
        key: _step2Key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: isAr ? 'كلمة المرور' : 'Password',
              controller: _passwordController,
              prefixIcon: Icons.lock_outline,
              obscureText: true,
              enabled: !isLoading,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              validator: (value) {
                final password = value ?? '';
                if (password.isEmpty) {
                  return isAr ? 'أدخل كلمة المرور' : 'Enter a password';
                }
                if (password.length < 6) {
                  return isAr
                      ? 'يجب أن تكون ٦ أحرف على الأقل'
                      : 'Must be at least 6 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _passwordController,
              builder: (context, value, _) {
                final text = value.text;
                return _buildStrengthMeter(
                  _strengthFor(text),
                  text.isEmpty,
                  isAr,
                  t,
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: isAr ? 'تأكيد كلمة المرور' : 'Confirm password',
              controller: _confirmPasswordController,
              prefixIcon: Icons.lock_person_outlined,
              obscureText: true,
              enabled: !isLoading,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: isLoading ? null : (_) => _submit(isAr),
              validator: (value) {
                if (value != _passwordController.text) {
                  return isAr
                      ? 'كلمتا المرور غير متطابقتين'
                      : 'Passwords do not match';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Checkbox(
                    value: _acceptedTerms,
                    onChanged: isLoading
                        ? null
                        : (v) => setState(() => _acceptedTerms = v ?? false),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          isAr ? 'أوافق على ' : 'I agree to the ',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: t.textSecondary,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const TermsOfServicePage(),
                            ),
                          ),
                          child: Text(
                            isAr ? 'الشروط' : 'Terms',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: t.brandPrimary,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                        Text(
                          isAr ? ' و ' : ' and ',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: t.textSecondary,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const PrivacyPolicyPage(),
                            ),
                          ),
                          child: Text(
                            isAr ? 'سياسة الخصوصية' : 'Privacy Policy',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: t.brandPrimary,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: isAr ? 'إنشاء الحساب' : 'Create Account',
              icon: Icons.person_add_alt_1_rounded,
              isLoading: isLoading,
              onPressed: () => _submit(isAr),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStrengthMeter(
    _PasswordStrength strength,
    bool isEmpty,
    bool isAr,
    AppColorTokens t,
  ) {
    if (isEmpty) return const SizedBox(height: 4);

    final activeSegments = switch (strength) {
      _PasswordStrength.weak => 1,
      _PasswordStrength.medium => 2,
      _PasswordStrength.strong => 3,
    };
    final color = switch (strength) {
      _PasswordStrength.weak => t.danger,
      _PasswordStrength.medium => t.statusWarning,
      _PasswordStrength.strong => t.success,
    };
    final label = switch (strength) {
      _PasswordStrength.weak => isAr ? 'ضعيفة' : 'Weak',
      _PasswordStrength.medium => isAr ? 'متوسطة' : 'Medium',
      _PasswordStrength.strong => isAr ? 'قوية' : 'Strong',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(3, (index) {
            final isActive = index < activeSegments;
            return Expanded(
              child: Container(
                margin: EdgeInsetsDirectional.only(end: index == 2 ? 0 : 6),
                height: 4,
                decoration: BoxDecoration(
                  color: isActive ? color : t.borderStrong,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
