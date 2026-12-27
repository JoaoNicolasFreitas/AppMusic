# Arquitetura

Visão de como as peças do **AppMusic (MusicPlay)** se conectam. Para contratos exatos (métodos, argumentos, endpoints), veja [contratos.md](contratos.md). Para o porquê das escolhas, veja os [ADRs](adr/README.md).

## Camadas do app Flutter (`appmusic/lib/`)

```text
main.dart                  Bootstrap: inicia AudioService (timeout 15 s), pede permissão de notificação
  └─ app.dart              MaterialApp (tema MusicPlay), Splash → Onboarding → _HomeShell (4 abas) + MiniPlayer
       ├─ theme/           MusicPlayTheme (paleta Branco & Violeta Royal + arte Anime Neon)
       ├─ screens/         Abas: HomeScreen, SearchScreen, DownloadScreen, ProfileScreen
       │                   Telas empilhadas: LibraryScreen, FavoritesScreen, HistoryScreen,
       │                   PlaylistsScreen (+ PlaylistDetailScreen), PlayerScreen, SettingsScreen, HelpSupportScreen
       └─ widgets/         MiniPlayer (presente no shell e em todas as telas empilhadas),
                           TrackTile, ArtworkTile (cache em memória), TrackPickerSheet, TextInputDialog
providers/
  app_controller.dart      ChangeNotifier único: faixas, catálogo, perfil, histórico, tempo de escuta,
                           velocidade, sleep timer, onboarding e erros. Orquestra os serviços.
services/
  audio_library_service.dart   Canal nativo da biblioteca + bypass de permissão no iOS + ordenação + filtro AUD-
  music_audio_handler.dart     audio_service + just_audio (fila, controles, interrupções, velocidade)
  download_service.dart        Fila de downloads (sqflite), download HTTP, importação nativa
  download_resolver.dart       Link → DownloadPreview (Python → Piped → InnerTube MWEB + EJS → youtube_explode)
  music_search_service.dart    Busca unificada (biblioteca local + resultados do YouTube)
  media_deletion_service.dart  Exclusão via canal nativo
models/                        Classes puras/imutáveis: AudioTrack, LibraryCatalog, PlaybackQueue,
                               DownloadJob, DownloadPreview/DownloadAudioOption,
                               UserProfile, ListeningHistoryEntry
```

Regras de dependência (manter):

- `models/` não depende de telas nem de serviços (apenas `audio_service` em `AudioTrack.toMediaItem`). É onde a lógica pura e testável deve morar.
- `services/` não conhecem telas.
- Telas falam com o `AppController` e, para downloads, com `controller.downloadService`.
- Pontos de injeção para teste (padrões mantêm o comportamento de produção): `AppController(...)`, `AudioLibraryService(isIOS:)`, `DownloadService(resolver:, databasePath:)` e `DownloadResolver(pipedInstances:)`.

## Lado nativo Android (`appmusic/android/app/src/main/kotlin/com/example/appmusic/`)

| Arquivo | Responsabilidade |
|---|---|
| `MainActivity.kt` | Herda `AudioServiceActivity`. Registra os 4 canais nativos. Implementa `querySongs`, `getArtwork` e `deleteAudio` (com diálogo de autorização Android 11+ / `RecoverableSecurityException` no 10). |
| `DownloadManagerBridge.kt` | `importDownloadedAudio` (extrai AAC via `MediaExtractor`+`MediaMuxer`, grava no `MediaStore` e salva capa). Mantém código legado do `DownloadManager` não usado pelo Dart (ver D-01 em [bugs-conhecidos.md](bugs-conhecidos.md)). |
| `JsChallengeBridge.kt` | Canal `appmusic/js_solver`: executa `assets/js/yt.solver.{lib,core}.min.js` (yt-dlp/ejs 0.9.0) em `WebView` headless offline com cache de `preprocessed_player`. |

Arquivos gravados no Android:
- Música importada: coleção `MediaStore.Audio` (volume externo primário), álbum `Downloads`.
- Capa de música baixada: `filesDir/artwork_<mediaId>.jpg`.

## Lado nativo iOS (`appmusic/ios/Runner/AppDelegate.swift`)

Registrado em `didInitializeImplicitFlutterEngine(_:)` via `engineBridge.applicationRegistrar.messenger()` (compatível com `UIScene` / `SceneDelegate.swift`):

| Componente (em `AppDelegate.swift`) | Responsabilidade |
|---|---|
| `IosMediaLibraryStore` | Canais `appmusic/media_library` e `appmusic/media_deletion`: gerencia `Documents/AppMusic` (exposta no app **Arquivos** via `UIFileSharingEnabled` e `LSSupportsOpeningDocumentsInPlace`), mantém índice persistente `Application Support/appmusic_ios_catalog.json`, filtra `AUD-`, lê capas em cache `artwork_<id>.jpg` ou embutidas via `AVURLAsset`. |
| `IosDownloadImporter` | Canal `appmusic/media_downloader`: extrai AAC `.m4a` via `AVAssetExportSession(presetName: AVAssetExportPresetAppleM4A)` quando o alvo é áudio e o container contém vídeo (`RN-40`), preserva `.mp4`, evita colisão de nomes e registra no catálogo. |
| `IosJsChallengeBridge` | Canal `appmusic/js_solver`: executa `assets/js/yt.solver.{lib,core}.min.js` em `WKWebView` headless offline via `callAsyncJavaScript` (iOS 15+), com cache de `preprocessed_player` e timeout de 20 s. |

## Fluxo: biblioteca

```text
AppController.refreshLibrary
  → AudioLibraryService.requestAudioPermission      (Android: permission_handler · iOS: retorna true direto)
  → AudioLibraryService.scan
      → canal appmusic/media_library: querySongs    (Android: MediaStore · iOS: Documents/AppMusic + JSON)
      ← lista de mapas → valida, filtra AUD-, deduplica, limpa metadados → List<AudioTrack>
  → notifyListeners → telas redesenham
```

