# 📝 سجل الأخطاء والحلول (Error Log)

سجل توثيق الأخطاء المكتشفة وأسبابها الجذرية وكيفية إصلاحها لضمان عدم تكرارها.

---

## 1. عدم توافق `AsyncValue.valueOrNull` مع إصدار Riverpod 3.x

* **الخطأ (The Bug)**:
  `The getter 'valueOrNull' isn't defined for the type 'AsyncValue<T>'.`
  ظهر في:
  - `lib/features/auth/presentation/pages/email_verification_pending_page.dart:L62`
  - `lib/features/communities/presentation/pages/communities_page.dart:L124`
  - `lib/features/communities/presentation/pages/community_detail_page.dart:L34, L65, L70`
  - `lib/features/posts/presentation/pages/create_post_page.dart:L407`
  - `lib/features/posts/presentation/pages/summary_page.dart:L88, L92`
  - `lib/features/profile/presentation/pages/profile_page.dart:L390, L391, L507, L736`

* **السبب الجذري (Root Cause)**:
  في إصدار `flutter_riverpod: ^3.4.2`، تم استبدال الـ getter القديم `valueOrNull` بالخاصية القياسية المباشرة `.value` والتي تعيد `T?` بدقة.

* **الحل الفعلي (The Fix)**:
  استبدال جميع استدعاءات `asyncValue.valueOrNull` بـ `asyncValue.value`.
  ```dart
  // قبل:
  final myPosts = ref.watch(myPostsProvider).valueOrNull ?? const <ReportPost>[];

  // بعد:
  final myPosts = ref.watch(myPostsProvider).value ?? const <ReportPost>[];
  ```

---

## 2. استخدام `BuildContext` عبر الفجوات غير المتزامنة (Async Gaps)

* **الخطأ (The Bug)**:
  `Don't use 'BuildContext's across async gaps. Try rewriting the code to not use the 'BuildContext', or guard the use with a 'mounted' check`
  في:
  - `lib/features/profile/presentation/pages/profile_page.dart:L207, L833, L840`

* **السبب الجذري (Root Cause)**:
  استدعاء `_showSnack` أو الوصول إلى `context.tokens` بعد عمليات غير متزامنة مثل `await Permission.request()` و `await Geolocator.checkPermission()` دون التحقق من `if (!mounted) return;`.

* **الحل الفعلي (The Fix)**:
  إضافة فحص `if (!mounted) return;` قبل أي وصول إلى `context` أو دوال التنبيهات.

---

## 3. إرجاع `Future` بدون `await` داخل كتل `try/catch`

* **الخطأ (The Bug)**:
  `Returning a 'Future' without 'await' inside a try block. Try adding an 'await'`
  في:
  - `lib/features/auth/data/auth_repository.dart:L45, L105`

* **السبب الجذري (Root Cause)**:
  عند عمل `return _auth.signInWithCredential(credential);` داخل `try` block، لن يتم التقاط أي استثناءات داخل نفس الدالة إذا لم يتم استخدام `await`.

* **الحل الفعلي (The Fix)**:
  استخدام `return await ...` لضمان التقاط أي `FirebaseAuthException` داخل كتلة `try/catch`.

---

## 4. إسناد أسماء أنواع كمعاملات (Type Collision)

* **الخطأ (The Bug)**:
  `The parameter name 'sum' matches a visible type name.`
  في:
  - `lib/features/profile/presentation/pages/profile_page.dart:L392`

* **السبب الجذري (Root Cause)**:
  تسمية المتغير التراكمي في دالة `fold` باسم `sum` يتعارض مع اسم كلاس أو نوع مرئي في النطاق.

* **الحل الفعلي (The Fix)**:
  تغيير اسم المتغير التراكمي من `sum` إلى `total` أو `acc`.

---

## 5. استخدام معاملات مهملة في `firebase_app_check`

