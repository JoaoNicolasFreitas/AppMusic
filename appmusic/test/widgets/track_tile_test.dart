import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:appmusic/providers/app_controller.dart';
import 'package:appmusic/widgets/track_tile.dart';

import '../support/fakes.dart';

void main() {
  late FakeLibraryService library;
  late FakeDeletionService deletion;
  late AppController controller;
  late int playCount;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    library = FakeLibraryService(tracks: [track(1, title: 'Aquarela')]);
    deletion = FakeDeletionService();
    controller = AppController(
      audioHandler: FakeAudioHandler(),
      libraryService: library,
      deletionService: deletion,
      preferences: SharedPreferencesAsync(),
      downloadService: FakeDownloadService(),
    );
    await controller.refreshLibrary();
    playCount = 0;
  });

  Future<void> pumpTile(WidgetTester tester) async {
    // A capa vem do canal nativo; sem capa, mostra o ícone padrão.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('appmusic/media_library'),
      (_) async => null,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnimatedBuilder(
            animation: controller,
            builder: (_, _) => TrackTile(
              controller: controller,
              track: track(1, title: 'Aquarela'),
              onPlay: () async => playCount++,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> chooseDelete(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Mais opções'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir do dispositivo'));
    await tester.pumpAndSettle();
  }

  testWidgets('tapping the track plays it', (tester) async {
    await pumpTile(tester);

    await tester.tap(find.text('Aquarela'));
    await tester.pump();

    expect(playCount, 1);
  });

  testWidgets('favorite option in menu toggles the favorite', (tester) async {
    await pumpTile(tester);

    await tester.tap(find.byTooltip('Mais opções'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar aos favoritos'));
    await tester.pumpAndSettle();

    expect(controller.catalog.favorites, {'1'});

    await tester.tap(find.byTooltip('Mais opções'));
    await tester.pumpAndSettle();
    expect(find.text('Remover dos favoritos'), findsOneWidget);
  });

  testWidgets('cancelling the delete dialog keeps the file', (tester) async {
    // F-06
    await pumpTile(tester);
    await chooseDelete(tester);

    expect(find.textContaining('"Aquarela" será removida'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(deletion.requestedIds, isEmpty);
  });

  testWidgets('confirming deletes the track and says so', (tester) async {
    await pumpTile(tester);
    await chooseDelete(tester);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(deletion.requestedIds, [1]);
    expect(find.text('Música excluída.'), findsOneWidget);
  });

  testWidgets('when Android refuses, the user is told the track was kept', (
    tester,
  ) async {
    deletion.result = false;
    await pumpTile(tester);
    await chooseDelete(tester);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(
      find.text('A exclusão foi cancelada; a música foi mantida.'),
      findsOneWidget,
    );
  });

  testWidgets('adding to a playlist without playlists opens create dialog', (
    tester,
  ) async {
    await pumpTile(tester);

    await tester.tap(find.byTooltip('Mais opções'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar à playlist'));
    await tester.pumpAndSettle();

    expect(find.text('Nova playlist'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Favoritas');
    await tester.tap(find.text('Criar'));
    await tester.pumpAndSettle();

    expect(controller.catalog.playlists['Favoritas'], ['1']);
  });

  testWidgets('choosing a playlist adds the track to it', (tester) async {
    await controller.createPlaylist('Treino');
    await pumpTile(tester);

    await tester.tap(find.byTooltip('Mais opções'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar à playlist'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Treino'));
    await tester.pumpAndSettle();

    expect(controller.catalog.playlists['Treino'], ['1']);
  });
}
