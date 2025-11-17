import 'ayah.dart';

class SurahDetail {
  final int number;
  final String name;
  final String englishName;
  final String revelationType;
  final List<Ayah> ayahs;

  SurahDetail({
    required this.number,
    required this.name,
    required this.englishName,
    required this.revelationType,
    required this.ayahs,
  });

  factory SurahDetail.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final ayahs = (data['ayahs'] as List)
        .map((e) => Ayah.fromJson(e))
        .toList();
    return SurahDetail(
      number: data['number'],
      name: data['name'],
      englishName: data['englishName'],
      revelationType: data['revelationType'],
      ayahs: ayahs,
    );
  }
}
