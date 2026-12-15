# Mlord

تطبيق قراءة مانجا مبني بـ Flutter.

## التشغيل

```bash
flutter pub get
flutter run
```

## البناء

```bash
flutter build apk --release
```

يبني GitHub Actions ملف APK تلقائيًا عند كل دفع إلى `main` ويرفعه كـ Artifact باسم `Mlord-release.apk`.

## الهيكل

Feature-first Clean Architecture: `lib/core` للثيم والثوابت والتنقل والمكونات المشتركة، و`lib/features` لكل شاشة.

- الحزمة: `com.mlord.app`
- Flutter 3.50.3 / Dart 3.14.3، Material 3، الوضع الداكن افتراضيًا.

## إضافة مصدر جديد

المصادر تُسجَّل في `SourceRegistry` وتُنفّذ واجهة `MangaSource` فقط:

1. أنشئ ملفًا واحدًا في `lib/features/sources/data/` ينفّذ `MangaSource`
   (الدوال: `fetchLatestManga`, `search`, `fetchMeta`, `fetchDetails`,
   `getChapters`, `getPages`) ويضع `SourceInfo` و`SourceCapabilities`.
2. أضف سطر تسجيل واحد في `SourceRegistry.registerDefaults`.

لا تحتاج أي شاشة أو Repository إلى تعديل. كل عمل يُعرَّف بـ`sourceId|mangaId`،
وكل البيانات المحفوظة تحمل معرّف مصدرها، لذلك يبقى التصفح لمصدر واحد نشط
بينما تعمل المكتبة والتنزيلات والقارئ لأي مصدر مسجّل حتى لو كان معطّلًا.

### شرط إشعارات الفصول الجديدة

أي مصدر جديد يعمل تلقائيًا مع إشعارات الفصول الجديدة بشرط أن يطبّق
`getChapters` و`fetchChapters` صحيحًا:

- يرجع الفصول بمعرّفات ثابتة لا تتغير بين الطلبات (الرقم هو المعرّف هنا).
- يرجع رقم الفصل وتاريخ النشر عند توفرهما.
- يرجع الفصول مرتبة، والفصول الجديدة برقم أعلى من أعلى رقم معروف أو بتاريخ نشر حديث.

منطق الإشعارات يمر عبر واجهة `MangaSource` فقط ولا يعتمد على مصدر بعينه،
ويقرأ من مصدر العمل الأصلي حتى لو كان معطّلًا للتصفح.

### قائمة تحقق عملية لإضافة مصدر

- [ ] ملف `<id>_source.dart` ينفّذ `MangaSource`، ويستخدم `SourceHttp` من `source_net.dart`
      للمهلات وإعادة المحاولة وحد الطلبات المتزامنة (3 لكل مصدر)، والتحليل دفاعي بلا استثناءات.
- [ ] `getLatest` يرجع صفحة أحدث من التالية بترتيب المصدر نفسه، و`search` يطبق الفلاتر
      التي يعلنها `SourceCapabilities` فقط.
- [ ] الشعار المحلي في `assets/sources/<id>.png` (المجلد مضاف إلى `pubspec.yaml`)،
      و`SourceInfo` مضاف إلى `AppSources.all`، وسطر تسجيل في `SourceRegistry.registerDefaults`.
- [ ] `imageHeaders` تحتوي الترويسات التي تحتاجها الصور والتنزيل والإشعارات.
- [ ] اختبار تحقق في `test/sources/<id>_smoke_test.dart` يختبر على الشبكة الحقيقية:
      `getLatest` لصفحتين، `search`، `fetchDetails`، `getChapters` لعمل فوق 20 فصلًا،
      `getPages`، ثم طلب أول صورة بالترويسات والتأكد من 200 و`Content-Type` صورة.
      استخدم `SmokeRun` و`verifyImage` من `test/sources/smoke_support.dart`.
- [ ] اختبارات التحقق تعمل في مهمة مستقلة في GitHub Actions ولا تمنع بناء التطبيق.
- [ ] `flutter analyze` بلا تحذيرات، واختبار التحقق ناجح.

كل الكاش مستقل لكل مصدر لأن مفاتيحه تضم `sourceId` (التفاصيل والميتا والصفحات).
