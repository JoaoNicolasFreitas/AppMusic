# 0007 — Reprodução com audio_service + just_audio

- **Status:** Aceito (retroativo)
- **Data:** 2026-10-29 (v0.2)

## Contexto

A música precisa continuar tocando com a tela apagada, com controles na notificação e na tela de
bloqueio, respeitando ligações e fones desconectados.

## Decisão

`MusicAudioHandler` (`BaseAudioHandler` + `QueueHandler` + `SeekHandler`) envolve um `AudioPlayer`
do just_audio. `audio_session` configura o foco de áudio para música. A `MainActivity` herda
`AudioServiceActivity`. Se `AudioService.init` falhar ou passar de 15 s, o app cria um handler
local e mostra um aviso, em vez de travar na tela de carregamento.

## Consequências

- Positivas: padrão consolidado do ecossistema Flutter; notificação e botões de mídia prontos.
- Negativas: o handler instancia o `AudioPlayer` internamente (não injetável), o que dificulta teste unitário.
- Testar: `PlaybackQueue` (já testado); para o handler, extrair o player para injeção.
