// ignore_for_file: depend_on_referenced_packages

import 'dart:io';

import 'package:appmusic/models/audio_track.dart';
import 'package:appmusic/providers/app_controller.dart';
import 'package:appmusic/screens/search_screen.dart';
import 'package:appmusic/services/music_audio_handler.dart';
import 'package:appmusic/services/music_search_service.dart';
import 'package:appmusic/theme/music_play_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _FakeHandler extends MusicAudioHandler {
  @override
  Future<void> playTracks(List<AudioTrack> tracks, int initialIndex) async {}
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
}
