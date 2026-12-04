import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:url_launcher/url_launcher.dart';

class PrivacyPolicyPage extends ConsumerWidget {
  const PrivacyPolicyPage({super.key});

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

    final sections = isAr
        ? const [
            (
              'بسم الله الرحمن الرحيم',
              'في تطبيق «مفقود» ننطلق من قيم مجتمعنا المصري الأصيل وتعاليم ديننا الحنيف في حفظ العهود، وصون الخصوصية، والتعاون على البر والتقوى. نؤمن أن مساعدة الناس على رد المفقودات باب من أبواب الخير، وأن حماية كرامة الإنسان وستر أحواله أمانة لا نفرّط فيها.',
            ),
            (
              'هدفنا الأخلاقي والمجتمعي',
              'صُمم التطبيق لخدمة الجيران والأقارب وأهل الحي في مصر، على أساس التكافل والصدق والأمانة. نحث المستخدمين على نشر البلاغات بنية حسنة، دون إشاعة أو تجريح أو إساءة لأحد، امتثالًا لقول الله تعالى: «وَتَعَاوَنُوا عَلَى الْبِرِّ وَالتَّقْوَىٰ وَلَا تَعَاوَنُوا عَلَى الْإِثْمِ وَالْعُدْوَانِ».',
            ),
            (
              'احترام الخصوصية وستر المسلم',
              'الخصوصية عندنا ليست مجرد بند قانوني، بل قيمة إسلامية ومجتمعية. لا نطلب منك إلا ما يلزم لتشغيل الحساب وخدمة البلاغات. نتجنب جمع بيانات زائدة، ونحافظ على ستر المستخدمين وأسرهم، فلا نعرض معلومات شخصية حساسة للعامة إلا بقدر ما يختاره صاحب البلاغ بنفسه للصالح العام.',
            ),
            (
              'البيانات التي قد نجمعها',
              'قد تشمل: الاسم، البريد الإلكتروني، رقم الهاتف، صورة الملف الشخصي، تفاصيل البلاغات التي تنشرها طواعية، وإعدادات التطبيق المحفوظة على جهازك. لا نطلب بيانات مالية أو وثائق رسمية إلا إذا اخترت أنت إضافتها ضمن وصف بلاغك.',
            ),
            (
              'الصور والمحتوى الحساس',
              'نظرًا لطبيعة مجتمعنا المصري والإسلامي، نلتزم بما يلي:\n• عدم استخدام الصور لأغراض غير البلاغ أو المساعدة.\n• تشجيع الستر والحياء في صور الأشخاص، خاصة النساء والأطفال.\n• عدم نشر صور تمس الحياء العام أو كرامة الأسرة.\n• يُمنع نشر أي محتوى مخالف للآداب العامة أو الشريعة أو النظام العام في جمهورية مصر العربية.\n• في بلاغات الأطفال المفقودين، يُفضَّل الاكتفاء بما يلزم للتعريف دون إظهار تفاصيل تُعرّض الأسرة للأذى.',
            ),
            (
              'كيف نستخدم بياناتك',
              'نستخدم البيانات لتشغيل حسابك، عرض البلاغات للمساعدة في رد الحقوق لأصحابها، تحسين الخدمة، وإرسال ملخص بريدي أسبوعي إذا فعّلته بنفسك. لا نستخدم بياناتك للتجارة فيها أو للإعلان المسيء أو لأي غرض يخالف القيم الإسلامية أو أعراف المجتمع المصري.',
            ),
            (
              'الموقع الجغرافي',
              'لا نصل إلى موقعك إلا بإذنك الصريح من الإعدادات. نستخدمه فقط لتقريب البلاغات من محيطك ومساعدة أهل الحي. يمكنك إيقافه في أي وقت، وهذا لا يمنعك من استخدام بقية خدمات التطبيق.',
            ),
            (
              'مشاركة البيانات والبلاغات',
              'لا نبيع بياناتك ولا نتنازل عنها لطرف ثالث بغرض الربح. البلاغات التي تنشرها قد يراها مستخدمون آخرون لأن طبيعتها خدمة مجتمعية عامة. لذلك ننصحك بذكر ما يكفي للمساعدة دون إفشاء أسرار خاصة أو بيانات قد تُستغل ضدك أو ضد أسرتك.',
            ),
            (
              'الصدق ومنع الإساءة',
              'يُحظر نشر بلاغات كاذبة أو اتهامات باطلة أو محتوى فيه غيبة أو نميمة أو تشهير. ذلك مخالف للشرع وللقانون المصري، ويُعرّض الحساب للمراجعة أو الإيقاف. ردّ الأمانة مطلوب، لكن دون ظلم أو تعدٍّ على أعراض الناس.',
            ),
            (
              'حماية الأطفال والأسرة',
              'نولي عناية خاصة لبلاغات القُصَّر. على أولياء الأمور توخي الحذر فيما يُنشر. نرفض أي استغلال لصور الأطفال أو بياناتهم خارج إطار المساعدة المشروعة. الأسرة في مجتمعنا ركيزة، وحمايتها جزء أصيل من سياستنا.',
            ),
            (
              'حقوقك وسيطرتك',
              'لك الحق في تعديل بياناتك، وتغيير صورة ملفك، وإيقاف الإشعارات أو الموقع أو الوضع الليلي من الإعدادات. كما يمكنك طلب الاستفسار عن بياناتك أو حذف حسابك بالتواصل معنا. نحترم اختيارك كما نحترم حرية تصرفك المسؤول.',
            ),
            (
              'الامتثال للقيم والقانون',
              'نلتزم بأحكام جمهورية مصر العربية ذات الصلة بحماية البيانات الشخصية، وبما يتوافق مع الآداب العامة والقيم الإسلامية في التعامل والكرامة والعدل. أي استخدام للتطبيق بما يخالف ذلك يقع تحت مسؤولية المستخدم.',
            ),
            (
              'التواصل معنا',
              'للاستفسارات عن الخصوصية أو الملاحظات أو البلاغات المخالفة للقيم المجتمعية أو الشرعية، راسلنا على:\nmahmoudeljraihy@gmail.com\nونسأل الله أن يجعل هذا العمل خالصًا لوجه الكريم، وأن يردّ كل غائب إلى أهله سالمًا.',
            ),
          ]
        : const [
            (
              'In the name of God',
              'Mafqud is guided by Egyptian community values and Islamic ethics: trustworthiness, protecting dignity, and cooperating in goodness. Helping return lost items is a form of charity, and protecting people’s privacy is a responsibility we honor.',
            ),
            (
              'Our moral purpose',
              'The app serves neighbors and local communities in Egypt with sincerity and mutual support. Users should post reports in good faith, without harming reputations or spreading false claims.',
            ),
            (
              'Respect for privacy',
              'Privacy is both a legal and ethical duty. We only request what is needed to run accounts and reports, and we avoid exposing sensitive personal details beyond what the report owner chooses to share for the public good.',
            ),
            (
              'Data we may collect',
              'May include: name, email, phone, profile photo, report details you voluntarily publish, and app settings stored on your device. We do not require financial data or official documents unless you choose to include them in a report.',
            ),
            (
              'Photos and sensitive content',
              'In line with Egyptian and Islamic values:\n• Photos are used only for reports and assistance.\n• Modest, respectful images are encouraged—especially for women and children.\n• Content that violates public morality, Islamic ethics, or Egyptian public order is prohibited.\n• For missing-child reports, share only what is necessary for identification without endangering the family.',
            ),
            (
              'How we use your data',
              'We use data to operate your account, show reports to help return belongings, improve the service, and send a weekly email digest if you enable it. We do not sell your data or use it for harmful advertising.',
            ),
            (
              'Location',
              'We access your location only with your explicit permission. It is used solely to show nearby reports. You may disable it anytime without losing other app features.',
            ),
            (
              'Sharing and reports',
              'We do not sell your data. Reports you publish may be visible to other users because this is a community service. Share only what is needed for help, without revealing private family secrets.',
            ),
            (
              'Honesty and no abuse',
              'False reports, slander, and harmful accusations are forbidden under Islamic ethics and Egyptian law, and may lead to account review or suspension.',
            ),
            (
              'Children and family protection',
              'We give special care to reports involving minors. Guardians should be cautious about what is published. Exploitation of children’s images or data outside legitimate assistance is rejected.',
            ),
            (
              'Your rights',
              'You may edit your profile, manage notifications, location, and theme in Settings, and contact us to inquire about or request deletion of your account.',
            ),
            (
              'Compliance',
              'We aim to comply with Egyptian personal-data protections and with Islamic and social norms of dignity and justice. Misuse of the app is the user’s responsibility.',
            ),
            (
              'Contact',
              'For privacy questions or reports that violate community or religious values, email:\nmahmoudeljraihy@gmail.com\nMay God accept this work and return every missing person safely to their family.',
            ),
          ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAr ? 'سياسة الخصوصية' : 'Privacy Policy',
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
                  colors: [
                    context.tokens.brandPrimaryDark,
                    context.tokens.brandPrimaryLight,
                  ],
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
                        ? 'قيم مصرية أصيلة… وأخلاق إسلامية'
                        : 'Egyptian values & Islamic ethics',
                    style: GoogleFonts.tajawal(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: context.tokens.textOnBrand,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isAr
                        ? 'نحفظ الخصوصية، ونصون الكرامة، ونتعاون على ردّ الأمانات.'
                        : 'We protect privacy, honor dignity, and cooperate to return what is lost.',
                    style: GoogleFonts.tajawal(
                      fontSize: 13,
                      color: context.tokens.textOnBrand.withValues(alpha: 0.9),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isAr ? 'آخر تحديث: يوليو 2026' : 'Last updated: July 2026',
              style: GoogleFonts.tajawal(
                fontSize: 12,
                color: context.tokens.textMuted,
              ),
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
                    color: context.tokens.surfaceCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.tokens.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.$1,
                        style: GoogleFonts.tajawal(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: context.tokens.brandPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (hasContactEmail && parts.length == 2) ...[
                        Text(
                          parts[0].trimRight(),
                          style: GoogleFonts.tajawal(
                            fontSize: 13,
                            height: 1.75,
                            color: context.tokens.textSecondary,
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
                                    color: context.tokens.brandPrimary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _contactEmail,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: context.tokens.brandPrimary,
                                      decoration: TextDecoration.underline,
                                      decorationColor:
                                          context.tokens.brandPrimary,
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
                              color: context.tokens.textSecondary,
                            ),
                          ),
                        ],
                      ] else
                        Text(
                          section.$2,
                          style: GoogleFonts.tajawal(
                            fontSize: 13,
                            height: 1.75,
                            color: context.tokens.textSecondary,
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
    );
  }
}
