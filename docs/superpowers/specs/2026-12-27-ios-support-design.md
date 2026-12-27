# Design: Suporte iOS (iPhone) e geração de `.ipa` via GitHub Actions

- **Data:** 2026-12-27
- **Branch:** `Iphone`
- **Status:** Aprovado

## Intenção e objetivo
Permitir compilar, instalar (via `xtool install` no WSL no Windows 11 ou Sideloadly) e usar o **MusicPlay (AppMusic)** em um iPhone físico com as mesmas funcionalidades centrais do Android: biblioteca local offline, reprodução em segundo plano com controles na tela bloqueada, playlists, favoritos, exclusão de faixas e download do YouTube (Áudio M4A/AAC e Vídeo MP4).

## Escopo e não-objetivos
- **Incluído:**
  - Ponte nativa iOS em Swift para os 4 canais existentes (`appmusic/media_library`, `appmusic/media_downloader`, `appmusic/media_deletion`, `appmusic/js_solver`) e o `EventChannel` `appmusic/media_downloader/events`.
  - Ajuste de permissão em `AudioLibraryService.requestAudioPermission()` para não exigir permissões Android-only no iOS.
  - Configuração do `Info.plist` (nome `MusicPlay`, `UIBackgroundModes: audio`, compartilhamento com app **Arquivos**, exceção ATS para conversor Python em rede local).
  - Workflow `.github/workflows/build-ios.yml` em `macos-latest` gerando o artefato `AppMusic-iOS.ipa` (`--release --no-codesign`).
  - Atualização da documentação (`docs/especificacoes.md`, `docs/contratos.md`, `docs/adr/0008-suporte-ios-swift-e-ci-macos.md`, `docs/adr/README.md`, `CLAUDE.md`).
- **Fora de escopo:**
  - Publicação na App Store / TestFlight e assinatura paga no CI (a assinatura fica a cargo do `xtool install` ou Sideloadly com o Apple ID do usuário).
  - Leitura da biblioteca Apple Music (`MPMediaLibrary`).
  - Alterações no comportamento Android existente (todos os testes e regras Android permanecem intactos).

## Abordagens consideradas

### Biblioteca local no iOS
1. **Pasta `Documents/AppMusic` + índice `catalog_ios.json` integrada ao app Arquivos (Escolhida):**
   - Salva arquivos baixados em `Documents/AppMusic` e expõe a pasta no app nativo **Arquivos** (*No Meu iPhone → MusicPlay*) via `UIFileSharingEnabled` e `LSSupportsOpeningDocumentsInPlace`.
   - Mantém IDs numéricos estáveis em `catalog_ios.json` (compatível com `RN-01`: playlists/favoritos guardam ID como string) e capas em `Application Support/artwork_<id>.jpg`.
   - Também descobre automaticamente arquivos MP3/M4A/WAV/FLAC/AAC/MP4 copiados pelo usuário no app Arquivos.
2. **`MPMediaLibrary` (Apple Music) — Descartada:**
   - Somente leitura, não permite gravar downloads nem tocar faixas com DRM.

### Geração do `.ipa` a partir do Windows 11
1. **GitHub Actions `macos-latest` gerando `.ipa` sem assinatura + `xtool install` no WSL (Escolhida):**
   - Usa Xcode real no runner macOS da nuvem, suporta todos os plugins Flutter (`just_audio`, `audio_service`, `sqflite`, `shared_preferences`, `path_provider`) e produz `AppMusic-iOS.ipa` pronto para sideload no Windows 11 via `xtool install` (WSL) ou Sideloadly.
2. **`xcross` local no WSL — Descartada:**
   - Exige baixar `Xcode.xip` (~8 GB) manualmente e é experimental para plugins Flutter nativos.

## Arquitetura dos componentes iOS

### Registro de canais (`appmusic/ios/Runner/AppDelegate.swift`)
O projeto usa `FlutterImplicitEngineDelegate` + `SceneDelegate`. Todos os canais são registrados em `didInitializeImplicitFlutterEngine(_ engineBridge:)` usando `engineBridge.applicationRegistrar.messenger()`, sem modificar `project.pbxproj` (evitando risco de corrupção de UUIDs no Windows sem Xcode).

