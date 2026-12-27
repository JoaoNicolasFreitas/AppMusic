# Suporte iOS (iPhone) + CI `.ipa` Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Habilitar o AppMusic (MusicPlay) no iPhone (iOS 15+) com os 4 canais nativos em Swift (`Documents/AppMusic` + `AVFoundation` + `WKWebView` EJS solver) e workflow do GitHub Actions gerando `AppMusic-iOS.ipa` pronto para `xtool install` no WSL.

**Architecture:** Toda a ponte nativa iOS vive em `appmusic/ios/Runner/AppDelegate.swift` (evitando edições manuais de UUID em `project.pbxproj` no Windows) e é registrada em `didInitializeImplicitFlutterEngine(_:)` via `engineBridge.applicationRegistrar.messenger()`. No Dart, apenas `AudioLibraryService.requestAudioPermission()` recebe bypass para iOS (com override testável) e o CI em `.github/workflows/build-ios.yml` valida testes e empacota `AppMusic-iOS.ipa` em `macos-latest`.

**Tech Stack:** Flutter 3.47+ (Dart 3.13+), Swift 5 (iOS 15+, `AVFoundation`, `WebKit`), GitHub Actions (`macos-latest`).

**Spec:** [docs/superpowers/specs/2026-12-27-ios-support-design.md](../specs/2026-12-27-ios-support-design.md)

## Global Constraints

- `IPHONEOS_DEPLOYMENT_TARGET = 15.0` e `SWIFT_VERSION = 5.0` (sem alterar `project.pbxproj`).
- Contratos de canais idênticos ao Android (`docs/contratos.md`): `appmusic/media_library`, `appmusic/media_downloader`, `appmusic/media_downloader/events`, `appmusic/media_deletion`, `appmusic/js_solver`.
- Zero regressão no Android: manter 100% dos 137 testes Flutter existentes passando e `flutter analyze` com 0 avisos.
- Nomes de arquivos respeitando `RN-02` (ignorar `AUD-`), `RN-04` (fallbacks em português) e `RN-40` (extração AAC `.m4a` quando destino for áudio em container com vídeo).

## Review Focus

1. **Arquivos MP3/M4A adicionados manualmente pelo usuário via app Arquivos (iOS):** `querySongs` precisa descobrir arquivos não cadastrados em `catalog_ios.json`, atribuir `mediaId` persistente e limpar entradas órfãs de arquivos removidos externamente.
2. **Colisão de nomes ao baixar duas faixas com o mesmo título no iOS:** `IosDownloadImporter` precisa gerar nome único (`musica (2).m4a`) em `Documents/AppMusic` sem sobrescrever arquivos existentes.
3. **Falha ou timeout do `WKWebView` / `AVAssetExportSession`:** toda operação assíncrona no Swift precisa garantir que `FlutterResult` seja chamado exatamente uma vez (incluindo timeout de 20 s no solver JS e fallback para cópia do arquivo original se a extração AAC falhar).
4. **Permissões no iOS:** `AudioLibraryService.requestAudioPermission()` não pode chamar `Permission.audio`/`Permission.storage` no iOS (que retornam negado e bloqueiam a biblioteca); deve retornar `true` diretamente.
5. **Reprodução em segundo plano e controles da tela bloqueada no iOS:** `Info.plist` precisa de `UIBackgroundModes: [audio]` para `audio_service` + `just_audio` não pausarem ao bloquear a tela.

---

### Task 1: Bypass de permissão iOS em `AudioLibraryService` (TDD)

**Files:**
- Modify: `appmusic/lib/services/audio_library_service.dart:8-50`
- Test: `appmusic/test/services/audio_library_service_test.dart`

**Interfaces:**
- Produces: `AudioLibraryService({bool Function()? isIOS})` (default `() => Platform.isIOS`), `requestAudioPermission()` retorna `true` sem invocar `permission_handler` quando `isIOS()` é `true`.

- [ ] **Step 1: Write the failing test in `appmusic/test/services/audio_library_service_test.dart`**
  - Add test `requestAudioPermission returns true immediately on iOS without invoking permission_handler` asserting that `AudioLibraryService(isIOS: () => true).requestAudioPermission()` resolves to `true` even with no mock handler on `flutter.baseflow.com/permissions/methods`.
- [ ] **Step 2: Run test to verify it fails**
  - Run: `cd appmusic; flutter test test/services/audio_library_service_test.dart`
  - Expected: FAIL (`No named parameter with the name 'isIOS'`).
