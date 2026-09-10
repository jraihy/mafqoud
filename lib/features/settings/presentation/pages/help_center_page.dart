import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/core/services/app_settings_store.dart';

class HelpCenterPage extends StatelessWidget {
  const HelpCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isAr = AppSettingsStore.instance.isArabic;
    final faqs = isAr
        ? const [
            (
              'كيف أضيف بلاغًا جديدًا؟',
              'من الشريط السفلي اضغط زر + ثم اختر نوع البلاغ (مفقود/موجود) والفئة، ثم أكمل البيانات وانشر.',
            ),
            (
              'كيف أغيّر صورة الملف الشخصي؟',
              'من تبويب حسابي اضغط أيقونة الكاميرا على الصورة، ثم اختر المعرض أو الكاميرا.',
            ),
            (
              'ما فائدة صفحة الملخص؟',
              'تعرض أعداد البلاغات حسب الحالة والفئة. اضغط أي بطاقة لتصفية وعرض البلاغات المطابقة.',
            ),
            (
              'كيف أتلقى إشعارات البلاغات؟',
              'فعّل "إشعارات البلاغات" من الإعدادات. يمكنك أيضًا تفعيل الصوت والاهتزاز للتنبيه.',
            ),
            (
              'هل بياناتي آمنة؟',
              'نحترم خصوصيتك. راجع سياسة الخصوصية لمعرفة كيف نتعامل مع بياناتك.',
            ),
          ]
        : const [
            (
              'How do I create a report?',
              'Tap the + button in the bottom bar, choose Missing/Found and a category, then fill the form and publish.',
            ),
            (
              'How do I change my profile photo?',
              'Open Profile, tap the camera icon on your avatar, then pick Gallery or Camera.',
            ),
            (
              'What is the Summary page for?',
              'It shows report counts by status and category. Tap any card to filter matching reports.',
            ),
            (
              'How do I get report notifications?',
              'Enable “Report notifications” in Settings. You can also enable sound & vibration.',
            ),
            (
              'Is my data safe?',
              'We respect your privacy. See the Privacy Policy for details.',
            ),
          ];

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isAr ? 'مركز المساعدة' : 'Help Center',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.w800),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.tokens.brandPrimary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(Icons.support_agent, color: context.tokens.brandPrimary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isAr
                          ? 'أسئلة شائعة لمساعدتك على استخدام تطبيق مفقود.'
                          : 'Frequently asked questions to help you use Mafqud.',
                      style: GoogleFonts.tajawal(
                        color: context.tokens.brandPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...faqs.map(
              (faq) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                  childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  title: Text(
                    faq.$1,
                    style: GoogleFonts.tajawal(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  children: [
                    Text(
                      faq.$2,
                      style: GoogleFonts.tajawal(
                        fontSize: 13,
                        height: 1.6,
                        color: context.tokens.textSecondary,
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
}
