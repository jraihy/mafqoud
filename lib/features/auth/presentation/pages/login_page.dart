import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/services/app_settings_store.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/auth/domain/auth_failure.dart';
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
  bool _rememberMe = AppSettingsStore.instance.rememberMe;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit(bool isAr) async {
    if (ref.read(authFormControllerProvider).isLoading ||
        ref.read(googleSignInControllerProvider).isLoading) {
      return;
    }
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    HapticFeedback.mediumImpact();
    final failure = await ref
        .read(authFormControllerProvider.notifier)
        .signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );

    if (failure == null) {
      await AppSettingsStore.instance.setRememberMe(_rememberMe);
    }
    if (!mounted || failure == null) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(failure.message(isAr))));
  }

  Future<void> _openForgotPassword(bool isAr) async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => _ForgotPasswordDialog(
        initialEmail: _emailController.text,
        isAr: isAr,
      ),
    );

    if (!mounted || sent != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAr
              ? 'تم إرسال رابط إعادة التعيين إلى بريدك.'
              : 'Password reset link sent to your email.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final isEmailLoading = ref.watch(authFormControllerProvider).isLoading;
    final isGoogleLoading = ref.watch(googleSignInControllerProvider).isLoading;
    final isAnyLoading = isEmailLoading || isGoogleLoading;

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(child: AnimatedBlobBackdrop()),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: AutofillGroup(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildLoginHero(isAr, t),
                        const SizedBox(height: AppSpacing.xl),
                        _LtrEmailField(
                          label: isAr ? 'البريد الإلكتروني' : 'Email address',
                          controller: _emailController,
                          enabled: !isAnyLoading,
                          textInputAction: TextInputAction.next,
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
                          enabled: !isAnyLoading,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: isAnyLoading
                              ? null
                              : (_) => _submit(isAr),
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
                            onPressed: isAnyLoading
                                ? null
                                : () => _openForgotPassword(isAr),
                            child: Text(
                              isAr
                                  ? 'هل نسيت كلمة المرور؟'
                                  : 'Forgot password?',
                            ),
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: t.surfaceCard.withValues(alpha: 0.82),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(
                              color: _rememberMe
                                  ? t.brandPrimary.withValues(alpha: 0.45)
                                  : t.borderSubtle,
                            ),
                          ),
                          child: CheckboxListTile(
                            contentPadding: const EdgeInsetsDirectional.only(
                              start: 10,
                              end: 14,
                            ),
                            visualDensity: VisualDensity.compact,
                            value: _rememberMe,
                            activeColor: t.brandPrimary,
                            checkColor: t.brandOnPrimary,
                            onChanged: isAnyLoading
                                ? null
                                : (value) => setState(
                                    () => _rememberMe = value ?? false,
                                  ),
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              isAr ? 'تذكرني' : 'Remember me',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: t.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              isAr
                                  ? 'احفظ تسجيل دخولي للمرات القادمة'
                                  : 'Keep me signed in on this device',
                              style: TextStyle(
                                fontSize: 11,
                                color: t.textMuted,
                              ),
                            ),
                          ),
                        ),                        const SizedBox(height: AppSpacing.sm),
                        AppButton(
                          label: isAr ? 'تسجيل الدخول' : 'Log In',
                          icon: Icons.arrow_forward_rounded,
                          isLoading: isEmailLoading,
                          onPressed: isAnyLoading ? null : () => _submit(isAr),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            Expanded(child: Divider(color: t.borderSubtle)),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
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
                        _buildGoogleButton(
                          isAr,
                          t,
                          isGoogleLoading: isGoogleLoading,
                          isDisabled: isAnyLoading,
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isAr
                                  ? 'ليس لديك حساب؟'
                                  : 'Don\'t have an account?',
                              style: TextStyle(
                                color: t.textMuted,
                                fontSize: 13,
                              ),
                            ),
                            TextButton(
                              onPressed: isAnyLoading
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

  Widget _buildGoogleButton(
    bool isAr,
    AppColorTokens t, {
    required bool isGoogleLoading,
    required bool isDisabled,
  }) {
    return GestureDetector(
      onTap: isDisabled ? null : () => _signInWithGoogle(isAr),
      child: AnimatedOpacity(
        duration: AppMotion.fast,
        opacity: isDisabled && !isGoogleLoading ? 0.5 : 1.0,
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
      ),
    );
  }

  Future<void> _signInWithGoogle(bool isAr) async {
    if (ref.read(authFormControllerProvider).isLoading ||
        ref.read(googleSignInControllerProvider).isLoading) {
      return;
    }
    HapticFeedback.mediumImpact();
    final failure = await ref
        .read(googleSignInControllerProvider.notifier)
        .signIn();
    if (failure == null) {
      await AppSettingsStore.instance.setRememberMe(_rememberMe);
    }
    if (!mounted || failure == null) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(failure.message(isAr))));
  }
}

