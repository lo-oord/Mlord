# Mlord

تطبيق قراءة مانجا بـ Flutter: تصفح المصادر، قراءة الفصول، مكتبة محلية مع مزامنة اختيارية، تنزيلات للقراءة دون اتصال، إشعارات للفصول الجديدة، وإعدادات قراءة وعرض.

## المتطلبات

- Flutter 3.50.3 (Dart 3.14.3) — مثبت في الـ workflow.
- Java 17+ (الـ workflow يستخدم Java 21).
- Android SDK 24+ للتشغيل؛ البناء يتم في GitHub Actions.

## التشغيل والبناء

لا يلزم بناء محلي. يكفي الدفع إلى `main` ليعمل workflow البناء:

1. `flutter pub get`
2. `flutter analyze` (صفر تحذيرات)
3. اختبارات المنطق النقي (لا تمنع بناء الـ APK)
4. `flutter build apk --release --split-per-abi`
5. التحقق من شهادة التوقيع الثابتة ورفع ملفات APK كـ Artifacts.

للتشغيل محليًا أثناء التطوير: `flutter pub get` ثم `flutter run`، مع وضع `google-services.json` و`android/key.properties` محليًا (كلاهما غير متتبع).

## هيكل المشروع

```
lib/
  app.dart              جذر التطبيق والثيم واللغة والتنقل والتغطيات
  main.dart             التهيئة المبكرة ثم تأجيل الخدمات الثقيلة
  core/
    constants/          أحجام وثوابت مشتركة
    diagnostics/        سجل تشخيصي حلقي وقياس زمن البدء
    domain/             نماذج مشتركة (Manga, SourceRef, ...)
    firebase/           إعداد Firebase
    l10n/               نصوص ar/en
    router/             مسارات go_router
    services/           خدمات مشتركة (الاتصال الذكي)
    storage/            تفضيلات وكاش الصور
    theme/              ألوان وأنماط وثيمات (داكن/أسود/فاتح)
    tokens/             توكنات التصميم (مسافات، حواف، مدد، ...)
    utils/              تنسيق أرقام وتواريخ ومشاركة
    widgets/            مكونات مشتركة (بطاقات، حالات، نوافذ، Toast)
  features/<feature>/
    application/        مزودات Riverpod والمنطق
    data/               التخزين والمصادر والتنفيذ
    domain/             النماذج والواجهات
    presentation/       الشاشات والويدجتات
```

الميزات مستقلة عن بعضها، وما تشترك به يوضع في `core`. التفاصيل في [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## إضافة مصدر جديد

المصادر تُسجَّل في `SourceRegistry` وتُنفّذ واجهة `MangaSource` فقط:

1. أنشئ ملف `<id>_source.dart` في `lib/features/sources/data/` ينفّذ `MangaSource`
   (`fetchLatestManga`, `search`, `fetchMeta`, `fetchDetails`, `getChapters`, `getPages`)
   ويستخدم `SourceHttp` للمهلات وإعادة المحاولة وحد الطلبات، ويعلن `SourceInfo` و`SourceCapabilities`.
2. أضف شعار المصدر في `assets/sources/<id>.png`.
3. أضف سطر تسجيل واحد في `SourceRegistry.registerDefaults`.
4. أضف اختبار تحقق في `test/sources/<id>_smoke_test.dart` يستخدم `SmokeRun` و`verifyImage`، وشغّله في مهمة مستقلة لا تمنع بناء التطبيق.

الشاشات لا تحتاج أي تعديل. كل عمل يُعرَّف بـ`sourceId|mangaId` وتحمل كل البيانات المحفوظة معرّف مصدرها. شروط إشعارات الفصول الجديدة: معرّفات فصول ثابتة، رقم الفصل وتاريخ النشر عند توفرهما، وفصول مرتبة.

## الأسرار المطلوبة في GitHub

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

`android/app/google-services.json` ليس سرًّا ويُشحن مع المستودع. لا ترفع `key.properties` ولا ملفات `*.jks`.
