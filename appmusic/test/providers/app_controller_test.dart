import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:appmusic/models/download_job.dart';
import 'package:appmusic/providers/app_controller.dart';

import '../support/fakes.dart';

void main() {
  late SharedPreferencesAsync prefs;
  late FakeLibraryService library;
  late FakeDeletionService deletion;
  late FakeDownloadService downloads;
  late FakeAudioHandler player;

  AppController buildController() => AppController(
    audioHandler: player,
    libraryService: library,
    deletionService: deletion,
    preferences: prefs,
    downloadService: downloads,
  );

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
    library = FakeLibraryService(tracks: [track(1), track(2), track(3)]);
    deletion = FakeDeletionService();
    downloads = FakeDownloadService();
    player = FakeAudioHandler();
  });

  group('initialize', () {
    test('restores favorites, playlists and theme saved earlier', () async {
      // RN-15
      await prefs.setString('favorites', '["1","3"]');
      await prefs.setString('playlists', '{"Treino":["3","1"]}');
      await prefs.setBool('dark_theme', false);

      final controller = buildController();
      await controller.initialize();

      expect(controller.isDarkTheme, isFalse);
      expect(idsOf(controller.favorites), [1, 3]);
      expect(idsOf(controller.tracksInPlaylist('Treino')), [3, 1]);
      expect(idsOf(controller.tracks), [1, 2, 3]);
    });

    test('defaults to dark theme and empty catalog on first run', () async {
      final controller = buildController();
      await controller.initialize();

      expect(controller.isDarkTheme, isTrue);
      expect(controller.catalog.favorites, isEmpty);
      expect(controller.catalog.playlists, isEmpty);
    });

    test('ignores malformed playlist entries and non-string ids', () async {
      await prefs.setString('playlists', '{"A":["1",2,"3"],"B":"x"}');

      final controller = buildController();
      await controller.initialize();

      expect(controller.catalog.playlists, {
        'A': ['1', '3'],
      });
    });

    test(
      'corrupted saved data does not stop the library from loading',
      () async {
        await prefs.setString('favorites', '{"nao":"lista"}');

        final controller = buildController();
        await controller.initialize();

        expect(idsOf(controller.tracks), [1, 2, 3]);
        expect(controller.catalog.favorites, isEmpty);
      },
    );

    test(
      'corrupted saved data warning is still visible after startup',
      () async {
        await prefs.setString('favorites', '{"nao":"lista"}');

        final controller = buildController();
        await controller.initialize();

        expect(
          controller.errorMessage,
          contains('Não foi possível carregar os dados salvos'),
        );
      },
      skip: 'B-10: refreshLibrary apaga o aviso de dados corrompidos',
    );
  });

  group('refreshLibrary', () {
    test('without permission it does not scan and flags the denial', () async {
      // RN-05
      library.permissionGranted = false;
      final controller = buildController();

      await controller.refreshLibrary();

      expect(library.scanCount, 0);
      expect(controller.permissionDenied, isTrue);
      expect(controller.tracks, isEmpty);
      expect(controller.isLoading, isFalse);
    });

    test('granting permission later clears the denial flag', () async {
      library.permissionGranted = false;
      final controller = buildController();
      await controller.refreshLibrary();

      library.permissionGranted = true;
      await controller.refreshLibrary();

      expect(controller.permissionDenied, isFalse);
      expect(idsOf(controller.tracks), [1, 2, 3]);
    });

    test('scan failure keeps previous tracks and reports the error', () async {
      final controller = buildController();
      await controller.refreshLibrary();

      library.scanError = Exception('MediaStore indisponível');
      await controller.refreshLibrary();

      expect(idsOf(controller.tracks), [1, 2, 3]);
      expect(
        controller.errorMessage,
        'Não foi possível ler a biblioteca: Exception: MediaStore indisponível',
      );
      expect(controller.isLoading, isFalse);
    });
  });

  group('favorites and playlists', () {
    test('toggleFavorite saves the list and toggles back off', () async {
      final controller = buildController();
      await controller.initialize();

      await controller.toggleFavorite(track(2));
      expect(jsonDecode((await prefs.getString('favorites'))!), ['2']);
      expect(idsOf(controller.favorites), [2]);

      await controller.toggleFavorite(track(2));
      expect(jsonDecode((await prefs.getString('favorites'))!), isEmpty);
      expect(controller.favorites, isEmpty);
    });

    test('favorites hide ids that are no longer in the library', () async {
      // RN-01
      await prefs.setString('favorites', '["2","99"]');
      final controller = buildController();
      await controller.initialize();

      expect(idsOf(controller.favorites), [2]);
      expect(controller.catalog.favorites, containsAll(['2', '99']));
    });

    test('playlist changes survive an app restart', () async {
      final first = buildController();
      await first.initialize();
      await first.createPlaylist('  Estrada ');
      await first.addTracksToPlaylist('Estrada', [track(3), track(1)]);
      await first.toggleTrackInPlaylist('Estrada', track(2));
      await first.renamePlaylist('Estrada', 'Viagem');

      final second = buildController();
      await second.initialize();

      expect(second.catalog.playlists.keys, ['Viagem']);
      expect(idsOf(second.tracksInPlaylist('Viagem')), [3, 1, 2]);
    });

    test('deleted playlist is gone after restart', () async {
      final first = buildController();
      await first.initialize();
      await first.createPlaylist('Velha');
      await first.deletePlaylist('Velha');

      final second = buildController();
      await second.initialize();

      expect(second.catalog.playlists, isEmpty);
    });

    test('adding only duplicates returns zero', () async {
      // RN-12
      final controller = buildController();
      await controller.initialize();
      await controller.createPlaylist('P');
      await controller.addTracksToPlaylist('P', [track(1)]);

      expect(await controller.addTracksToPlaylist('P', [track(1)]), 0);
      expect(
        await controller.addTracksToPlaylist('P', [track(1), track(2)]),
        1,
      );
    });

    test('invalid playlist name throws and saves nothing', () async {
      // RN-10
      final controller = buildController();
      await controller.initialize();

      await expectLater(controller.createPlaylist('   '), throwsArgumentError);
      expect(await prefs.getString('playlists'), isNull);
    });
  });

  group('deleteTrack', () {
    test(
      'when Android refuses, the track keeps its favorites and playlists',
      () async {
        // RN-06
        final controller = buildController();
        await controller.initialize();
        await controller.toggleFavorite(track(2));
        await controller.createPlaylist('P');
        await controller.toggleTrackInPlaylist('P', track(2));
        final scansBefore = library.scanCount;
        deletion.result = false;

        final deleted = await controller.deleteTrack(track(2));

        expect(deleted, isFalse);
        expect(deletion.requestedIds, [2]);
        expect(controller.catalog.favorites, {'2'});
        expect(controller.catalog.playlists['P'], ['2']);
        expect(library.scanCount, scansBefore);
      },
    );

    test(
      'when confirmed, it is removed everywhere and the library reloads',
      () async {
        // RN-06
        final controller = buildController();
        await controller.initialize();
        await controller.toggleFavorite(track(2));
        await controller.createPlaylist('P');
        await controller.addTracksToPlaylist('P', [track(1), track(2)]);
        library.tracks = [track(1), track(3)];

        final deleted = await controller.deleteTrack(track(2));

        expect(deleted, isTrue);
        expect(controller.catalog.favorites, isEmpty);
        expect(controller.catalog.playlists['P'], ['1']);
        expect(jsonDecode((await prefs.getString('playlists'))!), {
          'P': ['1'],
        });
        expect(idsOf(controller.tracks), [1, 3]);
      },
    );
  });

  group('playTrack', () {
    test('plays the whole library starting at the chosen track', () async {
      final controller = buildController();
      await controller.initialize();

      await controller.playTrack(track(2));

      expect(player.played, hasLength(1));
      expect(idsOf(player.played.single.tracks), [1, 2, 3]);
      expect(player.played.single.index, 1);
    });

    test('plays from the given queue when provided', () async {
      final controller = buildController();
      await controller.initialize();

      await controller.playTrack(track(1), fromQueue: [track(3), track(1)]);

      expect(idsOf(player.played.single.tracks), [3, 1]);
      expect(player.played.single.index, 1);
    });

    test('a track missing from the queue is rejected', () async {
      // RN-20
      final controller = buildController();
      await controller.initialize();

      await expectLater(
        controller.playTrack(track(99)),
        throwsA(isA<StateError>()),
      );
      expect(player.played, isEmpty);
    });
  });

  test('toggleTheme flips and saves the preference', () async {
    final controller = buildController();
    await controller.initialize();

    await controller.toggleTheme();

    expect(controller.isDarkTheme, isFalse);
    expect(await prefs.getBool('dark_theme'), isFalse);
  });

  group('downloads', () {
    test('a completed download reloads the library', () async {
      final controller = buildController();
      await controller.initialize();
      final scansBefore = library.scanCount;

      downloads.emit([
        job(1, status: DownloadJobStatus.completed, mediaId: 50),
      ]);
      await settle();

      expect(library.scanCount, scansBefore + 1);
      controller.dispose();
    });

    test(
      'progress of another download does not reload the library',
      () async {
        final controller = buildController();
        await controller.initialize();
        final done = job(1, status: DownloadJobStatus.completed, mediaId: 50);
        downloads.emit([done]);
        await settle();
        final scansBefore = library.scanCount;

        for (final progress in [0.2, 0.5, 0.8]) {
          downloads.emit([
            done,
            job(2, status: DownloadJobStatus.running, progress: progress),
          ]);
          await settle();
        }

        expect(library.scanCount, scansBefore);
        controller.dispose();
      },
      skip: 'B-01: qualquer notificação relê a biblioteca se houver job concluído',
    );
  });
}
