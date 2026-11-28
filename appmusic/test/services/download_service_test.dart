import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:appmusic/models/download_job.dart';
import 'package:appmusic/models/download_preview.dart';
import 'package:appmusic/services/download_resolver.dart';
import 'package:appmusic/services/download_service.dart';

import '../support/sandboxed_network.dart';

/// Resolver controlado pelo teste; conta as chamadas.
class FakeResolver extends DownloadResolver {
  FakeResolver([this.handler]);

  Future<DownloadPreview> Function(String sourceUrl)? handler;
  final List<String> calls = [];

  @override
  Future<DownloadPreview> resolve(String sourceUrl) {
    calls.add(sourceUrl);
    final h = handler;
    if (h == null) throw StateError('resolve não esperado');
    return h(sourceUrl);
  }
}

DownloadAudioOption option(String url, {String extension = 'mp3'}) =>
    DownloadAudioOption(
      id: 'direct',
      label: 'Arquivo direto',
      downloadUrl: url,
      extension: extension,
      estimatedBytes: null,
    );

DownloadPreview previewWith(String url, {String extension = 'mp3'}) =>
    DownloadPreview(
      sourceUrl: url,
      title: 'Prévia',
      isYouTube: false,
      artist: 'Artista da prévia',
      options: [option(url, extension: extension)],
    );

