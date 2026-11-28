import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:appmusic/models/download_job.dart';
import 'package:appmusic/providers/app_controller.dart';
import 'package:appmusic/screens/download_screen.dart';

import '../support/fakes.dart';

void main() {
  late FakeDownloadService downloads;
  late AppController controller;
  String? clipboardText;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    downloads = FakeDownloadService();
    controller = AppController(
      audioHandler: FakeAudioHandler(),
      libraryService: FakeLibraryService(),
      deletionService: FakeDeletionService(),
      preferences: SharedPreferencesAsync(),
      downloadService: downloads,
    );
    clipboardText = null;
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      // Área de transferência vazia: o Android responde null.
      (call) async =>
          call.method == 'Clipboard.getData' && clipboardText != null
          ? {'text': clipboardText}
          : null,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DownloadScreen(controller: controller)),
      ),
    );
    // A tela espera 300 ms antes de olhar a área de transferência.
    await tester.pump(const Duration(milliseconds: 400));
  }

  Finder urlField() => find.widgetWithText(TextField, 'Link ou ID do vídeo');
  Finder titleField() =>
      find.widgetWithText(TextField, 'Título personalizado (opcional)');

  testWidgets('asking without a link shows a hint', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Consultar link'));
    await tester.pump();

    expect(
      find.text('Informe uma URL do YouTube ou link direto.'),
      findsOneWidget,
    );
    expect(find.text('Baixar agora'), findsNothing);
  });

  testWidgets('a direct link shows a preview and then downloads', (
    tester,
  ) async {
    // F-30
    await pumpScreen(tester);
    await tester.enterText(urlField(), 'https://cdn.example.com/Bossa.mp3');

    await tester.tap(find.text('Consultar link'));
    await tester.pumpAndSettle();

    expect(find.text('Bossa'), findsOneWidget);
    expect(find.text('Arquivo direto (MP3)'), findsOneWidget);

    await tester.tap(find.text('Baixar agora'));
    await tester.pumpAndSettle();

    final queued = downloads.enqueued.single;
    expect(queued.sourceUrl, 'https://cdn.example.com/Bossa.mp3');
    expect(queued.title, 'Bossa');
    expect(queued.option.extension, 'mp3');
    expect(tester.widget<TextField>(urlField()).controller!.text, isEmpty);
    expect(find.text('Consultar link'), findsOneWidget);
  });

  testWidgets('a custom title replaces the preview title', (tester) async {
    await pumpScreen(tester);
    await tester.enterText(urlField(), 'https://cdn.example.com/Bossa.mp3');
    await tester.enterText(titleField(), 'Meu nome');

    await tester.tap(find.text('Consultar link'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Baixar agora'));
    await tester.pumpAndSettle();

    expect(downloads.enqueued.single.title, 'Meu nome');
  });

  testWidgets('an invalid link shows the resolver message', (tester) async {
    await pumpScreen(tester);
    await tester.enterText(urlField(), 'isso não é link');

    await tester.tap(find.text('Consultar link'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Invalid argument(s): Informe uma URL do YouTube (ou ID do vídeo) ou link direto válido.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a compatible link in the clipboard can be pasted', (
    tester,
  ) async {
    // F-31
    clipboardText = 'https://youtu.be/dQw4w9WgXcQ';
    await pumpScreen(tester);

    expect(
      find.text('Um link compatível foi encontrado na área de transferência.'),
      findsOneWidget,
    );
    await tester.pump(
      const Duration(seconds: 1),
    ); // termina a animação de entrada
    await tester.tap(find.text('Colar'));
    await tester.pump();

    expect(
      tester.widget<TextField>(urlField()).controller!.text,
      'https://youtu.be/dQw4w9WgXcQ',
    );
  });

  testWidgets('unrelated clipboard text is not offered', (tester) async {
    clipboardText = 'lista de compras';
    await pumpScreen(tester);

    expect(find.text('Colar'), findsNothing);
  });

  testWidgets('empty history says no downloads yet', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Nenhum download realizado.'), findsOneWidget);
  });

  testWidgets('history shows status, error and the right actions', (
    tester,
  ) async {
    downloads.emit([
      job(1, status: DownloadJobStatus.completed, mediaId: 9),
      DownloadJob(
        id: 2,
        sourceUrl: 'https://example.com/2.mp3',
        title: 'Download 2',
        status: DownloadJobStatus.failed,
        progress: 0,
        createdAt: 2,
        error: 'HTTP 404 (Not Found) ao baixar arquivo.',
      ),
      job(3, status: DownloadJobStatus.queued),
    ]);
    await pumpScreen(tester);

    expect(find.text('Concluído'), findsOneWidget);
    expect(find.text('Falhou'), findsOneWidget);
    expect(find.text('Na fila'), findsOneWidget);
    expect(
      find.text('HTTP 404 (Not Found) ao baixar arquivo.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Tentar novamente'));
    await tester.tap(find.byTooltip('Cancelar'));
    await tester.tap(find.text('Limpar concluídos'));
    await tester.pump();

    expect(downloads.actions, ['retry 2', 'cancel 3', 'clearCompleted']);
  });
}
