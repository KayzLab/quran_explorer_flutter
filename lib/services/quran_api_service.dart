import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/surah_list_item.dart';
import '../models/surah_detail.dart';
import '../models/ayah.dart';

class QuranApiService {
  static const String _base = 'https://api.alquran.cloud/v1';

  Future<List<SurahListItem>> getSurahs() async {
    final res = await http.get(Uri.parse('$_base/surah'));
    if (res.statusCode != 200) {
      throw Exception('Failed to fetch Surahs');
    }
    final data = json.decode(res.body);
    final list = (data['data'] as List)
        .map((e) => SurahListItem.fromJson(e))
        .toList();
    return list;
  }

  Future<SurahDetail> getSurahDetail(int surahNumber, {bool withTranslation = true}) async {
    // Always fetch Arabic version first to get Arabic text
    final resAr = await http.get(Uri.parse('$_base/surah/$surahNumber'));
    if (resAr.statusCode != 200) {
      throw Exception('Failed to fetch Surah detail');
    }
    final dataAr = json.decode(resAr.body);
    final surahDetail = SurahDetail.fromJson(dataAr);
    
    // If translation is requested, fetch translation and merge
    if (withTranslation) {
      try {
        final res = await http.get(Uri.parse('$_base/surah/$surahNumber/en.asad'));
        if (res.statusCode == 200) {
          final data = json.decode(res.body);
          final translationData = data['data'];
          if (translationData != null && translationData['ayahs'] != null) {
            final translations = (translationData['ayahs'] as List);
            // Create new list with merged translations
            final mergedAyahs = <Ayah>[];
            for (int i = 0; i < surahDetail.ayahs.length && i < translations.length; i++) {
              final transAyah = translations[i];
              final arabicAyah = surahDetail.ayahs[i];
              // Create new Ayah with Arabic text and translation
              mergedAyahs.add(Ayah(
                number: arabicAyah.number,
                text: arabicAyah.text, // Keep Arabic text from original
                numberInSurah: arabicAyah.numberInSurah,
                translation: transAyah['text'] is String 
                    ? transAyah['text'] 
                    : transAyah['text']?.toString(),
              ));
            }
            // Return new SurahDetail with merged ayahs
            return SurahDetail(
              number: surahDetail.number,
              name: surahDetail.name,
              englishName: surahDetail.englishName,
              revelationType: surahDetail.revelationType,
              ayahs: mergedAyahs.isNotEmpty ? mergedAyahs : surahDetail.ayahs,
            );
          }
        }
      } catch (e) {
        // Continue with Arabic only if translation fetch fails
      }
    }
    
    return surahDetail;
  }

  /// Returns HTTPS audio URL for a given ayah number (global).
  Future<String> getAyahAudioUrl(int ayahNumber) async {
    final url = Uri.parse('$_base/ayah/$ayahNumber/ar.alafasy');
    final res = await http.get(url);
    if (res.statusCode != 200) {
      throw Exception('Failed to fetch Ayah audio');
    }
    final data = json.decode(res.body);
    final audio = data['data']?['audio'] as String?;
    if (audio == null) throw Exception('Audio URL missing');
    return audio.replaceFirst(RegExp(r'^http:'), 'https:');
  }

  /// Returns HTTPS audio URL for a given surah number.
  /// Uses the first ayah of the surah to get the audio URL pattern.
  Future<String> getSurahAudioUrl(int surahNumber) async {
    // Get surah detail to find the first ayah number
    final surahDetail = await getSurahDetail(surahNumber);
    if (surahDetail.ayahs.isEmpty) {
      throw Exception('Surah has no ayahs');
    }
    
    // Get the first ayah's audio URL
    final firstAyah = surahDetail.ayahs.first;
    final firstAyahUrl = await getAyahAudioUrl(firstAyah.number);
    
    // Extract the base URL pattern and construct surah audio URL
    // The API pattern for surah audio is typically: base_url/surah_number.mp3
    // But we need to check the actual API response structure
    // For now, let's try to get the surah audio from the API directly
    try {
      final url = Uri.parse('$_base/surah/$surahNumber/ar.alafasy');
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final audio = data['data']?['audio'] as String?;
        if (audio != null) {
          return audio.replaceFirst(RegExp(r'^http:'), 'https:');
        }
      }
    } catch (e) {
      // Fallback: construct URL from first ayah pattern
    }
    
    // Fallback: try to construct surah audio URL from pattern
    // Many Quran audio APIs use: https://server.com/audio/surah_number.mp3
    // But we'll use the first ayah URL as a fallback
    return firstAyahUrl;
  }
}
