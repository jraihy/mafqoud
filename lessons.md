# 💡 ملف الدروس المستفادة (Lessons Learned & Patterns)

حلقة تحسين ذاتي مستمر (Self-optimizing loop) توثق الأنماط الخاطئة والمعتمدة لتفادي الأخطاء نهائياً.

---

## 🎨 1. الالتزام الصارم بنظام السمة (Theme Tokens Architecture)

### ❌ النمط الخاطئ (Anti-pattern)
استخدام أكواد ألوان ثابتة أو مراجع صريحة للألوان مثل:
```dart
color: Colors.white,
color: Colors.black.withValues(alpha: 0.5),
color: Colors.transparent,
color: Color(0xFF1565C0),
```
هذا النمط يكسر التبديل الديناميكي بين الوضع الداكن والفاتح (Dark / Light Mode) ويجعل الشاشات لا تستجيب لتغييرات السمة.

### ✅ النمط الصحيح (Approved Pattern)
الاعتماد الكلي على `context.tokens` أو `ThemeExtension`:
```dart
color: context.tokens.brandPrimary,
color: context.tokens.textOnBrand,
color: context.tokens.surfaceCard,
color: context.tokens.scrim,
```
وفي الحالات التي تتطلب شفافية في `BoxDecoration`:
```dart
color: selected ? t.brandPrimary : null, // null يعطي شفافية افتراضية ونظيفة
```

---

## ⚡ 2. التعامل مع الـ AsyncValue في Riverpod 3.x

### ❌ النمط الخاطئ (Anti-pattern)
استخدام دوال أو خواص مهملة/غير مدعومة مثل:
```dart
final data = asyncValue.valueOrNull ?? fallback;
```

### ✅ النمط الصحيح (Approved Pattern)
استخدام الخاصية القياسية المعتمدة:
```dart
final data = asyncValue.value ?? fallback;
```
أو استخدام المعالجة النمطية:
```dart
asyncValue.when(
  data: (data) => ...,
  loading: () => ...,
  error: (err, stack) => ...,
)
```

---

## 🛡️ 3. حماية سياق البناء بعد العمليات غير المتزامنة (Async Safety)

### ❌ النمط الخاطئ (Anti-pattern)
استخدام `BuildContext` مباشرة بعد `await`:
```dart
await someAsyncMethod();
_showSnack(context, 'Success');
```

### ✅ النمط الصحيح (Approved Pattern)
التحقق دائماً من جاهزية الودجت:
```dart
await someAsyncMethod();
if (!mounted) return;
_showSnack('Success');
```

---

## 🔄 4. التقاط الأخطاء في دوال الـ Repositories

### ❌ النمط الخاطئ (Anti-pattern)
إرجاع Future مباشرة داخل كتلة `try`:
```dart
Future<UserCredential> signIn(...) async {
  try {
    return _auth.signInWithCredential(credential); // لا تلتقط الأخطاء هنا!
  } catch (e) {
    ...
  }
}
```

### ✅ النمط الصحيح (Approved Pattern)
انتظار الـ Future لضمان سريان كتل معالجة الاستثناءات:
```dart
Future<UserCredential> signIn(...) async {
  try {
    return await _auth.signInWithCredential(credential);
  } catch (e) {
    ...
  }
}
```

---

## 🧩 5. تفادي فشل كاش Kotlin التزايدي على Windows عند تعدد أقراص التخزين

### ❌ النمط الخاطئ (Anti-pattern)
الاعتماد على البناء التزايدي التلقائي لـ Kotlin عندما يكون المشروع على قرص مستقل (مثل `E:\mafqud`) بينما مكتبات الـ Pub Cache وحساب المستخدم على قرص النظام (`C:\Users\...`)، مما يسبب انهيار المترجم مع استثناء:
`Could not close incremental caches: class-fq-name-to-source.tab`

### ✅ النمط الصحيح (Approved Pattern)
تعطيل البناء التزايدي الصريح في ملف `android/gradle.properties`:
```properties
kotlin.incremental=false
```
مع تنظيف مخلفات البناء دائماً بعد أي تعديل هيكلي في إعدادات Gradle عبر:
```bash
flutter clean && flutter pub get
```

