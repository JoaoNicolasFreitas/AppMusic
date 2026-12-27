# Estratégia de testes

O projeto segue **TDD** (ver skill [.agents/skills/tdd-workflow/SKILL.md](../.agents/skills/tdd-workflow/SKILL.md)): nenhum código de produção novo sem teste falhando antes, e nenhum bug corrigido sem teste de regressão primeiro.

## Como rodar

App Flutter (de dentro de `appmusic/`):

```powershell
flutter pub get
flutter analyze
flutter test
flutter test test/services/download_service_test.dart          # um arquivo
flutter test --name "retry puts a failed job"                   # um teste pelo nome
flutter test --run-skipped                                      # inclui testes de bugs abertos (devem falhar)
```

Conversor Python (da raiz do repositório):

```powershell
python -m pip install --user pytest
python -m pytest python_converter/tests -q
```

> **SDK de referência:** Flutter **3.47.2** / Dart **3.13.2** (fixado no CI macOS em `.github/workflows/build-ios.yml`, que executa `flutter analyze`, `flutter test` e `flutter build ios --release --no-codesign` em `macos-15-intel`). Em SDKs mais recentes (ex.: Flutter 3.50+), o `flutter analyze` pode emitir avisos extras de lints/deprecations.

## Situação atual

**Flutter: 138 testes passando + 6 pulados** (bugs abertos `B-01`, `B-03`, `B-04`, `B-10`, `B-11`, `B-12`).
**Python: 20 testes + 1 `xfail`** (`B-09`).
Nenhum teste usa a internet, aparelho físico, MediaStore real ou iOS real.

| Arquivo | Cobre |
|---|---|
| `test/download_job_test.dart` | `DownloadJob.copyWith`, `isTerminal` |
| `test/download_resolver_test.dart` | `extractVideoId`, `isYouTubeSource`, link direto, entrada inválida |
| `test/library_catalog_test.dart` | `PlaybackQueue`, `LibraryCatalog`, filtro `AUD-`, ordenação por data |
| `test/artwork_and_controller_test.dart` | `ArtworkTile` (cache/eviction), fluxo de `AppController` |
| `test/navigation_shell_test.dart` | Shell de 4 abas (`Início`, `Busca`, `Download`, `Perfil`) e navegação |
| `test/onboarding_screen_test.dart` | Fluxo de onboarding inicial |
| `test/playlist_dialog_regression_test.dart` | Regressões dos diálogos de playlist |
| `test/review_fixes_test.dart` | Regressões do redesign MusicPlay e correções de revisão |
| `test/search_screen_test.dart` | Busca unificada local + YouTube e seleção de formato |
| `test/theme_and_widgets_test.dart` | Tema MusicPlay Branco & Violeta e widgets compartilhados |
| `test/providers/app_controller_test.dart` | Carregar/salvar favoritos, playlists, perfil, histórico; permissão; erros; exclusão; reprodução (+ 2 skip: `B-01`, `B-10`) |
| `test/services/audio_library_service_test.dart` | `scan` (mapeamento, metadados vazios, `AUD-`, duplicados, linhas inválidas), `queryArtwork`, ordenações, bypass de permissão no iOS |
| `test/services/download_resolver_cascade_test.dart` | Cascata Python → Piped → InnerTube MWEB/EJS → `youtube_explode`, parsing e links diretos (+ 2 skip: `B-11`, `B-12`) |
| `test/services/download_service_test.dart` | Fila completa com SQLite real (`sqflite_common_ffi`) e HTTP local: download, importação, capa, unicidade, ordem, re-resolução, cancelar, tentar novamente, limpar, reinício, migração v1→v5 (+ 2 skip: `B-03`, `B-04`) |
| `test/screens/download_screen_test.dart` | Consultar link, prévia, seleção de formato, baixar, título personalizado, erro, clipboard, histórico e ações |
| `test/screens/library_screen_test.dart` | Biblioteca local, filtros, ordenação e presença do `MiniPlayer` em telas empilhadas |
| `test/widgets/track_tile_test.dart` | Tocar, favoritar, excluir (cancelar/confirmar/negado), adicionar à playlist |
| `python_converter/tests/test_converter_server.py` | Rotas do servidor HTTP, formatos, cabeçalhos, limpeza temporária, erros (+ 1 xfail: `B-09`) |