* **الخطأ (The Bug)**:
  `'androidProvider' is deprecated and shouldn't be used. Use providerAndroid instead.`
  `'appleProvider' is deprecated and shouldn't be used. Use providerApple instead.`
  في:
  - `lib/main.dart:L36, L37`

* **السبب الجذري (Root Cause)**:
  تحديث حزمة `firebase_app_check` إلى الإصدار 0.4.x وتغيير مسميات المعاملات إلى `providerAndroid` و `providerApple`.

* **الحل الفعلي (The Fix)**:
  تحديث المسميات إلى المعاملات الحديثة المعتمدة.

---

## 6. استدعاء ألوان ثابتة مشفرة يدويًا (Hardcoded Colors)

* **الخطأ (The Bug)**:
  استخدام `Colors.white`, `Colors.black`, `Colors.transparent`, وقيم `Color(0xFF...)` مباشرة في ملفات الواجهة مما يكسر دعم الوضع الداكن (Dark Mode).
  في:
  - `lib/features/posts/presentation/pages/home_page.dart`
  - `lib/features/posts/presentation/pages/create_post_page.dart`
  - `lib/features/posts/presentation/pages/post_detail_page.dart`
  - `lib/features/posts/presentation/pages/summary_page.dart`
  - `lib/features/communities/presentation/pages/communities_page.dart`
  - `lib/features/profile/presentation/pages/profile_page.dart`
  - `lib/features/auth/presentation/pages/profile_setup_page.dart`
  - `lib/features/auth/presentation/pages/login_page.dart`
  - `lib/features/auth/presentation/pages/email_verification_pending_page.dart`
  - `lib/features/settings/presentation/pages/privacy_policy_page.dart`
  - `lib/core/widgets/firebase_setup_required_page.dart`

* **السبب الجذري (Root Cause)**:
  كتابة قيم ألوان ثابتة ومباشرة أثناء بناء الشاشات بدلاً من الاعتماد على نظام السمات الموحد `AppColorTokens`.

* **الحل الفعلي (The Fix)**:
  استبدال جميع الألوان الثابتة بـ `context.tokens` أو `t.brandOnPrimary` / `t.textOnBrand` / `t.surfaceCard` / `t.scrim`.

---

## 7. متغيرات ودوال غير مستخدمة وخاطئة في التسمية

* **الخطأ (The Bug)**:
  - `The value of the local variable 'statusColor' isn't used.`
  - `The declaration '_isMissing' isn't referenced.`
  - `The getter 'cardPadding' isn't defined for the type 'AppSpacing'.`
  - `The method 'accentColor' isn't defined for the type 'PostCategory'.`

* **السبب الجذري (Root Cause)**:
  متغيرات زائدة متبقية بعد التعديل أو استدعاء ثوابت ودوال غير موجودة في الـ Token extensions.

* **الحل الفعلي (The Fix)**:
  حذف المتغيرات الزائدة واستخدام `AppSpacing.lg` و `context.tokens.brandPrimary` بشكل صحيح ومباشر.

---

## 8. فشل بناء Kotlin التزايدي على Windows عبر أقراص تخزين متعددة

* **الخطأ (The Bug)**:
  `Execution failed for task ':firebase_core:compileReleaseKotlin'` (وكذلك `package_info_plus`, `google_sign_in_android`, `image_picker_android`).
  `> A failure occurred while executing org.jetbrains.kotlin.compilerRunner.btapi.BuildToolsApiCompilationWork`
  `> java.lang.Exception: Could not close incremental caches in ...: class-fq-name-to-source.tab, source-to-classes.tab, internal-name-to-source.tab`

* **السبب الجذري (Root Cause)**:
  حدوث استثناء في مترجم Kotlin أثناء محاولة حساب المسارات النسبية بين أقراص تخزين مختلفة على Windows (`C:` حيث يوجد `PUB_CACHE` ومجلد المستخدم مقابل `E:` حيث يوجد مجلد المشروع `e:\mafqud`)، مما يسبب فشل دالة `toRelativeString` وانهيار إغلاق ملفات الكاش التزايدي.

