import 'package:flutter/material.dart';
import '../models/anime_models.dart';
import '../services/shoanime_api.dart';
import '../services/shoanime_storage.dart';
import '../widgets/anime_card.dart';
import 'detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final ShoanimeApi api;
  final ShoanimeStorage storage;

  const HomeScreen({
    super.key,
    required this.api,
    required this.storage,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeFeed? _homeFeed;
  PagedAnimeResult? _categoryFeed;
  String _selectedCategory = 'home';
  bool _loading = true;
  String? _error;

  static const _categories = <MapEntry<String, String>>[
    MapEntry('home', 'Beranda'),
    MapEntry('top-airing', 'Top Airing'),
    MapEntry('most-popular', 'Populer'),
    MapEntry('recently-updated', 'Update Terbaru'),
    MapEntry('movie', 'Movie'),
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_selectedCategory == 'home') {
        final feed = await widget.api.getHome();
        if (!mounted) return;
        setState(() {
          _homeFeed = feed;
          _loading = false;
        });
      } else {
        final catFeed = await widget.api.getCategory(_selectedCategory, page: 1);
        if (!mounted) return;
        setState(() {
          _categoryFeed = catFeed;
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _openDetail(AnimeSummary anime) {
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE11D48), Color(0xFF7C3AED)],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'S',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Shoanime',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final entry = _categories[index];
                final selected = _selectedCategory == entry.key;
                return ChoiceChip(
                  label: Text(entry.value),
                  selected: selected,
                  onSelected: (_) {
                    if (_selectedCategory == entry.key) return;
                    setState(() => _selectedCategory = entry.key);
                    _loadData();
                  },
                );
              },
            ),
          ),
          Expanded(
            child: _buildBody(),
          ),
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 52, color: Colors.white54),
              const SizedBox(height: 12),
              Text(
                'Gagal terhubung ke backend Shoanime',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '${widget.api.baseUrl}\n$_error',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadData,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_selectedCategory != 'home') {
      final items = _categoryFeed?.animes ?? [];
      return RefreshIndicator(
        onRefresh: _loadData,
        child: GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: 0.56,
            crossAxisSpacing: 12,
            mainAxisSpacing: 16,
          ),
          itemCount: items.length,
          itemBuilder: (_, index) => AnimeCard(
            anime: items[index],
            onTap: () => _openDetail(items[index]),
          ),
        ),
      );
    }

    final feed = _homeFeed;
    if (feed == null) return const SizedBox.shrink();

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (feed.spotlightAnimes.isNotEmpty) _buildSpotlight(feed.spotlightAnimes),
          if (feed.trendingAnimes.isNotEmpty)
            _buildHorizontalSection('Sedang Tren', feed.trendingAnimes),
          if (feed.latestEpisodeAnimes.isNotEmpty)
            _buildHorizontalSection('Episode Terbaru', feed.latestEpisodeAnimes),
          if (feed.top10Today.isNotEmpty)
            _buildHorizontalSection('Top 10 Hari Ini', feed.top10Today),
          if (feed.top10Week.isNotEmpty)
            _buildHorizontalSection('Top 10 Minggu Ini', feed.top10Week),
        ],
      ),
    );
  }

  Widget _buildSpotlight(List<AnimeSummary> spotlight) {
    return SizedBox(
      height: 240,
      child: PageView.builder(
        itemCount: spotlight.length,
        controller: PageController(viewportFraction: 0.92),
        itemBuilder: (context, index) {
          final anime = spotlight[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: InkWell(
              onTap: () => _openDetail(anime),
              borderRadius: BorderRadius.circular(18),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (anime.poster.isNotEmpty)
                      Image.network(
                        anime.poster,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            Container(color: const Color(0xFF1E1E2C)),
                      ),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black87],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE11D48),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'SPOTLIGHT #${anime.rank ?? index + 1}',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            anime.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (anime.description != null &&
                              anime.description!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                anime.description!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHorizontalSection(String title, List<AnimeSummary> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(
          height: 230,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, index) => AnimeCard(
              anime: items[index],
              onTap: () => _openDetail(items[index]),
            ),
          ),
        ),
      ],
    );
  }
}