- [ ] **Step 3: Implement `isIOS` parameter and iOS early-return in `appmusic/lib/services/audio_library_service.dart`**
  - Import `dart:io`, add `AudioLibraryService({bool Function()? isIOS}) : _isIOS = isIOS ?? _defaultIsIOS;` and `if (_isIOS()) return true;` at start of `requestAudioPermission()`.
- [ ] **Step 4: Run test to verify it passes**
  - Run: `cd appmusic; flutter test test/services/audio_library_service_test.dart`
  - Expected: PASS.

---

### Task 2: Ponte nativa iOS em Swift (`AppDelegate.swift`) e `Info.plist`

**Files:**
- Modify: `appmusic/ios/Runner/AppDelegate.swift`
- Modify: `appmusic/ios/Runner/Info.plist`

**Interfaces:**
- Produces (em `didInitializeImplicitFlutterEngine`):
  - `MethodChannel("appmusic/media_library")`: `querySongs`, `getArtwork`
  - `MethodChannel("appmusic/media_downloader")`: `importDownloadedAudio`, `cancelDownload`, `restoreDownloads`, `startDownload`
  - `EventChannel("appmusic/media_downloader/events")`: `FlutterStreamHandler` no-op
  - `MethodChannel("appmusic/media_deletion")`: `deleteAudio`
  - `MethodChannel("appmusic/js_solver")`: `solveYouTubeChallenge`

- [ ] **Step 1: Implement `IosMediaLibraryStore`, `IosDownloadImporter`, `IosJsChallengeBridge` and channel registration in `appmusic/ios/Runner/AppDelegate.swift`**
  - Thread-safe catalog JSON (`Application Support/appmusic_ios_catalog.json`), scan/discovery of `Documents/AppMusic` (filtering `AUD-`), artwork cache (`artwork_<id>.jpg`) + `AVURLAsset` embedded artwork fallback, `AVAssetExportSession` AAC `.m4a` extraction for video-container audio targets (fallback to copy on failure), collision-safe filenames, `WKWebView` offline JS solver via `callAsyncJavaScript` with `preprocessed_player` cache and 20s timeout.
- [ ] **Step 2: Update `appmusic/ios/Runner/Info.plist`**
  - Set `CFBundleDisplayName` to `MusicPlay`, add `UIBackgroundModes` (`audio`), `UIFileSharingEnabled` (`true`), `LSSupportsOpeningDocumentsInPlace` (`true`), `NSAppTransportSecurity` (`NSAllowsLocalNetworking = true`).
- [ ] **Step 3: Verify XML validity of `Info.plist` and Swift syntax/braces sanity**
  - Validate `Info.plist` parses cleanly as XML via PowerShell `[xml](Get-Content ...)`.

---

### Task 3: Workflow GitHub Actions para compilar `AppMusic-iOS.ipa`

**Files:**
- Create: `.github/workflows/build-ios.yml`

**Interfaces:**
- Triggers: `push` na branch `Iphone` e `workflow_dispatch`.
- Artifact: `AppMusic-iOS-ipa` contendo `AppMusic-iOS.ipa` (unsigned release `.ipa` pronto para `xtool install` / Sideloadly).

- [ ] **Step 1: Create `.github/workflows/build-ios.yml`**
  - Runner `macos-latest`, `subosito/flutter-action@v2` (canal `stable`), `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build ios --release --no-codesign`, empacotamento `Payload/Runner.app` → `AppMusic-iOS.ipa`, `actions/upload-artifact@v4`.

---

### Task 4: Documentação (ADR-0008, `contratos.md`, `especificacoes.md`, `CLAUDE.md`) e Verificação Final

**Files:**
- Create: `docs/adr/0008-suporte-ios-swift-e-ci-macos.md`
- Modify: `docs/adr/README.md`
- Modify: `docs/contratos.md`
- Modify: `docs/especificacoes.md`
- Modify: `CLAUDE.md`

- [ ] **Step 1: Document iOS support in ADR-0008, `docs/adr/README.md`, `docs/contratos.md`, `docs/especificacoes.md`, and `CLAUDE.md`**
- [ ] **Step 2: Run full verification**
  - Run: `cd appmusic; flutter analyze; flutter test`
  - Expected: `No issues found!` and all tests pass (138+ passed, 6 skipped pre-existing known bugs).