### 1. `IosMediaLibraryStore` (`appmusic/media_library` + `appmusic/media_deletion`)
- Diretório de músicas: `Documents/AppMusic` (criado sob demanda).
- Índice persistente: `Application Support/appmusic_ios_catalog.json` (`nextId: Int`, `entries: [Entry]` com `id`, `fileName`, `title`, `artist`, `album`, `durationMs`, `dateAdded`).
- `querySongs`:
  - Sincroniza `Documents/AppMusic`: remove entradas cujos arquivos foram apagados pelo usuário no app Arquivos e cadastra arquivos novos (extensões `mp3`, `m4a`, `mp4`, `aac`, `wav`, `flac`, `ogg`, `opus`, `webm`, ignorando `AUD-` conforme `RN-02`), extraindo duração e tags (`AVURLAsset`).
  - Retorna lista de mapas no formato exato de `docs/contratos.md` (`id`, `uri: file://...`, `title`, `artist`, `album`, `duration`, `dateAdded`, `displayName`, `artworkUri`).
- `getArtwork(id)`:
  - 1º tenta cache `Application Support/artwork_<id>.jpg`;
  - 2º extrai `AVMetadataItem` `.commonKeyArtwork` do arquivo de áudio;
  - retorna `FlutterStandardTypedData(bytes:)` ou `nil`.
- `deleteAudio(id)`:
  - Remove o arquivo em `Documents/AppMusic`, a capa `artwork_<id>.jpg` e a entrada em `catalog_ios.json`, retornando `true` (ou `false` se não existir).

### 2. `IosDownloadImporter` (`appmusic/media_downloader`)
- `importDownloadedAudio(filePath, title, artist, album, extension, artworkPath)`:
  - Executa em fila `DispatchQueue.global(qos: .userInitiated)`.
  - Sanitiza nome de arquivo (`safeFileName`, máximo 120 caracteres, extensão permitida ou `mp3`, resolvendo colisões de nome).
  - Se `extension` está em `["m4a", "aac", "mp3"]` e o arquivo contém faixa de vídeo (`AVURLAsset.tracks(withMediaType: .video)` não vazio), extrai a faixa de áudio AAC sem recodificar usando `AVAssetExportSession(presetName: AVAssetExportPresetAppleM4A)` (ou `AVAssetExportPresetPassthrough` → `.m4a`), equivalente a `RN-40`.
  - Move/copia para `Documents/AppMusic/<nome>`, gera `mediaId` estável no `IosMediaLibraryStore`, copia `artworkPath` para `Application Support/artwork_<mediaId>.jpg`, limpa temporários e retorna `["mediaId": id, "outputUri": fileUrl.absoluteString]`.
- `appmusic/media_downloader/events`: `FlutterStreamHandler` no-op para evitar `MissingPluginException` na assinatura inicial do `DownloadService`.

### 3. `IosJsChallengeBridge` (`appmusic/js_solver`)
- `solveYouTubeChallenge(playerUrl, playerScript?, libJs?, coreJs?, requests)`:
  - Cria sob demanda um `WKWebView` headless no thread principal com `WKNavigationDelegate` bloqueando toda navegação/rede externa (exceto a página em branco local) e `WKScriptMessageHandler` (`AppMusicJs`) para retorno de resultados sem risco de truncamento/escape.
  - Passa os argumentos grandes via `callAsyncJavaScript` (iOS 15+ nativo — **zero** concatenação ou escape de 3,2 MB de `base.js` em strings JS!).
  - Mantém `globalThis._appMusicEjsFn` e `globalThis._appMusicPreproc[playerUrl]` em memória no `WKWebView` com timeout de 20 s.

### 4. Dart & `Info.plist` & CI
- `AudioLibraryService`: aceita `bool Function()? isIOSOverride` (padrão `() => Platform.isIOS`) e retorna `true` direto em `requestAudioPermission()` no iOS.
- `Info.plist`: `CFBundleDisplayName = MusicPlay`, `UIBackgroundModes = [audio]`, `UIFileSharingEnabled = true`, `LSSupportsOpeningDocumentsInPlace = true`, `NSAppTransportSecurity` com `NSAllowsLocalNetworking = true` (conversor Python na LAN).
- `.github/workflows/build-ios.yml`: roda `flutter analyze`, `flutter test`, `flutter build ios --release --no-codesign`, empacota `Payload/Runner.app` em `AppMusic-iOS.ipa` e publica como artifact.