final songBytes = List<int>.generate(48 * 1024, (i) => i % 251);
final coverBytes = List<int>.generate(512, (i) => 255 - (i % 255));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const importChannel = MethodChannel('appmusic/media_downloader');
  const eventChannel = EventChannel('appmusic/media_downloader/events');
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  final network = SandboxedNetwork();

  late Directory tempDir;
  late String server;
  late List<Map<String, Object?>> imports;
  late Map<String, Completer<void>> gates;
  var dbCounter = 0;
  final services = <DownloadService>[];

  var gatesReleased = false;

  /// Segura a resposta do servidor até `gate(name).complete()`. Depois do
  /// tearDown, portões novos já nascem abertos.
  Completer<void> gate(String name) => gates.putIfAbsent(name, () {
    final completer = Completer<void>();
    if (gatesReleased) completer.complete();
    return completer;
  });

  String newDbPath() =>
      '${tempDir.path}${Platform.pathSeparator}jobs_${dbCounter++}.db';

  Future<DownloadService> start({
    DownloadResolver? resolver,
    String? path,
    Future<void> Function()? onCompleted,
  }) async {
    final service = DownloadService(
      onCompleted: onCompleted,
      resolver: resolver ?? FakeResolver(),
      databasePath: path ?? newDbPath(),
    );
    services.add(service);
    await service.initialize();
    return service;
  }

  Future<void> waitFor(
    DownloadService service,
    bool Function() condition, {
    String? reason,
  }) async {
    if (condition()) return;
    final done = Completer<void>();
    void listener() {
      if (condition() && !done.isCompleted) done.complete();
    }

    service.addListener(listener);
    try {
      await done.future.timeout(
        const Duration(seconds: 10),
        onTimeout: () => fail(
          'Tempo esgotado esperando: ${reason ?? ''} '
          '${service.jobs.map((j) => '${j.id}:${j.status.name}').toList()}',
        ),
      );
    } finally {
      service.removeListener(listener);
    }
  }

  DownloadJob only(DownloadService service) => service.jobs.single;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await network.install();
  });

  tearDownAll(network.uninstall);

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('appmusic_test_');
    imports = [];
    gates = {};
    gatesReleased = false;

    server = await network.serve((request) async {
      final path = request.uri.path;
      if (path.startsWith('/hold/')) await gate(path.substring(6)).future;
      if (path == '/missing') {
        request.response.statusCode = 404;
        return;
      }
      if (path == '/cover.jpg') {
        request.response.add(coverBytes);
        return;
      }
      if (path == '/slow') {
        request.response.contentLength = songBytes.length;
        request.response.add(songBytes.sublist(0, 16 * 1024));
        await request.response.flush();
        await gate('slow').future;
        request.response.add(songBytes.sublist(16 * 1024));
        return;
      }
      request.response.contentLength = songBytes.length;
      request.response.add(songBytes);
    });

    messenger.setMockMethodCallHandler(pathChannel, (call) async {
      if (call.method == 'getTemporaryDirectory') return tempDir.path;
      return null;
    });
    messenger.setMockStreamHandler(
      eventChannel,
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
    messenger.setMockMethodCallHandler(importChannel, (call) async {
      expect(call.method, 'importDownloadedAudio');
      final args = Map<String, Object?>.from(call.arguments as Map);
      final artworkPath = args['artworkPath'] as String?;
      imports.add({
        ...args,
        'fileBytes': File(args['filePath']! as String).readAsBytesSync(),
        'artworkBytes': artworkPath == null
            ? null
            : File(artworkPath).readAsBytesSync(),
      });
      final mediaId = 100 + imports.length;
      return {
        'mediaId': mediaId,
        'outputUri': 'content://media/external_primary/audio/media/$mediaId',
      };
    });
  });

  tearDown(() async {
    gatesReleased = true;
    for (final g in gates.values) {
      if (!g.isCompleted) g.complete();
    }
    try {
      // Deixa a fila terminar antes de descartar, senão o download em
      // andamento notifica um ChangeNotifier já descartado.
      for (final service in services) {
        await waitFor(
          service,
          () => service.jobs.every((j) => j.isTerminal),
          reason: 'fila ociosa no tearDown',
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    } finally {
      for (final service in services) {
        service.dispose();
      }
      services.clear();
    }
    await network.closeServers();
    messenger.setMockMethodCallHandler(importChannel, null);
    messenger.setMockMethodCallHandler(pathChannel, null);
    messenger.setMockStreamHandler(eventChannel, null);
    try {
      tempDir.deleteSync(recursive: true);
    } catch (_) {
      // O Windows mantém o .db aberto; a pasta temporária fica para o sistema.
    }
  });

  group('happy path', () {
    test('downloads, imports into the library and completes the job', () async {
      var completedCalls = 0;
      final service = await start(onCompleted: () async => completedCalls++);

      await service.enqueue(
        'https://example.com/fonte',
        option('$server/song.mp3'),
        title: '  Minha Faixa  ',
        artist: 'Eu',
      );
      await waitFor(
        service,
        () => only(service).status == DownloadJobStatus.completed,
      );

      final job = only(service);
      expect(job.title, 'Minha Faixa');
      expect(job.mediaId, 101);
      expect(job.outputUri, 'content://media/external_primary/audio/media/101');
      expect(job.progress, 1.0);
      expect(job.bytesDownloaded, songBytes.length);
      expect(job.totalBytes, songBytes.length);
      expect(job.error, isNull);
      expect(completedCalls, 1);

      final imported = imports.single;
      expect(imported['title'], 'Minha Faixa');
      expect(imported['artist'], 'Eu');
      expect(imported['album'], 'Downloads');
      expect(imported['extension'], 'mp3');
      expect(imported['artworkPath'], isNull);
      expect(imported['fileBytes'], songBytes);
    });

    test('unknown artist is sent as "Artista desconhecido"', () async {
      final service = await start();

      await service.enqueue(
        'https://example.com/a',
        option('$server/song.mp3'),
      );
      await waitFor(
        service,
        () => only(service).status == DownloadJobStatus.completed,
      );

      expect(imports.single['artist'], 'Artista desconhecido');
    });

    test('without a title the name comes from the source url', () async {
      final service = await start();

      await service.enqueue(
        'https://example.com/musicas/Bossa%20Nova.mp3',
        option('$server/song.mp3'),
      );

      expect(only(service).title, 'Bossa Nova');
    });

    test('cover is downloaded and handed to the import', () async {
      final service = await start();

      await service.enqueue(
        'https://example.com/a',
        option('$server/song.mp3'),
        artworkUrl: '$server/cover.jpg',
      );
      await waitFor(
        service,
        () => only(service).status == DownloadJobStatus.completed,
      );

      final imported = imports.single;
      expect(imported['artworkBytes'], coverBytes);
      // A capa temporária é apagada no `finally`, logo depois do status final.
      final cover = File(imported['artworkPath']! as String);
      for (var i = 0; i < 50 && cover.existsSync(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(cover.existsSync(), isFalse);
    });

    test('a broken cover does not stop the download', () async {
      final service = await start();

      await service.enqueue(
        'https://example.com/a',
        option('$server/song.mp3'),
        artworkUrl: '$server/missing',
      );
      await waitFor(
        service,
        () => only(service).status == DownloadJobStatus.completed,
      );

      expect(imports.single['artworkPath'], isNull);
    });
  });

  group('queue rules', () {
    test('the same source while active returns the existing job', () async {
      // RN-34
      final service = await start();

      final first = await service.enqueue(
        'https://example.com/a',
        option('$server/hold/a'),
      );
      final second = await service.enqueue(
        ' https://example.com/a ',
        option('$server/song.mp3'),
      );

      expect(second, first);
      expect(service.jobs, hasLength(1));
    });

    test('enqueueing a finished source again replaces the old job', () async {
      // RN-34
      final service = await start();
      final first = await service.enqueue(
        'https://example.com/a',
        option('$server/song.mp3'),
      );
      await waitFor(
        service,
        () => only(service).status == DownloadJobStatus.completed,
      );

      final second = await service.enqueue(
        'https://example.com/a',
        option('$server/song.mp3'),
      );

      expect(second, isNot(first));
      expect(service.jobs.map((j) => j.id), [second]);
    });

    test('runs one download at a time, in creation order', () async {
      // RN-35
      final service = await start();
      await service.enqueue(
        'https://example.com/a',
        option('$server/hold/a'),
        title: 'A',
      );
      await service.enqueue(
        'https://example.com/b',
        option('$server/song.mp3'),
        title: 'B',
      );

      await waitFor(
        service,
        () => service.jobs.first.status == DownloadJobStatus.running,
      );
      expect(service.jobs.last.status, DownloadJobStatus.queued);

      gate('a').complete();
      await waitFor(
        service,
        () =>
            service.jobs.every((j) => j.status == DownloadJobStatus.completed),
      );
      expect([for (final i in imports) i['title']], ['A', 'B']);
    });
  });

  group('failures', () {
    test('a failed download is resolved again once and retried', () async {
      // RN-37
      final resolver = FakeResolver(
        (url) async => previewWith('$server/song.mp3'),
      );
      final service = await start(resolver: resolver);

      await service.enqueue('https://example.com/a', option('$server/missing'));
      await waitFor(
        service,
        () => only(service).status == DownloadJobStatus.completed,
      );

      expect(resolver.calls, ['https://example.com/a']);
      expect(only(service).resolvedUrl, '$server/song.mp3');
    });

    test('when the fresh link also fails the job is marked failed', () async {
      final resolver = FakeResolver(
        (url) async => previewWith('$server/missing'),
      );
      final service = await start(resolver: resolver);

      await service.enqueue('https://example.com/a', option('$server/missing'));
      await waitFor(
        service,
        () => only(service).status == DownloadJobStatus.failed,
      );

      expect(only(service).error, contains('HTTP 404'));
      expect(resolver.calls, hasLength(1));
      expect(imports, isEmpty);
    });

    test('a job without an http link is resolved before downloading', () async {
      final resolver = FakeResolver(
        (url) async => DownloadPreview(
          sourceUrl: url,
          title: 'x',
          isYouTube: true,
          artist: 'Artista resolvido',
          options: [
            option('$server/missing', extension: 'mp4'),
            option('$server/song.mp3', extension: 'm4a'),
          ],
        ),
      );
      final service = await start(resolver: resolver);

      await service.enqueue(
        'https://example.com/a',
        option('pendente', extension: 'm4a'),
      );
      await waitFor(
        service,
        () => only(service).status == DownloadJobStatus.completed,
      );

      expect(only(service).resolvedUrl, '$server/song.mp3');
      expect(imports.single['extension'], 'm4a');
    });
  });

  group('cancel, retry and cleanup', () {
    test('a queued job can be cancelled and never runs', () async {
      // RN-38
      final service = await start();
      await service.enqueue(
        'https://example.com/a',
        option('$server/hold/a'),
        title: 'A',
      );
      final b = await service.enqueue(
        'https://example.com/b',
        option('$server/song.mp3'),
        title: 'B',
      );

      await service.cancel(b!);
      gate('a').complete();
      await waitFor(
        service,
        () => service.jobs.first.status == DownloadJobStatus.completed,
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(service.jobs.last.status, DownloadJobStatus.cancelled);
      expect([for (final i in imports) i['title']], ['A']);
    });

    test('cancelling a running download discards the partial file', () async {
      final service = await start();
      final id = await service.enqueue(
        'https://example.com/a',
        option('$server/slow'),
      );

      await waitFor(service, () => only(service).bytesDownloaded > 0);
      await service.cancel(id!);
      gate('slow').complete();
      await waitFor(
        service,
        () => only(service).status == DownloadJobStatus.cancelled,
      );

      expect(imports, isEmpty);
      final leftovers = tempDir
          .listSync()
          .where((f) => f.path.contains('appmusic_dl_'))
          .toList();
      expect(leftovers, isEmpty);
    });

    test('retry puts a failed job back in the queue and runs it', () async {
      final resolver = FakeResolver(
        (url) async => previewWith('$server/missing'),
      );
      final service = await start(resolver: resolver);
      final id = await service.enqueue(
        'https://example.com/a',
        option('$server/missing'),
      );
      await waitFor(
        service,
        () => only(service).status == DownloadJobStatus.failed,
      );

      resolver.handler = (url) async => previewWith('$server/song.mp3');
      await service.retry(id!);
      await waitFor(
        service,
        () => only(service).status == DownloadJobStatus.completed,
      );

      expect(only(service).error, isNull);
    });

    test('retry ignores jobs that did not fail or get cancelled', () async {
      final service = await start();
      final id = await service.enqueue(
        'https://example.com/a',
        option('$server/song.mp3'),
      );
      await waitFor(
        service,
        () => only(service).status == DownloadJobStatus.completed,
      );

      await service.retry(id!);

      expect(only(service).status, DownloadJobStatus.completed);
      expect(imports, hasLength(1));
    });

    test('clearCompleted keeps failed jobs and remove deletes one', () async {
      final resolver = FakeResolver(
        (url) async => previewWith('$server/missing'),
      );
      final service = await start(resolver: resolver);
      await service.enqueue(
        'https://example.com/ok',
        option('$server/song.mp3'),
      );
      final failed = await service.enqueue(
        'https://example.com/bad',
        option('$server/missing'),
      );
      await waitFor(service, () => service.jobs.every((j) => j.isTerminal));

      await service.clearCompleted();
      expect(service.jobs.map((j) => j.id), [failed]);

      await service.remove(failed!);
      expect(service.jobs, isEmpty);
    });
  });

  group('persistence', () {
    test('jobs survive an app restart', () async {
      final path = newDbPath();
      final first = await start(path: path);
      await first.enqueue(
        'https://example.com/a',
        option('$server/song.mp3'),
        title: 'Persistida',
        artist: 'Eu',
        artworkUrl: '$server/missing',
      );
      await waitFor(
        first,
        () => only(first).status == DownloadJobStatus.completed,
      );

      final second = await start(path: path);

      final job = only(second);
      expect(job.title, 'Persistida');
      expect(job.artist, 'Eu');
      expect(job.status, DownloadJobStatus.completed);
      expect(job.mediaId, 101);
      expect(job.extension, 'mp3');
    });

    test(
      'a download interrupted by closing the app runs again on startup',
      () async {
        // RN-36
        final path = newDbPath();
        await start(path: path);
        final db = await databaseFactory.openDatabase(path);
        await db.insert('download_jobs', {
          'source_url': 'https://example.com/a',
          'title': 'Interrompida',
          'status': DownloadJobStatus.running.index,
          'progress': 0.4,
          'created_at': 1,
          'resolved_url': '$server/song.mp3',
          'extension': 'mp3',
        });

        final restarted = await start(path: path);
        await waitFor(
          restarted,
          () => only(restarted).status == DownloadJobStatus.completed,
        );

        expect(imports.single['title'], 'Interrompida');
      },
    );

    test('a version 1 database is upgraded and keeps its rows', () async {
      // ADR-0004: status é salvo como índice do enum.
      final path = newDbPath();
      final v1 = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) => db.execute('''
            CREATE TABLE download_jobs (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              source_url TEXT NOT NULL,
              title TEXT NOT NULL,
              status INTEGER NOT NULL,
              progress REAL NOT NULL DEFAULT 0,
              created_at INTEGER NOT NULL,
              download_id INTEGER,
              bytes_downloaded INTEGER NOT NULL DEFAULT 0,
              total_bytes INTEGER,
              output_uri TEXT,
              media_id INTEGER,
              error TEXT,
              UNIQUE(source_url)
            )'''),
        ),
      );
      await v1.insert('download_jobs', {
        'source_url': 'https://example.com/antiga',
        'title': 'Antiga',
        'status': 3,
        'progress': 1.0,
        'created_at': 1,
        'media_id': 7,
      });
      await v1.close();

      final service = await start(path: path);

      final job = only(service);
      expect(job.title, 'Antiga');
      expect(job.status, DownloadJobStatus.completed);
      expect(job.mediaId, 7);
      expect(job.artist, isNull);
      expect(job.artworkUrl, isNull);
      expect(job.speedBytesPerSecond, 0);

      await service.enqueue(
        'https://example.com/nova',
        option('$server/song.mp3'),
        artist: 'Nova',
        artworkUrl: '$server/cover.jpg',
      );
      await waitFor(
        service,
        () => service.jobs.last.status == DownloadJobStatus.completed,
      );
      expect(service.jobs.last.artist, 'Nova');
    });
  });

  group('known bugs', () {
    test(
      'retry also clears the old result in the database',
      () async {
        final path = newDbPath();
        await start(path: path);
        final db = await databaseFactory.openDatabase(path);
        final id = await db.insert('download_jobs', {
          'source_url': 'https://example.com/a',
          'title': 'Cancelada',
          'status': DownloadJobStatus.cancelled.index,
          'progress': 0,
          'created_at': 1,
          'resolved_url': 'pendente',
          'total_bytes': 999,
          'media_id': 7,
          'output_uri': 'content://velho',
        });
        final resolver = FakeResolver(
          (url) async => throw StateError('offline'),
        );
        final service = await start(path: path, resolver: resolver);

        await service.retry(id);
        await waitFor(
          service,
          () => only(service).status == DownloadJobStatus.failed,
        );
        final reloaded = only(await start(path: path));

        expect(reloaded.totalBytes, isNull);
        expect(reloaded.mediaId, isNull);
        expect(reloaded.outputUri, isNull);
      },
      skip: 'B-03: _updateJob ignora null para total_bytes/media_id/output_uri',
    );

    test(
      'cancelling while the link is being resolved ends as cancelled',
      () async {
        final resolving = Completer<DownloadPreview>();
        final resolver = FakeResolver((url) => resolving.future);
        final service = await start(resolver: resolver);
        final id = await service.enqueue(
          'https://example.com/a',
          option('pendente'),
        );
        // `resolve` é chamado sem notificar ouvintes: verifica periodicamente.
        for (var i = 0; i < 100 && resolver.calls.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(resolver.calls, isNotEmpty);

        await service.cancel(id!);
        resolving.completeError(StateError('offline'));
        await Future<void>.delayed(const Duration(milliseconds: 200));

        expect(only(service).status, DownloadJobStatus.cancelled);
      },
      skip: 'B-04: o job fica preso em "running" e baixa de novo no próximo início',
    );
  });

  test('supportsSource accepts YouTube ids and http(s) links only', () {
    final service = DownloadService(resolver: FakeResolver());
    expect(service.supportsSource('dQw4w9WgXcQ'), isTrue);
    expect(service.supportsSource(' https://example.com/a.mp3 '), isTrue);
    expect(service.supportsSource('ftp://example.com/a.mp3'), isFalse);
    expect(service.supportsSource('texto qualquer'), isFalse);
  });
}
