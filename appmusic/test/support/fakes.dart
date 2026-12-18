import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:appmusic/models/audio_track.dart';
import 'package:appmusic/models/download_job.dart';
import 'package:appmusic/models/download_preview.dart';
import 'package:appmusic/services/audio_library_service.dart';
import 'package:appmusic/services/download_service.dart';
import 'package:appmusic/services/media_deletion_service.dart';
import 'package:appmusic/services/music_audio_handler.dart';

AudioTrack track(int id, {String? title, String? artist, int? dateAdded}) =>
    AudioTrack(
      id: id,
      uri: 'content://media/external/audio/media/$id',
      title: title ?? 'Faixa $id',
      artist: artist ?? 'Artista',
      album: 'Álbum',
      duration: const Duration(minutes: 3),
      dateAdded: dateAdded,
    );

List<int> idsOf(Iterable<AudioTrack> tracks) => [for (final t in tracks) t.id];

/// Deixa rodar microtarefas e futures de `unawaited(...)`.
Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Biblioteca sem MediaStore: devolve [tracks] e conta as leituras.
class FakeLibraryService extends AudioLibraryService {
  FakeLibraryService({List<AudioTrack>? tracks}) : tracks = tracks ?? [];

  List<AudioTrack> tracks;
  bool permissionGranted = true;
  Object? scanError;
  int scanCount = 0;

  @override
  Future<bool> requestAudioPermission() async => permissionGranted;

  @override
  Future<List<AudioTrack>> scan() async {
    scanCount++;
    final error = scanError;
    if (error != null) throw error;
    return List.of(tracks);
  }
}

/// Exclusão sem Android: responde [result] e registra os IDs pedidos.
class FakeDeletionService extends MediaDeletionService {
  bool result = true;
  final List<int> requestedIds = [];

  @override
  Future<bool> delete(int mediaId) async {
    requestedIds.add(mediaId);
    return result;
  }
}

/// Fila de downloads sem banco nem rede: o teste controla [jobs].
/// `resolve` continua real (links diretos não usam rede).
class FakeDownloadService extends DownloadService {
  final List<
    ({
      String sourceUrl,
      DownloadAudioOption option,
      String? title,
      String? artist,
      String? artworkUrl,
    })
  >
  enqueued = [];
  final List<String> actions = [];

  @override
  Future<void> initialize() async {}

  void emit(List<DownloadJob> next) {
    jobs = next;
    notifyListeners();
  }

  @override
  Future<int?> enqueue(
    String sourceUrl,
    DownloadAudioOption option, {
    String? title,
    String? artist,
    String? artworkUrl,
  }) async {
    enqueued.add((
      sourceUrl: sourceUrl,
      option: option,
      title: title,
      artist: artist,
      artworkUrl: artworkUrl,
    ));
    return enqueued.length;
  }

  @override
  Future<void> cancel(int jobId) async => actions.add('cancel $jobId');

  @override
  Future<void> retry(int jobId) async => actions.add('retry $jobId');

  @override
  Future<void> remove(int jobId) async => actions.add('remove $jobId');

  @override
  Future<void> clearCompleted() async => actions.add('clearCompleted');
}

/// Player falso: só registra o que o app pediu para tocar, sem tocar canais nativos.
class FakeAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler
    implements MusicAudioHandler {
  final List<({List<AudioTrack> tracks, int index})> played = [];

  @override
  Stream<Duration> get positionStream => const Stream<Duration>.empty();

  @override
  Stream<Duration?> get durationStream => const Stream<Duration?>.empty();

  @override
  Future<void> playTracks(List<AudioTrack> tracks, int initialIndex) async {
    played.add((tracks: List.of(tracks), index: initialIndex));
  }

  @override
  Future<void> appendTrackToQueue(AudioTrack track) async {}
}

DownloadJob job(
  int id, {
  DownloadJobStatus status = DownloadJobStatus.queued,
  int? mediaId,
  double progress = 0,
}) => DownloadJob(
  id: id,
  sourceUrl: 'https://example.com/$id.mp3',
  title: 'Download $id',
  status: status,
  progress: progress,
  createdAt: id,
  mediaId: mediaId,
);
