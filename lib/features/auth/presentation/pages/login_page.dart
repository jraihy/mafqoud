import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/auth/presentation/pages/register_page.dart';
import 'package:mafqud/shared/widgets/animated_blob_backdrop.dart';
import 'package:mafqud/shared/widgets/app_button.dart';
import 'package:mafqud/shared/widgets/app_text_field.dart';

class MafqudLoginPage extends ConsumerStatefulWidget {
  const MafqudLoginPage({super.key});

  @override
  ConsumerState<MafqudLoginPage> createState() => _MafqudLoginPageState();
}

class _MafqudLoginPageState extends ConsumerState<MafqudLoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit(bool isAr) async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    HapticFeedback.mediumImpact();
    final failure = await ref
        .read(authFormControllerProvider.notifier)
        .signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );

    if (!mounted || failure == null) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(failure.message(isAr))));
  }

  Future<void> _openForgotPassword(bool isAr) async {
    final controller = TextEditingController(text: _emailController.text);
    final t = context.tokens;

    final sent = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(isAr ? 'استعادة كلمة المرور' : 'Reset your password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isAr
                    ? 'أدخل بريدك الإلكتروني وسنرسل لك رابط إعادة التعيين.'
                    : 'Enter your email and we\'ll send a reset link.',
                style: TextStyle(fontSize: 13, color: t.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                label: isAr ? 'البريد الإلكتروني' : 'Email address',
                controller: controller,
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final email = controller.text.trim();
                if (email.isEmpty || !email.contains('@')) return;
                final failure = await ref
                    .read(authFormControllerProvider.notifier)
                    .sendPasswordReset(email);
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext, failure == null);
                }
              },
              child: Text(isAr ? 'إرسال' : 'Send'),
            ),
          ],
        );
      },
    );

    if (!mounted || sent == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          sent
              ? (isAr
                    ? 'تم إرسال رابط إعادة التعيين إلى بريدك.'
                    : 'Password reset link sent to your email.')
              : (isAr
                    ? 'تعذر إرسال الرابط. تحقق من البريد المدخل.'
                    : 'Couldn\'t send the link. Check the email.'),
        ),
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
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(child: AnimatedBlobBackdrop()),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildLoginHero(isAr, t),
                      const SizedBox(height: AppSpacing.xl),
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
                            return isAr
                                ? 'أدخل البريد الإلكتروني'
                                : 'Enter your email';
                          }
                          if (!RegExp(
                            r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                          ).hasMatch(email)) {
                            return isAr
                                ? 'بريد إلكتروني غير صالح'
                                : 'Invalid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: isAr ? 'كلمة المرور' : 'Password',
                        controller: _passwordController,
                        prefixIcon: Icons.lock_outline,
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        onFieldSubmitted: (_) => _submit(isAr),
                        validator: (value) {
                          if ((value ?? '').isEmpty) {
                            return isAr
                                ? 'أدخل كلمة المرور'
                                : 'Enter your password';
                          }
                          return null;
                        },
                      ),
                      Align(
                        alignment: isAr
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        child: TextButton(
                          onPressed: isLoading
                              ? null
                              : () => _openForgotPassword(isAr),
                          child: Text(
                            isAr ? 'هل نسيت كلمة المرور؟' : 'Forgot password?',
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        label: isAr ? 'تسجيل الدخول' : 'Log In',
                        icon: Icons.arrow_forward_rounded,
                        isLoading: isLoading,
                        onPressed: () => _submit(isAr),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(child: Divider(color: t.borderSubtle)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              isAr ? 'أو' : 'OR',
                              style: TextStyle(
                                color: t.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: t.borderSubtle)),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _buildGoogleButton(isAr, t),
                      const SizedBox(height: AppSpacing.xxl),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isAr ? 'ليس لديك حساب؟' : 'Don\'t have an account?',
                            style: TextStyle(color: t.textMuted, fontSize: 13),
                          ),
                          TextButton(
                            onPressed: isLoading
                                ? null
                                : () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const MafqudRegisterPage(),
                                    ),
                                  ),
                            child: Text(isAr ? 'إنشاء حساب' : 'Create one'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginHero(bool isAr, AppColorTokens t) {
    final heroHeight = (MediaQuery.sizeOf(context).height * 0.3)
        .clamp(180.0, 260.0)
        .toDouble();

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: SizedBox(
        height: heroHeight,
        child: Stack(
          fit: StackFit.expand,
          children: [
            SvgPicture.asset(
              'assets/images/login_illustration.svg',
              fit: BoxFit.cover,
              semanticsLabel: isAr
                  ? 'أشخاص يبحثون عن غرض مفقود على خريطة'
                  : 'People searching for a lost item on a map',
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.36, 1],
                  colors: [t.surfaceBase.withValues(alpha: 0), t.surfaceBase],
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 36, 0, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isAr ? 'مرحباً بعودتك' : 'Welcome back',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontSize: 26, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      isAr
                          ? 'سجّل الدخول لمتابعة البحث عن المفقودات ومساعدة مجتمعك.'
                          : 'Sign in to keep searching for lost items and helping your community.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: t.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoogleButton(bool isAr, AppColorTokens t) {
    final isGoogleLoading = ref.watch(googleSignInControllerProvider).isLoading;
    return GestureDetector(
      onTap: isGoogleLoading ? null : () => _signInWithGoogle(isAr),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: t.surfaceCard,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: t.borderStrong),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isGoogleLoading)
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: t.textPrimary,
                ),
              )
            else
              const Icon(Icons.g_mobiledata_rounded, size: 24),
            const SizedBox(width: 8),
            Text(
              isAr ? 'المتابعة باستخدام Google' : 'Continue with Google',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: t.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _signInWithGoogle(bool isAr) async {
    HapticFeedback.mediumImpact();
    final failure = await ref
        .read(googleSignInControllerProvider.notifier)
        .signIn();
    if (!mounted || failure == null) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(failure.message(isAr))));
  }
}
