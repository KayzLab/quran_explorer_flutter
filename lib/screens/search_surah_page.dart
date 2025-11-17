import 'package:flutter/material.dart';

import '../models/surah_list_item.dart';
import '../widgets/surah_card.dart';

class SearchSurahPage extends StatefulWidget {
  final List<SurahListItem> surahs;
  final ValueChanged<SurahListItem> onSurahSelected;

  const SearchSurahPage({
    super.key,
    required this.surahs,
    required this.onSurahSelected,
  });

  @override
  State<SearchSurahPage> createState() => _SearchSurahPageState();
}

class _SearchSurahPageState extends State<SearchSurahPage> {
  late TextEditingController _controller;
  late List<SurahListItem> _filteredSurahs;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _filteredSurahs = List.of(widget.surahs);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _filter(String query) {
    final lower = query.toLowerCase();
    setState(() {
      if (lower.isEmpty) {
        _filteredSurahs = List.of(widget.surahs);
      } else {
        _filteredSurahs = widget.surahs.where((surah) {
          return surah.englishName.toLowerCase().contains(lower) ||
              surah.englishNameTranslation.toLowerCase().contains(lower) ||
              surah.name.contains(query);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Search Surah'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _controller,
              onChanged: _filter,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search Surahs...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _controller.clear();
                          _filter('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          Expanded(
            child: _filteredSurahs.isEmpty
                ? const Center(
                    child: Text('No Surahs found'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    itemCount: _filteredSurahs.length,
                    itemBuilder: (context, index) {
                      final surah = _filteredSurahs[index];
                      return SurahCard(
                        surah: surah,
                        onTap: () {
                          Navigator.pop(context);
                          widget.onSurahSelected(surah);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

