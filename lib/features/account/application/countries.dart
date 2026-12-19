/// Lightweight local country list with flags and Arabic/English names.
/// Codes are ISO 3166-1 alpha-2.
class CountryInfo {
  const CountryInfo({
    required this.code,
    required this.nameAr,
    required this.nameEn,
    required this.flag,
  });

  final String code;
  final String nameAr;
  final String nameEn;
  final String flag;

  String nameFor(String languageCode) =>
      languageCode == 'ar' ? nameAr : nameEn;
}

const List<CountryInfo> countries = <CountryInfo>[
  CountryInfo(code: 'SA', nameAr: 'السعودية', nameEn: 'Saudi Arabia', flag: '🇸🇦'),
  CountryInfo(code: 'EG', nameAr: 'مصر', nameEn: 'Egypt', flag: '🇪🇬'),
  CountryInfo(code: 'AE', nameAr: 'الإمارات', nameEn: 'United Arab Emirates', flag: '🇦🇪'),
  CountryInfo(code: 'KW', nameAr: 'الكويت', nameEn: 'Kuwait', flag: '🇰🇼'),
  CountryInfo(code: 'QA', nameAr: 'قطر', nameEn: 'Qatar', flag: '🇶🇦'),
  CountryInfo(code: 'BH', nameAr: 'البحرين', nameEn: 'Bahrain', flag: '🇧🇭'),
  CountryInfo(code: 'OM', nameAr: 'عُمان', nameEn: 'Oman', flag: '🇴🇲'),
  CountryInfo(code: 'JO', nameAr: 'الأردن', nameEn: 'Jordan', flag: '🇯🇴'),
  CountryInfo(code: 'IQ', nameAr: 'العراق', nameEn: 'Iraq', flag: '🇮🇶'),
  CountryInfo(code: 'SY', nameAr: 'سوريا', nameEn: 'Syria', flag: '🇸🇾'),
  CountryInfo(code: 'YE', nameAr: 'اليمن', nameEn: 'Yemen', flag: '🇾🇪'),
  CountryInfo(code: 'PS', nameAr: 'فلسطين', nameEn: 'Palestine', flag: '🇵🇸'),
  CountryInfo(code: 'LB', nameAr: 'لبنان', nameEn: 'Lebanon', flag: '🇱🇧'),
  CountryInfo(code: 'MA', nameAr: 'المغرب', nameEn: 'Morocco', flag: '🇲🇦'),
  CountryInfo(code: 'DZ', nameAr: 'الجزائر', nameEn: 'Algeria', flag: '🇩🇿'),
  CountryInfo(code: 'TN', nameAr: 'تونس', nameEn: 'Tunisia', flag: '🇹🇳'),
  CountryInfo(code: 'LY', nameAr: 'ليبيا', nameEn: 'Libya', flag: '🇱🇾'),
  CountryInfo(code: 'SD', nameAr: 'السودان', nameEn: 'Sudan', flag: '🇸🇩'),
  CountryInfo(code: 'SO', nameAr: 'الصومال', nameEn: 'Somalia', flag: '🇸🇴'),
  CountryInfo(code: 'MR', nameAr: 'موريتانيا', nameEn: 'Mauritania', flag: '🇲🇷'),
  CountryInfo(code: 'KM', nameAr: 'جزر القمر', nameEn: 'Comoros', flag: '🇰🇲'),
  CountryInfo(code: 'DJ', nameAr: 'جيبوتي', nameEn: 'Djibouti', flag: '🇩🇯'),
  CountryInfo(code: 'US', nameAr: 'الولايات المتحدة', nameEn: 'United States', flag: '🇺🇸'),
  CountryInfo(code: 'GB', nameAr: 'المملكة المتحدة', nameEn: 'United Kingdom', flag: '🇬🇧'),
  CountryInfo(code: 'CA', nameAr: 'كندا', nameEn: 'Canada', flag: '🇨🇦'),
  CountryInfo(code: 'AU', nameAr: 'أستراليا', nameEn: 'Australia', flag: '🇦🇺'),
  CountryInfo(code: 'DE', nameAr: 'ألمانيا', nameEn: 'Germany', flag: '🇩🇪'),
  CountryInfo(code: 'FR', nameAr: 'فرنسا', nameEn: 'France', flag: '🇫🇷'),
  CountryInfo(code: 'ES', nameAr: 'إسبانيا', nameEn: 'Spain', flag: '🇪🇸'),
  CountryInfo(code: 'IT', nameAr: 'إيطاليا', nameEn: 'Italy', flag: '🇮🇹'),
  CountryInfo(code: 'NL', nameAr: 'هولندا', nameEn: 'Netherlands', flag: '🇳🇱'),
  CountryInfo(code: 'BE', nameAr: 'بلجيكا', nameEn: 'Belgium', flag: '🇧🇪'),
  CountryInfo(code: 'SE', nameAr: 'السويد', nameEn: 'Sweden', flag: '🇸🇪'),
  CountryInfo(code: 'NO', nameAr: 'النرويج', nameEn: 'Norway', flag: '🇳🇴'),
  CountryInfo(code: 'TR', nameAr: 'تركيا', nameEn: 'Turkey', flag: '🇹🇷'),
  CountryInfo(code: 'IR', nameAr: 'إيران', nameEn: 'Iran', flag: '🇮🇷'),
  CountryInfo(code: 'PK', nameAr: 'باكستان', nameEn: 'Pakistan', flag: '🇵🇰'),
  CountryInfo(code: 'IN', nameAr: 'الهند', nameEn: 'India', flag: '🇮🇳'),
  CountryInfo(code: 'ID', nameAr: 'إندونيسيا', nameEn: 'Indonesia', flag: '🇮🇩'),
  CountryInfo(code: 'MY', nameAr: 'ماليزيا', nameEn: 'Malaysia', flag: '🇲🇾'),
  CountryInfo(code: 'PH', nameAr: 'الفلبين', nameEn: 'Philippines', flag: '🇵🇭'),
  CountryInfo(code: 'JP', nameAr: 'اليابان', nameEn: 'Japan', flag: '🇯🇵'),
  CountryInfo(code: 'KR', nameAr: 'كوريا الجنوبية', nameEn: 'South Korea', flag: '🇰🇷'),
  CountryInfo(code: 'CN', nameAr: 'الصين', nameEn: 'China', flag: '🇨🇳'),
  CountryInfo(code: 'RU', nameAr: 'روسيا', nameEn: 'Russia', flag: '🇷🇺'),
  CountryInfo(code: 'BR', nameAr: 'البرازيل', nameEn: 'Brazil', flag: '🇧🇷'),
  CountryInfo(code: 'MX', nameAr: 'المكسيك', nameEn: 'Mexico', flag: '🇲🇽'),
  CountryInfo(code: 'AR', nameAr: 'الأرجنتين', nameEn: 'Argentina', flag: '🇦🇷'),
  CountryInfo(code: 'ZA', nameAr: 'جنوب أفريقيا', nameEn: 'South Africa', flag: '🇿🇦'),
  CountryInfo(code: 'NG', nameAr: 'نيجيريا', nameEn: 'Nigeria', flag: '🇳🇬'),
  CountryInfo(code: 'KE', nameAr: 'كينيا', nameEn: 'Kenya', flag: '🇰🇪'),
  CountryInfo(code: 'ETH', nameAr: 'إثيوبيا', nameEn: 'Ethiopia', flag: '🇪🇹'),
  CountryInfo(code: 'XX', nameAr: 'أخرى', nameEn: 'Other', flag: '🌍'),
];

const List<String> popularCountryCodes = <String>[
  'SA',
  'EG',
  'AE',
  'KW',
  'QA',
  'BH',
  'OM',
  'JO',
  'IQ',
  'MA',
  'US',
  'GB',
];

CountryInfo? countryByCode(String? code) {
  if (code == null || code.isEmpty) return null;
  final String upper = code.toUpperCase();
  for (final CountryInfo country in countries) {
    if (country.code == upper) return country;
  }
  return null;
}

List<CountryInfo> searchCountries(String query, {required String languageCode}) {
  final String text = query.trim().toLowerCase();
  if (text.isEmpty) return countries;
  return <CountryInfo>[
    for (final CountryInfo country in countries)
      if (country.nameEn.toLowerCase().contains(text) ||
          country.nameAr.contains(text) ||
          country.code.toLowerCase() == text)
        country,
  ];
}
