# Bugs e débitos conhecidos

Encontrados na leitura do código e na escrita dos testes da v0.2 (branch `Allan`, 2026-11-27).
Nenhum foi reproduzido em aparelho ainda. Os marcados **🧪 confirmado por teste** têm um teste
de regressão que falha hoje e está marcado como `skip`/`xfail` com o ID do bug.

Fluxo para cada item: teste de regressão → ver falhar → corrigir → ver passar → remover o
`skip`/`xfail` → marcar aqui como `✅ corrigido em <commit>`. Ver a skill `corrigir-bug-com-tdd`.

| Bug | Status | Teste |
|---|---|---|
| B-01 | 🧪 confirmado por teste | `test/providers/app_controller_test.dart` › *progress of another download does not reload the library* |
| B-02 | aberto, sem teste (Kotlin) | — |
| B-03 | 🧪 confirmado por teste | `test/services/download_service_test.dart` › *retry also clears the old result in the database* |
| B-04 | 🧪 confirmado por teste | `test/services/download_service_test.dart` › *cancelling while the link is being resolved ends as cancelled* |
| B-05 | aberto, sem teste (Kotlin) | — |
| B-06 | a confirmar com o autor | — |
| B-07 | aberto | — |
| B-08 | aberto | — |
| B-09 | 🧪 confirmado por teste | `python_converter/tests/test_converter_server.py` › `test_convert_ignores_output_dir_from_client` |
| B-10 | 🧪 confirmado por teste | `test/providers/app_controller_test.dart` › *corrupted saved data warning is still visible after startup* |
| B-11 | 🧪 confirmado por teste | `test/services/download_resolver_cascade_test.dart` › *the domain is never used as the file extension* |
| B-12 | 🧪 confirmado por teste | `test/services/download_resolver_cascade_test.dart` › *accented or percent-encoded file names are accepted* |

Severidade: **Alta** (perde dado ou quebra função), **Média** (comportamento errado ou lento),
**Baixa** (cosmético, borda rara).

## Bugs

### B-01 — A biblioteca é relida a cada atualização de download · Média
`AppController._onDownloadsChanged` chama `refreshLibrary()` sempre que **existe algum** job
concluído com `mediaId` na lista — não só quando um job acabou de concluir. Como o
`DownloadService` notifica a cada ~350 ms durante um download, com um único item concluído no
histórico o app relê o MediaStore várias vezes por segundo (e mostra o loading).
`appmusic/lib/providers/app_controller.dart:52`
Confirmado: 3 notificações de progresso causaram 3 leituras extras do MediaStore.

### B-02 — Android 10: exclusão autorizada não apaga o arquivo · Alta
No Android 10 (API 29), após `RecoverableSecurityException` o usuário autoriza, mas
`onActivityResult` responde `true` **sem repetir o `contentResolver.delete`**. O app remove a faixa
de favoritos/playlists, mas o arquivo continua no aparelho e reaparece no próximo refresh.
`appmusic/android/app/src/main/kotlin/com/example/appmusic/MainActivity.kt:260`
**Teste:** instrumentado (API 29) ou extrair a decisão para função pura testável.

### B-03 — "Tentar novamente" não limpa `media_id`/`output_uri`/`total_bytes` no banco · Baixa
`retry()` passa `null` para esses campos, mas `_updateJob` só grava quando `!= null`. A memória
fica limpa, o SQLite não. Depois de reiniciar o app, o job volta com dados do download anterior.
`appmusic/lib/services/download_service.dart:186` e `:608-610`
Confirmado: após `retry` e recarga do banco, `total_bytes` continua `999`.

### B-04 — Cancelar durante a resolução deixa o job preso em `running` · Baixa
Se o job é cancelado enquanto `_resolver.resolve` está em andamento e a resolução falha, o
`catch` de `_pumpQueue` não atualiza o status (porque está cancelado) e ninguém marca `cancelled`.
No próximo início o job volta para `queued` e **baixa de novo** sozinho.
`appmusic/lib/services/download_service.dart:252`
Confirmado: o status final fica `running`.

### B-05 — Importação roda na thread principal do Android · Média
O `MethodCallHandler` de `importDownloadedAudio` executa demux + cópia de arquivo na UI thread.
Arquivos grandes (vídeo MP4) podem travar a interface ou gerar ANR.
`appmusic/android/app/src/main/kotlin/com/example/appmusic/DownloadManagerBridge.kt:164`

### B-06 — Vídeos MP4 entram na biblioteca de **música** · Média (confirmar intenção)
Opções `🎬 Vídeo MP4` são importadas na coleção `MediaStore.Audio` com MIME `audio/mp4`. O vídeo
vira uma "música" e não aparece na galeria de vídeos. Confirmar com o autor se é o desejado.
`DownloadManagerBridge.kt:193-221`

