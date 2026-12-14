import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_status.dart';

/// Placeholder catalogue used until the real API is available.
abstract final class MockMangaData {
  static const int _chapterBase = 30;

  static List<Manga> get items {
    final DateTime now = DateTime.now();
    return <Manga>[
      _build(now, 0, 'zi-jin', 'Zi Jin: Yu Miao Fang', <String>['أكشن', 'مغامرات', 'تاريخي'], 2023, 9.1, MangaStatus.ongoing, 13, 3, 'قطط محاربة تحمي مملكتها في حكاية تاريخية مليئة بالمعارك.'),
      _build(now, 1, 'da-wang', 'Da Wang Rao Ming', <String>['أكشن', 'كوميدي', 'خيال'], 2020, 8.7, MangaStatus.ongoing, 214, 9, 'بطل كسول يكتشف قوة خارقة تغيّر حياته بالكامل.'),
      _build(now, 2, 'shadow-blade', 'Shadow Blade', <String>['أكشن', 'دراما', 'نفسي'], 2018, 8.2, MangaStatus.completed, 147, 26, 'سيّاف يبحث عن الحقيقة خلف سقوط مدينته القديمة.'),
      _build(now, 3, 'moonlit-garden', 'Moonlit Garden', <String>['رومانسي', 'خيال', 'شوجو'], 2022, 8.9, MangaStatus.ongoing, 28, 48, 'حديقة تحت ضوء القمر تجمع بين فتاة وروح غامضة.'),
      _build(now, 4, 'iron-spirit', 'Iron Spirit', <String>['أكشن', 'ميكا', 'خيال علمي'], 2019, 7.6, MangaStatus.hiatus, 96, 72, 'طيّار شاب يقود آلة قديمة في حرب لا تنتهي.'),
      _build(now, 5, 'golden-dynasty', 'Golden Dynasty', <String>['تاريخي', 'دراما', 'سياسة'], 2021, 9.4, MangaStatus.ongoing, 61, 20, 'صراع على العرش بين إخوة لا يعرفون الرحمة.'),
      _build(now, 6, 'spirit-alchemist', 'Spirit Alchemist', <String>['خيال', 'مغامرات', 'تطوير'], 2017, 8.4, MangaStatus.completed, 152, 120, 'كيميائي يبحث عن وصفة تعيد الحياة إلى عالم ميت.'),
      _build(now, 7, 'silent-city', 'Silent City', <String>['غموض', 'إثارة', 'خيال علمي'], 2024, 8.0, MangaStatus.ongoing, 34, 168, 'مدينة صامتة لا يخرج منها أحد، ومحققة تحاول الفرار.'),
      _build(now, 8, 'sea-of-stars', 'Sea of Stars', <String>['مغامرات', 'فانتازيا', 'عائلي'], 2023, 8.6, MangaStatus.ongoing, 19, 288, 'رحلة بحرية بين الجزر العائمة والنجوم البعيدة.'),
      _build(now, 9, 'red-lantern', 'Red Lantern', <String>['رعب', 'غموض', 'تاريخي'], 2020, 7.9, MangaStatus.hiatus, 8, 16, 'فانوس أحمر يظهر كل ليلة في قرية تخفي سرًا قديمًا.'),
      _build(now, 10, 'storm-rider', 'Storm Rider', <String>['أكشن', 'مغامرات', 'رياضة'], 2016, 8.3, MangaStatus.completed, 73, 504, 'فارس أمواج يطارد عاصفة لم يهزمها أحد قبله.'),
      _build(now, 11, 'paper-dreams', 'Paper Dreams', <String>['دراما', 'شريحة من الحياة', 'رومانسي'], 2025, 8.8, MangaStatus.ongoing, 41, 960, 'رسّام يبحث عن فكرة واحدة تكفي لبدء قصته.'),
      _build(now, 12, 'crimson-oath', 'Crimson Oath', <String>['أكشن', 'دراما', 'فانتازيا'], 2022, 8.5, MangaStatus.ongoing, 58, 30, 'فارس يقسم oath انتقام ثم يجد نفسه حاميًا لمن قتلهم.'),
      _build(now, 13, 'northern-lights', 'Northern Lights', <String>['رومانسي', 'دراما', 'خيال'], 2021, 7.8, MangaStatus.completed, 88, 360, 'اثنان يلتقيان كل شتاء تحت سماء الشمال.'),
      _build(now, 14, 'blade-of-dawn', 'Blade of Dawn', <String>['أكشن', 'مغامرات', 'شونين'], 2024, 9.0, MangaStatus.ongoing, 26, 5, 'فتى يحمل سيفًا يشتعل عند الفجر فقط.'),
      _build(now, 15, 'arcane-academy', 'Arcane Academy', <String>['خيال', 'مدرسة', 'كوميدي'], 2023, 8.1, MangaStatus.ongoing, 72, 40, 'أكاديمية سحرية تقبل طالبًا بلا موهبة واحدة.'),
      _build(now, 16, 'deep-blue', 'Deep Blue', <String>['غموض', 'خيال علمي', 'نفسي'], 2019, 8.9, MangaStatus.completed, 64, 720, 'محطة بحرية عميقة تختفي عن الخرائط كل عشر سنوات.'),
      _build(now, 17, 'lantern-street', 'Lantern Street', <String>['شريحة من الحياة', 'دراما', 'عائلي'], 2025, 8.3, MangaStatus.ongoing, 22, 60, 'حي صغير يجمع قصص جيرانه في ليلة واحدة.'),
      _build(now, 18, 'titan-garden', 'Titan Garden', <String>['فانتازيا', 'مغامرات', 'أكشن'], 2018, 7.7, MangaStatus.hiatus, 103, 216, 'بستان تنمو فيه كائنات بحجم الجبال.'),
      _build(now, 19, 'echoes', 'Echoes', <String>['رعب', 'نفسي', 'غموض'], 2022, 8.0, MangaStatus.ongoing, 39, 90, 'صوت يردد كلمات لم يقلها أحد بعد.'),
      _build(now, 20, 'steel-heart', 'Steel Heart', <String>['خيال علمي', 'أكشن', 'ميكا'], 2020, 8.6, MangaStatus.completed, 121, 480, 'قلب معدني يقرر أن يشعر لأول مرة.'),
      _build(now, 21, 'desert-song', 'Desert Song', <String>['تاريخي', 'دراما', 'مغامرات'], 2023, 7.5, MangaStatus.ongoing, 44, 36, 'قافلة تعبر صحراء تختفي فيها النجوم.'),
      _build(now, 22, 'witch-hour', 'Witch Hour', <String>['خيال', 'رومانسي', 'غموض'], 2021, 8.4, MangaStatus.completed, 57, 600, 'ساعة واحدة كل ليلة يتحول فيها العالم.'),
      _build(now, 23, 'sakura-road', 'Sakura Road', <String>['رومانسي', 'شوجو', 'دراما'], 2024, 8.2, MangaStatus.ongoing, 31, 12, 'طريق مليء بأشجار الكرز يجمع طالبين كل صباح.'),
      _build(now, 24, 'void-runner', 'Void Runner', <String>['خيال علمي', 'أكشن', 'مغامرات'], 2019, 7.9, MangaStatus.hiatus, 85, 300, 'عدّاء يعبر الفراغ بين الكواكب.'),
      _build(now, 25, 'golden-bell', 'Golden Bell', <String>['عائلي', 'خيال', 'شريحة من الحياة'], 2022, 8.7, MangaStatus.ongoing, 48, 24, 'جرس ذهبي يعلن بداية موسم جديد كل عام.'),
      _build(now, 26, 'ink-and-iron', 'Ink and Iron', <String>['دراما', 'تاريخي', 'أكشن'], 2017, 8.1, MangaStatus.completed, 99, 840, 'خطّاط يصنع سلاحًا من الحبر.'),
      _build(now, 27, 'star-chaser', 'Star Chaser', <String>['مغامرات', 'خيال', 'رومانسي'], 2025, 9.2, MangaStatus.ongoing, 12, 1, 'فتاة تطارد نجمة تهرب منها كل ليلة.'),
    ];
  }

  static Manga _build(
    DateTime now,
    int index,
    String id,
    String title,
    List<String> genres,
    int year,
    double rating,
    MangaStatus status,
    int chapter,
    int hoursAgo,
    String description,
  ) {
    return Manga(
      id: id,
      title: title,
      coverUrl: 'https://picsum.photos/seed/mlord-$id/400/600',
      genres: genres,
      latestChapter: chapter < 20 ? _chapterBase + index : chapter,
      updatedAt: now.subtract(Duration(hours: hoursAgo)),
      isNew: hoursAgo < 24,
      description: description,
      releaseYear: year,
      rating: rating,
      status: status,
    );
  }
}
