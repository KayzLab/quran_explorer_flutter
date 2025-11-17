import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/playlist_provider.dart';
import 'package:just_audio/just_audio.dart';
import '../services/quran_api_service.dart';
import '../models/ayah.dart';
import 'surah_detail_screen.dart';

class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key});

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  final _player = AudioPlayer();
  final _api = QuranApiService();

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _playAyah(Ayah a) async {
    final url = await _api.getAyahAudioUrl(a.number);
    await _player.setUrl(url);
    await _player.play();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PlaylistProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Playlists'),
        actions: [
          IconButton(
            onPressed: () async {
              final title = await showDialog<String>(
                context: context,
                builder: (ctx) {
                  final c = TextEditingController();
                  return AlertDialog(
                    title: const Text('New Playlist'),
                    content: TextField(
                      controller: c,
                      decoration: const InputDecoration(hintText: 'Enter title'),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                      FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Create')),
                    ],
                  );
                },
              );
              if (title != null && title.isNotEmpty) {
                prov.createPlaylist(title);
              }
            },
            icon: const Icon(Icons.add),
          )
        ],
      ),
      body: ListView.separated(
        itemCount: prov.playlists.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (ctx, i) {
          final p = prov.playlists[i];
          return ExpansionTile(
            title: Text(p.title),
            subtitle: Text('${p.totalItems} items (${p.surahs.length} surahs, ${p.ayahs.length} ayahs)'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () async {
                    final title = await showDialog<String>(
                      context: context,
                      builder: (ctx) {
                        final c = TextEditingController(text: p.title);
                        return AlertDialog(
                          title: const Text('Rename Playlist'),
                          content: TextField(controller: c),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                            FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Save')),
                          ],
                        );
                      },
                    );
                    if (title != null && title.isNotEmpty) {
                      prov.renamePlaylist(p.id, title);
                    }
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () => prov.deletePlaylist(p.id),
                ),
              ],
            ),
            children: [
              // Surahs section
              if (p.surahs.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Text(
                    'Surahs',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                for (final s in p.surahs)
                  ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6A1B9A), Color(0xFFAB47BC)],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(
                          '${s.number}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    title: Text(s.englishName),
                    subtitle: Text('${s.englishNameTranslation} • ${s.revelationType} • ${s.numberOfAyahs} ayahs'),
                    trailing: IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () => prov.removeSurahFrom(p.id, s),
                    ),
                    onTap: () {
                      // Navigate to surah detail
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SurahDetailScreen(surahNumber: s.number, title: s.englishName),
                        ),
                      );
                    },
                  ),
                const Divider(),
              ],
              // Ayahs section
              if (p.ayahs.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Text(
                    'Ayahs',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                for (final a in p.ayahs)
                  ListTile(
                    title: Text('${a.number}. ${a.text}', textDirection: TextDirection.rtl),
                    subtitle: Text('Global #: ${a.number}'),
                    leading: IconButton(icon: const Icon(Icons.play_arrow), onPressed: () => _playAyah(a)),
                    trailing: IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () => prov.removeAyahFrom(p.id, a)),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
