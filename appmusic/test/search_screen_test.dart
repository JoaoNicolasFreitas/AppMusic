// ignore_for_file: depend_on_referenced_packages

import 'dart:io';

import 'package:appmusic/models/audio_track.dart';
import 'package:appmusic/models/download_preview.dart';
import 'package:appmusic/providers/app_controller.dart';
import 'package:appmusic/screens/search_screen.dart';
import 'package:appmusic/services/music_audio_handler.dart';
import 'package:appmusic/services/music_search_service.dart';
import 'package:appmusic/theme/music_play_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'support/fakes.dart';

class _FakeHandler extends MusicAudioHandler {
  @override
  Future<void> playTracks(List<AudioTrack> tracks, int initialIndex) async {}
}

class _StubFormatDownloadService extends FakeDownloadService {
  _StubFormatDownloadService(this.preview);

  final DownloadPreview preview;

  @override
  Future<DownloadPreview> resolve(String sourceUrl) async => preview;
}

void main() {
  const localTracks = [
    AudioTrack(
      id: 10,
      uri: 'content://media/external/audio/media/10',
      title: 'Blue Bird Opening',
      artist: 'Anime Hits',
      album: 'Naruto OST',
      duration: Duration(minutes: 3, seconds: 35),
    ),
    AudioTrack(
      id: 11,
      uri: 'content://media/external/audio/media/11',
      title: 'Play To Win',
      artist: 'Trap Nation',
      album: 'Downloads',
      duration: Duration(minutes: 3, seconds: 10),
    ),
  ];

  test('MusicSearchService.filterLocal matches title, artist, and album', () {
    final service = MusicSearchService();
    final matched = service.filterLocal(localTracks, 'anime');
    expect(matched.map((t) => t.id), [10]);
  });

  test('MusicSearchService.searchOnline returns empty list gracefully when offline', () async {
    final service = MusicSearchService(
      onlineFetcher: (_) async => throw const SocketException('Sem internet'),
    );
    final results = await service.searchOnline('Trap');
    expect(results, isEmpty);
  });

  testWidgets(
    'SearchScreen renders popular chips, categories grid, and filters hybrid results when tapping Anime chip',
    (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final controller = AppController(audioHandler: _FakeHandler());
      controller.tracks = localTracks;
      addTearDown(controller.dispose);

      final searchService = MusicSearchService(
        onlineFetcher: (query) async => [
          OnlineTrackResult(
            videoId: 'dQw4w9WgXcQ',
            title: 'Unravel Tokyo Ghoul ($query)',
            artist: 'TK',
            sourceUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
            thumbnailUrl: 'https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
            duration: const Duration(minutes: 3, seconds: 58),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MusicPlayTheme.white(),
          home: Scaffold(
            body: SearchScreen(
              controller: controller,
              searchService: searchService,
            ),
          ),
        ),
      );

      expect(find.text('Buscas populares'), findsOneWidget);
      expect(find.text('Categorias'), findsOneWidget);
      expect(find.text('Novidades'), findsOneWidget);
      expect(find.text('Pop'), findsOneWidget);
      expect(find.text('Games'), findsOneWidget);

      // Tap the popular chip "Trap"
      await tester.tap(find.widgetWithText(ActionChip, 'Trap'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      // Both local match ("Play To Win") and online result ("Unravel Tokyo Ghoul (Trap)") render
      expect(find.text('Play To Win'), findsOneWidget);
      expect(find.text('Unravel Tokyo Ghoul (Trap)'), findsOneWidget);
    },
  );

  testWidgets(
    'tapping download on an online search result lets the user choose Audio or MP4 format',
    (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final downloads = _StubFormatDownloadService(
        const DownloadPreview(
          sourceUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
          title: 'Unravel Tokyo Ghoul',
          artist: 'TK',
          isYouTube: true,
          options: [
            DownloadAudioOption(
              id: 'yt_mweb_audio_18',
              label: '🎵 Áudio M4A / AAC (~3 MB)',
              downloadUrl: 'https://cdn.example.com/audio.mp4',
              extension: 'm4a',
              estimatedBytes: 3000000,
            ),
            DownloadAudioOption(
              id: 'yt_mweb_video_18',
              label: '🎬 Vídeo MP4 · 360p',
              downloadUrl: 'https://cdn.example.com/video.mp4',
              extension: 'mp4',
              estimatedBytes: 12000000,
            ),
          ],
        ),
      );
      final controller = AppController(
        audioHandler: _FakeHandler(),
        downloadService: downloads,
      );
      addTearDown(controller.dispose);

      final searchService = MusicSearchService(
        onlineFetcher: (_) async => const [
          OnlineTrackResult(
            videoId: 'dQw4w9WgXcQ',
            title: 'Unravel Tokyo Ghoul',
            artist: 'TK',
            sourceUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MusicPlayTheme.white(),
          home: Scaffold(
            body: SearchScreen(
              controller: controller,
              searchService: searchService,
            ),
          ),
        ),
      );

      await tester.tap(find.widgetWithText(ActionChip, 'Anime'));
      await tester.pumpAndSettle();

      // Tapping the download arrow opens the format selector (Audio / MP4)
      await tester.tap(find.byTooltip('Baixar música ou vídeo'));
      await tester.pumpAndSettle();

      expect(find.text('Escolha o formato para download:'), findsOneWidget);
      expect(find.text('🎵 Áudio M4A / AAC (~3 MB)'), findsOneWidget);
      expect(find.text('🎬 Vídeo MP4 · 360p'), findsOneWidget);

      await tester.tap(find.text('🎬 Vídeo MP4 · 360p'));
      await tester.pumpAndSettle();

      expect(downloads.enqueued, hasLength(1));
      expect(downloads.enqueued.single.option.extension, 'mp4');
    },
  );
}
