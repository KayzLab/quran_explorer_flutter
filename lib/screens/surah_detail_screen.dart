import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../services/quran_api_service.dart';
import '../models/surah_detail.dart';
import '../models/ayah.dart';
import 'package:provider/provider.dart';
import '../providers/playlist_provider.dart';
import '../providers/listening_progress_provider.dart';
import '../models/playlist.dart';
import '../models/surah_playlist_item.dart';

class SurahDetailScreen extends StatefulWidget {
  final int surahNumber;
  final String title;
  final int initialChunkSize;
  final int? initialChunkIndex;
  final int? initialAyahIndexInChunk;
  final bool autoPlayOnLoad;

  const SurahDetailScreen({
    super.key,
    required this.surahNumber,
    required this.title,
    this.initialChunkSize = 5,
    this.initialChunkIndex,
    this.initialAyahIndexInChunk,
    this.autoPlayOnLoad = false,
  });

  @override
  State<SurahDetailScreen> createState() => _SurahDetailScreenState();
}

class _SurahDetailScreenState extends State<SurahDetailScreen> {
  final _api = QuranApiService();
  final _player = AudioPlayer();
  late Future<SurahDetail> _future;
  int? _currentlyPlayingAyah;
  bool _isLoading = false;
  bool _isPlaying = false;
  bool _isPlayingFullSurah = false;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  List<int> _surahAyahQueue = [];
  int _currentQueueIndex = 0;
  late int _chunkSize;
  final ScrollController _listController = ScrollController();
  final Map<int, GlobalKey> _chunkKeys = {};
  List<List<Ayah>> _cachedGroups = [];
  int? _highlightedChunkIndex;
  int? _initialChunkIndex;
  int? _initialAyahIndexInChunk;
  bool _autoPlayOnLoad = false;
  bool _hasAutoPlayedInitial = false;
  bool _hasScrolledToInitialChunk = false;
  SurahDetail? _currentSurahDetail;
  _MiniPlayerInfo? _miniPlayerInfo;