* **الحل الفعلي (The Fix)**:
  تعطيل البناء التزايدي لـ Kotlin بإضافة `kotlin.incremental=false` داخل `android/gradle.properties`:
  ```properties
  kotlin.incremental=false
  ```
  ثم مسح مخلفات الكاش القديمة عبر تشغيل:
  ```bash
  flutter clean
  flutter pub get
  ```

---

## 9. انهيار ديمون مترجم Kotlin وفشل الاتصال به (Failed to connect to the daemon in 4 retries)

* **الخطأ (The Bug)**:
  `Execution failed for task ':firebase_auth:compileReleaseKotlin'.`
  `> Failed to connect to the daemon in 4 retries`
  `at org.jetbrains.kotlin.compilerRunner.KotlinCompilerRunnerUtils.newDaemonConnection`

* **السبب الجذري (Root Cause)**:
  حجز مبالغ فيه لذاكرة Gradle يصل إلى 12 جيجابايت (`-Xmx8G -XX:MaxMetaspaceSize=4G`)، مما يؤدي إلى فشل نظام التشغيل ويندوز في حجز ذاكرة لعملية `KotlinCompileDaemon` المستقلة، أو انهيارها وتجاوز مهلة الاتصال عبر Socket بعد 4 محاولات فاشلة، بالإضافة إلى وجود ديمون سابق معلق في الذاكرة.

* **الحل الفعلي (The Fix)**:
  1. إيقاف الديمونات المعلقة تماماً بالأمر `.\gradlew --stop`.
  2. ضبط استهلاك الذاكرة في `android/gradle.properties` إلى `-Xmx4G -XX:MaxMetaspaceSize=2G`.
  3. تفعيل استراتيجية الترجمة المدمجة:
     ```properties
     kotlin.compiler.execution.strategy=in-process
     ```
     والتي تجعل مترجم Kotlin يعمل مباشرة داخل خيط المعالجة التابع لـ Gradle بدون إطلاق عملية ديمون مستقلة تستهلك الذاكرة وتتعرض لمشاكل الاتصال.

---

## 10. فشل فتح الروابط الخارجية عبر UrlLauncher (component name is null) على أندرويد 11+

* **الخطأ (The Bug)**:
  `I/UrlLauncher: component name for https://www.google.com/maps/search/?api=1&query=... is null`
  `I/UrlLauncher: component name for https://flutter.dev is null`

* **السبب الجذري (Root Cause)**:
  بدءاً من نظام Android 11 (API level 30)، فرضت Google قيوداً صارمة على فحص التطبيقات المثبتة وحزم المعالجة (Package Visibility). إذا لم تكن المخططات (Schemes) مصرحاً بها داخل وسم `<queries>` في `AndroidManifest.xml`، فإن دالة `canLaunchUrl` ترجع `false` وتفشل محاولة الفتح.

* **الحل الفعلي (The Fix)**:
  1. إضافة مخططات الروابط والخرائط والمكالمات والبريد في `<queries>` داخل `android/app/src/main/AndroidManifest.xml`:
     ```xml
     <intent>
         <action android:name="android.intent.action.VIEW" />
         <data android:scheme="https" />
     </intent>
     <intent>
         <action android:name="android.intent.action.VIEW" />
         <data android:scheme="geo" />
     </intent>
     <intent>
         <action android:name="android.intent.action.DIAL" />
         <data android:scheme="tel" />
     </intent>
     <intent>
         <action android:name="android.intent.action.SENDTO" />
         <data android:scheme="mailto" />
     </intent>
     ```
  2. استدعاء `launchUrl` مباشرة داخل كتل `try/catch` مصحوبة برسائل خطأ واضحة بدلاً من الاعتماد الحصري على `canLaunchUrl`.

---

## 11. خطأ استعلام الفهرس المركب في Firestore (The query requires an index)

