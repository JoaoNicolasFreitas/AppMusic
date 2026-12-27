// ignore_for_file: depend_on_referenced_packages

import 'package:appmusic/app.dart';
import 'package:appmusic/models/audio_track.dart';
import 'package:appmusic/models/download_job.dart';
import 'package:appmusic/providers/app_controller.dart';
import 'package:appmusic/services/audio_library_service.dart';
import 'package:appmusic/services/download_service.dart';
import 'package:appmusic/services/music_audio_handler.dart';
import 'package:appmusic/widgets/artwork_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _StubAudioHandler extends MusicAudioHandler {
  @override
  Future<void> playTracks(List<AudioTrack> tracks, int initialIndex) async {}
}

class _StubLibraryService extends AudioLibraryService {
  _StubLibraryService(this.stubTracks);

  final List<AudioTrack> stubTracks;

  @override
  Future<bool> requestAudioPermission() async => true;

  @override
  Future<List<AudioTrack>> scan() async => stubTracks;
}

class _StubDownloadService extends DownloadService {
  _StubDownloadService(List<DownloadJob> initialJobs) {
    jobs = initialJobs;
  }

  @override
  Future<void> initialize() async {}
}

const _tracks = [
  AudioTrack(
    id: 101,
    uri: 'content://media/external/audio/media/101',
    title: 'Play To Win',
    artist: 'Trap Nation',
    album: 'Downloads',
    duration: Duration(minutes: 3, seconds: 15),
    dateAdded: 1000,
  ),
  AudioTrack(
    id: 102,
    uri: 'content://media/external/audio/media/102',
    title: 'Thunder',
    artist: 'Imagine Dragons',
    album: 'Downloads',
    duration: Duration(minutes: 3, seconds: 7),
    dateAdded: 900,
  ),
];

void main() {
  testWidgets(
    'AppMusicShell gates first launch behind Onboarding and then shows 4 MusicPlay tabs (Início, Busca, Download, Perfil)',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final controller = AppController(
        audioHandler: _StubAudioHandler(),
        libraryService: _StubLibraryService(_tracks),
        downloadService: _StubDownloadService([
          const DownloadJob(
            id: 1,
            sourceUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
            title: 'Play To Win',
            artist: 'Trap Nation',
            status: DownloadJobStatus.completed,
            progress: 1.0,
            createdAt: 1000,
            mediaId: 101,
          ),
        ]),
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      await tester.pumpWidget(MusicPlayShellApp(controller: controller));
      await tester.pumpAndSettle();

      // First open -> Onboarding 1 / 3
      expect(find.text('1 / 3'), findsOneWidget);
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();

      // Now on 4-tab Home shell ("Início")
      expect(find.text('Início'), findsOneWidget);
      expect(find.text('Busca'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
      expect(find.text('Perfil'), findsOneWidget);
      expect(find.text('Playlists em destaque'), findsOneWidget);
      expect(find.text('Recomendado para você'), findsOneWidget);

      // Navigate to Download tab -> shows "Suas músicas offline", "Baixar Músicas", and ArtworkTile for downloaded songs
      await tester.tap(find.text('Download'));
      await tester.pumpAndSettle();
      expect(find.text('Suas músicas offline'), findsOneWidget);
      expect(find.text('Baixar Músicas'), findsOneWidget);
      expect(find.text('Músicas baixadas'), findsOneWidget);
      expect(find.byType(ArtworkTile), findsWidgets);

      // Navigate to Perfil tab -> shows profile name, stats, and all 7 menu items
      await tester.tap(find.text('Perfil'));
      await tester.pumpAndSettle();
      expect(find.text('João Nicolas'), findsOneWidget);
      expect(find.text('Minha Biblioteca'), findsOneWidget);
      expect(find.text('Playlists'), findsWidgets);
      expect(find.text('Favoritos'), findsOneWidget);
      expect(find.text('Histórico'), findsOneWidget);
      expect(find.text('Configurações'), findsOneWidget);
      expect(find.text('Ajuda e Suporte'), findsOneWidget);
      expect(find.text('Sair'), findsOneWidget);

      // Open Favoritos subscreen from Perfil
      await tester.ensureVisible(find.text('Favoritos'));
      await tester.tap(find.text('Favoritos'));
      await tester.pumpAndSettle();
      expect(find.text('Favoritos'), findsWidgets);
      Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
      await tester.pumpAndSettle();

      // Open Histórico subscreen from Perfil
      await tester.ensureVisible(find.text('Histórico'));
      await tester.tap(find.text('Histórico'));
      await tester.pumpAndSettle();
      expect(find.text('Histórico de reprodução'), findsOneWidget);
    },
  );

  testWidgets(
    'pressing Ouvir agora on Início when library is empty navigates safely to Busca tab without throwing',
    (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final controller = AppController(
        audioHandler: _StubAudioHandler(),
        libraryService: _StubLibraryService(const []),
        downloadService: _StubDownloadService(const []),
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      await controller.completeOnboarding();

      await tester.pumpWidget(MusicPlayShellApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ouvir agora'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Buscas populares'), findsOneWidget);
    },
  );
}
