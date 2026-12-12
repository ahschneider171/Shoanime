import 'package:flutter/material.dart';
import '../models/anime_models.dart';
import '../services/shoanime_api.dart';
import '../services/shoanime_storage.dart';
import '../widgets/anime_card.dart';
import 'detail_screen.dart';

class LibraryScreen extends StatefulWidget {
  final ShoanimeApi api;
  final ShoanimeStorage storage;

  const LibraryScreen({
    super.key,
    required this.api,
    required this.storage,
  });

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  List<AnimeSummary> _watchlist = [];
  List<WatchHistoryItem> _history = [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _watchlist = widget.storage.getWatchlist();
      _history = widget.storage.getHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Koleksi Saya'),
          actions: [
            IconButton(
              onPressed: _reload,
              icon: const Icon(Icons.refresh),
              tooltip: 'Perbarui',
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Watchlist'),
              Tab(text: 'Riwayat'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildWatchlist(),
            _buildHistory(),
          ],
        ),
      ),
    );
  }

  Widget _buildWatchlist() {
    if (_watchlist.isEmpty) {
      return const Center(
        child: Text(
          'Watchlist masih kosong.\nTambahkan anime dari halaman detail.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60),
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
      itemCount: _watchlist.length,
      itemBuilder: (context, index) {
        final anime = _watchlist[index];
        return AnimeCard(
          anime: anime,
          onTap: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => DetailScreen(
                  animeId: anime.id,
                  initialSummary: anime,
                  api: widget.api,
                  storage: widget.storage,
                ),
              ),
            );
            _reload();
          },
        );
      },
    );
  }

  Widget _buildHistory() {
    if (_history.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada riwayat tontonan.',
          style: TextStyle(color: Colors.white60),
        ),
      );
    }

    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () async {
              await widget.storage.clearHistory();
              _reload();
            },
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Hapus Semua'),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _history.length,
            itemBuilder: (context, index) {
              final item = _history[index];
              final mins = item.positionSeconds ~/ 60;
              final secs = (item.positionSeconds % 60).toString().padLeft(2, '0');
              return Card(
                color: const Color(0xFF171722),
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: item.poster.isNotEmpty
                        ? Image.network(
                            item.poster,
                            width: 48,
                            height: 64,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            width: 48,
                            height: 64,
                            color: const Color(0xFF262638),
                          ),
                  ),
                  title: Text(
                    item.animeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    'Episode ${item.episodeNumber} • $mins:$secs',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  trailing: const Icon(Icons.play_arrow),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DetailScreen(
                          animeId: item.animeId,
                          api: widget.api,
                          storage: widget.storage,
                        ),
                      ),
                    );
                    _reload();
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