* **الخطأ (The Bug)**:
  `W/Firestore: Listen for QueryWrapper(...) failed: Status{code=FAILED_PRECONDITION, description=The query requires an index...}`
  في ميزة البلاغات المقترحة المتطابقة `findPossibleMatches`.

* **السبب الجذري (Root Cause)**:
  الجمع بين عامل التصفية `arrayContainsAny` والترتيب الزمني `orderBy('createdAt', descending: true)` على حقل مختلف يجبر Firestore على طلب Composite Index.

* **الحل الفعلي (The Fix)**:
  تحديد سقف الكلمات المفتاحية بـ 10 كلمات كحد أقصى (الحد المسموح في Firestore لـ `arrayContainsAny`)، وإزالة `orderBy` البعيد من الاستعلام، وفرز النتائج داخل الذاكرة (In-memory sorting) في Dart:
  ```dart
  final safeKeywords = keywords.take(10).toList();
  final snap = await _posts
      .where('audience', isEqualTo: 'public')
      .where('status', isEqualTo: oppositeOf.storageValue)
      .where('searchKeywords', arrayContainsAny: safeKeywords)
      .limit(20)
      .get();
  matches.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  ```

---

## 12. تحذير تعطل رذاذ الحبر وخلفية القوائم (ListTile background color or ink splashes may be invisible)

* **الخطأ (The Bug)**:
  `ListTile background color or ink splashes may be invisible.`

* **السبب الجذري (Root Cause)**:
  استخدام عناصر `ListTile` أو `SwitchListTile` داخل حاويات `Container(decoration: BoxDecoration(...))` دون وجود عنصر `Material` كأصل مباشر لها، مما يعطل رسم تأثيرات اللمس (Ink Splash) أو يحجب لون الخلفية.

* **الحل الفعلي (The Fix)**:
  استبدال الحاويات الخارجية بعنصر `Material` مخصص:
  ```dart
  Material(
    color: theme.cardTheme.color ?? theme.colorScheme.surface,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: BorderSide(color: theme.dividerColor),
    ),
    child: Column(children: [...]),
  )
  ```

---

## 14. تعارض وسوم Hero المتطابقة داخل الشجرة الفرعية (Multiple heroes that share the same tag within a subtree)

* **الخطأ (The Bug)**:
  `There are multiple heroes that share the same tag within a subtree.`
  `In this case, multiple heroes had the following tag: post-image-...`

* **السبب الجذري (Root Cause)**:
  استخدام `IndexedStack` في الشاشة الرئيسية يبقي جميع التبويبات (الرئيسية، الملف الشخصي، المجتمعات) مبنية في نفس الشجرة (`PageRoute subtree`). عند وجود نفس البلاغ في خلاصة الأخبار وتبويب بلاغاتي في الملف الشخصي، يحمل كلاهما وسم `Hero` موحد `post-image-${post.id}` مما يسبب انهيار `HeroController` عند التنقل.

* **الحل الفعلي (The Fix)**:
  1. إضافة معامل `heroTagPrefix` إلى `PostCard` لتوليد وسوم فريدة لكل تبويب (`feed-`, `profile-my-`, `profile-saved-`, `community-...`).
  2. تمرير الـ `heroTag` الفعلي إلى `PostDetailPage` ليتم تفعيل انتقال الـ Hero فقط للبلاغ المنقور عليه وبوسمه المخصص بدقة، وتفادي استدعاء `Hero` إذا لم يتم تمرير وسم صريح.

---

## 15. عدم ظهور زر "دخول" لمنشئ المجتمع بعد الإنشاء (Unindexed Collection Group Query)

* **الخطأ (The Bug)**:
  ظهور زر "انضمام" بدلاً من "دخول" لمنشئ المجتمع في بطاقة المجتمع رغم اكتمال إنشائه.

