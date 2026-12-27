# 0001 — Flutter com ponte nativa Kotlin, só Android

- **Status:** Aceito (retroativo)
- **Data:** 2026-10-29 (v0.2)

## Contexto

O app precisa listar, tocar, importar e excluir arquivos da biblioteca de mídia do Android, extrair
a faixa de áudio de um MP4 e tocar em segundo plano. Os plugins Flutter prontos não cobrem
importação com `IS_PENDING`, demux sem recodificar nem o fluxo de autorização de exclusão.

## Decisão

UI e regras em Flutter/Dart; tudo que toca o MediaStore ou `MediaExtractor/MediaMuxer` fica em
Kotlin (`MainActivity`, `DownloadManagerBridge`), exposto por `MethodChannel`/`EventChannel` com
nomes `appmusic/*`. Plataforma suportada: **Android**.

## Alternativas consideradas

- **Plugins de terceiros (on_audio_query etc.)** — não fazem importação/demux; mais dependências frágeis.
- **FFmpeg no app** — APK muito maior e recodificação lenta.

## Consequências

- Positivas: controle total do MediaStore; extração de AAC rápida e sem perda.
- Negativas: contratos dos canais não têm verificação em compilação (ver [contratos.md](../contratos.md)); as pastas `ios/`, `web/` e desktop existem mas não funcionam.
- Testar: no Dart, simular os canais com `TestDefaultBinaryMessengerBinding` + `setMockMethodCallHandler`; o Kotlin precisa de testes instrumentados (hoje inexistentes).
