/// Extra metadata for the mock catalogue, keyed by manga id.
class MangaDetailsExtra {
  const MangaDetailsExtra({
    required this.alternativeTitle,
    required this.author,
    required this.artist,
    required this.publisher,
  });

  final String alternativeTitle;
  final String author;
  final String artist;
  final String publisher;

  static const Map<String, MangaDetailsExtra> byId = <String, MangaDetailsExtra>{
    'zi-jin': MangaDetailsExtra(
      alternativeTitle: 'Zi Jin: Yu Miao Fang',
      author: 'Lin Wei',
      artist: 'Chen Yu',
      publisher: 'Cat Studio',
    ),
    'da-wang': MangaDetailsExtra(
      alternativeTitle: 'Da Wang Rao Ming',
      author: 'Wang Jian',
      artist: 'Liu Fang',
      publisher: 'Sky Comics',
    ),
    'shadow-blade': MangaDetailsExtra(
      alternativeTitle: 'Shadow Blade',
      author: 'Hassan Al-Amin',
      artist: 'Nora Saleh',
      publisher: 'Night Ink',
    ),
    'moonlit-garden': MangaDetailsExtra(
      alternativeTitle: 'Moonlit Garden',
      author: 'Sara Kim',
      artist: 'Sara Kim',
      publisher: 'Hana Press',
    ),
    'iron-spirit': MangaDetailsExtra(
      alternativeTitle: 'Iron Spirit',
      author: 'Tariq Nabil',
      artist: 'Mona Adel',
      publisher: 'Steel Panel',
    ),
    'golden-dynasty': MangaDetailsExtra(
      alternativeTitle: 'Golden Dynasty',
      author: 'Zhou Lan',
      artist: 'Zhou Lan',
      publisher: 'Imperial Ink',
    ),
    'spirit-alchemist': MangaDetailsExtra(
      alternativeTitle: 'Spirit Alchemist',
      author: 'Ahmed Faris',
      artist: 'Layla Hassan',
      publisher: 'Mist Lab',
    ),
    'silent-city': MangaDetailsExtra(
      alternativeTitle: 'Silent City',
      author: 'Omar Zaid',
      artist: 'Hala Youssef',
      publisher: 'Grey Line',
    ),
    'sea-of-stars': MangaDetailsExtra(
      alternativeTitle: 'Sea of Stars',
      author: 'Yuki Mori',
      artist: 'Yuki Mori',
      publisher: 'Blue Wave',
    ),
    'red-lantern': MangaDetailsExtra(
      alternativeTitle: 'Red Lantern',
      author: 'Fatima Noor',
      artist: 'Ali Kareem',
      publisher: 'Red House',
    ),
    'storm-rider': MangaDetailsExtra(
      alternativeTitle: 'Storm Rider',
      author: 'Khalid Moussa',
      artist: 'Dina Sabri',
      publisher: 'Wind Comics',
    ),
    'paper-dreams': MangaDetailsExtra(
      alternativeTitle: 'Paper Dreams',
      author: 'Mariam Adel',
      artist: 'Mariam Adel',
      publisher: 'Quiet Studio',
    ),
  };

  static MangaDetailsExtra fallback(String id) => MangaDetailsExtra(
        alternativeTitle: id,
        author: 'Mlord Studio',
        artist: 'Mlord Studio',
        publisher: 'Mlord',
      );
}
