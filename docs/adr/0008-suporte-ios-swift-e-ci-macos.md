# 0008 — Suporte iOS com ponte nativa Swift e geração de `.ipa` via GitHub Actions

- **Status:** Aceito
- **Data:** 2026-12-27 (branch `Iphone`)

## Contexto

O AppMusic nasceu exclusivo para Android ([ADR-0001](0001-flutter-com-ponte-nativa-android.md)), com os 4 canais nativos implementados apenas em Kotlin. Para testar e usar o aplicativo em um iPhone físico a partir de um computador Windows 11 (usando `xtool install` no WSL ou Sideloadly), era necessário implementar a camada nativa no iOS e disponibilizar a compilação em macOS.

## Decisão

1. **Mesmos contratos de canais em Swift (`appmusic/ios/Runner/AppDelegate.swift`):**
   - Registrados em `didInitializeImplicitFlutterEngine(_:)` via `engineBridge.applicationRegistrar.messenger()` (compatível com o ciclo de vida `UIScene` / `SceneDelegate`).
   - `appmusic/media_library` e `appmusic/media_deletion`: usam a pasta `Documents/AppMusic` (exposta no app **Arquivos** via `UIFileSharingEnabled` e `LSSupportsOpeningDocumentsInPlace`) com índice estável em `Application Support/appmusic_ios_catalog.json` e capas em `artwork_<id>.jpg` + fallback de metadados `AVURLAsset`.
   - `appmusic/media_downloader`: extrai áudio AAC (`.m4a`) via `AVAssetExportSession(presetName: AVAssetExportPresetAppleM4A)` quando o container baixado possui vídeo (`RN-40`), preservando `.mp4` quando escolhido pelo usuário.
   - `appmusic/js_solver`: executa os módulos locais `assets/js/yt.solver.*.min.js` (yt-dlp/ejs 0.9.0) em um `WKWebView` headless offline via `callAsyncJavaScript`, mantendo cache de `preprocessed_player` em memória.
2. **Permissões no iOS:** `AudioLibraryService.requestAudioPermission()` retorna `true` imediatamente quando `Platform.isIOS` (o sandbox de `Documents` não requer permissão de sistema).
3. **CI macOS (`.github/workflows/build-ios.yml`):** roda `flutter analyze`, `flutter test` e gera `AppMusic-iOS.ipa` sem assinatura usando Flutter `3.47.2` no runner `macos-15-intel` (com opção manual de runner via `workflow_dispatch`), para sideload no Windows 11 com `xtool install` (WSL + Apple Devices) ou Sideloadly.

## Consequências

- **Positivas:** o código Dart permanece único e sem bifurcações; o usuário pode também adicionar MP3/M4A manualmente pelo app Arquivos do iPhone; não exige Mac local para compilar o `.ipa`.
- **Negativas:** o build `.ipa` não é assinado no CI (exige assinatura local com Apple ID via `xtool install` / Sideloadly, com renovação a cada 7 dias em contas gratuitas); não lê faixas protegidas por DRM do Apple Music (`MPMediaLibrary`).
