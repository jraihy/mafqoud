import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:url_launcher/url_launcher.dart';

class TermsOfServicePage extends ConsumerWidget {
  const TermsOfServicePage({super.key});

  static const _contactEmail = 'mahmoudeljraihy@gmail.com';

  Future<void> _openContactEmail(BuildContext context, bool isAr) async {
    final uri = Uri(scheme: 'mailto', path: _contactEmail);
    var launched = false;
    try {
      launched = await launchUrl(uri);
    } catch (_) {
      launched = false;
    }
    if (launched) return;
    await Clipboard.setData(const ClipboardData(text: _contactEmail));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم نسخ البريد الإلكتروني: $_contactEmail'
                : 'Email copied: $_contactEmail',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;

    final sections = isAr
        ? const [
            (
              'القبول والغرض من التطبيق',
              'باستخدامك تطبيق «مفقود»، فإنك توافق على الالتزام بهذه الشروط. صُمم التطبيق ليكون منصة مجتمعية إنسانية للمساعدة في البحث عن المفقودين وردّ المفقودات والأمانات لأصحابها بصدق ومسؤولية.',
            ),
            (
              'دقة البلاغات وحظر البلاغات الكاذبة',
              'يتعهد المستخدم بتحري الدقة والصدق في جميع البلاغات والصور والتفاصيل المنشورة:\n• يُمنع منعًا باتًا نشر بلاغات كاذبة أو وهمية عن أشخاص مفقودين أو ممتلكات غير حقيقية.\n• يجب تحديث حالة البلاغ أو إغلاقه فور العثور على المفقود أو استلامه.\n• يتحمل صاحب البلاغ المسؤولية القانونية والأخلاقية الكاملة عن صحة المعلومات المنشورة.',
            ),
            (
              'الخصوصية وسلامة أرقام التواصل',
              'حرصًا على سلامتك وسلامة أسرتك:\n• لا تشارك بيانات شخصية حساسة مثل أرقام الهوية أو العناوين الدقيقة للمنازل في الوصف العام.\n• يمكنك التحكم في إخفاء رقم هاتفك أو بريدك الإلكتروني من إعدادات الخصوصية أو تفعيل خيار «التعليقات فقط» عند نشر البلاغ.\n• يُحظر استخدام أرقام الهواتف أو بيانات المستخدمين في الإزعاج أو الابتزاز أو أي غرض خارج إطار المساعدة المشروعة.',
            ),
            (
              'إرشادات المجتمع وحقوق الإشراف',
              'نحتفظ بحق مراجعة أو إخفاء أو حذف أي بلاغ أو تعليق أو مجتمع يخالف هذه الشروط أو الآداب العامة أو القوانين المعمول بها، كما يحق لنا تعليق أو إيقاف الحسابات التي تنشر بلاغات مضللة أو محتوى مسيئًا أو تحاول استغلال المستخدمين. تحصل الحسابات المعلّقة أو المحظورة على فترة سماح مدتها 14 يومًا لتحميل بيانات الحساب وملفات الوسائط قبل حذف الحساب نهائيًا.',
            ),
            (
              'أمان الحساب وحذفه',
              'أنت مسؤول عن الحفاظ على سرية بيانات دخولك. يمكنك في أي وقت طلب حذف حسابك نهائيًا من خلال «الإعدادات ← أمان الحساب ← حذف حسابي»، وسيتم حذف بيانات حسابك وفق سياسة الخصوصية المعمول بها.',
            ),
            (
              'إخلاء المسؤولية والتواصل',
              'يعمل تطبيق «مفقود» كوسيط تقني مجتمعي ولا يحل محل الجهات الأمنية أو الرسمية؛ في حالات اختفاء الأشخاص يُرجى إبلاغ السلطات المختصة فورًا.\nللاستفسار أو الإبلاغ عن مخالفات الشروط، تواصل معنا عبر:\nmahmoudeljraihy@gmail.com',
            ),
          ]
        : const [
            (
              'Acceptance & Purpose',
              'By using Mafqud, you agree to these Terms of Service. Mafqud is a community-driven humanitarian platform built to help locate missing persons and return lost belongings honestly and responsibly.',
            ),
            (
              'Accurate Reporting & No False Reports',
              'You agree to provide truthful, accurate information in all reports, photos, and updates:\n• Publishing false, fabricated, or misleading missing-person or lost-item reports is strictly prohibited.\n• Please update or close your report promptly once the person or item is found or returned.\n• You are solely responsible for the accuracy and legality of the information you publish.',
            ),
            (
              'Privacy & Phone Safety',
              'To protect yourself and your family:\n• Avoid sharing sensitive personal identifiers such as national ID numbers or exact home addresses in public descriptions.\n• You may hide your phone number or email in Privacy settings, or enable “Comments Only” when publishing a report.\n• Misusing contact details or phone numbers for harassment, spam, extortion, or any purpose outside legitimate assistance is strictly forbidden.',
            ),
            (
              'Community Standards & Moderation Rights',
              'We reserve the right to review, hide, or remove any report, comment, or community that violates these Terms, community dignity, or applicable laws, and to suspend or terminate accounts engaged in false reporting, abuse, or exploitation. Suspended or banned accounts receive a 14-day grace period to download their account data and media files before permanent deletion.',
            ),
            (
              'Account Security & Deletion',
              'You are responsible for safeguarding your account credentials. You may permanently delete your account at any time from Settings → Account Security → Delete My Account, subject to our Privacy Policy.',
            ),
            (
              'Disclaimer & Contact',
              'Mafqud operates as a community coordination platform and does not replace law enforcement or emergency services. For missing-person emergencies, always notify local authorities immediately.\nFor questions or to report violations, contact us at:\nmahmoudeljraihy@gmail.com',
            ),
          ];

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isAr ? 'شروط الاستخدام' : 'Terms of Service',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.w800),
          ),
        ),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [t.brandPrimaryDark, t.brandPrimaryLight],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'الصدق والأمانة أساس مجتمع مفقود'
                          : 'Honesty & safety power the Mafqud community',
                      style: GoogleFonts.tajawal(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: t.textOnBrand,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isAr
                          ? 'شروط واضحة لحماية المبلّغين وصون الخصوصية وضمان مصداقية كل بلاغ.'
                          : 'Clear rules to protect reporters, safeguard privacy, and keep every report trustworthy.',
                      style: GoogleFonts.tajawal(
                        fontSize: 13,
                        color: t.textOnBrand.withValues(alpha: 0.9),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isAr ? 'آخر تحديث: ديسمبر 2026' : 'Last updated: December 2026',
                style: GoogleFonts.tajawal(fontSize: 12, color: t.textMuted),
              ),
              const SizedBox(height: 16),
              ...sections.map((section) {
                final hasContactEmail = section.$2.contains(_contactEmail);
                final parts = hasContactEmail
                    ? section.$2.split(_contactEmail)
                    : const <String>[];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: t.surfaceCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: t.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          section.$1,
                          style: GoogleFonts.tajawal(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: t.brandPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (hasContactEmail && parts.length == 2) ...[
                          Text(
                            parts[0].trimRight(),
                            style: GoogleFonts.tajawal(
                              fontSize: 13,
                              height: 1.75,
                              color: t.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: () => _openContactEmail(context, isAr),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Directionality(
                                textDirection: TextDirection.ltr,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.email_outlined,
                                      size: 16,
                                      color: t.brandPrimary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _contactEmail,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: t.brandPrimary,
                                        decoration: TextDecoration.underline,
                                        decorationColor: t.brandPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (parts[1].trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              parts[1].trimLeft(),
                              style: GoogleFonts.tajawal(
                                fontSize: 13,
                                height: 1.75,
                                color: t.textSecondary,
                              ),
                            ),
                          ],
                        ] else
                          Text(
                            section.$2,
                            style: GoogleFonts.tajawal(
                              fontSize: 13,
                              height: 1.75,
                              color: t.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
