# 0005 — Resolução de download em cascata (Python → Piped → youtube_explode)

- **Status:** Aceito (retroativo)
- **Data:** 2026-10-29 (v0.2)

## Contexto

O YouTube bloqueia (HTTP 403) com frequência as URLs obtidas por bibliotecas cliente, e cada
fonte quebra em momentos diferentes.

## Decisão

`DownloadResolver.resolve` tenta, em ordem, e para na primeira que devolver opções:

1. **Conversor Python local** (yt-dlp + FFmpeg no PC do usuário) — mais confiável e entrega MP3 de verdade.
2. **Instâncias públicas do Piped** — proxy; usa streams muxed que não são `videoOnly`.
3. **InnerTube `MWEB` + solver EJS 0.9.0 (`JsChallengeBridge`)** — consulta `/youtubei/v1/player` como cliente `MWEB`, decifra `signatureCipher` e parâmetro `n` localmente via `WebView` headless offline no Android (`assets/js/yt.solver.*.min.js`) com cache em memória de `preprocessed_player`, entregando áudio (M4A/AAC extraído nativamente) e vídeo MP4 sem 403.
4. **`youtube_explode_dart` 3.1.0** (versão fixa) — fallback final (`manifest.muxed.withHighestBitrate()`).

Links que não são do YouTube viram uma opção única `direct`.

## Consequências

- Positivas: alta taxa de sucesso; o usuário pode "melhorar" o app rodando o conversor.
- Negativas: sem servidor configurado, cada consulta paga timeouts tentando `10.0.2.2` e `127.0.0.1` (este último é o próprio celular); as instâncias Piped fixas no código envelhecem; os erros de cada fonte são engolidos (`catch (_)`), então a mensagem final não diz o que falhou.
- Testar: a cascata precisa de fontes injetáveis (hoje são métodos privados com `HttpClient` interno) — refatoração necessária antes de testar a ordem.
