# MusicPlay Neon Redesign, Bugfixes & Full Feature Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Redesign AppMusic into the dark neon purple **MusicPlay** interface (Splash, 3-step Onboarding, 4 main tabs, CD/cover player), fix the `'_dependents.isEmpty': is not true` playlist creation crash, ensure downloaded CD/album covers display everywhere, implement all remaining music app features, and ship an optimized Release APK.

**Architecture:** Keep the existing Flutter + `ChangeNotifier` (`AppController`, `DownloadService`), `just_audio`/`audio_service`, and Android Kotlin `MethodChannel` media/demuxing engine intact while fixing lifecycle/caching/threading bugs at their root causes. Layer modular theme tokens, safe stateful dialogs, hybrid local+YouTube search, persistent history/profile state, and the 4-tab MusicPlay UI shell on top without adding external package bloat.

**Tech Stack:** Flutter (Dart ^3.13.2), `just_audio`, `audio_service`, `audio_session`, `sqflite`, `shared_preferences`, `youtube_explode_dart`, `path_provider`, `permission_handler`, Android Kotlin (`MediaStore`, `MediaMetadataRetriever`, `MediaExtractor`/`MediaMuxer`).

**Spec:** `docs/superpowers/specs/2026-12-17-musicplay-redesign-design.md`

## Global Constraints

- Reuse existing dependencies in `appmusic/pubspec.yaml`; do not add unnecessary heavy packages.
- Copy existing root images (`Retrato Anime Neon com Fones e Música.png` -> `appmusic/assets/images/anime_hero.png`, `Ícone Neon de Música Roxa.png` -> `appmusic/assets/images/neon_note.png`) for bundled UI assets.
- Do not break or alter the native AAC demuxing logic (`MediaExtractor` + `MediaMuxer`) or `artwork_{mediaId}.jpg` storage location in `DownloadManagerBridge.kt`.
- Core palette: `voidBlack` `#07050C`, `surfaceDark` `#130F1E`, `surfaceElevated` `#1C152E`, `neonPurple` `#8B2CF5`, `electricViolet` `#B565FF`, `textPrimary` `#F8F7FC`, `textMuted` `#9E96B0`.
- Offline resilience: when offline, `Busca` and all screens must still work cleanly with local tracks without intrusive errors.
- No dead buttons anywhere across Onboarding, `Início`, `Busca`, `Download`, `Perfil`, subscreens, or `PlayerScreen`.

## Review Focus

- **Rapid dialog submit/cancel during route exit animation:** Submitting or cancelling `TextInputDialog` (playlist create/rename, profile edit, server URL) must never throw `TextEditingController was used after being disposed` or `'_dependents.isEmpty': is not true`.
- **YouTube `maxresdefault.jpg` returning HTTP 404:** `DownloadService.candidateArtworkUrls` must fall back to `hqdefault.jpg` and `mqdefault.jpg` so downloaded songs always obtain a valid cover image.
- **Transient `null` artwork before file import completes:** `ArtworkTile` must not permanently cache `null` bytes, so newly imported downloads render their cover immediately on refresh.
- **Offline search on `Busca` tab:** Network failure in `MusicSearchService` must swallow connectivity exceptions cleanly and still display matching local tracks.
- **Empty library actions ("Ouvir agora", Shuffle, Play All):** Pressing `"Ouvir agora ▶"` on `Início` when `tracks` is empty must navigate smoothly to `Busca`/`Download` instead of throwing an index/state error.

---

### Task 1: Assets, Neon Theme Tokens & Reusable Brand Widgets

**Files:**
- Create: `appmusic/assets/images/anime_hero.png` (copied from root `Retrato Anime Neon com Fones e Música.png`)
- Create: `appmusic/assets/images/neon_note.png` (copied from root `Ícone Neon de Música Roxa.png`)
- Modify: `appmusic/pubspec.yaml`
- Create: `appmusic/lib/theme/music_play_theme.dart`
- Test: `appmusic/test/theme_and_widgets_test.dart`

**Interfaces:**
- Produces:
  - `MusicPlayColors` (`voidBlack`, `surfaceDark`, `surfaceElevated`, `neonPurple`, `electricViolet`, `textPrimary`, `textMuted`)
  - `MusicPlayTheme.dark()` and `MusicPlayTheme.light()` -> `ThemeData`
  - `MusicPlayBrand({double fontSize = 24, bool showWaveIcon = false})` -> `Widget`
  - `NeonPillButton({required String label, required VoidCallback? onPressed, IconData? trailingIcon, IconData? leadingIcon, bool expanded = false})` -> `Widget`
  - `SectionHeader({required String title, String? actionLabel, VoidCallback? onAction})` -> `Widget`

