// ignore_for_file: depend_on_referenced_packages

import 'package:appmusic/app.dart';
import 'package:appmusic/models/audio_track.dart';
import 'package:appmusic/providers/app_controller.dart';
import 'package:appmusic/screens/favorites_screen.dart';
import 'package:appmusic/screens/help_support_screen.dart';
import 'package:appmusic/screens/history_screen.dart';
import 'package:appmusic/screens/library_screen.dart';
import 'package:appmusic/screens/playlists_screen.dart';
import 'package:appmusic/screens/settings_screen.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../support/fakes.dart';

class _PlayingFakeAudioHandler extends FakeAudioHandler {
  @override
  Future<void> playTracks(List<AudioTrack> tracks, int initialIndex) async {
    await super.playTracks(tracks, initialIndex);
    final selected = tracks[initialIndex];
    queue.add(tracks.map((t) => t.toMediaItem()).toList());
    mediaItem.add(selected.toMediaItem());
    playbackState.add(
      PlaybackState(
        playing: true,
        processingState: AudioProcessingState.ready,
        queueIndex: initialIndex,
      ),
    );
  }

  @override
  Future<void> pause() async {
    playbackState.add(playbackState.value.copyWith(playing: false));
  }

  @override
  Future<void> play() async {
    playbackState.add(playbackState.value.copyWith(playing: true));
  }
}

Future<AppController> _createController(List<AudioTrack> tracks) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final controller = AppController(
    audioHandler: _PlayingFakeAudioHandler(),
    libraryService: FakeLibraryService(tracks: tracks),
    downloadService: FakeDownloadService(),
  );
  await controller.initialize();
  await controller.completeOnboarding();
  return controller;
}

void main() {
  final sampleTracks = [
    track(101, title: 'Play To Win', artist: 'Trap Nation', dateAdded: 1000),
    track(102, title: 'Thunder', artist: 'Imagine Dragons', dateAdded: 900),
  ];

  testWidgets(
    'tapping a track in Minha Biblioteca shows the bottom mini-player bar and opens PlayerScreen on tap',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = await _createController(sampleTracks);
      addTearDown(controller.dispose);

      await tester.pumpWidget(MusicPlayShellApp(controller: controller));
      await tester.pumpAndSettle();

      // Open Perfil -> Minha Biblioteca (exact user flow)
      await tester.tap(find.text('Perfil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Minha Biblioteca'));
      await tester.pumpAndSettle();

      expect(find.text('Minha Biblioteca'), findsOneWidget);
      // Before playing, no mini-player controls exist on this screen
      expect(find.byTooltip('Pausar'), findsNothing);

      // Tap a song to play it
      await tester.tap(find.text('Play To Win'));
      await tester.pumpAndSettle();

      // Mini-player bar must be visible on Minha Biblioteca with playback controls
      expect(find.byTooltip('Pausar'), findsOneWidget);
      expect(find.byTooltip('Música anterior'), findsOneWidget);
      expect(find.byTooltip('Próxima música'), findsOneWidget);

      // Tapping pause toggles playback state inside the mini-player
      await tester.tap(find.byTooltip('Pausar'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Reproduzir'), findsOneWidget);

      // Tapping the mini-player opens PlayerScreen
      await tester.tap(find.text('Play To Win').last);
      await tester.pumpAndSettle();
      expect(find.text('Tocando agora'), findsOneWidget);
    },
  );

  testWidgets(
    'standalone LibraryScreen shows mini-player immediately when a track is already playing',
    (tester) async {
      final controller = await _createController(sampleTracks);
      addTearDown(controller.dispose);
      await controller.playTrack(sampleTracks.first);

      await tester.pumpWidget(
        MaterialApp(
          home: LibraryScreen(controller: controller, standalone: true),
        ),
      );
      await tester.pump();

      expect(find.byTooltip('Pausar'), findsOneWidget);
      expect(find.byTooltip('Próxima música'), findsOneWidget);

      await controller.audioHandler.pause();
      await tester.pump();
    },
  );

  testWidgets(
    'other standalone screens (Favorites, History, Playlists, PlaylistDetail, Settings, HelpSupport) also show the mini-player when playing',
    (tester) async {
      final controller = await _createController(sampleTracks);
      addTearDown(controller.dispose);
      await controller.toggleFavorite(sampleTracks.first);
      await controller.createPlaylist('Treino');
      await controller.addTrackToPlaylist('Treino', sampleTracks.first);
      await controller.playTrack(sampleTracks.first);

      final screens = <Widget>[
        FavoritesScreen(controller: controller),
        HistoryScreen(controller: controller),
        PlaylistsScreen(controller: controller, standalone: true),
        PlaylistDetailScreen(controller: controller, playlistName: 'Treino'),
        SettingsScreen(controller: controller, standalone: true),
        HelpSupportScreen(controller: controller),
      ];

      for (final screen in screens) {
        await tester.pumpWidget(MaterialApp(home: screen));
        await tester.pump();
        expect(
          find.byTooltip('Pausar'),
          findsOneWidget,
          reason: '${screen.runtimeType} should render the bottom mini-player',
        );
      }

      await controller.audioHandler.pause();
      await tester.pump();
    },
  );
}
