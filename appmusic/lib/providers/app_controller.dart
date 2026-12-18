import 'dart:async';
import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/audio_track.dart';
import '../models/download_job.dart';
import '../models/library_catalog.dart';
import '../models/listening_history_entry.dart';
import '../models/user_profile.dart';
import '../services/audio_library_service.dart';
import '../services/download_service.dart';
import '../services/media_deletion_service.dart';
import '../services/music_audio_handler.dart';
import '../widgets/artwork_tile.dart';

class AppController extends ChangeNotifier {
  AppController({
    required this.audioHandler,
    AudioLibraryService? libraryService,
    MediaDeletionService? deletionService,
    SharedPreferencesAsync? preferences,
    DownloadService? downloadService,
  }) : downloadService = downloadService ?? DownloadService(),
       _libraryService = libraryService ?? AudioLibraryService(),
       _deletionService = deletionService ?? MediaDeletionService(),
       _preferences = preferences ?? SharedPreferencesAsync() {
    this.downloadService.addListener(_onDownloadsChanged);
    _mediaItemSub = audioHandler.mediaItem.listen(_onActiveMediaItem);
    _playbackStateSub = audioHandler.playbackState.listen(_onPlaybackState);
  }

  final MusicAudioHandler audioHandler;
  final DownloadService downloadService;
  final AudioLibraryService _libraryService;
  final MediaDeletionService _deletionService;
  final SharedPreferencesAsync _preferences;

  StreamSubscription<MediaItem?>? _mediaItemSub;
  StreamSubscription<PlaybackState>? _playbackStateSub;
  Timer? _listeningClockTimer;
  Timer? _sleepTimer;

  final LibraryCatalog catalog = LibraryCatalog();
  List<AudioTrack> tracks = const [];
  List<ListeningHistoryEntry> history = const [];
  UserProfile profile = const UserProfile.defaults();
  int listenedSeconds = 0;
  bool onboardingCompleted = false;
  bool isInitialized = false;
  bool isLoading = false;
  bool permissionDenied = false;
  bool isDarkTheme = true;
  double playbackSpeed = 1.0;
  DateTime? sleepTimerEndsAt;
  String? errorMessage;

  int _lastRecordedTrackId = -1;
  int _unsavedListeningTicks = 0;
  int _knownCompletedDownloads = 0;

  List<AudioTrack> get favorites => tracks
      .where((track) => catalog.favorites.contains('${track.id}'))
      .toList();

  String get formattedListeningTime =>
      ListeningHistoryEntry.formatListeningSeconds(listenedSeconds);

