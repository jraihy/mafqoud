/// User-safe representation of an auth error. We never surface raw
/// Raw provider error messages are not surfaced to the UI because
/// they can be verbose, English-only, or expose implementation details.
class AuthFailure implements Exception {
  const AuthFailure(this.code);

  final String code;

  String message(bool isArabic) {
    switch (code) {
      case 'invalid-email':
      case 'invalid_email':
        return isArabic
            ? 'صيغة البريد الإلكتروني غير صحيحة.'
            : 'That email address looks invalid.';
      case 'user-disabled':
        return isArabic
            ? 'تم تعطيل هذا الحساب.'
            : 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return isArabic
            ? 'البريد الإلكتروني أو كلمة المرور غير صحيحة.'
            : 'Incorrect email or password.';
      case 'email-already-in-use':
        return isArabic
            ? 'هذا البريد الإلكتروني مستخدم بالفعل.'
            : 'This email is already registered.';
      case 'weak-password':
        return isArabic
            ? 'كلمة المرور ضعيفة جدًا.'
            : 'That password is too weak.';
      case 'same-password':
        return isArabic
            ? 'يجب أن تختلف كلمة المرور الجديدة عن كلمة المرور الحالية.'
            : 'Your new password must be different from your current password.';
      case 'too-many-requests':
        return isArabic
            ? 'محاولات كثيرة جدًا. حاول مرة أخرى بعد قليل.'
            : 'Too many attempts. Please try again shortly.';
      case 'network-request-failed':
        return isArabic
            ? 'تحقق من اتصالك بالإنترنت.'
            : 'Check your internet connection.';
      case 'requires-recent-login':
        return isArabic
            ? 'يرجى تسجيل الدخول مرة أخرى لإكمال هذا الإجراء.'
            : 'Please sign in again to complete this action.';
      case 'credential-already-in-use':
        return isArabic
            ? 'حساب Google هذا مرتبط بالفعل بحساب آخر.'
            : 'This Google account is already linked to a different account.';
      case 'provider-already-linked':
        return isArabic
            ? 'حساب Google مرتبط بالفعل بحسابك.'
            : 'Google is already linked to your account.';
      case 'account-exists-with-different-credential':
        return isArabic
            ? 'يوجد حساب بهذا البريد الإلكتروني مسجل بطريقة مختلفة.'
            : 'An account already exists with this email using a different sign-in method.';
      case 'last-sign-in-method':
        return isArabic
            ? 'لا يمكن إزالة طريقة الدخول الوحيدة لحسابك.'
            : 'You can\'t remove your only sign-in method.';
      case 'cancelled':
        return isArabic ? 'تم الإلغاء.' : 'Cancelled.';
      case 'email-not-verified':
        return isArabic
            ? 'تحقق من بريدك الإلكتروني أولاً.'
            : 'Please verify your email first.';
      case 'provider-not-linked':
        return isArabic
            ? 'حساب Google غير مرتبط بهذا الحساب.'
            : 'Google is not linked to this account.';
      case 'google-configuration':
        return isArabic
            ? 'إعدادات Google غير مكتملة. تحقق من معرّف التطبيق وبصمة SHA-1.'
            : 'Google sign-in is misconfigured. Check the app ID and SHA-1 fingerprint.';
      case 'google-token-invalid':
        return isArabic
            ? 'تعذر التحقق من Google. تحقق من معرّفات OAuth في إعدادات Supabase.'
            : 'Google could not be verified. Check the OAuth client IDs in Supabase.';
      case 'google-provider-disabled':
        return isArabic
            ? 'تسجيل الدخول باستخدام Google غير مفعّل في Supabase.'
            : 'Google sign-in is not enabled in Supabase.';
      case 'oauth-start-failed':
        return isArabic
            ? 'تعذر بدء تسجيل الدخول. تحقق من إعداد رابط الويب المسموح في Supabase.'
            : 'Could not start sign-in. Check the allowed web redirect URL in Supabase.';
      case 'disposable-email':
        return isArabic
            ? 'لا يمكن استخدام بريد إلكتروني مؤقت. استخدم بريدك الحقيقي.'
            : 'Temporary/disposable email addresses aren\'t allowed. Please use a real email.';
      case 'invalid-domain':
        return isArabic
            ? 'نطاق البريد الإلكتروني هذا غير صالح.'
            : 'That email domain can\'t receive mail.';
      default:
        return isArabic
            ? 'حدث خطأ غير متوقع. حاول مرة أخرى.'
            : 'Something went wrong. Please try again.';
    }
  }
}
