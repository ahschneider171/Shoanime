import 'package:flutter/material.dart';
import '../models/anime_models.dart';
import '../services/shoanime_api.dart';
import '../services/shoanime_storage.dart';
import 'player_screen.dart';

class DetailScreen extends StatefulWidget {
  final String animeId;
  final AnimeSummary? initialSummary;
  final ShoanimeApi api;
  final ShoanimeStorage storage;

  const DetailScreen({
    super.key,
    required this.animeId,
    this.initialSummary,
    required this.api,
    required this.storage,
  });

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  AnimeDetail? _detail;
  List<EpisodeItem> _episodes = [];
  bool _loading = true;
  String? _error;
  bool _inWatchlist = false;
  WatchHistoryItem? _history;

  @override
  void initState() {
    super.initState();
    _inWatchlist = widget.storage.isInWatchlist(widget.animeId);
    _history = widget.storage.getHistoryForAnime(widget.animeId);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.api.getAnimeDetail(widget.animeId),
        widget.api.getEpisodes(widget.animeId),
      ]);
      if (!mounted) return;
      setState(() {
        _detail = results[0] as AnimeDetail;
        _episodes = results[1] as List<EpisodeItem>;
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

  Future<void> _toggleWatchlist() async {
    final summary = _detail?.toSummary() ?? widget.initialSummary;
    if (summary == null) return;
    final added = await widget.storage.toggleWatchlist(summary);
    if (!mounted) return;
    setState(() => _inWatchlist = added);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added ? 'Ditambahkan ke Watchlist' : 'Dihapus dari Watchlist',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _playEpisode(int index, {int startSeconds = 0}) async {
    if (_episodes.isEmpty || index < 0 || index >= _episodes.length) return;
    final animeName = _detail?.name ?? widget.initialSummary?.name ?? 'Shoanime';
    final poster = _detail?.poster ?? widget.initialSummary?.poster ?? '';

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          animeId: widget.animeId,
          animeName: animeName,
          poster: poster,
          episodes: _episodes,
          initialIndex: index,
          initialPositionSeconds: startSeconds,
          api: widget.api,
          storage: widget.storage,
        ),
      ),
    );

    if (!mounted) return;
    setState(() {
      _history = widget.storage.getHistoryForAnime(widget.animeId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = _detail?.name ?? widget.initialSummary?.name ?? 'Detail Anime';
    final poster = _detail?.poster ?? widget.initialSummary?.poster ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            onPressed: _toggleWatchlist,
            icon: Icon(
              _inWatchlist ? Icons.bookmark : Icons.bookmark_border,
              color: _inWatchlist ? const Color(0xFFE11D48) : null,
            ),
            tooltip: 'Watchlist',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: poster.isNotEmpty
                              ? Image.network(
                                  poster,
                                  width: 120,
                                  height: 170,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  width: 120,
                                  height: 170,
                                  color: const Color(0xFF1E1E2C),
                                ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _detail?.name ?? title,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  if (_detail?.type != null)
                                    _infoChip(_detail!.type!),
                                  if (_detail?.quality != null)
                                    _infoChip(_detail!.quality!),
                                  if (_detail?.rating != null)
                                    _infoChip(_detail!.rating!),
                                  if (_detail?.status != null)
                                    _infoChip(_detail!.status!),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (_episodes.isNotEmpty)
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: () {
                                      if (_history != null) {
                                        final idx = _episodes.indexWhere(
                                          (e) =>
                                              e.episodeId ==
                                              _history!.episodeId,
                                        );
                                        if (idx >= 0) {
                                          _playEpisode(
                                            idx,
                                            startSeconds:
                                                _history!.positionSeconds,
                                          );
                                          return;
                                        }
                                      }
                                      _playEpisode(0);
                                    },
                                    icon: const Icon(Icons.play_arrow),
                                    label: Text(
                                      _history != null
                                          ? 'Lanjut Eps ${_history!.episodeNumber}'
                                          : 'Tonton Episode 1',
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (_detail != null && _detail!.genres.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _detail!.genres
                            .map(
                              (g) => Chip(
                                label: Text(g, style: const TextStyle(fontSize: 12)),
                                visualDensity: VisualDensity.compact,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 16),
                    const Text(
                      'Sinopsis',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _detail?.description ?? '-',
                      style: const TextStyle(color: Colors.white70, height: 1.4),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Daftar Episode (${_episodes.length})',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_episodes.isEmpty)
                      const Text(
                        'Belum ada episode tersedia.',
                        style: TextStyle(color: Colors.white60),
                      )
                    else
                      ...List.generate(_episodes.length, (index) {
                        final ep = _episodes[index];
                        final isLastWatched =
                            _history?.episodeId == ep.episodeId;
                        return Card(
                          color: isLastWatched
                              ? const Color(0xFF2B1829)
                              : const Color(0xFF171722),
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            onTap: () => _playEpisode(index),
                            leading: CircleAvatar(
                              backgroundColor: isLastWatched
                                  ? const Color(0xFFE11D48)
                                  : const Color(0xFF262638),
                              child: Text(
                                '${ep.number}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(
                              ep.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: ep.isFiller
                                ? const Text(
                                    'Filler',
                                    style: TextStyle(
                                      color: Colors.amber,
                                      fontSize: 11,
                                    ),
                                  )
                                : null,
                            trailing: const Icon(Icons.play_circle_outline),
                          ),
                        );
                      }),
                  ],
                ),
    );
  }

  Widget _infoChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF242436),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 11, color: Colors.white70),
      ),
    );
  }
}
