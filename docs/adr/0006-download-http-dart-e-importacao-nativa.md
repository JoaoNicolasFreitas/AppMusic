# 0006 — Download HTTP no Dart + importação/extração de AAC no Kotlin

- **Status:** Aceito (retroativo)
- **Data:** 2026-10-29 (v0.2)

## Contexto

O caminho anterior usava o `DownloadManager` do Android, que recebia 403 nas URLs só-áudio do
YouTube e não dava controle de headers nem de retentativa. O stream progressivo *muxed* (MP4 com
vídeo+áudio, ex. itag 18) quase nunca é bloqueado, mas é ~5× maior.

## Decisão

- O Dart baixa via `HttpClient` para um arquivo temporário (`getTemporaryDirectory`), controlando progresso, velocidade, cancelamento e uma re-resolução automática em caso de erro.
- Ao terminar, chama `importDownloadedAudio` no Kotlin, que: se o destino é áudio e o arquivo tem trilha de vídeo, extrai o AAC com `MediaExtractor` + `MediaMuxer` (sem recodificar) para `.m4a`; grava no MediaStore com `IS_PENDING`; salva a capa em `filesDir/artwork_<mediaId>.jpg`.
- O caminho antigo do `DownloadManager` (`startDownload`, eventos) foi mantido no Kotlin, mas não é chamado.

## Consequências

- Positivas: imune a 403 na prática; músicas de ~3 MB; capa associada.
- Negativas: o download só roda com o app vivo (não é serviço em segundo plano); a importação roda na thread principal do Android; o código legado morto aumenta a superfície (ver [bugs-conhecidos.md](../bugs-conhecidos.md)).
- Testar: `DownloadService` com banco em memória, `HttpClient` falso e canal simulado — exige tornar o resolver e o cliente HTTP injetáveis.