  @override
  void initState() {
    super.initState();
    _chunkSize = widget.initialChunkSize.clamp(1, 10);
    _initialChunkIndex = widget.initialChunkIndex;
    _initialAyahIndexInChunk = widget.initialAyahIndexInChunk;
    _autoPlayOnLoad = widget.autoPlayOnLoad;
    _future = _api.getSurahDetail(widget.surahNumber).then((detail) {
      _currentSurahDetail = detail;
      return detail;
    });
    _playerStateSubscription = _player.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state.playing;
          if (state.processingState == ProcessingState.completed) {
            if (_isPlayingFullSurah && _currentQueueIndex < _surahAyahQueue.length - 1) {
              // Play next ayah in queue
              _currentQueueIndex++;
              _playNextAyahInQueue();
            } else {
              // Finished playing
              _currentlyPlayingAyah = null;
              _isPlaying = false;
              _isPlayingFullSurah = false;
              _surahAyahQueue = [];
              _currentQueueIndex = 0;
            }
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _playerStateSubscription?.cancel();
    _player.dispose();
    _listController.dispose();
    super.dispose();
  }

  void _showAddAyahToPlaylistDialog(BuildContext context, Ayah ayah) {
    final playlists = context.read<PlaylistProvider>().playlists;
    
    if (playlists.isEmpty) {
      // Show dialog to create a new playlist first
      showDialog(
        context: context,
        builder: (ctx) {
          final controller = TextEditingController();
          return AlertDialog(
            title: const Text('Create Playlist'),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: 'Enter playlist name',
                border: OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final title = controller.text.trim();
                  if (title.isNotEmpty) {
                    final provider = context.read<PlaylistProvider>();
                    provider.createPlaylist(title);
                    Navigator.pop(ctx);
                    final newPlaylist = provider.playlists.last;
                    provider.addAyahTo(newPlaylist.id, ayah);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Added Ayah ${ayah.numberInSurah} to "$title"'),
                        backgroundColor: Colors.purple,
                      ),
                    );
                  }
                },
                child: const Text('Create & Add'),
              ),
            ],
          );
        },
      );
      return;
    }
    
    // Show dialog to select playlist
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Add Ayah to Playlist'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: playlists.length,
              itemBuilder: (context, index) {
                final playlist = playlists[index];
                final isAlreadyAdded = playlist.ayahs.any((a) => a.number == ayah.number);
                return ListTile(
                  title: Text(playlist.title),
                  subtitle: Text('${playlist.totalItems} items'),
                  trailing: isAlreadyAdded
                      ? const Icon(Icons.check, color: Colors.green)
                      : const Icon(Icons.add),
                  onTap: isAlreadyAdded
                      ? null
                      : () {
                          context.read<PlaylistProvider>().addAyahTo(playlist.id, ayah);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Added Ayah ${ayah.numberInSurah} to "${playlist.title}"'),
                              backgroundColor: Colors.purple,
                            ),
                          );
                        },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                final controller = TextEditingController();
                showDialog(
                  context: context,
                  builder: (newCtx) {
                    return AlertDialog(
                      title: const Text('Create New Playlist'),
                      content: TextField(
                        controller: controller,
                        decoration: const InputDecoration(
                          hintText: 'Enter playlist name',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(newCtx),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            final title = controller.text.trim();
                            if (title.isNotEmpty) {
                              final provider = context.read<PlaylistProvider>();
                              provider.createPlaylist(title);
                              Navigator.pop(newCtx);
                              final newPlaylist = provider.playlists.last;
                              provider.addAyahTo(newPlaylist.id, ayah);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Added Ayah ${ayah.numberInSurah} to "$title"'),
                                  backgroundColor: Colors.purple,
                                ),
                              );
                            }
                          },
                          child: const Text('Create & Add'),
                        ),
                      ],
                    );
                  },
                );
              },
              child: const Text('New Playlist'),
            ),
          ],
        );
      },
    );
  }

  void _showAddToPlaylistDialog(BuildContext context, SurahDetail surah) {
    final playlists = context.read<PlaylistProvider>().playlists;
    
    if (playlists.isEmpty) {
      // Show dialog to create a new playlist first
      showDialog(
        context: context,
        builder: (ctx) {
          final controller = TextEditingController();
          return AlertDialog(
            title: const Text('Create Playlist'),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: 'Enter playlist name',
                border: OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final title = controller.text.trim();
                  if (title.isNotEmpty) {
                    final provider = context.read<PlaylistProvider>();
                    provider.createPlaylist(title);
                    Navigator.pop(ctx);
                    // Now add the surah to the newly created playlist
                    final newPlaylist = provider.playlists.last;
                    final surahItem = SurahPlaylistItem.fromSurahDetail(
                      surah,
                      englishNameTranslation: widget.title,
                    );
                    provider.addSurahTo(newPlaylist.id, surahItem);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Added "${surah.englishName}" to "$title"'),
                        backgroundColor: Colors.purple,
                      ),
                    );
                  }
                },
                child: const Text('Create & Add'),
              ),
            ],
          );
        },
      );
      return;
    }
    
    // Show dialog to select playlist
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Add to Playlist'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: playlists.length,
              itemBuilder: (context, index) {
                final playlist = playlists[index];
                final isAlreadyAdded = playlist.surahs.any((s) => s.number == surah.number);
                return ListTile(
                  title: Text(playlist.title),
                  subtitle: Text('${playlist.totalItems} items'),
                  trailing: isAlreadyAdded
                      ? const Icon(Icons.check, color: Colors.green)
                      : const Icon(Icons.add),
                  onTap: isAlreadyAdded
                      ? null
                      : () {
                          final surahItem = SurahPlaylistItem.fromSurahDetail(
                            surah,
                            englishNameTranslation: widget.title,
                          );
                          context.read<PlaylistProvider>().addSurahTo(playlist.id, surahItem);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Added "${surah.englishName}" to "${playlist.title}"'),
                              backgroundColor: Colors.purple,
                            ),
                          );
                        },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                // Show create new playlist dialog
                final controller = TextEditingController();
                showDialog(
                  context: context,
                  builder: (newCtx) {
                    return AlertDialog(
                      title: const Text('Create New Playlist'),
                      content: TextField(
                        controller: controller,
                        decoration: const InputDecoration(
                          hintText: 'Enter playlist name',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(newCtx),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            final title = controller.text.trim();
                            if (title.isNotEmpty) {
                              final provider = context.read<PlaylistProvider>();
                              provider.createPlaylist(title);
                              Navigator.pop(newCtx);
                              final newPlaylist = provider.playlists.last;
                              final surahItem = SurahPlaylistItem.fromSurahDetail(
                                surah,
                                englishNameTranslation: widget.title,
                              );
                              provider.addSurahTo(newPlaylist.id, surahItem);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Added "${surah.englishName}" to "$title"'),
                                  backgroundColor: Colors.purple,
                                ),
                              );
                            }
                          },
                          child: const Text('Create & Add'),
                        ),
                      ],
                    );
                  },
                );
              },
              child: const Text('New Playlist'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _playFullSurah(SurahDetail surah) async {
    // If already playing full surah, stop it
    if (_isPlayingFullSurah && _isPlaying) {
      await _player.stop();
      setState(() {
        _isPlayingFullSurah = false;
        _isPlaying = false;
        _currentlyPlayingAyah = null;
        _surahAyahQueue = [];
        _currentQueueIndex = 0;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _isPlayingFullSurah = true;
      _surahAyahQueue = surah.ayahs.map((a) => a.number).toList();
      _currentQueueIndex = 0;
    });

    try {
      await _player.stop();
      await _playNextAyahInQueue();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isPlayingFullSurah = false;
          _surahAyahQueue = [];
          _currentQueueIndex = 0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error playing surah: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _playNextAyahInQueue() async {
    if (_currentQueueIndex >= _surahAyahQueue.length) {
      setState(() {
        _isPlayingFullSurah = false;
        _isLoading = false;
        _currentlyPlayingAyah = null;
      });
      return;
    }

    final ayahNumber = _surahAyahQueue[_currentQueueIndex];
    setState(() {
      _currentlyPlayingAyah = ayahNumber;
    });

    try {
      final url = await _api.getAyahAudioUrl(ayahNumber);
      if (!mounted) return;
      
      await _player.setUrl(url);
      if (!mounted) return;
      
      await _player.play();
      _recordProgressForGlobalAyah(ayahNumber);
      
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        // Try next ayah if current one fails
        if (_currentQueueIndex < _surahAyahQueue.length - 1) {
          _currentQueueIndex++;
          await _playNextAyahInQueue();
        } else {
          setState(() {
            _isLoading = false;
            _isPlayingFullSurah = false;
            _currentlyPlayingAyah = null;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error playing ayah: ${e.toString()}'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    }
  }

  Future<void> _playAyah(Ayah ayah) async {
    // Stop full surah playback if playing
    if (_isPlayingFullSurah) {
      await _player.stop();
      setState(() {
        _isPlayingFullSurah = false;
        _surahAyahQueue = [];
        _currentQueueIndex = 0;
      });
    }
    // If the same ayah is already playing, stop it
    if (_currentlyPlayingAyah == ayah.number && _isPlaying) {
      await _player.stop();
      setState(() {
        _currentlyPlayingAyah = null;
        _isPlaying = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _currentlyPlayingAyah = ayah.number;
    });

    try {
      // Stop any currently playing audio
      await _player.stop();
      
      // Get the audio URL
      final url = await _api.getAyahAudioUrl(ayah.number);
      
      if (!mounted) return;
      
      // Set the audio source
      await _player.setUrl(url);
      
      if (!mounted) return;
      
      // Play the audio
      await _player.play();
      _recordProgressForAyah(ayah);
      
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Playing Ayah ${ayah.numberInSurah}...'),
            duration: const Duration(seconds: 2),
            backgroundColor: Colors.purple,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _currentlyPlayingAyah = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error playing audio: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  List<List<Ayah>> _groupAyahs(List<Ayah> ayahs, int chunkSize) {
    final groups = <List<Ayah>>[];
    for (int i = 0; i < ayahs.length; i += chunkSize) {
      final end = (i + chunkSize < ayahs.length) ? i + chunkSize : ayahs.length;
      groups.add(ayahs.sublist(i, end));
    }
    return groups;
  }

  Ayah? _findAyahByGlobalNumber(int ayahNumber) {
    final surah = _currentSurahDetail;
    if (surah == null) return null;
    for (final ayah in surah.ayahs) {
      if (ayah.number == ayahNumber) {
        return ayah;
      }
    }
    return null;
  }

  void _recordProgressForAyah(Ayah ayah) {
    final totalAyahs = _currentSurahDetail?.ayahs.length ?? 0;
    if (totalAyahs == 0 || _chunkSize <= 0) return;
    final chunkIndex = ((ayah.numberInSurah - 1) / _chunkSize).floor();
    List<Ayah>? chunk;
    if (_cachedGroups.isNotEmpty &&
        chunkIndex >= 0 &&
        chunkIndex < _cachedGroups.length) {
      chunk = _cachedGroups[chunkIndex];
    }
    var ayahIndexInChunk =
        chunk?.indexWhere((element) => element.number == ayah.number) ??
            ((ayah.numberInSurah - 1) % _chunkSize);
    if (ayahIndexInChunk < 0) {
      ayahIndexInChunk = 0;
    }
    final chunkLength = _chunkLengthForIndex(chunkIndex);
    context.read<ListeningProgressProvider>().updateProgress(
      surahNumber: widget.surahNumber,
      chunkIndex: chunkIndex,
      chunkSize: _chunkSize,
      totalAyahs: totalAyahs,
      ayahIndexInChunk: ayahIndexInChunk,
    );
    setState(() {
      _highlightedChunkIndex = chunkIndex;
      _miniPlayerInfo = _MiniPlayerInfo(
        surahTitle: widget.title.isNotEmpty
            ? widget.title
            : (_currentSurahDetail?.englishName ?? 'Surah ${widget.surahNumber}'),
        chunkIndex: chunkIndex,
        totalChunks: _cachedGroups.isNotEmpty
            ? _cachedGroups.length
            : ((totalAyahs + _chunkSize - 1) / _chunkSize).ceil(),
        ayahIndexInChunk: ayahIndexInChunk,
        ayahsInChunk: chunkLength,
      );
    });
  }

  void _recordProgressForGlobalAyah(int ayahNumber) {
    final ayah = _findAyahByGlobalNumber(ayahNumber);
    if (ayah != null) {
      _recordProgressForAyah(ayah);
    }
  }

  int _chunkLengthForIndex(int chunkIndex) {
    if (_cachedGroups.isNotEmpty &&
        chunkIndex >= 0 &&
        chunkIndex < _cachedGroups.length) {
      return _cachedGroups[chunkIndex].length;
    }
    final totalAyahs = _currentSurahDetail?.ayahs.length ?? 0;
    final ayahsBefore = chunkIndex * _chunkSize;
    final remaining = totalAyahs - ayahsBefore;
    if (remaining <= 0) return _chunkSize;
    return remaining < _chunkSize ? remaining : _chunkSize;
  }

  void _scrollToInitialChunkIfNeeded() {
    if (_hasScrolledToInitialChunk) return;
    final targetIndex = _initialChunkIndex;
    if (targetIndex == null) return;
    final key = _chunkKeys[targetIndex];
    if (key?.currentContext != null) {
      _hasScrolledToInitialChunk = true;
      _highlightedChunkIndex ??= targetIndex;
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 400),
        alignment: 0.1,
        curve: Curves.easeInOut,
      );
    }
  }

  void _autoPlayInitialAyahIfNeeded(List<List<Ayah>> groupedAyahs) {
    if (!_autoPlayOnLoad || _hasAutoPlayedInitial) return;
    final chunkIndex = _initialChunkIndex;
    if (chunkIndex == null ||
        chunkIndex < 0 ||
        chunkIndex >= groupedAyahs.length) {
      return;
    }
    final chunk = groupedAyahs[chunkIndex];
    if (chunk.isEmpty) return;
    var ayahIndex = _initialAyahIndexInChunk ?? 0;
    if (ayahIndex < 0) ayahIndex = 0;
    if (ayahIndex >= chunk.length) {
      ayahIndex = chunk.length - 1;
    }
    _hasAutoPlayedInitial = true;
    Future.microtask(() => _playAyah(chunk[ayahIndex]));
  }

  @override
  Widget build(BuildContext context) {
    final playlists = context.watch<PlaylistProvider>().playlists;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: FutureBuilder<SurahDetail>(
        future: _future,
        builder: (ctx, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }
          final surah = snap.data!;
          final groupedAyahs = _groupAyahs(surah.ayahs, _chunkSize);
          _cachedGroups = groupedAyahs;
          _chunkKeys.removeWhere((key, value) => key >= groupedAyahs.length);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _scrollToInitialChunkIfNeeded();
            _autoPlayInitialAyahIfNeeded(groupedAyahs);
          });
          final miniPlayer = _buildMiniPlayer();
          return Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16.0),
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15.0),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6A1B9A), Color(0xFFAB47BC)], // Deeper indigo to brighter lavender
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.purple.withOpacity(0.5),
                      spreadRadius: 2,
                      blurRadius: 7,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title.isNotEmpty ? widget.title : (surah.englishName.isNotEmpty ? surah.englishName : 'Surah ${surah.number}'),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${surah.revelationType.toUpperCase()} - ${surah.ayahs.length} VERSES',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white54,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Placeholder for Arabic calligraphy if available in surah.
                    // For now, let's just add a sample text.
                    const Text(
                      'بِسْمِ ٱللَّٰهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Traditional Arabic', // Assuming a font for Arabic
                        fontSize: 24,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: _chunkSize,
                            dropdownColor: const Color(0xFF2E2E4A),
                            decoration: InputDecoration(
                              labelText: 'Ayahs per chunk',
                              labelStyle: TextStyle(color: Colors.white.withOpacity(0.8)),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                              ),
                            ),
                            iconEnabledColor: Colors.white,
                            style: const TextStyle(color: Colors.white),
                            items: List.generate(
                              10,
                              (index) => DropdownMenuItem(
                                value: index + 1,
                                child: Text('${index + 1} ayah${index == 0 ? '' : 's'}'),
                              ),
                            ),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _chunkSize = value;
                                  _chunkKeys.clear();
                                  _cachedGroups = [];
                                  _highlightedChunkIndex = null;
                                  _hasScrolledToInitialChunk = false;
                                  _initialChunkIndex = null;
                                  _initialAyahIndexInChunk = null;
                                  _miniPlayerInfo = null;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          children: [
                            ElevatedButton.icon(
                              onPressed: _isLoading && _isPlayingFullSurah
                                  ? null
                                  : () => _playFullSurah(surah),
                              icon: _isPlayingFullSurah && _isPlaying
                                  ? const Icon(Icons.stop, color: Colors.white)
                                  : _isLoading && _isPlayingFullSurah
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.play_arrow, color: Colors.white),
                              label: Text(
                                _isPlayingFullSurah && _isPlaying ? 'Stop' : 'Play Surah',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white.withOpacity(0.3),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(25),
                                  side: BorderSide(color: Colors.white.withOpacity(0.5)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton.icon(
                              onPressed: () => _showAddToPlaylistDialog(context, surah),
                              icon: const Icon(Icons.playlist_add, color: Colors.white),
                              label: const Text(
                                'Add Surah',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white.withOpacity(0.2),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(25),
                                  side: BorderSide(color: Colors.white.withOpacity(0.3)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: _listController,
                  itemCount: groupedAyahs.length,
                  itemBuilder: (ctx, i) {
                    final group = groupedAyahs[i];
                    final start = group.first.numberInSurah;
                    final end = group.last.numberInSurah;
                    final chunkKey = _chunkKeys.putIfAbsent(i, () => GlobalKey());
                    final isHighlighted = _highlightedChunkIndex == i;
                    return Container(
                      key: chunkKey,
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: isHighlighted
                            ? Border.all(color: Colors.purpleAccent, width: 2)
                            : null,
                      ),
                      child: Card(
                        color: const Color(0xFF2E2E4A),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFF6A1B9A), Color(0xFFAB47BC)],
                                      ),
                                    ),
                                    child: Text(
                                      'Group ${i + 1}',
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'Ayahs $start - $end',
                                    style: TextStyle(color: Colors.white.withOpacity(0.8)),
                                  ),
                                  const Spacer(),
                                ],
                              ),
                              const SizedBox(height: 12),
                              for (int j = 0; j < group.length; j++)
                                _AyahRow(
                                  ayah: group[j],
                                  playlistsAvailable: playlists.isNotEmpty,
                                  isLoading: _isLoading,
                                  isPlaying: _isPlaying,
                                  isPlayingFullSurah: _isPlayingFullSurah,
                                  currentlyPlayingAyah: _currentlyPlayingAyah,
                                  onPlay: () => _playAyah(group[j]),
                                  onAdd: () => _showAddAyahToPlaylistDialog(context, group[j]),
                                  playlists: playlists,
                                  isLastInGroup: j == group.length - 1,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (miniPlayer != null) miniPlayer,
            ],
          );
        },
      ),
    );
  }

  Widget? _buildMiniPlayer() {
    final info = _miniPlayerInfo;
    if (info == null) return null;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF2E2E4A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.purpleAccent.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              _isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
              color: Colors.white,
              size: 32,
            ),
            onPressed: () {
              if (_isPlaying) {
                _player.pause();
              } else {
                _player.play();
              }
            },
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${info.surahTitle} • Chunk ${info.chunkIndex + 1} of ${info.totalChunks} • Ayah ${info.ayahIndexInChunk + 1}/${info.ayahsInChunk}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white70),
            onPressed: () async {
              await _player.stop();
              if (!mounted) return;
              setState(() {
                _miniPlayerInfo = null;
                _currentlyPlayingAyah = null;
                _isPlaying = false;
                _isPlayingFullSurah = false;
                _surahAyahQueue = [];
                _currentQueueIndex = 0;
              });
            },
          ),
        ],
      ),
    );
  }
}

