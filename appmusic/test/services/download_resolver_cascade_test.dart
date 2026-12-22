import 'dart:io';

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

  group('YouTube InnerTube MWEB + EJS (third choice)', () {
    Future<String> youtubeServer({
      required List<Map<String, Object?>> formats,
      List<Map<String, Object?>> adaptiveFormats = const [],
      void Function(String path)? onRequest,
    }) => network.serve((request) async {
      onRequest?.call(request.uri.path);
      switch (request.uri.path) {
        case '/sw.js_data':
          await sendJson(request, ['CgtTestVisitorData12345']);
        case '/iframe_api':
          request.response.headers.contentType = ContentType.text;
          request.response.write(
            r'var u="https:\/\/www.youtube.com\/s\/player\/abcd1234\/www-widgetapi.vflset\/www-widgetapi.js";',
          );
        case '/s/player/abcd1234/player_ias.vflset/en_US/base.js':
          request.response.headers.contentType = ContentType.text;
          request.response.write(
            'var _yt_player={};var x={signatureTimestamp:20802};',
          );
        case '/youtubei/v1/player':
          await sendJson(request, {
            'playabilityStatus': {'status': 'OK'},
            'videoDetails': {
              'title': 'Believer',
              'author': 'Imagine Dragons',
              'lengthSeconds': '216',
              'thumbnail': {
                'thumbnails': [
                  {'url': 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg'},
                  {'url': 'https://i.ytimg.com/vi/$videoId/maxresdefault.jpg'},
                ],
              },
            },
            'streamingData': {
              'formats': formats,
              'adaptiveFormats': adaptiveFormats,
            },
          });
        default:
          request.response.statusCode = 404;
      }
    });

    test(
      'deciphers signatureCipher and n-param via JS evaluator and offers both Audio and MP4 options',
      () async {
        final brokenPiped = await pipedServer({}, status: 500);
        final ytBase = await youtubeServer(
          formats: [
            {
              'itag': 18,
              'qualityLabel': '360p',
              'mimeType': 'video/mp4; codecs="avc1.42001E, mp4a.40.2"',
              'contentLength': '9800000',
              'signatureCipher':
                  's=ENC_SIG_1&sp=sig&url=${Uri.encodeComponent('https://rr1.googlevideo.com/videoplayback?itag=18&n=ENC_N_1')}',
            },
          ],
        );

        final solverCalls = <({String playerUrl, bool hasScript})>[];
        final resolver = DownloadResolver(
          pipedInstances: [brokenPiped],
          youtubeBaseUrl: ytBase,
          jsChallengeEvaluator: ({
            required String playerUrl,
            String? playerScript,
            required List<Map<String, Object?>> requests,
          }) async {
            solverCalls.add((
              playerUrl: playerUrl,
              hasScript: playerScript != null,
            ));
            return {'ENC_SIG_1': 'SOLVED_SIG', 'ENC_N_1': 'SOLVED_N'};
          },
        );

        final preview = await resolver.resolve(videoId);

        expect(preview.isYouTube, isTrue);
        expect(preview.title, 'Believer');
        expect(preview.artist, 'Imagine Dragons');
        expect(preview.duration, const Duration(seconds: 216));
        expect(
          preview.artworkUrl,
          'https://i.ytimg.com/vi/$videoId/maxresdefault.jpg',
        );
        expect(preview.options, hasLength(2));
        expect(preview.options[0].extension, 'm4a');
        expect(preview.options[1].extension, 'mp4');
        expect(preview.options[1].label, contains('MP4'));

        final resolvedUri = Uri.parse(preview.options[0].downloadUrl);
        expect(resolvedUri.queryParameters['sig'], 'SOLVED_SIG');
        expect(resolvedUri.queryParameters['n'], 'SOLVED_N');
        expect(
          preview.options[1].downloadUrl,
          preview.options[0].downloadUrl,
        );
        expect(solverCalls, hasLength(1));
        expect(solverCalls.single.hasScript, isTrue);

        // Second resolve reuses cached playerScript without re-sending it
        await resolver.resolve(videoId);
        expect(solverCalls, hasLength(2));
        expect(solverCalls.last.hasScript, isFalse);
      },
    );

    test(
      'falls back to adaptive audio/mp4 stream when muxed formats are empty',
      () async {
        final ytBase = await youtubeServer(
          formats: const [],
          adaptiveFormats: [
            {
              'itag': 140,
              'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
              'bitrate': 128000,
              'contentLength': '3400000',
              'signatureCipher':
                  's=ENC_SIG_A&sp=sig&url=${Uri.encodeComponent('https://rr1.googlevideo.com/videoplayback?itag=140&n=ENC_N_A')}',
            },
          ],
        );

        final resolver = DownloadResolver(
          pipedInstances: const [],
          youtubeBaseUrl: ytBase,
          jsChallengeEvaluator: ({
            required String playerUrl,
            String? playerScript,
            required List<Map<String, Object?>> requests,
          }) async => {'ENC_SIG_A': 'OK_SIG', 'ENC_N_A': 'OK_N'},
        );

        final preview = await resolver.resolve(videoId);

        expect(preview.options, hasLength(1));
        expect(preview.options.single.extension, 'm4a');
        final uri = Uri.parse(preview.options.single.downloadUrl);
        expect(uri.queryParameters['sig'], 'OK_SIG');
        expect(uri.queryParameters['n'], 'OK_N');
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