- [ ] **Step 1: Copy bundled image assets and register `assets/images/` in `pubspec.yaml`**
- [ ] **Step 2: Write failing widget test in `appmusic/test/theme_and_widgets_test.dart` verifying `MusicPlayTheme.dark()`, `MusicPlayBrand`, and `NeonPillButton`**
- [ ] **Step 3: Run `flutter test test/theme_and_widgets_test.dart` and verify FAIL**
- [ ] **Step 4: Implement `appmusic/lib/theme/music_play_theme.dart`**
- [ ] **Step 5: Run `flutter test test/theme_and_widgets_test.dart` and verify PASS**

---

### Task 2: Artwork Display Fixes, Fallback URLs, History, Profile & Controller Extensions

**Files:**
- Modify: `appmusic/lib/models/audio_track.dart`
- Create: `appmusic/lib/models/listening_history_entry.dart`
- Create: `appmusic/lib/models/user_profile.dart`
- Modify: `appmusic/lib/models/library_catalog.dart`
- Modify: `appmusic/lib/widgets/artwork_tile.dart`
- Modify: `appmusic/lib/services/audio_library_service.dart`
- Modify: `appmusic/lib/services/music_audio_handler.dart`
- Modify: `appmusic/lib/services/download_service.dart`
- Modify: `appmusic/lib/providers/app_controller.dart`
- Test: `appmusic/test/artwork_and_controller_test.dart`

**Interfaces:**
- Produces:
  - `AudioTrack(..., {int? dateAdded, String? artworkUri})` (`toMediaItem()` uses `Uri.parse(artworkUri!)` when non-empty)
  - `DownloadService.candidateArtworkUrls(String? primaryUrl, {String? sourceUrl})` -> `List<String>`
  - `ArtworkTile({required AudioTrack track, required double size, double borderRadius = 16, bool isDisc = false})`, `ArtworkTile.cacheValidBytesOnly`, `ArtworkTile.evict(int mediaId)`, `ArtworkTile.clearCache()`
  - `LibraryCatalog.addTrack(String playlist, String trackId) -> bool`, `LibraryCatalog.reorderTrack(String playlist, int oldIndex, int newIndex)`
  - `UserProfile({required String name, required String handle, String badge = 'Premium'})`
  - `ListeningHistoryEntry({required int trackId, required String title, required String artist, required int playedAtMillis})`
  - `AppController` extensions: `onboardingCompleted`, `completeOnboarding()`, `reopenOnboarding()`, `profile`, `updateProfile(...)`, `history`, `listenedSeconds`, `formattedListeningTime`, `clearHistory()`, `sleepTimerRemaining`, `setSleepTimer(Duration?)`, `playbackSpeed`, `setPlaybackSpeed(double)`, `addQueueTrackNext(AudioTrack)`, `reorderPlaylistTrack(...)`

- [ ] **Step 1: Write failing unit & widget tests in `appmusic/test/artwork_and_controller_test.dart`** covering:
  - `DownloadService.candidateArtworkUrls` fallback to `hqdefault.jpg` & `mqdefault.jpg`
  - `ArtworkTile` not permanently caching `null` when initial query returns `null`
  - `AudioTrack.toMediaItem()` using `artworkUri` when available
  - `LibraryCatalog.addTrack` (idempotent add without accidental removal) and `reorderTrack`
  - `AppController` onboarding flag, profile persistence, history recording, and formatted listening time
- [ ] **Step 2: Run `flutter test test/artwork_and_controller_test.dart` and verify FAIL**
- [ ] **Step 3: Implement model, artwork cache, fallback artwork download, audio speed/queue helpers, and `AppController` updates**
- [ ] **Step 4: Run `flutter test` across the full suite and verify PASS**

---

### Task 3: Safe Stateful Dialogs & Playlist Creation Crash Fix (`_dependents.isEmpty`)

**Files:**
- Create: `appmusic/lib/widgets/text_input_dialog.dart`
- Create: `appmusic/lib/widgets/track_picker_sheet.dart`
- Modify: `appmusic/lib/widgets/track_tile.dart`
- Modify: `appmusic/lib/screens/playlists_screen.dart`
- Modify: `appmusic/lib/screens/library_screen.dart`
- Test: `appmusic/test/playlist_dialog_regression_test.dart`