class _AyahRow extends StatelessWidget {
  final Ayah ayah;
  final bool playlistsAvailable;
  final bool isLoading;
  final bool isPlaying;
  final bool isPlayingFullSurah;
  final int? currentlyPlayingAyah;
  final VoidCallback onPlay;
  final VoidCallback onAdd;
  final List<Playlist> playlists;
  final bool isLastInGroup;

  const _AyahRow({
    required this.ayah,
    required this.playlistsAvailable,
    required this.isLoading,
    required this.isPlaying,
    required this.isPlayingFullSurah,
    required this.currentlyPlayingAyah,
    required this.onPlay,
    required this.onAdd,
    required this.playlists,
    required this.isLastInGroup,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            isLoading && currentlyPlayingAyah == ayah.number && !isPlayingFullSurah
                ? const SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.purple),
                  )
                : IconButton(
                    icon: Icon(
                      currentlyPlayingAyah == ayah.number && isPlaying ? Icons.stop : Icons.play_arrow,
                      color: currentlyPlayingAyah == ayah.number && (isPlaying || isPlayingFullSurah)
                          ? Colors.purple
                          : Colors.grey,
                    ),
                    onPressed: onPlay,
                  ),
            const SizedBox(width: 8),
            Text(
              '#${ayah.numberInSurah}',
              style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            if (playlistsAvailable)
              IconButton(
                icon: const Icon(Icons.playlist_add, color: Colors.purple),
                onPressed: onAdd,
              ),
            if (playlistsAvailable)
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.grey),
                itemBuilder: (ctx) => playlists
                    .map<PopupMenuEntry<String>>(
                      (Playlist p) => PopupMenuItem<String>(
                        value: p.id,
                        child: Row(
                          children: [
                            const Icon(Icons.playlist_add, size: 18),
                            const SizedBox(width: 8),
                            Expanded(child: Text(p.title)),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onSelected: (pid) {
                  context.read<PlaylistProvider>().addAyahTo(pid, ayah);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Added Ayah ${ayah.numberInSurah} to playlist'),
                      backgroundColor: Colors.purple,
                    ),
                  );
                },
              ),
          ],
        ),
        if (ayah.text.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            ayah.text,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontSize: 20,
              height: 1.6,
              color: Colors.white,
            ),
          ),
        ],
        if (ayah.translation != null && ayah.translation!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            ayah.translation!,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Colors.white.withOpacity(0.85),
            ),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          'Global Ayah #${ayah.number}',
          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
        ),
        if (!isLastInGroup) ...[
          const SizedBox(height: 16),
          Container(height: 1, color: Colors.white.withOpacity(0.08)),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _MiniPlayerInfo {
  final String surahTitle;
  final int chunkIndex;
  final int totalChunks;
  final int ayahIndexInChunk;
  final int ayahsInChunk;

  const _MiniPlayerInfo({
    required this.surahTitle,
    required this.chunkIndex,
    required this.totalChunks,
    required this.ayahIndexInChunk,
    required this.ayahsInChunk,
  });
}
