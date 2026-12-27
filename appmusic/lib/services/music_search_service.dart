import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../models/audio_track.dart';

typedef OnlineSearchFetcher =
    Future<List<OnlineTrackResult>> Function(String query);

class OnlineTrackResult {
  const OnlineTrackResult({
    required this.videoId,
    required this.title,
    required this.artist,
    required this.sourceUrl,
    this.thumbnailUrl,
    this.duration,
  });

  final String videoId;
  final String title;
  final String artist;
  final String sourceUrl;
  final String? thumbnailUrl;
  final Duration? duration;
}

class MusicSearchService {
  MusicSearchService({this.onlineFetcher});

  final OnlineSearchFetcher? onlineFetcher;

  static const List<String> _pipedInstances = [
    'https://api.piped.private.coffee',
    'https://pipedapi.ducks.party',
    'https://pipedapi.adminforge.de',
  ];

  List<AudioTrack> filterLocal(List<AudioTrack> tracks, String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return const [];
    return tracks
        .where(
          (track) =>
              track.title.toLowerCase().contains(normalized) ||
              track.artist.toLowerCase().contains(normalized) ||
              track.album.toLowerCase().contains(normalized),
        )
        .toList();
  }

  Future<List<OnlineTrackResult>> searchOnline(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return const [];

    try {
      final custom = onlineFetcher;
      if (custom != null) {
        return await custom(normalized);
      }

      final ytResults = await _searchYoutubeExplode(normalized);
      if (ytResults.isNotEmpty) return ytResults;

      return await _searchPiped(normalized);
    } catch (_) {
      return const [];
    }
  }

  Future<List<OnlineTrackResult>> _searchYoutubeExplode(String query) async {
    final yt = YoutubeExplode();
    try {
      final list = await yt.search
          .search(query)
          .timeout(const Duration(seconds: 7));
      final results = <OnlineTrackResult>[];
      for (final video in list.take(12)) {
        final id = video.id.value;
        results.add(
          OnlineTrackResult(
            videoId: id,
            title: video.title,
            artist: video.author.isEmpty
                ? 'Artista desconhecido'
                : video.author,
            sourceUrl: 'https://www.youtube.com/watch?v=$id',
            thumbnailUrl: 'https://i.ytimg.com/vi/$id/hqdefault.jpg',
            duration: video.duration,
          ),
        );
      }
      return results;
    } catch (_) {
      return const [];
    } finally {
      yt.close();
    }
  }

  Future<List<OnlineTrackResult>> _searchPiped(String query) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 4);
    try {
      final encoded = Uri.encodeQueryComponent(query);
      for (final host in _pipedInstances) {
        try {
          final req = await client
              .getUrl(Uri.parse('$host/search?q=$encoded&filter=videos'))
              .timeout(const Duration(seconds: 4));
          final resp = await req.close().timeout(const Duration(seconds: 4));
          if (resp.statusCode != 200) continue;
          final body = await utf8.decodeStream(resp);
          final decoded = jsonDecode(body);
          if (decoded is! Map) continue;
          final items = decoded['items'];
          if (items is! List) continue;
          final results = <OnlineTrackResult>[];
          for (final raw in items) {
            if (raw is! Map) continue;
            final urlPath = raw['url'] as String? ?? '';
            final match = RegExp(r'v=([a-zA-Z0-9_-]{11})').firstMatch(urlPath);
            final id = match?.group(1);
            if (id == null) continue;
            final durationSec = (raw['duration'] as num?)?.toInt();
            results.add(
              OnlineTrackResult(
                videoId: id,
                title: (raw['title'] as String?)?.trim() ?? 'Música',
                artist:
                    (raw['uploaderName'] as String?)?.trim() ??
                    'Artista desconhecido',
                sourceUrl: 'https://www.youtube.com/watch?v=$id',
                thumbnailUrl: 'https://i.ytimg.com/vi/$id/hqdefault.jpg',
                duration: durationSec != null && durationSec > 0
                    ? Duration(seconds: durationSec)
                    : null,
              ),
            );
            if (results.length >= 12) break;
          }
          if (results.isNotEmpty) return results;
        } catch (_) {
          continue;
        }
      }
      return const [];
    } finally {
      client.close();
    }
  }
}
