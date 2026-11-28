import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:appmusic/services/download_resolver.dart';

import '../support/sandboxed_network.dart';

const videoId = 'dQw4w9WgXcQ';
const watchUrl = 'https://www.youtube.com/watch?v=$videoId';

/// Resposta de `/api/info` do conversor Python (docs/contratos.md).
const pythonInfo = {
  'id': videoId,
  'title': 'Never Gonna Give You Up',
  'uploader': 'Rick Astley',
  'duration': 213,
  'thumbnail': 'https://i.ytimg.com/vi/$videoId/maxresdefault.jpg',
  'formats_count': 20,
};

/// Resposta de `/streams/{id}` do Piped, só com os campos que o app lê.
Map<String, Object?> pipedStreams(List<Map<String, Object?>> videoStreams) => {
  'title': 'Título Piped',
  'uploader': 'Canal Piped',
  'thumbnailUrl': 'https://piped/thumb.jpg',
  'duration': 100,
  'videoStreams': videoStreams,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final network = SandboxedNetwork();

  setUpAll(network.install);
  tearDownAll(network.uninstall);
  tearDown(network.closeServers);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<String> pythonServer({int health = 200, int info = 200}) =>
      network.serve((request) async {
        switch (request.uri.path) {
          case '/health':
            await sendJson(request, {'status': 'ok'}, status: health);
          case '/api/info':
            expect(request.uri.queryParameters['url'], watchUrl);
            await sendJson(request, pythonInfo, status: info);
          default:
            request.response.statusCode = 404;
        }
      });

  Future<String> pipedServer(Object body, {int status = 200}) =>
      network.serve((request) async {
        expect(request.uri.path, '/streams/$videoId');
        await sendJson(request, body, status: status);
      });

  void configurePython(String base) =>
      SharedPreferences.setMockInitialValues({'python_converter_url': base});

  group('Python converter (first choice)', () {
    test(
      'wins over a working Piped and offers the four converter formats',
      () async {
        // RN-31, RN-41
        final base = await pythonServer();
        configurePython(base);
        final piped = await pipedServer(
          pipedStreams([
            {'url': 'https://cdn/a.mp4', 'quality': '360p', 'videoOnly': false},
          ]),
        );

        final preview = await DownloadResolver(pipedInstances: [piped])
            .resolve('https://youtu.be/$videoId?si=abc');

        expect(preview.isYouTube, isTrue);
        expect(preview.sourceUrl, watchUrl);
        expect(preview.title, 'Never Gonna Give You Up');
        expect(preview.artist, 'Rick Astley');
        expect(preview.artworkUrl, pythonInfo['thumbnail']);
        expect(preview.duration, const Duration(seconds: 213));

        final encoded = Uri.encodeComponent(watchUrl);
        expect(
          [for (final o in preview.options) o.id],
          ['py_mp3_128', 'py_m4a', 'py_mp3_192', 'py_mp4'],
        );
        expect(
          [for (final o in preview.options) o.extension],
          ['mp3', 'm4a', 'mp3', 'mp4'],
        );
        expect(
          preview.options.first.downloadUrl,
          '$base/api/download?url=$encoded&format=mp3&quality=128',
        );
        expect(
          preview.options.last.downloadUrl,
          '$base/api/download?url=$encoded&format=mp4',
        );
      },
    );

    test('a trailing slash in the saved address is ignored', () async {
      final base = await pythonServer();
      configurePython('$base/');

      final preview = await DownloadResolver(pipedInstances: [])
          .resolve(videoId);

      expect(
        preview.options.first.downloadUrl,
        startsWith('$base/api/download'),
      );
    });

    test('missing title and uploader get default names', () async {
      final base = await network.serve((request) async {
        if (request.uri.path == '/health') {
          await sendJson(request, {'status': 'ok'});
        } else {
          await sendJson(request, {'duration': null});
        }
      });
      configurePython(base);

      final preview = await DownloadResolver(pipedInstances: [])
          .resolve(videoId);

      expect(preview.title, 'Música do YouTube');
      expect(preview.artist, 'Artista desconhecido');
      expect(preview.duration, isNull);
    });

    test('unhealthy converter falls back to Piped', () async {
      configurePython(await pythonServer(health: 503));
      final piped = await pipedServer(
        pipedStreams([
          {'url': 'https://cdn/a.mp4', 'quality': '360p', 'videoOnly': false},
        ]),
      );

      final preview = await DownloadResolver(pipedInstances: [piped])
          .resolve(videoId);

      expect(preview.title, 'Título Piped');
    });

    test('converter that fails on /api/info falls back to Piped', () async {
      configurePython(await pythonServer(info: 500));
      final piped = await pipedServer(
        pipedStreams([
          {'url': 'https://cdn/a.mp4', 'quality': '360p', 'videoOnly': false},
        ]),
      );

      final preview = await DownloadResolver(pipedInstances: [piped])
          .resolve(videoId);

      expect(preview.title, 'Título Piped');
    });
  });

  group('Piped (second choice)', () {
    test(
      'builds one safe audio option and one video option per muxed stream',
      () async {
        // RN-32
        final piped = await pipedServer(
          pipedStreams([
            {
              'url': 'https://cdn/1080.mp4',
              'quality': '1080p',
              'videoOnly': true,
            },
            {
              'url': 'https://odycdn.com/x.mp4',
              'quality': '480p',
              'videoOnly': false,
            },
            {'url': '', 'quality': '240p', 'videoOnly': false},
            {
              'url': 'https://cdn/360.mp4',
              'quality': '360p',
              'videoOnly': false,
              'contentLength': 1000,
            },
            {
              'url': 'https://cdn/720.mp4',
              'quality': '720p',
              'videoOnly': false,
              'contentLength': 3000,
            },
          ]),
        );

        final preview = await DownloadResolver(pipedInstances: [piped])
            .resolve(videoId);

        expect(preview.sourceUrl, watchUrl);
        expect(preview.artist, 'Canal Piped');
        expect(preview.artworkUrl, 'https://piped/thumb.jpg');
        expect(preview.duration, const Duration(seconds: 100));
        expect(
          [
            for (final o in preview.options)
              (o.id, o.extension, o.downloadUrl, o.estimatedBytes),
          ],
          [
            ('piped_audio_safe', 'm4a', 'https://cdn/360.mp4', 1000),
            ('piped_video_1', 'mp4', 'https://cdn/360.mp4', 1000),
            ('piped_video_2', 'mp4', 'https://cdn/720.mp4', 3000),
          ],
        );
        expect(preview.options[2].label, contains('720p'));
      },
    );

    test(
      'tries the next instance when one fails or has no usable stream',
      () async {
        final broken = await pipedServer({}, status: 500);
        final onlyVideo = await pipedServer(
          pipedStreams([
            {'url': 'https://cdn/v.mp4', 'quality': '720p', 'videoOnly': true},
          ]),
        );
        final good = await pipedServer(
          pipedStreams([
            {
              'url': 'https://cdn/ok.mp4',
              'quality': '360p',
              'videoOnly': false,
            },
          ]),
        );

        final preview = await DownloadResolver(
          pipedInstances: [broken, onlyVideo, good],
        ).resolve(videoId);

        expect(preview.options.first.downloadUrl, 'https://cdn/ok.mp4');
      },
    );
  });

  test('when every source fails the user gets a clear message', () async {
    final broken = await pipedServer({}, status: 500);

    await expectLater(
      DownloadResolver(pipedInstances: [broken]).resolve(videoId),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('não está disponível no YouTube'),
        ),
      ),
    );
  });

  group('direct links', () {
    test('title and extension come from the file name', () async {
      // RN-33
      final preview = await DownloadResolver().resolve(
        'https://cdn.example.com/a/Minha%20Faixa.flac?token=1',
      );

      expect(preview.isYouTube, isFalse);
      expect(preview.title, 'Minha Faixa');
      expect(preview.options.single.extension, 'flac');
      expect(preview.options.single.label, 'Arquivo direto (FLAC)');
      expect(
        preview.options.single.downloadUrl,
        'https://cdn.example.com/a/Minha%20Faixa.flac?token=1',
      );
      expect(preview.options.single.estimatedBytes, isNull);
    });

    test('accented or percent-encoded file names are accepted', () async {
      final accented = await DownloadResolver().resolve(
        'https://cdn.example.com/Minha%20M%C3%BAsica.mp3',
      );
      final percent = await DownloadResolver().resolve(
        'https://cdn.example.com/100%25.mp3',
      );

      expect(accented.title, 'Minha Música');
      expect(percent.title, '100%');
    }, skip: 'B-12: o nome é decodificado duas vezes e lança ArgumentError');

    test('a long or missing extension falls back to mp3', () async {
      final preview = await DownloadResolver().resolve(
        'https://example.com/baixar/faixa',
      );

      expect(preview.title, 'faixa');
      expect(preview.options.single.extension, 'mp3');
    });

    test('a link without path is named "Música baixada"', () async {
      final preview = await DownloadResolver().resolve('http://example.com');

      expect(preview.title, 'Música baixada');
    });

    test('the domain is never used as the file extension', () async {
      final preview = await DownloadResolver().resolve('https://cdn.app.io/x9');

      expect(preview.options.single.extension, 'mp3');
    }, skip: 'B-11: a extensão é tirada da URL inteira; aqui vira "io/x9"');

    test('only http and https are accepted', () async {
      for (final input in [
        'ftp://example.com/a.mp3',
        'example.com/a.mp3',
        'abc',
      ]) {
        await expectLater(
          DownloadResolver().resolve(input),
          throwsArgumentError,
          reason: input,
        );
      }
    });
  });

  group('isYouTubeSource', () {
    test('accepts YouTube hosts even without a video id', () {
      final resolver = DownloadResolver();
      expect(
        resolver.isYouTubeSource('https://music.youtube.com/playlist?list=x'),
        isTrue,
      );
      expect(
        resolver.isYouTubeSource(
          'https://www.youtube-nocookie.com/embed/$videoId',
        ),
        isTrue,
      );
    });

    test('rejects look-alike domains', () {
      final resolver = DownloadResolver();
      expect(resolver.isYouTubeSource('https://notyoutube.com/watch'), isFalse);
      expect(
        resolver.isYouTubeSource('https://youtube.com.evil.io/x'),
        isFalse,
      );
    });
  });
}