---

## ⚙️ 6. استقرار بيئة تشغيل مترجم Kotlin وتفادي انهيار الديمونات

### ❌ النمط الخاطئ (Anti-pattern)
تخصيص مساحات ذاكرة مفرطة (`-Xmx8G -XX:MaxMetaspaceSize=4G`) مع ترك مترجم Kotlin يطلق عملية ديمون مستقلة (`KotlinCompileDaemon`) عبر مآخذ شبكية محلية (Sockets)، مما يؤدي إلى فشل الاتصال ونفاد الذاكرة وظهور الخطأ:
`Failed to connect to the daemon in 4 retries`

### ✅ النمط الصحيح (Approved Pattern)
ترشيد ذاكرة الـ JVM إلى مستويات متزنة وتفعيل تشغيل المترجم داخل عملية Gradle نفسها (`in-process`) لتفادي تشغيل عمليات ثانوية:
```properties
org.gradle.jvmargs=-Xmx4G -XX:MaxMetaspaceSize=2G -XX:ReservedCodeCacheSize=512m -XX:+HeapDumpOnOutOfMemoryError
kotlin.compiler.execution.strategy=in-process
```
مع إنهاء أي ديمونات معلقة في الذاكرة عبر:
```bash
./gradlew --stop
```

---

## 🔄 7. ترشيد استهلاك Firestore وتفادي تسريب المستمعين (Riverpod Family AutoDispose)

### ❌ النمط الخاطئ (Anti-pattern)
استخدام `StreamProvider.family` أو `FutureProvider.family` دون `.autoDispose` مع بيانات تعتمد على معرّفات شاشات مؤقتة (مثل `postId`):
```dart
final commentsStreamProvider = StreamProvider.family<List<PostComment>, String>((ref, postId) {
  // يستمر المستمع في الذاكرة للأبد حتى بعد خروج المستخدم من الشاشة!
  return repository.watchComments(postId);
});
```
هذا السلوك يؤدي إلى:
1. تسريب الذاكرة العشوائية (Memory Leak).
2. استمرار استهلاك قراءات Firestore سحابياً والفاتورة مفتوحة.

### ✅ النمط الصحيح (Approved Pattern)
استخدام `.autoDispose.family` دائماً مع المزودات المرتبطة بشاشات أو معرفات تفاعلية لإنهاء الاشتراك فور إغلاق الودجت:
```dart
final commentsStreamProvider = StreamProvider.autoDispose.family<List<PostComment>, String>((ref, postId) {
  return repository.watchComments(postId);
});
```

---

## 🌐 8. دعم الواجهات ثنائية الاتجاه (RTL / LTR) مع عناصر التموضع

### ❌ النمط الخاطئ (Anti-pattern)
استخدام `Positioned(left: ..., right: ...)` داخل شاشات تدعم لغات متعددة (العربية والإنجليزية)، مما يؤدي لعكس أماكن الأزرار والأيقونات:
```dart
Positioned(
  top: 12,
  left: 12, // يظل دائماً يساراً حتى لو كانت اللغة عربية!
  child: BackButton(),
)
```

### ✅ النمط الصحيح (Approved Pattern)
استخدام `PositionedDirectional(start: ..., end: ...)` ليتكيف التموضع تلقائياً مع اتجاه النص:
```dart
PositionedDirectional(
  top: 12,
  start: 12, // ينعكس يميناً في العربية ويساراً في الإنجليزية تلقائياً
  child: BackButton(),
)
```

---

## 🎨 9. الحاوية الحتمية لعناصر القوائم (Material Ancestor for ListTile)

### ❌ النمط الخاطئ (Anti-pattern)
وضع `ListTile` أو `SwitchListTile` داخل حاوية `Container(decoration: BoxDecoration(...))` دون وجود سطح `Material`:
```dart
Container(
  decoration: BoxDecoration(color: theme.cardTheme.color, borderRadius: BorderRadius.circular(16)),
  child: ListTile(...),
)
```
يؤدي لظهور تحذير الإطار:
`ListTile background color or ink splashes may be invisible.`

