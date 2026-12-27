# Contratos entre componentes

Fronteiras onde um lado não vê o código do outro. Mudar um contrato quebra em **tempo de
execução**, não de compilação — por isso, qualquer alteração aqui precisa mexer nos dois lados
e ter teste.

## Canais Flutter ↔ Nativo (Kotlin no Android · Swift no iOS)

Nomes dos canais são strings repetidas no Dart, no Kotlin (`MainActivity.kt`) e no Swift (`AppDelegate.swift`). Renomear de um lado só = `MissingPluginException`.

### `appmusic/media_library` (MethodChannel)

Dart: `AudioLibraryService` · Android: `MainActivity` · iOS: `IosMediaLibraryStore` (`AppDelegate.swift`)

| Método | Argumentos | Retorno | Erros |
|---|---|---|---|
| `querySongs` | — | `List<Map>` com `id` (long), `uri` (string `content://`), `title`, `artist`, `album` (string ou null), `duration` (ms), `dateAdded` (epoch **segundos**), `displayName` | `media_query_failed` |
| `getArtwork` | `{id: int}` | `Uint8List?` (JPEG/PNG) | `invalid_id`, `artwork_query_failed` |

O Dart lança `FormatException` se algum item vier sem `id` numérico ou `uri` não vazia.

### `appmusic/media_deletion` (MethodChannel)

Dart: `MediaDeletionService` · Android: `MainActivity` · iOS: `IosMediaLibraryStore` (`AppDelegate.swift`)

| Método | Argumentos | Retorno | Erros |
|---|---|---|---|
| `deleteAudio` | `{id: int}` | `bool` — `true` se excluído/autorizado, `false` se o usuário negou | `invalid_id`, `delete_request_failed`, `delete_failed` |

Android 11+: abre `MediaStore.createDeleteRequest` e responde em `onActivityResult` (request code `9471`).

### `appmusic/media_downloader` (MethodChannel)

Dart: `DownloadService` · Android: `DownloadManagerBridge` · iOS: `IosDownloadImporter` (`AppDelegate.swift`)

| Método | Argumentos | Retorno | Usado? |
|---|---|---|---|
| `importDownloadedAudio` | `{filePath, title, artist, album, extension, artworkPath?}` | `{mediaId: long, outputUri: string}` | **Sim** |
| `cancelDownload` | `downloadId` | null | Só se `downloadId != null` (nunca, hoje) |
| `startDownload` | `{url, title, extension, useYouTubeHeaders}` | `downloadId` | **Não** — legado |
| `restoreDownloads` | `{downloadIds}` | null | **Não** — legado |

Erros de `importDownloadedAudio`: `invalid_path`, `file_not_found`, `import_failed`.

⚠️ O Dart envia `cancelDownload` com o ID **posicional** (`invokeMethod('cancelDownload', downloadId)`), mas o Kotlin lê `call.argument("downloadId")` (mapa). Hoje não importa porque o caminho não é usado.

### `appmusic/media_downloader/events` (EventChannel)

Emitido só pelo caminho legado do `DownloadManager`. Payload:
`{downloadId, status: running|paused|completed|failed, bytesDownloaded, totalBytes, progress, speedBytesPerSecond, remainingSeconds, outputUri, mediaId, error}`.

### `appmusic/js_solver` (MethodChannel)

Dart: `DownloadResolver` · Android: `JsChallengeBridge` (`MainActivity`) · iOS: `IosJsChallengeBridge` (`AppDelegate.swift`, via `WKWebView` offline)

| Método | Argumentos | Retorno | Erros |
|---|---|---|---|
| `solveYouTubeChallenge` | `{playerUrl, playerScript?, libJs?, coreJs?, requests: [{type, challenges}]}` | JSON string `{solved: {challenge: decoded}}` ou `{needsPlayerScript: true}` | `invalid_args`, `webview_unavailable`, `js_timeout`, `js_eval_failed` |

Executa os módulos locais `assets/js/yt.solver.lib.min.js` e `assets/js/yt.solver.core.min.js` (yt-dlp/ejs 0.9.0) em um `WebView` headless offline com cache em memória de `preprocessed_player` por `playerUrl`.

## API HTTP do conversor Python (`python_converter/converter_server.py`)

Porta fixa `5000`, escuta em `0.0.0.0` quando iniciado pela GUI. Sem autenticação; CORS `*`.

| Método e rota | Parâmetros | Resposta |
|---|---|---|
| `GET /`, `/health`, `/api/health` | — | `200 {status:"ok", service, version:"1.1.0", ip, port}` |
| `GET /api/info` | `url` | `200` com metadados do yt-dlp (`title`, `uploader`, `thumbnail`, `duration`, …) · `400` sem url · `500` erro |
| `GET /api/download` | `url`, `format` = `mp3`\|`m4a`\|`mp4` (padrão `mp3`), `quality` (padrão `128`) | `200` com o arquivo (`Content-Length`, `Content-Disposition`) · `400`/`500` JSON `{error}` |
| `POST /api/convert` | JSON `{urls, format, quality}` | converte em lote para a pasta do PC |

O app usa: `/health` (detectar), `/api/info` (prévia) e `/api/download` com 4 combinações:
`mp3&quality=128`, `m4a`, `mp3&quality=192`, `mp4`.

## API Piped (externa)

`GET {instância}/streams/{videoId}` → o app lê `title`, `uploader`, `thumbnailUrl`, `duration` e
`videoStreams[]` (`url`, `quality`, `contentLength`, `videoOnly`). Ignora streams `videoOnly` e
URLs com `odycdn`. Instâncias fixas em `DownloadResolver._pipedInstances`.