* **السبب الجذري (Root Cause)**:
  1. استعلام التحقق من الانضمام `collectionGroup('members').where('uid', isEqualTo: uid)` يتطلب فهرس Single-Field على مستوى الـ Collection Group في Firestore، وكان غير مفعل في `fieldOverrides`.
  2. الاعتماد الحصري على الاستعلام السحابي المتأخر لتحديد حالة العضوية دون التحقق الفوري من كون المستخدم الحالي هو المنشئ أو الأدمن (`c.isAdmin(myUid)`).

* **الحل الفعلي (The Fix)**:
  1. إضافة تصريح الفهرس في `firestore.indexes.json` داخل `fieldOverrides` لمجموعة `members` على حقل `uid` ونشره بنجاح.
  2. تحديث منطق الواجهة ليعتبر منشئ المجتمع وأدمن المجتمع منضماً بصورة حتمية فورية (`joinedIds.contains(c.id) || (myUid != null && c.isAdmin(myUid))`).

---

## 16. انعدام تباين أزرار وشارات الكارد في الوضع الداكن ومساحة الصورة الفارغة المفرطة

* **الخطأ (The Bug)**:
  1. شارات التصنيف وأزرار الإجراءات العلوية في الهيرو (التعديل، المشاركة، ونسخ الرابط) تظهر شبه مخفية أو سوداء تماماً داخل دوائر داكنة في الوضع الداكن.
  2. حجز مساحة رأسية ضخمة تصل إلى 260 بكسل للبلاغات التي لا تحتوي على صور، مما يدفع شريط التفاعل ووصف البلاغ خارج إطار الشاشة (Below The Fold).
  3. قص نصوص خطوات مسار تقدم البلاغ بالنقاط ("قيد المتابـ..." و "تم الاستعا...") لضيق المساحة الأفقية المخصصة لكل خطوة وتعيين `maxLines: 1`.

* **السبب الجذري (Root Cause)**:
  1. الاعتماد على لون `t.brandOnPrimary` (`#201206` وهو لون داكن مخصص للنصوص فوق اللون البرتقالي الفاتح) كلون للأيقونة داخل حاوية بلون `t.scrim` (`#050B09` شديد السواد)، مما ينتج تباين معدوم (أسود فوق أسود).
  2. تثبيت ارتفاع موحد 260px للبانر سواء احتوى البلاغ على صور حقيقية أو كان بلاغاً نصياً فقط.
  3. مشاركة الخطوط الفاصلة في نفس السطر الأفقي مع أعمدة النصوص داخل `Row` يقتطع ثلث المساحة، بالإضافة إلى قصر النصوص على سطر واحد.

