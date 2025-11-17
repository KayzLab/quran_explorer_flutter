class SurahPlaylistItem {
  final int number;
  final String name;
  final String englishName;
  final String englishNameTranslation;
  final String revelationType;
  final int numberOfAyahs;

  SurahPlaylistItem({
    required this.number,
    required this.name,
    required this.englishName,
    this.englishNameTranslation = '',
    required this.revelationType,
    required this.numberOfAyahs,
  });

  factory SurahPlaylistItem.fromSurahDetail(dynamic surahDetail, {String englishNameTranslation = ''}) {
    return SurahPlaylistItem(
      number: surahDetail.number,
      name: surahDetail.name,
      englishName: surahDetail.englishName,
      englishNameTranslation: englishNameTranslation,
      revelationType: surahDetail.revelationType,
      numberOfAyahs: surahDetail.ayahs?.length ?? surahDetail.numberOfAyahs ?? 0,
    );
  }
}