### B-07 — Consulta lenta sem conversor Python · Baixa
Toda consulta do YouTube tenta antes `10.0.2.2:5000` e `127.0.0.1:5000` (1,2 s cada no pior caso).
Num celular real, `127.0.0.1` é o próprio aparelho e `10.0.2.2` só existe no emulador.
`appmusic/lib/services/download_resolver.dart:132`

### B-08 — Ajustes diz "Conectado em" sem testar a conexão · Baixa
O subtítulo mostra `Conectado em: <url>` só porque há uma URL salva.
`appmusic/lib/screens/settings_screen.dart:120`

### B-09 — Conversor grava em qualquer pasta pedida pela rede · Média (segurança)
`POST /api/convert` aceita `output_dir` no JSON e grava lá. O servidor escuta em `0.0.0.0`, sem
autenticação: qualquer aparelho da mesma rede escolhe onde o PC grava arquivos.
`python_converter/converter_server.py` (`do_POST`)

### B-10 — Aviso de dados salvos corrompidos some na abertura · Baixa
`_loadSavedData` define `errorMessage`, mas o `refreshLibrary` que vem logo depois em `initialize`
zera `errorMessage`. O usuário perde favoritos/playlists sem nenhum aviso.
`appmusic/lib/providers/app_controller.dart:46` e `:62`

### B-11 — Extensão de link direto tirada do domínio · Média
`resolve` calcula a extensão com `split('.').last` na URL inteira. Em `https://cdn.app.io/x9` a
extensão vira `io/x9` (≤ 5 caracteres), que vai para o nome do arquivo temporário com uma barra
— o download falha. Em `http://example.com` vira `com`.
`appmusic/lib/services/download_resolver.dart:85`

### B-12 — Link direto com acento ou `%` no nome não abre · Média
`uri.pathSegments` já decodifica a URL; o código decodifica de novo com `Uri.decodeComponent`, que
lança `ArgumentError` para letras acentuadas e para `%`. Ex.: `.../Minha%20M%C3%BAsica.mp3`.
O mesmo padrão existe em `DownloadService._titleFromUrl`.
`appmusic/lib/services/download_resolver.dart:83`, `appmusic/lib/services/download_service.dart:680`

## Débitos técnicos

### D-01 — Caminho de download nativo morto
`startDownload`, `restoreDownloads`, o `pollTask` e o `EventChannel` do `DownloadManagerBridge`, e
`_handleNativeEvent`/`_cancelNative` no Dart, não são usados: o Dart nunca chama `startDownload`
nem grava `download_id`. Além disso, o Dart envia `cancelDownload` com argumento posicional e o
Kotlin lê um mapa. Decidir: remover (novo ADR) ou religar.

### D-02 — Dois backends de SharedPreferences
Ver [ADR-0004](adr/0004-persistencia-local.md).

### D-03 — Partes difíceis de testar
Resolvido em parte: `DownloadService(resolver:, databasePath:)` e `DownloadResolver(pipedInstances:)`
agora são injetáveis, e a rede é isolada nos testes por `HttpOverrides` (`test/support/sandboxed_network.dart`).
Falta: `MusicAudioHandler` cria o `AudioPlayer`; `ArtworkTile` instancia `AudioLibraryService()` e tem
cache estático sem limite.

### D-04 — Erros engolidos
Vários `catch (_) {}` (resolver, capa, Kotlin) escondem a causa real. A mensagem final para o
usuário não diz qual fonte falhou.

### D-05 — Documentação desatualizada
- `appmusic/README.md` ainda descreve a v0.1 ("não baixa músicas do YouTube", "não pede internet").
- `README.md` da raiz dizia "suíte completa de testes" quando eram 17 testes de funções puras (hoje são 101 + Python; ver `docs/testes.md`) e que playlists usam `sqflite` (usam `SharedPreferencesAsync`); cita a pasta `AppMusic-APK/`, que não está no repositório.
- `python_converter/README.md` lista opções de 320 kbps no app; o app oferece 128/192 kbps, M4A e MP4.

### D-06 — Configuração de release
`applicationId = com.example.appmusic` e release assinado com chave de debug
(`appmusic/android/app/build.gradle.kts`). `iniciar_conversor.bat` existe duplicado na raiz e em
`python_converter/` (diferem só no caminho). `android/build/reports/problems/problems-report.html`
(artefato de build) está versionado.

### D-07 — Lógica duplicada
Filtro `AUD-` em Kotlin e Dart; `_titleFromUrl` no `DownloadService` e lógica parecida no
`DownloadResolver`; `safeFileName`/`normalizedMime` só no Kotlin.
