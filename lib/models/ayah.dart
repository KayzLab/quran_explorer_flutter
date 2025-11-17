class Ayah {
  final int number;
  final String text; // Arabic text
  final int numberInSurah;
  final String? translation;

  Ayah({
    required this.number,
    required this.text,
    required this.numberInSurah,
    this.translation,
  });

  factory Ayah.fromJson(Map<String, dynamic> json) {
    // The API may return translation in different formats
    // When requesting with translation parameter like /surah/1/en.asad,
    // the response structure might have translations in the ayah objects
    String? translation;
    
    // Check various possible translation field names
    if (json.containsKey('translation')) {
      final trans = json['translation'];
      translation = trans is String ? trans : trans?.toString();
    } else if (json.containsKey('text')) {
      // When translation is requested, sometimes there are separate fields
      // Check for common translation field variations
      if (json.containsKey('transliteration')) {
        translation = json['transliteration']?.toString();
      }
    }
    
    // Get Arabic text - it might be in 'text' or 'arabic' field
    final arabicText = json['text'] ?? json['arabic'] ?? '';
    
    return Ayah(
      number: json['number'] ?? 0,
      text: arabicText,
      numberInSurah: json['numberInSurah'] ?? 0,
      translation: translation,
    );
  }
}
