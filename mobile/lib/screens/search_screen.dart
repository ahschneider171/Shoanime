import 'dart:async';
import 'package:flutter/material.dart';
import '../models/anime_models.dart';
import '../services/shoanime_api.dart';
import '../services/shoanime_storage.dart';
import '../widgets/anime_card.dart';
import 'detail_screen.dart';

class SearchScreen extends StatefulWidget {
  final ShoanimeApi api;
  final ShoanimeStorage storage;

  const SearchScreen({
    super.key,
    required this.api,
    required this.storage,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<AnimeSummary> _results = [];
  bool _loading = false;
  String? _error;
  String _lastQuery = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _results = [];
        _error = null;
        _lastQuery = '';
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 450), () {
      _performSearch(trimmed);
    });
  }

  Future<void> _performSearch(String query) async {
    setState(() {
      _loading = true;
      _error = null;
      _lastQuery = query;
    });
    try {
      final result = await widget.api.search(query, page: 1);
      if (!mounted) return;
      setState(() {
        _results = result.animes;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cari Anime'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _controller,
              onChanged: _onQueryChanged,
              onSubmitted: (v) {
                final q = v.trim();
                if (q.isNotEmpty) _performSearch(q);
              },
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari judul anime (mis. Solo Leveling, One Piece)...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _controller.clear();
                          _onQueryChanged('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFF1A1A26),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error!, textAlign: TextAlign.center),
        ),
      );
    }
    if (_lastQuery.isEmpty) {
      return const Center(
        child: Text(
          'Ketik judul anime untuk mulai mencari',
          style: TextStyle(color: Colors.white60),
        ),
      );
    }
    if (_results.isEmpty) {
      return Center(
        child: Text(
          'Tidak ada hasil untuk "$_lastQuery"',
          style: const TextStyle(color: Colors.white60),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.56,
        crossAxisSpacing: 12,
        mainAxisSpacing: 16,
      ),
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final anime = _results[index];
        return AnimeCard(
          anime: anime,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => DetailScreen(
                  animeId: anime.id,
                  initialSummary: anime,
                  api: widget.api,
                  storage: widget.storage,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
