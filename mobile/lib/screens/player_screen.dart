import 'dart:async';
import 'package:chewie/chewie.dart' hide SubtitleTrack;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/anime_models.dart';
import '../services/shoanime_api.dart';
import '../services/shoanime_storage.dart';
import '../utils/vtt_parser.dart';

class PlayerScreen extends StatefulWidget {
  final String animeId;
  final String animeName;
  final String poster;
  final List<EpisodeItem> episodes;
  final int initialIndex;
  final int initialPositionSeconds;
  final ShoanimeApi api;
  final ShoanimeStorage storage;

  const PlayerScreen({
    super.key,
    required this.animeId,
    required this.animeName,
    required this.poster,
    required this.episodes,
    required this.initialIndex,
    this.initialPositionSeconds = 0,
    required this.api,
    required this.storage,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late int _currentIndex;
  String _category = 'sub';
  String _selectedServer = 'hd-1';

  EpisodeServersResponse? _servers;
  EpisodeSourcesResponse? _sourcesResponse;
  SubtitleTrack? _selectedTrack;
  List<Subtitle> _chewieSubtitles = [];

  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  Timer? _progressTimer;

  bool _loading = true;
  String? _error;
  bool _showSkipIntro = false;

  EpisodeItem get _currentEpisode => widget.episodes[_currentIndex];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WakelockPlus.enable();
    _loadEpisode(seekToSeconds: widget.initialPositionSeconds);
  }

  @override
  void dispose() {
    _saveProgress();
    _progressTimer?.cancel();
    _disposePlayers();
    WakelockPlus.disable();
    super.dispose();
  }

  Future<void> _disposePlayers() async {
    _videoController?.removeListener(_onVideoTick);
    _chewieController?.dispose();
    _chewieController = null;
    await _videoController?.dispose();
    _videoController = null;
  }

  Future<void> _loadEpisode({
    int seekToSeconds = 0,
    bool reloadServers = true,
  }) async {
    setState(() {
      _loading = true;
      _error = null;
      _showSkipIntro = false;
    });

    await _disposePlayers();

    try {
      if (reloadServers) {
        final servers =
            await widget.api.getEpisodeServers(_currentEpisode.episodeId);
        _servers = servers;

        final activeList = _serversForCategory(_category);
        if (activeList.isEmpty) {
          if (_category == 'sub' && servers.dub.isNotEmpty) {
            _category = 'dub';
          } else if (_category == 'dub' && servers.sub.isNotEmpty) {
            _category = 'sub';
          }
        }

        final available = _serversForCategory(_category);
        if (available.isNotEmpty &&
            !available.any((s) => s.serverName == _selectedServer)) {
          _selectedServer = available.first.serverName;
        }
      }

      final sources = await widget.api.getEpisodeSources(
        episodeId: _currentEpisode.episodeId,
        server: _selectedServer,
        category: _category,
      );

      if (sources.sources.isEmpty) {
        throw const ShoanimeApiException(
          'Tidak ada stream HLS yang ditemukan untuk server ini.',
        );
      }

      _sourcesResponse = sources;
      _selectedTrack = _pickDefaultSubtitle(sources.tracks);
      _chewieSubtitles = await _loadSubtitles(_selectedTrack);

      final streamUrl = sources.sources.first.url;
      final videoCtrl = VideoPlayerController.networkUrl(Uri.parse(streamUrl));
      await videoCtrl.initialize();

      if (seekToSeconds > 0 && seekToSeconds < videoCtrl.value.duration.inSeconds) {
        await videoCtrl.seekTo(Duration(seconds: seekToSeconds));
      }

      videoCtrl.addListener(_onVideoTick);

      final chewieCtrl = ChewieController(
        videoPlayerController: videoCtrl,
        autoPlay: true,
        allowFullScreen: true,
        allowMuting: true,
        allowPlaybackSpeedChanging: true,
        showSubtitles: _chewieSubtitles.isNotEmpty,
        subtitle: Subtitles(_chewieSubtitles),
        subtitleBuilder: (context, subtitle) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.72),
            borderRadius: BorderRadius.circular(6),
          ),
          child: subtitle is InlineSpan
              ? RichText(text: subtitle, textAlign: TextAlign.center)
              : Text(
                  subtitle.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
        ),
      );

      _progressTimer?.cancel();
      _progressTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _saveProgress(),
      );

      if (!mounted) {
        chewieCtrl.dispose();
        await videoCtrl.dispose();
        return;
      }

