# Bugs e débitos conhecidos

Encontrados na leitura do código da v0.2 (branch `Allan`, 2026-11-27). **Nenhum foi reproduzido
em aparelho ainda** — cada um deve virar primeiro um teste que falha (TDD) e só então ser corrigido.

Fluxo para cada item: escrever o teste de regressão → ver falhar → corrigir → ver passar →
marcar aqui como `✅ corrigido em <commit>` com o nome do teste.

Severidade: **Alta** (perde dado ou quebra função), **Média** (comportamento errado ou lento),
**Baixa** (cosmético, borda rara).

## Bugs

### B-01 — A biblioteca é relida a cada atualização de download · Média
`AppController._onDownloadsChanged` chama `refreshLibrary()` sempre que **existe algum** job
concluído com `mediaId` na lista — não só quando um job acabou de concluir. Como o
`DownloadService` notifica a cada ~350 ms durante um download, com um único item concluído no
histórico o app relê o MediaStore várias vezes por segundo (e mostra o loading).
`appmusic/lib/providers/app_controller.dart:52`
**Teste:** com um job `completed` no histórico, emitir 3 notificações de progresso → `scan` deve ser chamado 0 vezes (ou 1, ao concluir um job novo).

### B-02 — Android 10: exclusão autorizada não apaga o arquivo · Alta
No Android 10 (API 29), após `RecoverableSecurityException` o usuário autoriza, mas
`onActivityResult` responde `true` **sem repetir o `contentResolver.delete`**. O app remove a faixa
de favoritos/playlists, mas o arquivo continua no aparelho e reaparece no próximo refresh.
`appmusic/android/app/src/main/kotlin/com/example/appmusic/MainActivity.kt:260`
**Teste:** instrumentado (API 29) ou extrair a decisão para função pura testável.

### B-03 — "Tentar novamente" não limpa `media_id`/`output_uri`/`total_bytes` no banco · Baixa
`retry()` passa `null` para esses campos, mas `_updateJob` só grava quando `!= null`. A memória
fica limpa, o SQLite não. Depois de reiniciar o app, o job volta com dados do download anterior.
`appmusic/lib/services/download_service.dart:181` e `:603-605`
**Teste:** banco em memória → job concluído → `retry` → recarregar do banco → campos devem ser `null`.

### B-04 — Cancelar durante a resolução deixa o job preso em `running` · Baixa
Se o job é cancelado enquanto `_resolver.resolve` está em andamento e a resolução falha, o
`catch` de `_pumpQueue` não atualiza o status (porque está cancelado) e ninguém marca `cancelled`.
No próximo início o job volta para `queued` e **baixa de novo** sozinho.
`appmusic/lib/services/download_service.dart:247`
**Teste:** resolver falso que demora e lança; cancelar no meio → status final `cancelled`.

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
`appmusic/lib/services/download_resolver.dart:127`

### B-08 — Ajustes diz "Conectado em" sem testar a conexão · Baixa
O subtítulo mostra `Conectado em: <url>` só porque há uma URL salva.
`appmusic/lib/screens/settings_screen.dart:120`

## Débitos técnicos

### D-01 — Caminho de download nativo morto
`startDownload`, `restoreDownloads`, o `pollTask` e o `EventChannel` do `DownloadManagerBridge`, e
`_handleNativeEvent`/`_cancelNative` no Dart, não são usados: o Dart nunca chama `startDownload`
nem grava `download_id`. Além disso, o Dart envia `cancelDownload` com argumento posicional e o
Kotlin lê um mapa. Decidir: remover (novo ADR) ou religar.

### D-02 — Dois backends de SharedPreferences
Ver [ADR-0004](adr/0004-persistencia-local.md).

### D-03 — Partes difíceis de testar
`DownloadService` cria o próprio `DownloadResolver`, `HttpClient` e abre o banco por nome fixo;
`DownloadResolver` cria `HttpClient`/`YoutubeExplode` internamente; `MusicAudioHandler` cria o
`AudioPlayer`; `ArtworkTile` instancia `AudioLibraryService()` e tem cache estático sem limite.
Introduzir injeção por construtor (com padrão igual ao atual) antes de testar esses fluxos.

### D-04 — Erros engolidos
Vários `catch (_) {}` (resolver, capa, Kotlin) escondem a causa real. A mensagem final para o
usuário não diz qual fonte falhou.

### D-05 — Documentação desatualizada
- `appmusic/README.md` ainda descreve a v0.1 ("não baixa músicas do YouTube", "não pede internet").
- `README.md` da raiz diz "suíte completa de testes" (são 19 testes de modelos/funções puras) e que playlists usam `sqflite` (usam `SharedPreferencesAsync`); cita a pasta `AppMusic-APK/`, que não está no repositório.
- `python_converter/README.md` lista opções de 320 kbps no app; o app oferece 128/192 kbps, M4A e MP4.

### D-06 — Configuração de release
`applicationId = com.example.appmusic` e release assinado com chave de debug
(`appmusic/android/app/build.gradle.kts`). `iniciar_conversor.bat` existe duplicado na raiz e em
`python_converter/` (diferem só no caminho). `android/build/reports/problems/problems-report.html`
(artefato de build) está versionado.

### D-07 — Lógica duplicada
Filtro `AUD-` em Kotlin e Dart; `_titleFromUrl` no `DownloadService` e lógica parecida no
`DownloadResolver`; `safeFileName`/`normalizedMime` só no Kotlin.
