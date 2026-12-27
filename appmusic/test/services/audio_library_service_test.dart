import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:appmusic/services/audio_library_service.dart';

import '../support/fakes.dart';

/// Item no formato que `MainActivity.querySongs` devolve (docs/contratos.md).
Map<String, Object?> song(
  int id, {
  String? title = 'Título',
  String? artist = 'Artista',
  String? album = 'Álbum',
  String? uri,
  int duration = 180000,
  int dateAdded = 1700000000,
  String displayName = 'musica.mp3',
}) => {
  'id': id,
  'uri': uri ?? 'content://media/external/audio/media/$id',
  'title': title,
  'artist': artist,
  'album': album,
  'duration': duration,
  'dateAdded': dateAdded,
  'displayName': displayName,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('appmusic/media_library');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  void answer(Object? Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return handler(call);
    });
  }

  setUp(calls.clear);
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  group('scan', () {
    test('maps MediaStore rows into tracks', () async {
      answer(
        (_) => [
          song(
            7,
            title: 'Aquarela',
            artist: 'Toquinho',
            album: 'Aquarela',
            duration: 245000,
            dateAdded: 1690000000,
          ),
        ],
      );

      final tracks = await AudioLibraryService().scan();

      expect(calls.single.method, 'querySongs');
      final t = tracks.single;
      expect(t.id, 7);
      expect(t.uri, 'content://media/external/audio/media/7');
      expect(t.title, 'Aquarela');
      expect(t.artist, 'Toquinho');
      expect(t.album, 'Aquarela');
      expect(t.duration, const Duration(milliseconds: 245000));
      expect(t.dateAdded, 1690000000);
    });

    test(
      'fills missing or <unknown> metadata with Portuguese fallbacks',
      () async {
        // RN-04
        answer(
          (_) => [
            song(1, title: '  ', artist: '<unknown>', album: null),
            song(2, title: null, artist: '  <UNKNOWN> ', album: ''),
          ],
        );

        final tracks = await AudioLibraryService().scan();

        for (final t in tracks) {
          expect(t.title, 'Faixa sem título');
          expect(t.artist, 'Artista desconhecido');
          expect(t.album, 'Álbum desconhecido');
        }
      },
    );

    test('trims surrounding spaces from metadata', () async {
      answer((_) => [song(1, title: '  Garota  ', artist: ' Tom ')]);

      final t = (await AudioLibraryService().scan()).single;

      expect(t.title, 'Garota');
      expect(t.artist, 'Tom');
    });

    test('skips WhatsApp AUD- files', () async {
      // RN-02
      answer(
        (_) => [
          song(1, displayName: 'AUD-20240101-WA0001.opus'),
          song(2, displayName: 'aud-20240101-WA0002.m4a'),
          song(3, displayName: 'Meu AUD-teste.mp3'),
        ],
      );

      final tracks = await AudioLibraryService().scan();

      expect(idsOf(tracks), [3]);
    });

    test('keeps the first of rows with a repeated id or uri', () async {
      // RN-03
      answer(
        (_) => [
          song(1, title: 'primeira'),
          song(1, title: 'id repetido', uri: 'content://outro/1'),
          song(2, uri: 'content://media/external/audio/media/1'),
          song(3),
        ],
      );

      final tracks = await AudioLibraryService().scan();

      expect(idsOf(tracks), [1, 3]);
      expect(tracks.first.title, 'primeira');
    });

    test('missing duration becomes zero', () async {
      answer(
        (_) => [
          {...song(1), 'duration': null, 'dateAdded': null},
        ],
      );

      final t = (await AudioLibraryService().scan()).single;

      expect(t.duration, Duration.zero);
      expect(t.dateAdded, isNull);
    });

    test('null answer from Android means an empty library', () async {
      answer((_) => null);

      expect(await AudioLibraryService().scan(), isEmpty);
    });

    test('row without a numeric id is rejected', () async {
      answer(
        (_) => [
          {...song(1), 'id': 'abc'},
        ],
      );

      await expectLater(
        AudioLibraryService().scan(),
        throwsA(isA<FormatException>()),
      );
    });

    test('row with an empty uri is rejected', () async {
      answer((_) => [song(1, uri: '')]);

      await expectLater(
        AudioLibraryService().scan(),
        throwsA(isA<FormatException>()),
      );
    });

    test('native failure reaches the caller', () async {
      messenger.setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(code: 'media_query_failed', message: 'boom');
      });

      await expectLater(
        AudioLibraryService().scan(),
        throwsA(isA<PlatformException>()),
      );
    });
  });

  test('queryArtwork asks Android for the media id', () async {
    final bytes = Uint8List.fromList([1, 2, 3]);
    answer((_) => bytes);

    final result = await AudioLibraryService().queryArtwork(42);

    expect(calls.single.method, 'getArtwork');
    expect(calls.single.arguments, {'id': 42});
    expect(result, bytes);
  });

  test(
    'requestAudioPermission returns true immediately on iOS without invoking permission_handler',
    () async {
      final service = AudioLibraryService(isIOS: () => true);

      expect(await service.requestAudioPermission(), isTrue);
    },
  );

  group('sortTracks', () {
    final tracks = [
      track(1, title: 'banana', artist: 'Zeca', dateAdded: 20),
      track(2, title: 'Abacate', artist: 'ana', dateAdded: 30),
      track(3, title: 'cereja', artist: 'Bruno', dateAdded: null),
    ];

    test('by title ignoring case', () {
      expect(
        idsOf(AudioLibraryService.sortTracks(tracks, sort: AudioSort.titleAsc)),
        [2, 1, 3],
      );
      expect(
        idsOf(
          AudioLibraryService.sortTracks(tracks, sort: AudioSort.titleDesc),
        ),
        [3, 1, 2],
      );
    });

    test('by artist ignoring case', () {
      expect(
        idsOf(
          AudioLibraryService.sortTracks(tracks, sort: AudioSort.artistAsc),
        ),
        [2, 3, 1],
      );
    });

    test('tracks without date count as the oldest', () {
      expect(
        idsOf(
          AudioLibraryService.sortTracks(tracks, sort: AudioSort.newestFirst),
        ),
        [2, 1, 3],
      );
      expect(
        idsOf(
          AudioLibraryService.sortTracks(tracks, sort: AudioSort.oldestFirst),
        ),
        [3, 1, 2],
      );
    });

    test('does not change the original list', () {
      AudioLibraryService.sortTracks(tracks, sort: AudioSort.titleAsc);
      expect(idsOf(tracks), [1, 2, 3]);
    });
  });
}