**Interfaces:**
- Consumes: Task 1 (`MusicPlayColors`), Task 2 (`AppController`, `LibraryCatalog.addTrack`, `ArtworkTile`)
- Produces:
  - `showTextInputDialog(BuildContext context, {required String title, required String label, String initialValue = '', String confirmLabel = 'Salvar', String? hintText}) -> Future<String?>`
  - `showProfileEditDialog(BuildContext context, {required String currentName, required String currentHandle}) -> Future<({String name, String handle})?>`
  - `showTrackPickerSheet(BuildContext context, {required AppController controller, required String playlistName}) -> Future<int>`
  - `PlaylistsScreen`, `PlaylistDetailScreen` (reactive via `ListenableBuilder`, empty/populated states with `"Adicionar músicas"`, `"Tocar"`, `"Aleatório"`, drag reorder)
  - `LibraryScreen` upgraded with `Músicas` | `Artistas` | `Álbuns` tabs, search, sort, and safe playlist dialogs

- [ ] **Step 1: Write failing widget regression test in `appmusic/test/playlist_dialog_regression_test.dart`** simulating opening `"Criar playlist"`, typing a name, submitting, pumping frames through route exit transition + immediate parent rebuild, asserting zero framework/disposed assertions and verifying `TrackPickerSheet` adds selected tracks and updates `PlaylistDetailScreen` reactively
- [ ] **Step 2: Run `flutter test test/playlist_dialog_regression_test.dart` and verify FAIL**
- [ ] **Step 3: Implement `TextInputDialog`, `TrackPickerSheet`, reactive `PlaylistsScreen`/`PlaylistDetailScreen`, non-toggling `TrackTile` playlist chooser, and tabbed `LibraryScreen`**
- [ ] **Step 4: Run `flutter test` and verify PASS**

---

### Task 4: Splash Screen & 3-Step First-Time Onboarding Flow

**Files:**
- Create: `appmusic/lib/screens/splash_screen.dart`
- Create: `appmusic/lib/screens/onboarding_screen.dart`
- Test: `appmusic/test/onboarding_screen_test.dart`

**Interfaces:**
- Consumes: Task 1 (`MusicPlayColors`, `MusicPlayBrand`, `NeonPillButton`), Task 2 (`AppController.completeOnboarding`)
- Produces:
  - `MusicPlaySplashScreen({String statusText = 'Carregando...'})`
  - `OnboardingScreen({required VoidCallback onFinish})` with pages `1 / 3` (`Música sem limites`), `2 / 3` (`Descubra novas músicas`), `3 / 3` (`Crie sua experiência`)

- [ ] **Step 1: Write failing widget test in `appmusic/test/onboarding_screen_test.dart`** verifying page counter `1 / 3` -> `2 / 3` -> `3 / 3`, headlines, `"Próximo →"` advancing pages, and `"Começar →"` invoking `onFinish`
- [ ] **Step 2: Run `flutter test test/onboarding_screen_test.dart` and verify FAIL**
- [ ] **Step 3: Implement `MusicPlaySplashScreen` and `OnboardingScreen` with neon custom illustrations matching Image 1**
- [ ] **Step 4: Run `flutter test test/onboarding_screen_test.dart` and verify PASS**

---

### Task 5: Hybrid Search Service & `Busca` Tab (`SearchScreen`)

**Files:**
- Create: `appmusic/lib/services/music_search_service.dart`
- Create: `appmusic/lib/screens/search_screen.dart`
- Test: `appmusic/test/search_screen_test.dart`

**Interfaces:**
- Consumes: Task 1 (`MusicPlayColors`, `SectionHeader`), Task 2 (`AppController`, `DownloadService`), Task 3 (`TrackTile`)
- Produces:
  - `OnlineTrackResult({required String videoId, required String title, required String artist, required String sourceUrl, String? thumbnailUrl, Duration? duration})`
  - `MusicSearchService` (`searchOnline(String query) -> Future<List<OnlineTrackResult>>`, `filterLocal(List<AudioTrack> tracks, String query) -> List<AudioTrack>`)
  - `SearchScreen({required AppController controller})` matching Image 2 Tab 2 (`Buscar músicas, artistas...`, `Buscas populares` chips, 3x2 `Categorias` grid + `Ver mais >`, `Novidades` / hybrid results with 1-tap audio download)

- [ ] **Step 1: Write failing unit & widget tests in `appmusic/test/search_screen_test.dart`** covering local filtering, offline fallback when online search throws, chip/category tap updating query, and 1-tap download action
- [ ] **Step 2: Run `flutter test test/search_screen_test.dart` and verify FAIL**
- [ ] **Step 3: Implement `MusicSearchService` and `SearchScreen`**
- [ ] **Step 4: Run `flutter test test/search_screen_test.dart` and verify PASS**

---