  Duration? get sleepTimerRemaining {
    final target = sleepTimerEndsAt;
    if (target == null) return null;
    final diff = target.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  Future<void> initialize() async {
    await _loadSavedData();
    await downloadService.initialize();
    _knownCompletedDownloads = downloadService.jobs
        .where(
          (job) =>
              job.status == DownloadJobStatus.completed && job.mediaId != null,
        )
        .length;
    await refreshLibrary();
    isInitialized = true;
    notifyListeners();
  }

  void _onDownloadsChanged() {
    final completedJobs = downloadService.jobs
        .where(
          (job) =>
              job.status == DownloadJobStatus.completed && job.mediaId != null,
        )
        .toList();
    if (completedJobs.length != _knownCompletedDownloads) {
      _knownCompletedDownloads = completedJobs.length;
      for (final job in completedJobs) {
        if (job.mediaId != null) {
          ArtworkTile.evict(job.mediaId!);
        }
      }
      unawaited(refreshLibrary());
    }
  }

  void _onActiveMediaItem(MediaItem? item) {
    if (item == null) return;
    final id = int.tryParse(item.id);
    if (id == null || id == _lastRecordedTrackId) return;
    _lastRecordedTrackId = id;
    AudioTrack? track;
    for (final candidate in tracks) {
      if (candidate.id == id) {
        track = candidate;
        break;
      }
    }
    unawaited(
      recordTrackPlay(
        track ??
            AudioTrack(
              id: id,
              uri: item.extras?['uri'] as String? ?? '',
              title: item.title,
              artist: item.artist ?? 'Artista desconhecido',
              album: item.album ?? 'Álbum desconhecido',
              duration: item.duration ?? Duration.zero,
            ),
      ),
    );
  }

  void _onPlaybackState(PlaybackState state) {
    if (state.playing) {
      _listeningClockTimer ??= Timer.periodic(const Duration(seconds: 5), (_) {
        listenedSeconds += 5;
        _unsavedListeningTicks++;
        if (_unsavedListeningTicks >= 3) {
          _unsavedListeningTicks = 0;
          unawaited(_persistListeningTime());
        }
        notifyListeners();
      });
    } else {
      if (_listeningClockTimer != null) {
        _listeningClockTimer?.cancel();
        _listeningClockTimer = null;
        if (_unsavedListeningTicks > 0) {
          _unsavedListeningTicks = 0;
          unawaited(_persistListeningTime());
        }
      }
    }
  }

  Future<void> completeOnboarding() async {
    onboardingCompleted = true;
    notifyListeners();
    try {
      await _preferences.setBool('onboarding_completed', true);
    } catch (_) {}
  }

  Future<void> reopenOnboarding() async {
    onboardingCompleted = false;
    notifyListeners();
    try {
      await _preferences.setBool('onboarding_completed', false);
    } catch (_) {}
  }

  Future<void> updateProfile({
    required String name,
    required String handle,
  }) async {
    profile = profile.copyWith(name: name, handle: handle);
    notifyListeners();
    try {
      await _preferences.setString('user_profile', jsonEncode(profile.toJson()));
    } catch (error) {
      reportError('Não foi possível salvar o perfil: $error');
    }
  }

  Future<void> recordTrackPlay(AudioTrack track) async {
    final entry = ListeningHistoryEntry(
      trackId: track.id,
      title: track.title,
      artist: track.artist,
      playedAtMillis: DateTime.now().millisecondsSinceEpoch,
    );
    final filtered = history
        .where((existing) => existing.trackId != track.id)
        .take(99)
        .toList();
    history = [entry, ...filtered];
    notifyListeners();
    try {
      await _preferences.setString(
        'listening_history',
        jsonEncode(history.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> clearHistory() async {
    history = const [];
    _lastRecordedTrackId = -1;
    notifyListeners();
    try {
      await _preferences.setString('listening_history', '[]');
    } catch (_) {}
  }

  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    if (duration == null || duration <= Duration.zero) {
      sleepTimerEndsAt = null;
      notifyListeners();
      return;
    }
    sleepTimerEndsAt = DateTime.now().add(duration);
    _sleepTimer = Timer(duration, () {
      sleepTimerEndsAt = null;
      _sleepTimer = null;
      unawaited(audioHandler.pause());
      notifyListeners();
    });
    notifyListeners();
  }

  Future<void> setPlaybackSpeed(double speed) async {
    final clamped = speed.clamp(0.5, 2.0);
    playbackSpeed = clamped;
    notifyListeners();
    await audioHandler.setSpeed(clamped);
  }

  Future<void> enqueueTrack(AudioTrack track) async {
    await audioHandler.appendTrackToQueue(track);
  }

  Future<void> refreshLibrary() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      if (!await _libraryService.requestAudioPermission()) {
        permissionDenied = true;
        return;
      }
      tracks = await _libraryService.scan();
      permissionDenied = false;
    } catch (error) {
      errorMessage = 'Não foi possível ler a biblioteca: $error';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleFavorite(AudioTrack track) async {
    catalog.toggleFavorite('${track.id}');
    notifyListeners();
    await _persistSavedData();
  }

  Future<void> createPlaylist(String name) async {
    catalog.createPlaylist(name);
    notifyListeners();
    await _persistSavedData();
  }

  Future<void> renamePlaylist(String oldName, String newName) async {
    catalog.renamePlaylist(oldName, newName);
    notifyListeners();
    await _persistSavedData();
  }

  Future<void> deletePlaylist(String name) async {
    catalog.deletePlaylist(name);
    notifyListeners();
    await _persistSavedData();
  }

  Future<bool> addTrackToPlaylist(String playlist, AudioTrack track) async {
    final added = catalog.addTrack(playlist, '${track.id}');
    if (!added) return false;
    notifyListeners();
    await _persistSavedData();
    return true;
  }

  Future<void> toggleTrackInPlaylist(String playlist, AudioTrack track) async {
    catalog.toggleTrack(playlist, '${track.id}');
    notifyListeners();
    await _persistSavedData();
  }

  Future<void> reorderPlaylistTrack(
    String playlist,
    int oldIndex,
    int newIndex,
  ) async {
    catalog.reorderTrack(playlist, oldIndex, newIndex);
    notifyListeners();
    await _persistSavedData();
  }

  Future<int> addTracksToPlaylist(
    String playlist,
    Iterable<AudioTrack> tracksToAdd,
  ) async {
    final addedCount = catalog.addTracks(
      playlist,
      tracksToAdd.map((track) => '${track.id}'),
    );
    if (addedCount == 0) return 0;
    await _persistSavedData();
    notifyListeners();
    return addedCount;
  }

  List<AudioTrack> tracksInPlaylist(String playlist) {
    return catalog.tracksInPlaylist(playlist, tracks);
  }

  Future<bool> deleteTrack(AudioTrack track) async {
    final deleted = await _deletionService.delete(track.id);
    if (!deleted) return false;
    ArtworkTile.evict(track.id);
    catalog.removeTrack('${track.id}');
    await _persistSavedData();
    await refreshLibrary();
    return true;
  }

  Future<void> playTrack(
    AudioTrack track, {
    List<AudioTrack>? fromQueue,
  }) async {
    final source = fromQueue ?? tracks;
    final index = source.indexWhere((item) => item.id == track.id);
    if (index < 0) {
      throw StateError('A música não está mais disponível na biblioteca.');
    }
    _lastRecordedTrackId = track.id;
    unawaited(recordTrackPlay(track));
    await audioHandler.playTracks(source, index);
  }

  Future<void> safePlayTrack(
    AudioTrack track, {
    List<AudioTrack>? fromQueue,
  }) async {
    try {
      await playTrack(track, fromQueue: fromQueue);
    } catch (error) {
      reportError('$error');
    }
  }

  Future<void> toggleTheme() async {
    isDarkTheme = !isDarkTheme;
    notifyListeners();
    try {
      await _preferences.setBool('dark_theme', isDarkTheme);
    } catch (error) {
      reportError('Não foi possível salvar o tema: $error');
    }
  }

  void reportError(Object error) {
    errorMessage = error.toString();
    notifyListeners();
  }

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _listeningClockTimer?.cancel();
    _sleepTimer?.cancel();
    _mediaItemSub?.cancel();
    _playbackStateSub?.cancel();
    downloadService.removeListener(_onDownloadsChanged);
    downloadService.dispose();
    super.dispose();
  }

  Future<void> _loadSavedData() async {
    try {
      isDarkTheme = await _preferences.getBool('dark_theme') ?? true;
      onboardingCompleted =
          await _preferences.getBool('onboarding_completed') ?? false;
      listenedSeconds = await _preferences.getInt('listened_seconds') ?? 0;

      final profileData = await _preferences.getString('user_profile');
      if (profileData != null && profileData.isNotEmpty) {
        final decoded = jsonDecode(profileData);
        if (decoded is Map) {
          profile = UserProfile.fromJson(decoded);
        }
      }

      final historyData = await _preferences.getString('listening_history');
      if (historyData != null && historyData.isNotEmpty) {
        final decoded = jsonDecode(historyData);
        if (decoded is List) {
          history = decoded
              .whereType<Map<Object?, Object?>>()
              .map(ListeningHistoryEntry.fromJson)
              .toList();
        }
      }

      final favoriteData = await _preferences.getString('favorites');
      final playlistData = await _preferences.getString('playlists');
      if (favoriteData != null) {
        final decoded = jsonDecode(favoriteData);
        if (decoded is! List) {
          throw const FormatException('Favoritos inválidos.');
        }
        catalog.favorites.addAll(decoded.whereType<String>());
      }
      if (playlistData != null) {
        final decoded = jsonDecode(playlistData);
        if (decoded is! Map) {
          throw const FormatException('Playlists inválidas.');
        }
        for (final entry in decoded.entries) {
          if (entry.key is String && entry.value is List) {
            catalog.playlists[entry.key as String] = (entry.value as List)
                .whereType<String>()
                .toList();
          }
        }
      }
    } catch (error) {
      errorMessage = 'Não foi possível carregar os dados salvos: $error';
    }
  }

  Future<void> _persistListeningTime() async {
    try {
      await _preferences.setInt('listened_seconds', listenedSeconds);
    } catch (_) {}
  }

  Future<void> _persistSavedData() async {
    try {
      await _preferences.setString(
        'favorites',
        jsonEncode(catalog.favorites.toList()),
      );
      await _preferences.setString('playlists', jsonEncode(catalog.playlists));
    } catch (error) {
      errorMessage = 'Não foi possível salvar suas alterações: $error';
      notifyListeners();
      rethrow;
    }
  }
}