### ✅ النمط الصحيح (Approved Pattern)
استخدام عنصر `Material` كحاوية بطاقة أو كأصل مباشر لتمكين الـ Ink Splash ورسم الخلفية بالشكل الصحيح:
```dart
Material(
  color: theme.cardTheme.color ?? theme.colorScheme.surface,
  borderRadius: BorderRadius.circular(22),
  clipBehavior: Clip.antiAlias,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(22),
    side: BorderSide(color: theme.dividerColor),
  ),
  child: Column(children: [ListTile(...)]),
)
```

---

## 📱 10. إعلان حزم التحويل والروابط الخارجية على أندرويد 11+ (Package Visibility)

### ❌ النمط الخاطئ (Anti-pattern)
استدعاء `canLaunchUrl(Uri.parse('https://...'))` أو `tel:` أو `geo:` دون إعلان المخطط في `AndroidManifest.xml`، مما يتسبب في إرجاع `false` دائماً وطباعة:
`component name for ... is null`

### ✅ النمط الصحيح (Approved Pattern)
1. التصريح الإلزامي في وسم `<queries>` داخل `AndroidManifest.xml` للمخططات المستخدمة (`https`, `http`, `geo`, `tel`, `mailto`).
2. استخدام كتل `try/catch` مصحوبة بـ direct launch لتقديم تغذية راجعة واضحة للمستخدم في حال عدم توفر تطبيق مناسب على الجهاز.

---

## ⚡ 11. تفادي الفهارس المركبة المعقدة (In-Memory Sorting for Firestore Matching)

### ❌ النمط الخاطئ (Anti-pattern)
إلزام قاعدة البيانات بعمل فرز `orderBy` لحقل زمني مختلف مع عامل تصفية `arrayContainsAny` لعدد غير محدود من الكلمات، مما يرمي خطأ `FAILED_PRECONDITION: The query requires an index` ويعطل الميزة:
```dart
_posts.where('searchKeywords', arrayContainsAny: keywords).orderBy('createdAt', descending: true).get();
```

### ✅ النمط الصحيح (Approved Pattern)
1. قصر الكلمات على الحد الأقصى الآمن (`keywords.take(10)`).
2. جلب أحدث السجلات المتطابقة وفرزها ترتيباً زمنياً داخل الذاكرة (In-memory sorting) لتعمل الميزة فورياً دون انتظار بناء الفهارس.

---

## 🦸 12. تجنب تعارض وسوم الـ Hero في هياكل الـ IndexedStack

### ❌ النمط الخاطئ (Anti-pattern)
استخدام وسم `Hero(tag: 'post-image-${post.id}')` بدون بادئة مميزة داخل بطاقات قابلة للعرض في أكثر من تبويب في نفس الوقت (مثل خلاصة الأخبار وتبويب المحفوظات وتبويب بلاغاتي المحفوظة داخل `IndexedStack`)، مما يؤدي إلى انهيار التطبيق مع استثناء:
`There are multiple heroes that share the same tag within a subtree.`

### ✅ النمط الصحيح (Approved Pattern)
تزويد الودجت ببادئة فريدة `heroTagPrefix` وتمرير الوسم الفعلي إلى شاشة التفاصيل:
```dart
PostCard(post: post, heroTagPrefix: 'feed')
PostCard(post: post, heroTagPrefix: 'profile-my')
PostCard(post: post, heroTagPrefix: 'community-${community.id}')
```
وفي شاشة التفاصيل، لا يتم تفعيل `Hero` إلا إذا تم تمرير وسم صريح `heroTag != null`.

---

## 🔐 13. حصر صلاحيات الإشراف على المجتمع الحالي فقط (Per-Community Scoping)

### ❌ النمط الخاطئ (Anti-pattern)
الاعتماد على رتبة عامة أو فحص العضوية دون التحقق من المجتمع المستهدف، مما يفتح ثغرة تتيح لأدمن مجتمع معين تعديل أو حذف قواعد مجتمع آخر.

