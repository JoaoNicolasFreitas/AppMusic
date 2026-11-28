# Estratégia de testes

O projeto segue **TDD**: nenhum código de produção novo sem um teste que falhou antes.
Bug encontrado = teste de regressão primeiro, correção depois.

## Como rodar

App Flutter (de dentro de `appmusic/`):

```powershell
flutter pub get
flutter analyze
flutter test
flutter test test/services/download_service_test.dart          # um arquivo
flutter test --name "retry puts a failed job"                   # um teste pelo nome
flutter test --run-skipped                                      # roda também os testes de bugs abertos (devem falhar)
```

Conversor Python (da raiz do repositório):

```powershell
python -m pip install --user pytest
python -m pytest python_converter/tests -q
```

> Flutter usado na preparação: **3.50.1 / Dart 3.14** (o projeto pede Dart ≥ 3.13.2). Nesse SDK o
> `flutter analyze` mostra avisos `deprecated_member_use` para `package:flutter/material.dart`
> (obsoleto desde o Flutter 3.47); não são erros do projeto.
> Não há CI configurado: rode localmente antes de cada commit.

## Situação atual

**Flutter: 101 testes passando + 6 pulados** (bugs abertos). **Python: 20 passando + 1 `xfail`** (bug aberto).
Nenhum teste usa a internet, um aparelho ou o MediaStore real.

| Arquivo | Cobre | Testes |
|---|---|---|
| `test/download_job_test.dart` | `DownloadJob.copyWith`, `isTerminal` | 2 |
| `test/download_resolver_test.dart` | `extractVideoId`, `isYouTubeSource`, link direto, entrada inválida | 4 |
| `test/library_catalog_test.dart` | `PlaybackQueue`, `LibraryCatalog`, filtro AUD-, ordenação por data | 11 |
| `test/providers/app_controller_test.dart` | carregar/salvar favoritos, playlists e tema; permissão; erro de leitura; exclusão; tocar; reação a downloads | 20 + 2 skip (B-01, B-10) |
| `test/services/audio_library_service_test.dart` | `scan` (mapeamento, metadados vazios, AUD-, duplicados, linhas inválidas), `queryArtwork`, todas as ordenações | 15 |
| `test/services/download_resolver_cascade_test.dart` | ordem Python → Piped → youtube_explode, parsing de cada fonte, links diretos | 14 + 2 skip (B-11, B-12) |
| `test/services/download_service_test.dart` | fila completa com SQLite real (ffi) e HTTP local: download, importação, capa, unicidade, ordem, re-resolução, cancelar, tentar de novo, limpar, reinício, migração v1→v5 | 20 + 2 skip (B-03, B-04) |
| `test/widgets/track_tile_test.dart` | tocar, favoritar, excluir (cancelar/confirmar/negado), adicionar à playlist | 7 |
| `test/screens/download_screen_test.dart` | consultar link, prévia, baixar, título personalizado, erro, área de transferência, histórico e ações | 8 |
| `python_converter/tests/test_converter_server.py` | todas as rotas do servidor, formatos, cabeçalhos, limpeza da pasta temporária, erros | 20 + 1 xfail (B-09) |

Cada teste novo foi validado por **mutação**: o código de produção foi quebrado de propósito
(ordem da cascata, regra de unicidade, re-resolução, limpeza de metadados, confirmação de exclusão…)
e os testes falharam; depois o código foi restaurado.

### Ainda sem cobertura

- `MusicAudioHandler` (player): cria o `AudioPlayer` internamente — precisa de injeção (D-03).
- Telas `HomeScreen`, `LibraryScreen` (busca, seleção em lote), `PlaylistsScreen`, `PlayerScreen`, `SettingsScreen`, `app.dart` (mini player).
- Kotlin (`MainActivity`, `DownloadManagerBridge`): sem testes; B-02 e B-05 dependem disso.
- Python `converter.py` (chamadas ao yt-dlp) e a GUI Tkinter.

## Próximos alvos (prioridade)

| Prioridade | Alvo | Tipo | Precisa refatorar antes? |
|---|---|---|---|
| 1 | Corrigir os bugs que já têm teste (B-01, B-03, B-04, B-10, B-11, B-12, B-09) | regressão | Não |
| 2 | `LibraryScreen` (busca, ordenação, seleção → playlist) e `PlaylistsScreen` | widget | Não |
| 3 | `MusicAudioHandler` — fila inválida, interrupções, repeat/shuffle (RN-20..RN-22) | unitário | Sim: injetar `AudioPlayer`/`AudioSession` |
| 4 | Kotlin: `safeFileName`, `normalizedMime`, decisão de extrair AAC (RN-39, RN-40), exclusão (B-02) | JUnit / instrumentado | Sim: extrair funções puras |

## Ferramentas de teste (`appmusic/test/support/`)

| Arquivo | Para quê |
|---|---|
| `fakes.dart` | `track()`, `job()`, `idsOf()`, `settle()` e fakes de `AudioLibraryService`, `MediaDeletionService`, `DownloadService` e `MusicAudioHandler` |
| `sandboxed_network.dart` | `SandboxedNetwork`: sobe servidores HTTP em `127.0.0.1` e manda **todo o resto** para um proxy local que responde 502 — testes nunca saem para a internet |

Pontos de injeção que existem para teste (os padrões mantêm o comportamento do app):

- `AppController(audioHandler:, libraryService:, deletionService:, preferences:, downloadService:)`
- `DownloadService(resolver:, databasePath:)`
- `DownloadResolver(pipedInstances:)`

## Convenções

- Um arquivo de teste por unidade, espelhando `lib/`: `test/services/download_service_test.dart`. Os 3 arquivos originais continuam na raiz de `test/`.
- O nome do teste descreve **comportamento**: `'retry puts a failed job back in the queue and runs it'`.
- Cite a regra ou o bug: `// RN-34`, `// B-03`.
- **Teste de bug aberto**: escreva, rode e veja falhar pelo motivo certo; marque com `skip: 'B-xx: <motivo>'` (Dart) ou `@pytest.mark.xfail(strict=True, reason="B-xx: …")` (Python). Ao corrigir, remova a marca — no Python o `strict` acusa se o teste passar com a marca ainda lá.
- Sem rede real: use `SandboxedNetwork`. Canais nativos: `TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(...)` / `setMockStreamHandler(...)` no formato de [contratos.md](contratos.md). Preferências: `SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty()` e `SharedPreferences.setMockInitialValues({})`. SQLite: `sqfliteFfiInit(); databaseFactory = databaseFactoryFfi;` com um arquivo `.db` temporário por teste.
- Refatoração só para testabilidade: o construtor ganha parâmetro opcional com o padrão atual, e nada muda para o app.
- Pacotes só de teste ficam em `dev_dependencies`: `sqflite_common_ffi`, `shared_preferences_platform_interface`.