* **الحل الفعلي (The Fix)**:
  1. في [post_card.dart](file:///e:/mafqud/lib/features/posts/presentation/widgets/post_card.dart) و [post_detail_page.dart](file:///e:/mafqud/lib/features/posts/presentation/pages/post_detail_page.dart): جعل لون نصوص الشارات والأزرار العلوية `Colors.white` أو `t.textPrimary` فوق حاويات زجاجية معتمة بنسبة 75% مع إطار دقيق `border: Border.all(color: Colors.white18, width: 0.8)`.
  2. تقليص ارتفاع المساحة البديلة (Placeholder) للبلاغات بدون صور إلى 105px في الكارد و 180px في شاشة التفاصيل، وتزيينها بتدرج لوني خفيف وأيقونة تصنيف دائرية، مما سمح لجميع تفاصيل البلاغ وشريط التفاعل بالظهور فورياً فوق خط الشاشة.
  3. إعادة هيكلة مسار التقدم باستخدام `LayoutBuilder` و `Stack` لوضع الخط الرابط خلف الأيقونات، مما منح كل خطوة 25% كاملة من عرض البطاقة وتفعيل الالتفاف السلس `maxLines: 2` بخط `GoogleFonts.tajawal`، فظهرت الكلمات كاملة دون أي قص.

---

## 17. فشل إرسال التعليقات بسبب منع قواعد Firestore لتحديث عداد التعليقات

* **الخطأ (The Bug)**:
  ظهور تنبيه أحمر عند محاولة إرسال أي تعليق: `تعذر إرسال التعليق. تحقق من اتصالك وحاول مرة أخرى.` وفشل المعاملة التزامنية.

* **السبب الجذري (Root Cause)**:
  دالة `CommentsRepository.addComment` تنفذ معاملة تزامنية (`runTransaction`) تقوم بإنشاء وثيقة التعليق في المجموعة الفرعية `posts/{postId}/comments` وتحديث عداد `commentsCount` في الوثيقة الأم `posts/{postId}` بزيادة `+1`. قواعد الأمان القديمة في `firestore.rules` كانت تمنع أي تعديل على حقل `commentsCount` في وثيقة البلاغ حتى لصاحب البلاغ، فترفض Firestore المعاملة بالكامل بحجة `PERMISSION_DENIED`.

* **الحل الفعلي (The Fix)**:
  تحديث قواعد الأمان في [firestore.rules](file:///e:/mafqud/firestore.rules) للسماح بتحديث وثيقة البلاغ إذا كان المفتاح المتأثر حصراً هو `commentsCount` وبمقدار زيادة واحد فقط:
  ```rules
  (
    canAccessPost(postId) &&
    request.resource.data.diff(resource.data).affectedKeys().hasOnly(['commentsCount']) &&
    request.resource.data.commentsCount == resource.data.commentsCount + 1
  )
  ```
  وتم نشر القواعد سحابياً بنجاح بنسبة 100%.

---

## 18. فشل فتح التقرير عبر الروابط الخارجية على التطبيق وعدم توفر صفحة ويب للزوار

* **الخطأ (The Bug)**:
  ظهور رسالة "حدث خطأ في تحميل البلاغ" عند النقر على رابط البلاغ الخارجي وفتحه في تطبيق «مفقود»، وفشل فتح البلاغ في المتصفح لعدم وجود موقع ويب.

* **السبب الجذري (Root Cause)**:
  1. قواعد أمان Firestore كانت تشترط `signedIn()` لقراءة البلاغات العامة `audience == 'public'`. عند تشغيل التطبيق عبر رابط عميق (Deep Link Cold Start)، يتم معالجة الرابط وتحميل شاشة التفاصيل قبل اكتمال استرجاع جلسة المستخدم في Firebase Auth، مما يؤدي إلى خطأ `PERMISSION_DENIED`.
  2. الروابط المشتركة كانت تستخدم دومين غير مستضاف `https://mafqud.app` بدلاً من رابط الاستضافة السحابي المعتمد `https://mafqud-app-2026.web.app`.
  3. عدم معالجة الروابط العميقة الواردة أثناء تشغيل التطبيق في الخلفية (Warm Start) عبر مراقب دورة حياة الواجهة.

* **الحل الفعلي (The Fix)**:
  1. تحديث قواعد Firestore للسماح بقراءة البلاغات العامة للجميع دون اشتراط تسجيل الدخول:
     ```rules
     match /posts/{postId} {
       allow read: if resource.data.audience == 'public' || ...
     ```
     ونشرها سحابياً بنجاح.
  2. إضافة `WidgetsBindingObserver` ودعم `didPushRoute` و `didPushRouteInformation` مع دالة موحدة لاستخراج معرف البلاغ `_extractPostId` في [main.dart](file:///e:/mafqud/lib/main.dart).
  3. تحديث روابط المشاركة والنسخ في [post_detail_page.dart](file:///e:/mafqud/lib/features/posts/presentation/pages/post_detail_page.dart) إلى `https://mafqud-app-2026.web.app/post/${post.id}`.
  4. إنشاء ونشر موقع متكامل على Firebase Hosting يحتوي على صفحة هبوط ديناميكية للبلاغات (`public/post.html`) تجلب البيانات مباشرة عبر Firestore REST API وتوفر أزرار الفتح في التطبيق وتحميل ملف APK.
