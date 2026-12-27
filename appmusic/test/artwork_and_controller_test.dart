import 'dart:convert';
import 'dart:typed_data';

import 'package:appmusic/models/audio_track.dart';
import 'package:appmusic/models/library_catalog.dart';
import 'package:appmusic/models/listening_history_entry.dart';
import 'package:appmusic/models/user_profile.dart';
import 'package:appmusic/services/download_service.dart';
import 'package:appmusic/widgets/artwork_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Minimal valid 1x1 transparent PNG
final Uint8List _validPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

void main() {
  group('DownloadService.candidateArtworkUrls', () {
    test('adds YouTube hqdefault and mqdefault fallbacks when maxresdefault fails', () {
      final urls = DownloadService.candidateArtworkUrls(
        'https://img.youtube.com/vi/dQw4w9WgXcQ/maxresdefault.jpg',
        sourceUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      );

      expect(urls, [
        'https://img.youtube.com/vi/dQw4w9WgXcQ/maxresdefault.jpg',
        'https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
        'https://i.ytimg.com/vi/dQw4w9WgXcQ/mqdefault.jpg',
      ]);
    });

    test('derives YouTube fallbacks even when primaryUrl is null', () {
      final urls = DownloadService.candidateArtworkUrls(
        null,
        sourceUrl: 'https://youtu.be/1462VchM2IU',
      );

      expect(urls, [
        'https://i.ytimg.com/vi/1462VchM2IU/hqdefault.jpg',
        'https://i.ytimg.com/vi/1462VchM2IU/mqdefault.jpg',
      ]);
    });
  });

  group('AudioTrack artworkUri', () {
    test('uses local cached artworkUri for MediaItem.artUri when available', () {
      const track = AudioTrack(
        id: 42,
        uri: 'content://media/external/audio/media/42',
        title: 'Play To Win',
        artist: 'Trap Nation',
        album: 'Downloads',
        duration: Duration(minutes: 3),
        artworkUri: 'file:///data/user/0/com.example.appmusic/files/artwork_42.jpg',
      );

      final item = track.toMediaItem();
      expect(
        item.artUri.toString(),
        'file:///data/user/0/com.example.appmusic/files/artwork_42.jpg',
      );
    });
  });

  group('ArtworkTile null-cache bugfix & CD mode', () {
    setUp(ArtworkTile.clearCache);

    testWidgets('does not permanently cache null bytes across rebuilds', (
      tester,
    ) async {
      Uint8List? currentBytes;
      const track = AudioTrack(
        id: 77,
        uri: 'content://media/external/audio/media/77',
        title: 'Thunder',
        artist: 'Imagine Dragons',
        album: 'Downloads',
        duration: Duration(minutes: 3),
      );

      Future<Uint8List?> loader(int id) async => currentBytes;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ArtworkTile(
              key: const ValueKey('first'),
              track: track,
              size: 64,
              artworkLoader: loader,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);

      // Now artwork becomes available after download completes
      currentBytes = _validPng;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ArtworkTile(
              key: const ValueKey('second'),
              track: track,
              size: 64,
              artworkLoader: loader,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('renders CD disc center spindle when isDisc is true', (
      tester,
    ) async {
      const track = AudioTrack(
        id: 88,
        uri: 'content://media/external/audio/media/88',
        title: 'Anime Vibes',
        artist: 'MusicPlay',
        album: 'Downloads',
        duration: Duration(minutes: 4),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ArtworkTile(
              track: track,
              size: 180,
              isDisc: true,
              artworkLoader: (_) async => _validPng,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cd_disc_spindle')), findsOneWidget);
    });
  });

  group('LibraryCatalog addTrack & reorderTrack', () {
    test('addTrack is idempotent and does not remove an existing track', () {
      final catalog = LibraryCatalog();
      catalog.createPlaylist('Hits');

      expect(catalog.addTrack('Hits', '10'), isTrue);
      expect(catalog.addTrack('Hits', '10'), isFalse);
      expect(catalog.playlists['Hits'], ['10']);
    });

    test('reorderTrack moves track cleanly inside playlist', () {
      final catalog = LibraryCatalog(
        playlists: {
          'Mix': ['1', '2', '3'],
        },
      );

      catalog.reorderTrack('Mix', 0, 3);
      expect(catalog.playlists['Mix'], ['2', '3', '1']);
    });
  });

  group('UserProfile & ListeningHistoryEntry serialization', () {
    test('UserProfile defaults and JSON roundtrip', () {
      const profile = UserProfile.defaults();
      expect(profile.name, 'João Nicolas');
      expect(profile.handle, '@JoaoNicolasFreitas');
      expect(profile.badge, 'Premium');

      final custom = profile.copyWith(name: 'Maria', handle: 'maria_music');
      final restored = UserProfile.fromJson(custom.toJson());
      expect(restored.name, 'Maria');
      expect(restored.handle, '@maria_music');
    });

    test('ListeningHistoryEntry JSON roundtrip and time formatting', () {
      const entry = ListeningHistoryEntry(
        trackId: 15,
        title: 'Good Luck, Babe!',
        artist: 'Chappell Roan',
        playedAtMillis: 1700000000000,
      );
      final restored = ListeningHistoryEntry.fromJson(entry.toJson());
      expect(restored.trackId, 15);
      expect(restored.title, 'Good Luck, Babe!');
      expect(restored.artist, 'Chappell Roan');
      expect(restored.playedAtMillis, 1700000000000);

      expect(ListeningHistoryEntry.formatListeningSeconds(0), '0m');
      expect(ListeningHistoryEntry.formatListeningSeconds(1800), '30m');
      expect(ListeningHistoryEntry.formatListeningSeconds(7200), '2h');
    });
  });
}