class _LtrEmailField extends StatefulWidget {
  const _LtrEmailField({
    required this.label,
    required this.controller,
    this.enabled = true,
    this.textInputAction,
    this.validator,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  @override
  State<_LtrEmailField> createState() => _LtrEmailFieldState();
}

class _LtrEmailFieldState extends State<_LtrEmailField> {
  final _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (mounted) setState(() => _focused = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: _focused
            ? [
                BoxShadow(
                  color: t.brandPrimary.withValues(alpha: 0.14),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: TextFormField(
        controller: widget.controller,
        focusNode: _focusNode,
        enabled: widget.enabled,
        textDirection: TextDirection.ltr,
        autocorrect: false,
        enableSuggestions: false,
        keyboardType: TextInputType.emailAddress,
        textInputAction: widget.textInputAction,
        autofillHints: const [AutofillHints.email],
        validator: widget.validator,
        onChanged: widget.onChanged,
        style: TextStyle(
          fontSize: 14.5,
          color: t.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          labelText: widget.label,
          filled: true,
          fillColor: _focused ? t.inputFillFocused : t.inputFill,
          prefixIcon: Icon(
            Icons.email_outlined,
            color: _focused ? t.brandPrimary : t.textMuted,
            size: 20,
          ),
        ),
      ),
    );
  }
}

class _ForgotPasswordDialog extends ConsumerStatefulWidget {
  const _ForgotPasswordDialog({required this.initialEmail, required this.isAr});

  final String initialEmail;
  final bool isAr;

  @override
  ConsumerState<_ForgotPasswordDialog> createState() =>
      _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends ConsumerState<_ForgotPasswordDialog> {
  late final TextEditingController _controller;
  String? _errorText;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_isSending) return;
    final email = _controller.text.trim();
    if (email.isEmpty ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(
        () => _errorText = widget.isAr
            ? 'أدخل بريداً إلكترونياً صالحاً'
            : 'Enter a valid email address',
      );
      return;
    }
    setState(() {
      _errorText = null;
      _isSending = true;
    });
    try {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _errorText = failure.message(widget.isAr);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _errorText = const AuthFailure('unknown').message(widget.isAr);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isAr = widget.isAr;

    return PopScope(
      canPop: !_isSending,
      child: AlertDialog(
        title: Text(isAr ? 'استعادة كلمة المرور' : 'Reset your password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isAr
                  ? 'أدخل بريدك الإلكتروني وسنرسل لك رابط إعادة التعيين.'
                  : 'Enter your email and we\'ll send a reset link.',
              style: TextStyle(fontSize: 13, color: t.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            _LtrEmailField(
              label: isAr ? 'البريد الإلكتروني' : 'Email address',
              controller: _controller,
              enabled: !_isSending,
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
            ),
            if (_errorText != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _errorText!,
                style: TextStyle(fontSize: 12, color: t.danger),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _isSending ? null : () => Navigator.pop(context),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: _isSending ? null : _send,
            child: _isSending
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(isAr ? 'إرسال' : 'Send'),
          ),
        ],
      ),
    );
  }
}