### Ainda sem cobertura automatizada

- `MusicAudioHandler` (player): cria `AudioPlayer` internamente — precisa de injeção (`D-03`).
- Telas `HomeScreen`, `PlaylistsScreen`, `PlayerScreen`, `SettingsScreen`, `ProfileScreen`, `HistoryScreen`, `FavoritesScreen`, `HelpSupportScreen`.
- Nativo Android (Kotlin: `MainActivity`, `DownloadManagerBridge`, `JsChallengeBridge`) e nativo iOS (Swift: `AppDelegate.swift`).
- Python `converter.py` (chamadas ao `yt-dlp`) e `converter_gui.py` (Tkinter).

## Próximos alvos (prioridade)

| Prioridade | Alvo | Tipo | Precisa refatorar antes? |
|---|---|---|---|
| 1 | Corrigir os bugs que já têm teste (`B-01`, `B-03`, `B-04`, `B-10`, `B-11`, `B-12`, `B-09`) | regressão | Não |
| 2 | `MusicAudioHandler` — fila inválida, interrupções, repeat/shuffle (`RN-20..RN-22`) | unitário | Sim: injetar `AudioPlayer`/`AudioSession` |
| 3 | `PlaylistsScreen`, `PlayerScreen`, `SettingsScreen`, `ProfileScreen` | widget | Não |
| 4 | Nativo Kotlin/Swift: `safeFileName`, `normalizedMime`, decisão de extrair AAC (`RN-39`, `RN-40`), exclusão (`B-02`) | JUnit / XCTest | Sim: extrair funções puras |

## Ferramentas de teste (`appmusic/test/support/`)

| Arquivo | Para quê |
|---|---|
| `fakes.dart` | `track()`, `job()`, `idsOf()`, `settle()` e fakes de `AudioLibraryService`, `MediaDeletionService`, `DownloadService` e `MusicAudioHandler` |
| `sandboxed_network.dart` | `SandboxedNetwork`: sobe servidores HTTP em `127.0.0.1` e redireciona qualquer outro host para 502 — testes nunca acessam a internet |

Pontos de injeção para teste (padrões mantêm o comportamento de produção):

- `AppController(audioHandler:, libraryService:, deletionService:, preferences:, downloadService:)`
- `AudioLibraryService(isIOS:)`
- `DownloadService(resolver:, databasePath:)`
- `DownloadResolver(pipedInstances:)`

## Convenções

- Espelhe a estrutura de `lib/` em `test/` para novos arquivos (ex.: `test/services/download_service_test.dart`).
- Nome de teste descreve **comportamento** (ex.: `'retry puts a failed job back in the queue and runs it'`).
- Cite o ID da regra ou do bug: `// RN-34`, `// B-03`.
- **Teste de bug aberto**: escreva, execute e confirme que falha pelo motivo esperado; se não for corrigir na mesma entrega, marque com `skip: 'B-xx: <motivo>'` (Dart) ou `@pytest.mark.xfail(strict=True, reason="B-xx: …")` (Python). Ao corrigir, remova a marca.
- Sem rede real: use `SandboxedNetwork`. Canais nativos: `TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(...)` no formato de [contratos.md](contratos.md). Preferências: `SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty()` e `SharedPreferences.setMockInitialValues({})`. SQLite: `sqfliteFfiInit(); databaseFactory = databaseFactoryFfi;` com `.db` temporário por teste.
- Pacotes só de teste ficam em `dev_dependencies`: `sqflite_common_ffi`, `shared_preferences_platform_interface`.