      setState(() {
        _videoController = videoCtrl;
        _chewieController = chewieCtrl;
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

  void _onVideoTick() {
    final vc = _videoController;
    final src = _sourcesResponse;
    if (vc == null || src == null || !vc.value.isInitialized) return;

    final pos = vc.value.position.inSeconds;
    final start = src.introStart;
    final end = src.introEnd;
    final shouldShow =
        start != null && end != null && end > start && pos >= start && pos < end;

    if (shouldShow != _showSkipIntro && mounted) {
      setState(() => _showSkipIntro = shouldShow);
    }
  }

  List<EpisodeServer> _serversForCategory(String cat) {
    final s = _servers;
    if (s == null) return [];
    switch (cat) {
      case 'dub':
        return s.dub;
      case 'raw':
        return s.raw;
      default:
        return s.sub;
    }
  }

  SubtitleTrack? _pickDefaultSubtitle(List<SubtitleTrack> tracks) {
    if (tracks.isEmpty) return null;
    for (final t in tracks) {
      if (t.label.toLowerCase().contains('indones')) return t;
    }
    for (final t in tracks) {
      if (t.isDefault || t.label.toLowerCase().contains('english')) return t;
    }
    return tracks.first;
  }

  Future<List<Subtitle>> _loadSubtitles(SubtitleTrack? track) async {
    if (track == null) return [];
    try {
      final raw = await widget.api.fetchSubtitleText(track.file);
      final cues = VttParser.parse(raw);
      return List.generate(
        cues.length,
        (i) => Subtitle(
          index: i,
          start: cues[i].start,
          end: cues[i].end,
          text: cues[i].text,
        ),
      );
    } catch (_) {
      return [];
    }
  }

  Future<void> _switchSubtitle(SubtitleTrack? track) async {
    final vc = _videoController;
    final currentPos = vc?.value.position ?? Duration.zero;
    final wasPlaying = vc?.value.isPlaying ?? true;

    setState(() {
      _selectedTrack = track;
    });

    final subs = await _loadSubtitles(track);
    if (!mounted || vc == null) return;

    _chewieController?.dispose();
    _chewieSubtitles = subs;
    _chewieController = ChewieController(
      videoPlayerController: vc,
      autoPlay: wasPlaying,
      startAt: currentPos,
      allowFullScreen: true,
      allowMuting: true,
      allowPlaybackSpeedChanging: true,
      showSubtitles: subs.isNotEmpty,
      subtitle: Subtitles(subs),
      subtitleBuilder: (context, subtitle) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.72),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          subtitle.toString(),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 15),
        ),
      ),
    );
    setState(() {});
  }

  Future<void> _saveProgress() async {
    final vc = _videoController;
    if (vc == null || !vc.value.isInitialized) return;
    await widget.storage.upsertHistory(
      WatchHistoryItem(
        animeId: widget.animeId,
        animeName: widget.animeName,
        poster: widget.poster,
        episodeId: _currentEpisode.episodeId,
        episodeNumber: _currentEpisode.number,
        episodeTitle: _currentEpisode.title,
        positionSeconds: vc.value.position.inSeconds,
        updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeServers = _serversForCategory(_category);
    final tracks = _sourcesResponse?.tracks ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.animeName} • Eps ${_currentEpisode.number}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Column(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              color: Colors.black,
              child: Stack(
                children: [
                  if (_loading)
                    const Center(child: CircularProgressIndicator())
                  else if (_error != null)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              style: const TextStyle(fontSize: 12),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 10),
                            FilledButton(
                              onPressed: () => _loadEpisode(),
                              child: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (_chewieController != null)
                    Chewie(controller: _chewieController!),
                  if (_showSkipIntro && _sourcesResponse?.introEnd != null)
                    Positioned(
                      right: 14,
                      bottom: 52,
                      child: FilledButton.tonal(
                        onPressed: () {
                          _videoController?.seekTo(
                            Duration(seconds: _sourcesResponse!.introEnd!),
                          );
                        },
                        child: const Text('Skip Intro'),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Episode ${_currentEpisode.number}: ${_currentEpisode.title}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _currentIndex > 0
                            ? () {
                                _saveProgress();
                                setState(() => _currentIndex--);
                                _loadEpisode();
                              }
                            : null,
                        icon: const Icon(Icons.skip_previous),
                        label: const Text('Sebelumnya'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _currentIndex < widget.episodes.length - 1
                            ? () {
                                _saveProgress();
                                setState(() => _currentIndex++);
                                _loadEpisode();
                              }
                            : null,
                        icon: const Icon(Icons.skip_next),
                        label: const Text('Berikutnya'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Audio / Kategori',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    if ((_servers?.sub.isNotEmpty ?? true))
                      ChoiceChip(
                        label: const Text('SUB'),
                        selected: _category == 'sub',
                        onSelected: (_) {
                          if (_category == 'sub') return;
                          setState(() => _category = 'sub');
                          _loadEpisode(
                            seekToSeconds:
                                _videoController?.value.position.inSeconds ?? 0,
                            reloadServers: false,
                          );
                        },
                      ),
                    if ((_servers?.dub.isNotEmpty ?? false))
                      ChoiceChip(
                        label: const Text('DUB'),
                        selected: _category == 'dub',
                        onSelected: (_) {
                          if (_category == 'dub') return;
                          setState(() => _category = 'dub');
                          _loadEpisode(
                            seekToSeconds:
                                _videoController?.value.position.inSeconds ?? 0,
                            reloadServers: false,
                          );
                        },
                      ),
                  ],
                ),
                if (activeServers.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Server Streaming',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: activeServers.map((srv) {
                      return ChoiceChip(
                        label: Text(srv.serverName.toUpperCase()),
                        selected: _selectedServer == srv.serverName,
                        onSelected: (_) {
                          if (_selectedServer == srv.serverName) return;
                          setState(() => _selectedServer = srv.serverName);
                          _loadEpisode(
                            seekToSeconds:
                                _videoController?.value.position.inSeconds ?? 0,
                            reloadServers: false,
                          );
                        },
                      );
                    }).toList(),
                  ),
                ],
                if (tracks.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Subtitle',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Mati'),
                        selected: _selectedTrack == null,
                        onSelected: (_) => _switchSubtitle(null),
                      ),
                      ...tracks.map((track) {
                        return ChoiceChip(
                          label: Text(track.label),
                          selected: _selectedTrack?.file == track.file,
                          onSelected: (_) => _switchSubtitle(track),
                        );
                      }),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
