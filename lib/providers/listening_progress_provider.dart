import 'package:flutter/foundation.dart';

class ListeningProgress {
  final int surahNumber;
  final int chunkSize;
  final int chunkIndex;
  final int totalAyahs;
  final int ayahIndexInChunk;
  final DateTime updatedAt;

  ListeningProgress({
    required this.surahNumber,
    required this.chunkSize,
    required this.chunkIndex,
    required this.totalAyahs,
    required this.ayahIndexInChunk,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  double get completionFraction {
    if (totalAyahs <= 0 || chunkSize <= 0) return 0;
    final coveredAyahs = ((chunkIndex + 1) * chunkSize).clamp(0, totalAyahs);
    return coveredAyahs / totalAyahs;
  }
}

class ListeningProgressProvider with ChangeNotifier {
  final Map<int, ListeningProgress> _progress = {};

  ListeningProgress? progressFor(int surahNumber) => _progress[surahNumber];

  List<ListeningProgress> get recentProgress {
    final list = _progress.values.toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  void updateProgress({
    required int surahNumber,
    required int chunkIndex,
    required int chunkSize,
    required int totalAyahs,
    required int ayahIndexInChunk,
  }) {
    final existing = _progress[surahNumber];
    if (existing != null &&
        existing.chunkIndex == chunkIndex &&
        existing.chunkSize == chunkSize &&
        existing.ayahIndexInChunk == ayahIndexInChunk) {
      return;
    }
    _progress[surahNumber] = ListeningProgress(
      surahNumber: surahNumber,
      chunkSize: chunkSize,
      chunkIndex: chunkIndex,
      totalAyahs: totalAyahs,
      ayahIndexInChunk: ayahIndexInChunk,
    );
    notifyListeners();
  }
}

