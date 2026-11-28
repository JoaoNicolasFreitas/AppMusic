# Arquitetura

Visão de como as peças se conectam. Para contratos exatos (métodos, argumentos, endpoints) veja
[contratos.md](contratos.md). Para o porquê das escolhas, veja os [ADRs](adr/README.md).

## Camadas do app Flutter (`appmusic/lib/`)

```
main.dart            Bootstrap: inicia AudioService (timeout 15 s), pede permissão de notificação
  └─ app.dart        MaterialApp, tema, shell com 5 abas (IndexedStack) + mini player
       └─ screens/   Telas. Recebem o AppController por construtor.
       └─ widgets/   TrackTile (ações por faixa), ArtworkTile (capa com cache em memória)
providers/
  app_controller.dart   ChangeNotifier único: faixas, catálogo, tema, erros. Orquestra serviços.
services/
  audio_library_service.dart   MediaStore (via canal) + ordenação + filtro AUD-
  music_audio_handler.dart     audio_service + just_audio (fila, controles, interrupções)
  download_service.dart        Fila de downloads (sqflite), download HTTP, importação nativa
  download_resolver.dart       Link → DownloadPreview (Python → Piped → youtube_explode)
  media_deletion_service.dart  Exclusão via canal nativo
models/              Classes imutáveis/puras: AudioTrack, LibraryCatalog, PlaybackQueue,
                     DownloadJob, DownloadPreview/DownloadAudioOption
```

Regras de dependência (como está hoje, manter):

- `models/` não depende de nada do app (só `audio_service` em `AudioTrack.toMediaItem`). É onde a lógica pura e testável deve morar.
- `services/` não conhecem telas.
- Telas falam com o `AppController` e, para downloads, direto com `controller.downloadService`.
- `AppController` aceita os serviços por injeção no construtor. `DownloadService(resolver:, databasePath:)` e `DownloadResolver(pipedInstances:)` também — os padrões são os do app; os parâmetros existem para os testes (ver [testes.md](testes.md)).

## Lado nativo Android (`appmusic/android/app/src/main/kotlin/com/example/appmusic/`)

| Arquivo | Responsabilidade |
|---|---|
| `MainActivity.kt` | Herda `AudioServiceActivity`. Registra os canais. Implementa `querySongs`, `getArtwork`, `deleteAudio` (com diálogo de autorização do Android 11+ / `RecoverableSecurityException` no 10). |
| `DownloadManagerBridge.kt` | `importDownloadedAudio` (grava no MediaStore, extrai AAC, salva capa). Também tem `startDownload`/`cancelDownload`/`restoreDownloads` via `DownloadManager` do Android — **caminho legado, não usado pelo Dart** (ver D-01 em [bugs-conhecidos.md](bugs-conhecidos.md)). |

Arquivos gravados pelo nativo:

- Música importada: coleção `MediaStore.Audio` (volume externo primário), álbum `Downloads`.
- Capa de música baixada: `filesDir/artwork_<mediaId>.jpg`.

## Fluxo: biblioteca

```
AppController.refreshLibrary
  → AudioLibraryService.requestAudioPermission      (permission_handler)
  → AudioLibraryService.scan
      → canal appmusic/media_library: querySongs    (Kotlin: MediaStore, IS_MUSIC, ordena por título)
      ← lista de mapas → valida, filtra AUD-, deduplica, limpa metadados → List<AudioTrack>
  → notifyListeners → telas redesenham
```

## Fluxo: download (o mais complexo)

```
DownloadScreen "Consultar link"
  → DownloadService.resolve → DownloadResolver.resolve(texto)
      ├─ não é YouTube → valida http(s) → 1 opção "direct"
      └─ é YouTube (videoId)
           1. conversor Python  (GET /health, GET /api/info)  → 4 opções py_*
           2. Piped             (GET {instância}/streams/{id}) → muxed: 1 áudio + N vídeos
           3. youtube_explode   (manifest.muxed com maior bitrate) → 1 áudio + 1 vídeo
  ← DownloadPreview (título, artista, capa, duração, opções)

"Baixar agora"
  → DownloadService.enqueue → INSERT download_jobs (status queued) → _pumpQueue
_pumpQueue (um por vez)
  → status running → _executeDownload
      → (se resolved_url inválida) resolve de novo
      → _downloadHttpStream
           → baixa capa para arquivo temporário (timeout 6 s)
           → GET da mídia com User-Agent de Chrome Android
           → _streamToFile: grava em temp, atualiza progresso a cada 350 ms, mede velocidade a cada 800 ms
           → canal appmusic/media_downloader: importDownloadedAudio
                 Kotlin: tem vídeo e destino é áudio? → MediaExtractor+MediaMuxer extrai AAC (.m4a)
                         insere no MediaStore (IS_PENDING), copia bytes, salva capa, MediaScanner
           ← mediaId, outputUri → status completed
      → falhou? resolve de novo 1 vez e repete; senão status failed
  → próximo da fila
AppController (listener do DownloadService) → refreshLibrary quando há job concluído
```

## Fluxo: reprodução

```
Tela → AppController.playTrack(track, fromQueue?)
  → MusicAudioHandler.playTracks(lista, índice)
      → queue.add(MediaItems) → just_audio.setAudioSources(content:// URIs) → play
just_audio streams → MusicAudioHandler publica playbackState / mediaItem
  → audio_service → notificação e botões de mídia do Android
  → StreamBuilders no mini player e no PlayerScreen
```

## Persistência

| Onde | O quê | Detalhe |
|---|---|---|
| `SharedPreferencesAsync` | `favorites`, `playlists`, `dark_theme` | JSON. Ver RN-15 em [especificacoes.md](especificacoes.md). |
| `SharedPreferences` (API legada) | `python_converter_url` | Lido por `SettingsScreen` e `DownloadResolver`. **Backend diferente** do anterior no Android ([ADR-0004](adr/0004-persistencia-local.md)). |
| sqflite `appmusic_downloads.db` | tabela `download_jobs` | Schema versão 5. Status salvo como **índice do enum** `DownloadJobStatus`. |
| MediaStore | as músicas | Fonte da verdade da biblioteca ([ADR-0002](adr/0002-mediastore-como-fonte-da-biblioteca.md)). |
| `filesDir/artwork_<id>.jpg` | capas de downloads | Apagada ao excluir a faixa. |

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
| `download_id` | INTEGER | só usado pelo caminho legado do DownloadManager |
| `bytes_downloaded`, `total_bytes` | INTEGER | |
| `speed_bytes_per_second`, `remaining_seconds` | INTEGER | v3 |
| `output_uri`, `media_id` | TEXT / INTEGER | preenchidos ao concluir |
| `error` | TEXT | |
| `artist` | TEXT | v4 |
| `artwork_url` | TEXT | v5 |

Mudança de schema = subir `version` em `openDatabase` **e** adicionar o passo em `onUpgrade` **e** atualizar esta tabela.

## Dependências principais (`pubspec.yaml`)

| Pacote | Uso |
|---|---|
| `audio_service` ^0.18.19 | serviço em primeiro plano, notificação |
| `just_audio` ^0.10.6, `audio_session` ^0.2.4 | player e foco de áudio |
| `permission_handler` ^12.0.1 | permissões de áudio/notificação |
| `shared_preferences` ^2.5.6 | preferências |
| `sqflite` ^2.4.2 | fila de downloads |
| `youtube_explode_dart` **3.1.0 (fixo)** | fallback de resolução do YouTube |
| `path_provider` ^2.1.5 | diretório temporário |

SDK Dart `^3.13.2`. Lints: `flutter_lints` padrão.
