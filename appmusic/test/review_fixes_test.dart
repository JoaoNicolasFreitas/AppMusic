// ignore_for_file: depend_on_referenced_packages

import 'dart:typed_data';

import 'package:appmusic/app.dart';
import 'package:appmusic/models/audio_track.dart';
import 'package:appmusic/models/download_job.dart';
import 'package:appmusic/providers/app_controller.dart';
import 'package:appmusic/screens/onboarding_screen.dart';
import 'package:appmusic/screens/search_screen.dart';
import 'package:appmusic/screens/settings_screen.dart';
import 'package:appmusic/services/download_service.dart';
import 'package:appmusic/services/music_audio_handler.dart';
import 'package:appmusic/services/music_search_service.dart';
import 'package:appmusic/theme/music_play_theme.dart';
import 'package:appmusic/widgets/artwork_tile.dart';
import 'package:appmusic/widgets/text_input_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _StubHandler extends MusicAudioHandler {
  @override
  Future<void> playTracks(List<AudioTrack> tracks, int initialIndex) async {}
}

class _StubDownloads extends DownloadService {
  _StubDownloads(List<DownloadJob> initialJobs) {
    jobs = initialJobs;
  }

  @override
  Future<void> initialize() async {}
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    ArtworkTile.clearCache();
  });

  testWidgets(
    'review_fix_1: controller notifications do not re-query null ArtworkTile until cache is evicted',
    (tester) async {
      final controller = AppController(audioHandler: _StubHandler());
      addTearDown(controller.dispose);
      var queryCount = 0;

      const track = AudioTrack(
        id: 55,
        uri: 'content://media/external/audio/media/55',
        title: 'No Cover Song',
        artist: 'Artist',
        album: 'Album',
        duration: Duration(minutes: 3),
      );

      Future<Uint8List?> loader(int id) async {
        queryCount++;
        return null;
      }

      await tester.pumpWidget(
        MaterialApp(
          theme: MusicPlayTheme.white(),
          home: AnimatedBuilder(
            animation: controller,
            builder: (context, _) => Scaffold(
              body: ArtworkTile(
                track: track,
                size: 52,
                artworkLoader: loader,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(queryCount, 1);

      // Simulate 5-second listening timer ticks notifying controller listeners
      controller.clearError();
      await tester.pumpAndSettle();
      controller.clearError();
      await tester.pumpAndSettle();
      expect(queryCount, 1);

      // Explicit eviction allows re-querying
      ArtworkTile.evict(55);
      controller.clearError();
      await tester.pumpAndSettle();
      expect(queryCount, 2);
    },
  );

  testWidgets(
    'review_fix_2: rapid double submit on TextInputDialog does not pop underlying route',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: MusicPlayTheme.white(),
          home: Builder(
            builder: (rootContext) => Scaffold(
              body: ElevatedButton(
                onPressed: () => Navigator.of(rootContext).push(
                  MaterialPageRoute<void>(
                    builder: (subContext) => Scaffold(
                      appBar: AppBar(title: const Text('Rota Filha')),
                      body: ElevatedButton(
                        onPressed: () => showTextInputDialog(
                          subContext,
                          title: 'Criar playlist',
                          label: 'Nome',
                        ),
                        child: const Text('Abrir Dialogo'),
                      ),
                    ),
                  ),
                ),
                child: const Text('Ir para Filha'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Ir para Filha'));
      await tester.pumpAndSettle();
      expect(find.text('Rota Filha'), findsOneWidget);

      await tester.tap(find.text('Abrir Dialogo'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Minha Playlist');
      // Two callbacks delivered in the same frame before rebuild disables pointer
      final saveButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Salvar'),
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      saveButton.onPressed?.call();
      await tester.pumpAndSettle();

      // Underlying pushed route must still be on screen!
      expect(find.text('Rota Filha'), findsOneWidget);
    },
  );

  testWidgets(
    'review_fix_3: SettingsScreen does not expose contrast-breaking light theme toggle',
    (tester) async {
      final controller = AppController(audioHandler: _StubHandler());
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: MusicPlayTheme.white(),
          home: SettingsScreen(controller: controller, standalone: true),
        ),
      );

      expect(find.byType(SwitchListTile), findsNothing);
    },
  );

  testWidgets(
    'review_fix_4: deleted downloaded song in SearchScreen resets to download button instead of stale checkmark',
    (tester) async {
      final controller = AppController(
        audioHandler: _StubHandler(),
        downloadService: _StubDownloads([
          const DownloadJob(
            id: 1,
            sourceUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
            title: 'Deleted Track',
            status: DownloadJobStatus.completed,
            progress: 1.0,
            createdAt: 100,
            mediaId: 999, // No longer in controller.tracks!
          ),
        ]),
      );
      controller.tracks = const [];
      addTearDown(controller.dispose);

      final searchService = MusicSearchService(
        onlineFetcher: (_) async => const [
          OnlineTrackResult(
            videoId: 'dQw4w9WgXcQ',
            title: 'Deleted Track',
            artist: 'Artist',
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

      await tester.tap(find.widgetWithText(ActionChip, 'Trap'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.arrow_downward_rounded), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsNothing);
    },
  );

  test(
    'review_fix_5: safePlayTrack on missing track reports error cleanly without throwing uncaught StateError',
    () async {
      final controller = AppController(audioHandler: _StubHandler());
      addTearDown(controller.dispose);
      controller.tracks = const [];

      const ghost = AudioTrack(
        id: 404,
        uri: 'content://media/external/audio/media/404',
        title: 'Ghost',
        artist: 'None',
        album: 'None',
        duration: Duration(minutes: 2),
      );

      await controller.safePlayTrack(ghost);
      expect(controller.errorMessage, contains('não está mais disponível'));
    },
  );

  testWidgets(
    'review_fix_6: OnboardingScreen does not overflow on compact 320x480 screen with 1.3x text scale',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: MusicPlayTheme.white(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: OnboardingScreen(onFinish: () {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('1 / 3'), findsOneWidget);
      expect(find.byType(MusicPlayShellApp), findsNothing);
    },
  );
}