## Fluxo: download

```text
DownloadScreen / SearchScreen ("Consultar link" ou escolha de resultado)
  → DownloadService.resolve → DownloadResolver.resolve(texto)
      ├─ não é YouTube → valida http(s) → 1 opção "direct"
      └─ é YouTube (videoId)
           1. conversor Python      (GET /health, GET /api/info) → 4 opções py_*
           2. Piped                 (GET {instância}/streams/{id}) → muxed: áudio + vídeos
           3. InnerTube MWEB + EJS  (POST youtubei/v1/player + appmusic/js_solver) → áudio M4A + vídeo MP4
           4. youtube_explode       (manifest.muxed com maior bitrate) → fallback final
  ← DownloadPreview (título, artista, capa, duração, opções)

"Baixar agora"
  → DownloadService.enqueue → INSERT download_jobs (status queued) → _pumpQueue
_pumpQueue (um por vez)
  → status running → _executeDownload
      → (se resolved_url inválida) resolve de novo
      → _downloadHttpStream
           → baixa capa para arquivo temporário (timeout 6 s)
           → GET da mídia com cabeçalhos compatíveis
           → _streamToFile: grava em temp, atualiza progresso (~350 ms) e velocidade (~800 ms)
           → canal appmusic/media_downloader: importDownloadedAudio
                 Nativo (Kotlin/Swift): destino áudio com trilha de vídeo? → extrai AAC (.m4a)
                 salva na biblioteca nativa + capa + retorna {mediaId, outputUri}
           ← status completed
      → falhou? resolve de novo 1 vez e repete; senão status failed
  → próximo da fila
AppController (listener do DownloadService) → refreshLibrary quando conclui novo download
```

## Fluxo: reprodução

```text
Tela → AppController.playTrack(track, fromQueue?)
  → registra histórico (ListeningHistoryEntry) e contador de tempo de escuta
  → MusicAudioHandler.playTracks(lista, índice)
      → queue.add(MediaItems) → just_audio.setAudioSources(content:// ou file:// URIs) → play
just_audio streams → MusicAudioHandler publica playbackState / mediaItem
  → audio_service → notificação / tela de bloqueio (Android e iOS)
  → StreamBuilders no MiniPlayer (em todas as telas) e no PlayerScreen
```

## Persistência

| Onde | O quê | Detalhe |
|---|---|---|
| `SharedPreferencesAsync` | `favorites`, `playlists`, `onboarding_completed`, `listened_seconds`, `user_profile`, `listening_history` | JSON e primitivos. Ver RN-15 em [especificacoes.md](especificacoes.md). |
| `SharedPreferences` (API legada) | `python_converter_url` | Lido por `SettingsScreen` e `DownloadResolver`. Backend separado no Android ([ADR-0004](adr/0004-persistencia-local.md)). |
| sqflite `appmusic_downloads.db` | tabela `download_jobs` | Schema versão 5. Status salvo como **índice do enum** `DownloadJobStatus`. |
| MediaStore (Android) / `Documents/AppMusic` + `appmusic_ios_catalog.json` (iOS) | músicas da biblioteca | Fonte da verdade da biblioteca ([ADR-0002](adr/0002-mediastore-como-fonte-da-biblioteca.md), [ADR-0008](adr/0008-suporte-ios-swift-e-ci-macos.md)). |
| `filesDir/artwork_<id>.jpg` (Android) / `Application Support/artwork_<id>.jpg` (iOS) | capas de downloads | Apagada ao excluir a faixa. |

### Tabela `download_jobs` (v5)

| Coluna | Tipo | Nota |
|---|---|---|
| `id` | INTEGER PK AUTOINCREMENT | |
| `source_url` | TEXT NOT NULL **UNIQUE** | URL normalizada (`https://www.youtube.com/watch?v=<id>` para YouTube) |
| `title` | TEXT NOT NULL | |
| `status` | INTEGER NOT NULL | índice de `queued, running, paused, completed, failed, cancelled` — **não reordenar o enum** |
| `progress` | REAL | 0..1 |
| `created_at` | INTEGER | epoch ms |
| `resolved_url`, `extension` | TEXT | v2 |
| `download_id` | INTEGER | legado do `DownloadManager` Android |
| `bytes_downloaded`, `total_bytes` | INTEGER | |
| `speed_bytes_per_second`, `remaining_seconds` | INTEGER | v3 |
| `output_uri`, `media_id` | TEXT / INTEGER | preenchidos ao concluir |
| `error` | TEXT | |
| `artist` | TEXT | v4 |
| `artwork_url` | TEXT | v5 |

Mudança de schema = subir `version` em `openDatabase` **e** adicionar passo em `onUpgrade` **e** atualizar esta tabela.

## Dependências principais (`appmusic/pubspec.yaml`)

| Pacote | Uso |
|---|---|
| `audio_service` ^0.18.19 | serviço em primeiro plano, notificação e controles de tela bloqueada |
| `just_audio` ^0.10.6, `audio_session` ^0.2.4 | motor de reprodução e foco de áudio |
| `permission_handler` ^12.0.1 | permissões de áudio/notificação no Android |
| `shared_preferences` ^2.5.6 | preferências e dados locais |
| `sqflite` ^2.4.2 | fila persistente de downloads |
| `youtube_explode_dart` **3.1.0 (fixo)** | fallback de resolução do YouTube |
| `path_provider` ^2.1.5 | diretórios temporários |

SDK Dart `^3.13.2` (Flutter de referência: `3.47.2`). Lints: `flutter_lints` (`^6.0.0`).
