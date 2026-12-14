import '../domain/manga_details.dart';

/// Extra metadata for the mock catalogue, keyed by manga id.
class MangaDetailsExtra {
  const MangaDetailsExtra({
    required this.alternativeTitle,
    required this.author,
    required this.artist,
    required this.publisher,
    required this.status,
    required this.releaseYear,
    required this.rating,
  });

  final String alternativeTitle;
  final String author;
  final String artist;
  final String publisher;
  final MangaStatus status;
  final int releaseYear;
  final double rating;

  static const Map<String, MangaDetailsExtra> byId = <String, MangaDetailsExtra>{
    'zi-jin': MangaDetailsExtra(
      alternativeTitle: 'Zi Jin: Yu Miao Fang',
      author: 'Lin Wei',
      artist: 'Chen Yu',
      publisher: 'Cat Studio',
      status: MangaStatus.ongoing,
      releaseYear: 2023,
      rating: 9.1,
    ),
    'da-wang': MangaDetailsExtra(
      alternativeTitle: 'Da Wang Rao Ming',
      author: 'Wang Jian',
      artist: 'Liu Fang',
      publisher: 'Sky Comics',
      status: MangaStatus.ongoing,
      releaseYear: 2020,
      rating: 8.7,
    ),
    'shadow-blade': MangaDetailsExtra(
      alternativeTitle: 'Shadow Blade',
      author: 'Hassan Al-Amin',
      artist: 'Nora Saleh',
      publisher: 'Night Ink',
      status: MangaStatus.completed,
      releaseYear: 2018,
      rating: 8.2,
    ),
    'moonlit-garden': MangaDetailsExtra(
      alternativeTitle: 'Moonlit Garden',
      author: 'Sara Kim',
      artist: 'Sara Kim',
      publisher: 'Hana Press',
      status: MangaStatus.ongoing,
      releaseYear: 2022,
      rating: 8.9,
    ),
    'iron-spirit': MangaDetailsExtra(
      alternativeTitle: 'Iron Spirit',
      author: 'Tariq Nabil',
      artist: 'Mona Adel',
      publisher: 'Steel Panel',
      status: MangaStatus.hiatus,
      releaseYear: 2019,
      rating: 7.6,
    ),
    'golden-dynasty': MangaDetailsExtra(
      alternativeTitle: 'Golden Dynasty',
      author: 'Zhou Lan',
      artist: 'Zhou Lan',
      publisher: 'Imperial Ink',
      status: MangaStatus.ongoing,
      releaseYear: 2021,
      rating: 9.4,
    ),
    'spirit-alchemist': MangaDetailsExtra(
      alternativeTitle: 'Spirit Alchemist',
      author: 'Ahmed Faris',
      artist: 'Layla Hassan',
      publisher: 'Mist Lab',
      status: MangaStatus.completed,
      releaseYear: 2017,
      rating: 8.4,
    ),
    'silent-city': MangaDetailsExtra(
      alternativeTitle: 'Silent City',
      author: 'Omar Zaid',
      artist: 'Hala Youssef',
      publisher: 'Grey Line',
      status: MangaStatus.ongoing,
      releaseYear: 2024,
      rating: 8.0,
    ),
    'sea-of-stars': MangaDetailsExtra(
      alternativeTitle: 'Sea of Stars',
      author: 'Yuki Mori',
      artist: 'Yuki Mori',
      publisher: 'Blue Wave',
      status: MangaStatus.ongoing,
      releaseYear: 2023,
      rating: 8.6,
    ),
    'red-lantern': MangaDetailsExtra(
      alternativeTitle: 'Red Lantern',
      author: 'Fatima Noor',
      artist: 'Ali Kareem',
      publisher: 'Red House',
      status: MangaStatus.hiatus,
      releaseYear: 2020,
      rating: 7.9,
    ),
    'storm-rider': MangaDetailsExtra(
      alternativeTitle: 'Storm Rider',
      author: 'Khalid Moussa',
      artist: 'Dina Sabri',
      publisher: 'Wind Comics',
      status: MangaStatus.completed,
      releaseYear: 2016,
      rating: 8.3,
    ),
    'paper-dreams': MangaDetailsExtra(
      alternativeTitle: 'Paper Dreams',
      author: 'Mariam Adel',
      artist: 'Mariam Adel',
      publisher: 'Quiet Studio',
      status: MangaStatus.ongoing,
      releaseYear: 2025,
      rating: 8.8,
    ),
  };

  static MangaDetailsExtra fallback(String id) => MangaDetailsExtra(
        alternativeTitle: id,
        author: 'Mlord Studio',
        artist: 'Mlord Studio',
        publisher: 'Mlord',
        status: MangaStatus.ongoing,
        releaseYear: 2022,
        rating: 8.0,
      );
}