### ✅ النمط الصحيح (Approved Pattern)
1. في Firestore Rules: حصر التعديل على وثيقة المجتمع المستهدف حصراً:
```rules
(resource.data.creatorUid == request.auth.uid || request.auth.uid in resource.data.adminUids)
```
2. في Dart Controllers: جلب وثيقة المجتمع المستهدف `watchById(communityId).first` والتحقق الصريح من `community.isAdmin(uid)` قبل إرسال أي تحديث للبيانات.

---

## 👁️ 14. التباين البصري للشارات والأزرار الطافية فوق الوسائط (Media Overlays Contrast)

### ❌ النمط الخاطئ (Anti-pattern)
استخدام توكن نص يعتمد على لون خلفية الفاتح `t.brandOnPrimary` (`#201206`) كلون افتراضي للأيقونات أو النصوص الطافية فوق خلفيات معتمة/سوداء (`t.scrim` أو صور داكنة):
```dart
Container(
  decoration: BoxDecoration(color: t.scrim),
  child: Icon(icon, color: t.brandOnPrimary), // غير مرئي في الوضع الداكن!
)
```
أو إعطاء البلاغات النصية التي لا تحتوي على صور نفس الارتفاع الضخم للبلاغات المصورة (240-260px)، مما يملأ الشاشة بفراغ مصمت غير مفيد ويدفع المحتوى الهام خارج الإطار.

### ✅ النمط الصحيح (Approved Pattern)
1. استخدام لون عالي التباين وثابت للشارات الطافية فوق الصور والـ Scrim (`Colors.white` أو `t.textPrimary`) مع حواف زجاجية خفيفة:
```dart
Container(
  padding: const EdgeInsets.all(8),
  decoration: BoxDecoration(
    color: t.scrim.withValues(alpha: 0.75),
    shape: BoxShape.circle,
    border: Border.all(color: Colors.white.withValues(alpha: 0.18), width: 0.8),
  ),
  child: Icon(icon, color: color ?? Colors.white, size: 18),
)
```
2. تقليص ارتفاع الحاوية البديلة (Placeholder) إلى النصف تقريباً (105-180px) مع تدرج لوني ناعم وأيقونة مصممة بداخل دائرة، مما يمنح الشاشة مظهراً خفيفاً ويُبقي أزرار التفاعل والمحتوى ظاهراً للمستخدم فور فتح الشاشة.

---

## 🔗 15. قواعد قراءة البلاغات العامة ومعالجة الروابط العميقة (Deep Links & Public Web Fallback)

### ❌ النمط الخاطئ (Anti-pattern)
1. إلزام التحقق من تسجيل الدخول `signedIn()` في قواعد Firestore حتى للمحتوى العام المتاح للجميع:
```rules
allow read: if signedIn() && (resource.data.audience == 'public');
```
يؤدي ذلك إلى فشل حتمي عند فتح التطبيق من رابط خارجي (Cold Start) لأن تهيئة `FirebaseAuth` واسترجاع التوكن تتم بشكل غير متزامن بعد بناء المسارات الأولى للواجهة، مما يرمي `PERMISSION_DENIED` ويعرض رسالة خطأ للمستخدم.
2. مشاركة روابط نطاقات غير مربوطة بموقع فعلي أو الاكتفاء بالروابط الداخلية للتطبيق دون توفير صفحة هبوط ويب للمستخدمين الذين لم يثبتوا التطبيق بعد.

### ✅ النمط الصحيح (Approved Pattern)
1. فصل قراءة البلاغات العامة عن شرط تسجيل الدخول تماماً:
```rules
match /posts/{postId} {
  allow read: if resource.data.audience == 'public' || (signedIn() && (...));
}
```
2. التقاط الروابط العميقة في فلاتر على مسارين متكاملين:
   - مسار البداية الباردة (Cold Start): عبر `onGenerateRoute`.
   - مسار التشغيل في الخلفية (Warm Start): عبر `WidgetsBindingObserver.didPushRoute` و `didPushRouteInformation`.
3. توفير صفحة ويب ديناميكية على Firebase Hosting (`public/post.html`) تقرأ مباشرة من Firestore REST API وتعرض زري: "فتح في التطبيق" (عبر Android Intent ومخطط التطبيق المخصص) و "تحميل التطبيق" كبديل سلس لأي زائر.
