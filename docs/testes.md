# Estratégia de testes

O projeto segue **TDD**: nenhum código de produção novo sem um teste que falhou antes.
Bug encontrado = teste de regressão primeiro, correção depois.

## Como rodar

```powershell
cd appmusic
flutter pub get
flutter analyze
flutter test
flutter test test/library_catalog_test.dart   # um arquivo
flutter test --name "toggles a favorite"     # um teste pelo nome
```

> Requer Flutter SDK com Dart ≥ 3.13.2 no `PATH`. Não há CI configurado: rode localmente antes de cada commit.

## Situação atual (v0.2)

19 testes unitários em `appmusic/test/`, todos de lógica pura (sem canais, banco ou rede):

| Arquivo | Cobre |
|---|---|
| `download_job_test.dart` | `DownloadJob.copyWith`, `isTerminal` |
| `download_resolver_test.dart` | `extractVideoId`, `isYouTubeSource`, `resolve` com link direto e entrada inválida |
| `library_catalog_test.dart` | `PlaybackQueue`, `AudioLibraryService.shouldSkipAudioFile`/`sortTracks`, `LibraryCatalog` (favoritos e playlists) |

Sem cobertura: `AppController`, `AudioLibraryService.scan`, `DownloadService` (fila, banco,
migrações, cancelamento, retentativa), cascata do `DownloadResolver`, `MusicAudioHandler`,
telas/widgets, todo o Kotlin e todo o Python.

## Mapa do que testar (prioridade)

Ordem pensada para proteger primeiro o que perde dados ou quebra o fluxo principal.

| Prioridade | Alvo | Tipo | Precisa refatorar antes? | Regras/bugs |
|---|---|---|---|---|
| 1 | `AppController` — carregar/salvar favoritos e playlists, JSON corrompido, tema, `deleteTrack`, `playTrack` | unitário com fakes | Não (já injetável) | RN-01, RN-05, RN-06, RN-15, RN-20, **B-01** |
| 2 | `AudioLibraryService.scan` — validação, filtro AUD-, deduplicação, metadados | unitário com canal simulado | Não | RN-02, RN-03, RN-04 |
| 3 | `DownloadService` — enqueue/unique, fila um por vez, reset de `running`, cancel, retry, remove, clearCompleted | unitário com `sqflite_common_ffi` | Sim: injetar resolver, cliente HTTP, fábrica de banco | RN-34..RN-38, **B-03**, **B-04** |
| 4 | Migrações do banco v1→v5 | unitário com `sqflite_common_ffi` | Sim: extrair `onCreate`/`onUpgrade` | ADR-0004 |
| 5 | `DownloadResolver` — ordem da cascata, parsing de Piped/Python, fallback | unitário com HTTP falso | Sim: fontes injetáveis | RN-31, RN-32, RN-41, **B-07** |
| 6 | `MusicAudioHandler` — fila inválida, interrupções, repeat/shuffle | unitário | Sim: injetar `AudioPlayer`/`AudioSession` | RN-20..RN-22 |
| 7 | Widgets: `TrackTile` (diálogos), `DownloadScreen` (estados do botão), `PlaylistsScreen` | widget test | Não | F-06, F-30, F-11 |
| 8 | Python: `converter_server` rotas e erros | `pytest` com `converter` simulado | Não | [contratos.md](contratos.md) |
| 9 | Kotlin: `safeFileName`, `normalizedMime`, exclusão | JUnit / instrumentado | Parcial | RN-39, RN-40, **B-02** |

## Convenções

- Um arquivo de teste por unidade: `test/<pasta_espelhada>/<arquivo>_test.dart` (ex.: `test/services/download_service_test.dart`). Os 3 arquivos atuais ficam na raiz de `test/` até serem movidos.
- Nomes em inglês ou português, mas descrevendo **comportamento**: `'retry clears media id in database'`.
- Cite a regra ou o bug quando o teste existir por causa dele: `// RN-34`, `// B-03`.
- Sem rede real nem aparelho em teste unitário. Canais: `TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(...)`. Preferências: `SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty()` (de `shared_preferences_platform_interface`).
- Refatoração só para testabilidade deve manter o comportamento: o construtor ganha parâmetros opcionais com o padrão atual.
- Pacotes de teste novos (`sqflite_common_ffi`, `mocktail`, etc.) entram em `dev_dependencies` e são citados aqui.
