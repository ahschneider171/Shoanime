import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/anime_models.dart';

class ShoanimeApiException implements Exception {
  final String message;
  final int? statusCode;

  const ShoanimeApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ShoanimeApi {
  String baseUrl;
  final http.Client _client;

  ShoanimeApi({
    required this.baseUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

  String get _normalizedBaseUrl {
    final trimmed = baseUrl.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  Future<Map<String, dynamic>> _getJson(
    String path, {
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('$_normalizedBaseUrl$path')
        .replace(queryParameters: query);

    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 20));

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const ShoanimeApiException('Invalid JSON response from server');
    }

    if (response.statusCode >= 400 || decoded['success'] == false) {
      throw ShoanimeApiException(
        (decoded['message'] ?? 'Request failed (${response.statusCode})')
            .toString(),
        statusCode: response.statusCode,
      );
    }

    final data = decoded['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return decoded;
  }

  Future<bool> checkHealth() async {
    final uri = Uri.parse('$_normalizedBaseUrl/health');
    final response =
        await _client.get(uri).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) return false;
    final decoded = jsonDecode(response.body);
    return decoded is Map<String, dynamic> && decoded['status'] == 'ok';
  }

  Future<HomeFeed> getHome() async {
    final data = await _getJson('/api/home');
    return HomeFeed.fromJson(data);
  }

  Future<PagedAnimeResult> search(String query, {int page = 1}) async {
    final data = await _getJson(
      '/api/search',
      query: {'q': query, 'page': '$page'},
    );
    return PagedAnimeResult.fromJson(data);
  }

  Future<PagedAnimeResult> getCategory(String category, {int page = 1}) async {
    final data = await _getJson(
      '/api/category/$category',
      query: {'page': '$page'},
    );
    return PagedAnimeResult.fromJson(data);
  }

  Future<AnimeDetail> getAnimeDetail(String id) async {
    final data = await _getJson('/api/anime/$id');
    return AnimeDetail.fromJson(data);
  }

  Future<List<EpisodeItem>> getEpisodes(String animeId) async {
    final data = await _getJson('/api/anime/$animeId/episodes');
    final rawEpisodes = data['episodes'];
    if (rawEpisodes is! List) return [];
    return rawEpisodes
        .whereType<Map<String, dynamic>>()
        .map(EpisodeItem.fromJson)
        .toList();
  }

  Future<EpisodeServersResponse> getEpisodeServers(String episodeId) async {
    final data = await _getJson(
      '/api/episode/servers',
      query: {'episodeId': episodeId},
    );
    return EpisodeServersResponse.fromJson(data);
  }

  Future<EpisodeSourcesResponse> getEpisodeSources({
    required String episodeId,
    String server = 'hd-1',
    String category = 'sub',
  }) async {
    final data = await _getJson(
      '/api/episode/sources',
      query: {
        'episodeId': episodeId,
        'server': server,
        'category': category,
      },
    );
    return EpisodeSourcesResponse.fromJson(data);
  }

  Future<String> fetchSubtitleText(String url) async {
    final response = await _client
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw ShoanimeApiException(
        'Failed to load subtitle (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }
    return utf8.decode(response.bodyBytes, allowMalformed: true);
  }
}
