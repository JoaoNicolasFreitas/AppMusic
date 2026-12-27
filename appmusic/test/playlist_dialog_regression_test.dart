// ignore_for_file: depend_on_referenced_packages

import 'package:appmusic/models/audio_track.dart';
import 'package:appmusic/providers/app_controller.dart';
import 'package:appmusic/screens/library_screen.dart';
import 'package:appmusic/screens/playlists_screen.dart';
import 'package:appmusic/services/music_audio_handler.dart';
import 'package:appmusic/theme/music_play_theme.dart';
import 'package:appmusic/widgets/text_input_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _FakeAudioHandler extends MusicAudioHandler {
  @override
  Future<void> playTracks(List<AudioTrack> tracks, int initialIndex) async {}
}

AppController _buildTestController(List<AudioTrack> tracks) {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final controller = AppController(audioHandler: _FakeAudioHandler());
  controller.tracks = tracks;
  return controller;
}

const _sampleTracks = [
  AudioTrack(
    id: 1,
    uri: 'content://media/external/audio/media/1',
    title: 'Play To Win',
    artist: 'Trap Nation',
    album: 'Trap Hits',
    duration: Duration(minutes: 3, seconds: 12),
  ),
  AudioTrack(
    id: 2,
    uri: 'content://media/external/audio/media/2',
    title: 'Thunder',
    artist: 'Imagine Dragons',
    album: 'Evolve',
    duration: Duration(minutes: 3, seconds: 7),
  ),
];

void main() {
  testWidgets(
    'creating a playlist does not throw disposed controller or _dependents.isEmpty during dialog exit animation and opens track picker',
    (tester) async {
      final controller = _buildTestController(_sampleTracks);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        AnimatedBuilder(
          animation: controller,
          builder: (context, _) => MaterialApp(
            theme: MusicPlayTheme.white(),
            home: Scaffold(body: PlaylistsScreen(controller: controller)),
          ),
        ),
      );

      await tester.tap(find.text('Criar playlist'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Treino Neon');
      await tester.tap(find.text('Salvar'));

      // Step frame-by-frame through the route exit animation where the old
      // synchronous textController.dispose() crashed EditableText.deactivate().
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        expect(tester.takeException(), isNull);
      }
      await tester.pumpAndSettle();

      expect(controller.catalog.playlists.containsKey('Treino Neon'), isTrue);
      // TrackPickerSheet opens automatically when library has songs
      expect(find.text('Adicionar músicas'), findsWidgets);

      // Select "Play To Win" and confirm
      await tester.tap(find.text('Play To Win'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('confirm_track_picker')));
      await tester.pumpAndSettle();

      expect(
        controller.tracksInPlaylist('Treino Neon').map((t) => t.id),
        [1],
      );
    },
  );

  testWidgets(
    'PlaylistDetailScreen updates reactively when adding or removing songs',
    (tester) async {
      final controller = _buildTestController(_sampleTracks);
      addTearDown(controller.dispose);
      await controller.createPlaylist('Anime Vibes');

      await tester.pumpWidget(
        MaterialApp(
          theme: MusicPlayTheme.white(),
          home: PlaylistDetailScreen(
            controller: controller,
            playlistName: 'Anime Vibes',
          ),
        ),
      );

      expect(find.text('Esta playlist está vazia'), findsOneWidget);

      await controller.addTrackToPlaylist('Anime Vibes', _sampleTracks.first);
      await tester.pumpAndSettle();

      expect(find.text('Play To Win'), findsOneWidget);
      expect(find.text('Esta playlist está vazia'), findsNothing);
    },
  );

  testWidgets('showProfileEditDialog safely submits name and handle', (
    tester,
  ) async {
    ({String name, String handle})? submitted;

    await tester.pumpWidget(
      MaterialApp(
        theme: MusicPlayTheme.white(),
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                submitted = await showProfileEditDialog(
                  context,
                  currentName: 'João Nicolas',
                  currentHandle: '@JoaoNicolasFreitas',
                );
              },
              child: const Text('Editar'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), 'Nicolas Dev');
    await tester.enterText(fields.at(1), '@nicolasdev');
    await tester.tap(find.text('Salvar'));

    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();

    expect(submitted?.name, 'Nicolas Dev');
    expect(submitted?.handle, '@nicolasdev');
  });

  testWidgets('LibraryScreen displays Músicas, Artistas, and Álbuns tabs', (
    tester,
  ) async {
    final controller = _buildTestController(_sampleTracks);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: MusicPlayTheme.white(),
        home: Scaffold(body: LibraryScreen(controller: controller)),
      ),
    );

    expect(find.text('Músicas'), findsOneWidget);
    expect(find.text('Artistas'), findsOneWidget);
    expect(find.text('Álbuns'), findsOneWidget);

    await tester.tap(find.text('Artistas'));
    await tester.pumpAndSettle();
    expect(find.text('Trap Nation'), findsOneWidget);
    expect(find.text('Imagine Dragons'), findsOneWidget);

    await tester.tap(find.text('Álbuns'));
    await tester.pumpAndSettle();
    expect(find.text('Trap Hits'), findsOneWidget);
    expect(find.text('Evolve'), findsOneWidget);
  });
}
