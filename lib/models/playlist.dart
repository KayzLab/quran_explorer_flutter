import 'ayah.dart';
import 'surah_playlist_item.dart';

class Playlist {
  final String id;
  String title;
  final List<Ayah> ayahs;
  final List<SurahPlaylistItem> surahs;

  Playlist({
    required this.id,
    required this.title,
    List<Ayah>? ayahs,
    List<SurahPlaylistItem>? surahs,
  }) : ayahs = ayahs ?? [],
       surahs = surahs ?? [];

  void addAyah(Ayah a) => ayahs.add(a);
  void removeAyah(Ayah a) => ayahs.removeWhere((x) => x.number == a.number);
  
  void addSurah(SurahPlaylistItem s) {
    if (!surahs.any((x) => x.number == s.number)) {
      surahs.add(s);
    }
  }
  
  void removeSurah(SurahPlaylistItem s) => surahs.removeWhere((x) => x.number == s.number);
  
  int get totalItems => ayahs.length + surahs.length;
}
