import 'package:mafqud/core/services/app_settings_store.dart';

class AppStrings {
  const AppStrings._();

  static bool get _isAr => AppSettingsStore.instance.isArabic;

  static String get appName => _isAr ? 'مَفْقُود' : 'Mafqud';
  static String get welcomeTitle =>
      _isAr ? 'مرحباً بك في مَفْقُود' : 'Welcome to Mafqud';
  static String get welcomeSubtitle => _isAr
      ? 'ابحث عن المفقودات، شارك البلاغات، وكن جزءاً من المجتمع المحلي.'
      : 'Search for lost items, share reports, and connect with your community.';
  static String get login => _isAr ? 'تسجيل الدخول' : 'Log In';
  static String get createAccount => _isAr ? 'إنشاء حساب' : 'Create Account';
  static String get createAccountTitle =>
      _isAr ? 'إنشاء حساب جديد' : 'Create New Account';
  static String get createAccountSubtitle => _isAr
      ? 'أدخل بياناتك للانضمام إلى مجتمع مفقود.'
      : 'Enter your details to join the Mafqud community.';
  static String get firstNameHint => _isAr ? 'الاسم الأول' : 'First Name';
  static String get lastNameHint => _isAr ? 'الاسم الأخير' : 'Last Name';
  static String get emailOnlyHint =>
      _isAr ? 'البريد الإلكتروني' : 'Email Address';
  static String get phoneHint => _isAr ? 'رقم الهاتف' : 'Phone Number';
  static String get setupProfilePhotoTitle =>
      _isAr ? 'صورة الملف الشخصي' : 'Profile Picture';
  static String get setupProfilePhotoSubtitle => _isAr
      ? 'أضف صورة شخصية ليتعرّف عليك الآخرون بسهولة.'
      : 'Add a profile photo so others can recognize you easily.';
  static String get uploadPhoto => _isAr ? 'رفع صورة' : 'Upload Photo';
  static String get changePhoto => _isAr ? 'تغيير الصورة' : 'Change Photo';
  static String get goToHome => _isAr ? 'الصفحة الرئيسية' : 'Go to Home';
  static String get continueWithGoogle =>
      _isAr ? 'المتابعة بحساب Google' : 'Continue with Google';
  static String get emailHint =>
      _isAr ? 'البريد الإلكتروني أو رقم الهاتف' : 'Email or Phone Number';
  static String get passwordHint => _isAr ? 'كلمة المرور' : 'Password';
  static String get forgotPassword =>
      _isAr ? 'هل نسيت كلمة المرور؟' : 'Forgot Password?';
  static String get termsNotice => _isAr
      ? 'بالتسجيل أنت توافق على الشروط وسياسة الخصوصية.'
      : 'By registering you agree to Terms & Privacy Policy.';
  static String get homeTitle => _isAr ? 'الرئيسية' : 'Home';
  static String get communitiesTitle => _isAr ? 'المجتمعات' : 'Communities';
  static String get notificationsTitle => _isAr ? 'الإشعارات' : 'Notifications';
  static String get profileTitle => _isAr ? 'حسابي' : 'Profile';
  static String get settingsTitle => _isAr ? 'الإعدادات' : 'Settings';
  static String get recentReports =>
      _isAr ? 'أحدث البلاغات اليوم' : 'Recent Reports Today';
  static String get recentReportsSubtitle => _isAr
      ? 'أضف خبرتك أو ابحث عن شيء مفقود بالقرب منك.'
      : 'Share info or search for missing items near you.';
  static String get addReport => _isAr ? 'إضافة بلاغ' : 'Add Report';
  static String get filters => _isAr ? 'المرشحات' : 'Filters';
  static String get myProfile => _isAr ? 'الملف الشخصي' : 'My Profile';
  static String get logout => _isAr ? 'تسجيل الخروج' : 'Log Out';
}
