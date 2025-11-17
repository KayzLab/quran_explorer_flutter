import 'package:flutter/foundation.dart';
import '../models/playlist.dart';
import '../models/ayah.dart';
import '../models/surah_playlist_item.dart';

class PlaylistProvider with ChangeNotifier {
  final List<Playlist> _playlists = [];

  List<Playlist> get playlists => List.unmodifiable(_playlists);
  
  List<Playlist> get surahPlaylists => _playlists.where((p) => p.surahs.isNotEmpty).toList();

  void createPlaylist(String title) {
    _playlists.add(Playlist(id: DateTime.now().millisecondsSinceEpoch.toString(), title: title));
    notifyListeners();
  }

  void renamePlaylist(String id, String newTitle) {
    final p = _playlists.firstWhere((e) => e.id == id);
    p.title = newTitle;
    notifyListeners();
  }

  void deletePlaylist(String id) {
    _playlists.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  void addAyahTo(String id, Ayah a) {
    final p = _playlists.firstWhere((e) => e.id == id);
    p.addAyah(a);
    notifyListeners();
  }

  void removeAyahFrom(String id, Ayah a) {
    final p = _playlists.firstWhere((e) => e.id == id);
    p.removeAyah(a);
    notifyListeners();
  }
  
  void addSurahTo(String id, SurahPlaylistItem s) {
    final p = _playlists.firstWhere((e) => e.id == id);
    p.addSurah(s);
    notifyListeners();
  }
  
  void removeSurahFrom(String id, SurahPlaylistItem s) {
    final p = _playlists.firstWhere((e) => e.id == id);
    p.removeSurah(s);
    notifyListeners();
  }
}