### Task 6: Redesigned `Início`, `Download`, `Perfil`, Subscreens, CD `PlayerScreen` & 4-Tab Shell

**Files:**
- Modify: `appmusic/lib/screens/home_screen.dart`
- Modify: `appmusic/lib/screens/download_screen.dart`
- Create: `appmusic/lib/screens/profile_screen.dart`
- Create: `appmusic/lib/screens/favorites_screen.dart`
- Create: `appmusic/lib/screens/history_screen.dart`
- Create: `appmusic/lib/screens/help_support_screen.dart`
- Modify: `appmusic/lib/screens/settings_screen.dart`
- Modify: `appmusic/lib/screens/player_screen.dart`
- Modify: `appmusic/lib/app.dart`
- Modify: `appmusic/lib/main.dart`
- Test: `appmusic/test/navigation_shell_test.dart`

**Interfaces:**
- Consumes: Tasks 1–5
- Produces:
  - 4-tab `AppMusicApp` shell (`Início`, `Busca`, `Download`, `Perfil`) with Onboarding gate, floating neon MiniPlayer, notification activity sheet, smart + custom `Playlists em destaque`, `Download` hero + `"Músicas baixadas"` with `ArtworkTile` & purple `✓` badge, `Perfil` with live stats & all 7 working menu items, and `PlayerScreen` with CD/cover mode, Sleep Timer, Playback Speed, Add-to-Playlist, and artwork queue.

- [ ] **Step 1: Write failing widget integration test in `appmusic/test/navigation_shell_test.dart`** verifying Onboarding gate -> 4 tabs (`Início`, `Busca`, `Download`, `Perfil`), empty-library `"Ouvir agora"` navigation, `Download` tab rendering hero + downloaded songs with covers, and `Perfil` menu navigation to `Minha Biblioteca`, `Playlists`, `Favoritos`, `Histórico`, `Configurações`, `Ajuda e Suporte`
- [ ] **Step 2: Run `flutter test test/navigation_shell_test.dart` and verify FAIL**
- [ ] **Step 3: Implement `HomeScreen`, `DownloadScreen`, `ProfileScreen`, `FavoritesScreen`, `HistoryScreen`, `HelpSupportScreen`, updated `SettingsScreen`, CD `PlayerScreen`, `app.dart`, and `main.dart`**
- [ ] **Step 4: Run `flutter test` and `flutter analyze` and verify PASS with 0 issues**

---

### Task 7: Android Native Threading, Manifest/Styles & Release APK Build

**Files:**
- Modify: `appmusic/android/app/src/main/kotlin/com/example/appmusic/MainActivity.kt`
- Modify: `appmusic/android/app/src/main/kotlin/com/example/appmusic/DownloadManagerBridge.kt`
- Modify: `appmusic/android/app/src/main/AndroidManifest.xml`
- Modify: `appmusic/android/app/src/main/res/values/colors.xml`
- Modify: `appmusic/android/app/src/main/res/values/styles.xml`
- Modify: `appmusic/android/app/src/main/res/values-night/styles.xml`
- Create: `appmusic/android/app/src/main/res/values-v31/styles.xml`
- Create: `appmusic/android/app/proguard-rules.pro`
- Modify: `appmusic/android/app/build.gradle.kts`
- Output APK: `AppMusic-APK/MusicPlay-release.apk` (and `AppMusic-APK/AppMusic-release.apk`)

**Interfaces:**
- Consumes: Task 2 (`artworkUri` key in `querySongs` response)
- Produces:
  - Off-main-thread execution (`Executors`) for `querySongs`, `queryArtwork`, and `importDownloadedAudio`
  - `artworkUri` populated from `File(filesDir, "artwork_$id.jpg")` when present
  - Android 9+ cleartext HTTP support for local Python converter & direct HTTP links
  - Verified `flutter build apk --release` artifact copied to `AppMusic-APK/`

- [ ] **Step 1: Offload `querySongs`, `queryArtwork`, and `importDownloadedAudio` to background executor threads in `MainActivity.kt` and `DownloadManagerBridge.kt`, and include `artworkUri` in `querySongs`**
- [ ] **Step 2: Update `AndroidManifest.xml` (`usesCleartextTraffic="true"`, `label="MusicPlay"`), `colors.xml` (`#07050C`), `styles.xml` / `values-v31/styles.xml`, and `proguard-rules.pro` + `build.gradle.kts`**
- [ ] **Step 3: Run `flutter analyze` and `flutter test` and verify 0 errors and all tests green**
- [ ] **Step 4: Run `flutter build apk --release`, verify exit code 0, and copy the resulting APK into `AppMusic-APK/`**
