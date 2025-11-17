import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/quran_api_service.dart';
import '../models/surah_list_item.dart';
import '../models/surah_detail.dart';
import '../models/ayah.dart';
import 'surah_detail_screen.dart';
import 'playlist_screen.dart';
import '../providers/playlist_provider.dart';
import '../providers/listening_progress_provider.dart';
import 'search_surah_page.dart';
import '../widgets/surah_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _api = QuranApiService();
  late Future<List<SurahListItem>> _future;
  List<SurahListItem> _allSurahs = [];

  @override
  void initState() {
    super.initState();
    _future = _api.getSurahs().then((surahs) {
      _allSurahs = surahs;
      return surahs;
    });
  }

  Future<void> _showChunkSelectionDialog(BuildContext context, SurahListItem surah) async {
    int selectedChunkSize = 5;

    final result = await showDialog<int>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Split ${surah.englishName}'),
          content: StatefulBuilder(
            builder: (context, setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select ayahs per chunk (1-10). ${surah.numberOfAyahs} ayahs total.',
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    value: selectedChunkSize,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Ayahs per chunk',
                    ),
                    items: List.generate(
                      10,
                      (index) => DropdownMenuItem(
                        value: index + 1,
                        child: Text('${index + 1} ayah${index == 0 ? '' : 's'} per chunk'),
                      ),
                    ),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => selectedChunkSize = value);
                      }
                    },
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, selectedChunkSize),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SurahDetailScreen(
            surahNumber: surah.number,
            title: surah.englishName,
            initialChunkSize: result,
          ),
        ),
      );
    }
  }

  SurahListItem? _findSurahByNumber(int number) {
    for (final surah in _allSurahs) {
      if (surah.number == number) return surah;
    }
    return null;
  }

  int _chunkLengthForProgress(ListeningProgress progress) {
    final ayahsBefore = progress.chunkIndex * progress.chunkSize;
    final remaining = progress.totalAyahs - ayahsBefore;
    if (remaining <= 0) return progress.chunkSize;
    return remaining < progress.chunkSize ? remaining : progress.chunkSize;
  }

  void _resumeSurah(ListeningProgress progress) {
    final surah = _findSurahByNumber(progress.surahNumber);
    if (surah == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SurahDetailScreen(
          surahNumber: surah.number,
          title: surah.englishName,
          initialChunkSize: progress.chunkSize,
          initialChunkIndex: progress.chunkIndex,
          initialAyahIndexInChunk: progress.ayahIndexInChunk,
          autoPlayOnLoad: true,
        ),
      ),
    );
  }

  void _openSearchPage() {
    if (_allSurahs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Surahs are still loading, please wait...')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchSurahPage(
          surahs: _allSurahs,
          onSurahSelected: (surah) => _showChunkSelectionDialog(context, surah),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final listeningProgress = context.watch<ListeningProgressProvider>();
    final recentProgress = listeningProgress.recentProgress;
    final continueEntry = recentProgress.isNotEmpty ? recentProgress.firstWhere(
      (p) => _findSurahByNumber(p.surahNumber) != null,
      orElse: () => recentProgress.first,
    ) : null;
    final continueSurah = continueEntry != null ? _findSurahByNumber(continueEntry.surahNumber) : null;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200.0,
            floating: false,
            pinned: true,
            snap: false,
            title: const Text('Quran Explorer'),
            centerTitle: false,
            flexibleSpace: LayoutBuilder(
              builder: (context, constraints) {
                final collapsedHeight = kToolbarHeight + MediaQuery.of(context).padding.top + 20;
                final isCollapsed = constraints.biggest.height <= collapsedHeight;
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF6A1B9A),
                        Color(0xFFAB47BC),
                        Color(0xFF8E24AA),
                      ],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -50,
                        top: -50,
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.1),
                          ),
                        ),
                      ),
                      Positioned(
                        left: -30,
                        bottom: -30,
                        child: Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.1),
                          ),
                        ),
                      ),
                      if (!isCollapsed)
                        Align(
                          alignment: Alignment.bottomLeft,
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Quran Explorer',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 32,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Explore Surahs and Playlists',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
            actions: [
              IconButton(
                onPressed: _openSearchPage,
                icon: const Icon(Icons.search, color: Colors.white),
                tooltip: 'Search Surahs',
              ),
              IconButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaylistScreen()));
                },
                icon: const Icon(Icons.queue_music, color: Colors.white),
                tooltip: 'Playlists',
              ),
            ],
          ),
          // Surah Playlists section
          if (continueEntry != null && continueSurah != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                child: _ContinueCard(
                  title: continueSurah.englishName,
                  chunkNumber: continueEntry.chunkIndex + 1,
                  totalChunks: (continueEntry.totalAyahs / continueEntry.chunkSize).ceil(),
                  ayahNumberInChunk: continueEntry.ayahIndexInChunk + 1,
                  ayahsInChunk: _chunkLengthForProgress(continueEntry),
                  onTap: () => _resumeSurah(continueEntry),
                ),
              ),
            ),
          Consumer<PlaylistProvider>(
            builder: (context, provider, child) {
              final surahPlaylists = provider.playlists.where((p) => p.surahs.isNotEmpty).toList();
              if (surahPlaylists.isEmpty) {
                return const SliverToBoxAdapter(child: SizedBox.shrink());
              }
              return SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'My Surah Playlists',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 180,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: surahPlaylists.length,
                          itemBuilder: (context, index) {
                            final playlist = surahPlaylists[index];
                            return Container(
                              width: 200,
                              margin: const EdgeInsets.only(right: 12),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    const Color(0xFF6A1B9A),
                                    const Color(0xFFAB47BC),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.purple.withOpacity(0.3),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    if (playlist.surahs.isNotEmpty) {
                                      final surahItem = playlist.surahs.first;
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => SurahDetailScreen(
                                            surahNumber: surahItem.number,
                                            title: surahItem.englishName,
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withOpacity(0.2),
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: const Icon(
                                                Icons.queue_music,
                                                color: Colors.white,
                                                size: 24,
                                              ),
                                            ),
                                            const Spacer(),
                                            IconButton(
                                              icon: const Icon(Icons.more_vert, color: Colors.white70),
                                              onPressed: () {
                                                // Could show menu for edit/delete
                                              },
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          playlist.title,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          '${playlist.surahs.length} ${playlist.surahs.length == 1 ? 'Surah' : 'Surahs'}',
                                          style: TextStyle(
                                            color: Colors.white.withOpacity(0.8),
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              );
            },
          ),
          // Surahs list
          FutureBuilder<List<SurahListItem>>(
            future: _future,
            builder: (ctx, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(
                      color: Colors.purple,
                    ),
                  ),
                );
              }
              if (snap.hasError) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red, size: 48),
                        const SizedBox(height: 16),
                        Text('Error: ${snap.error}', style: const TextStyle(color: Colors.white)),
                      ],
                    ),
                  ),
                );
              }
              final surahs = snap.data ?? [];
              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final s = surahs[index];
                      final progress = listeningProgress.progressFor(s.number)?.completionFraction;
                      return SurahCard(
                        surah: s,
                        onTap: () => _showChunkSelectionDialog(context, s),
                        progress: progress == null || progress == 0 ? null : progress,
                      );
                    },
                    childCount: surahs.length,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  final String title;
  final int chunkNumber;
  final int totalChunks;
  final int ayahNumberInChunk;
  final int ayahsInChunk;
  final VoidCallback onTap;

  const _ContinueCard({
    required this.title,
    required this.chunkNumber,
    required this.totalChunks,
    required this.ayahNumberInChunk,
    required this.ayahsInChunk,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6A1B9A), Color(0xFF8E24AA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.play_arrow, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Continue Listening',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Chunk $chunkNumber of $totalChunks • Ayah $ayahNumberInChunk/$ayahsInChunk',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
