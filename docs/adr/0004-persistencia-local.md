# 0004 — Persistência: SharedPreferences + sqflite

- **Status:** Aceito (retroativo, com débito)
- **Data:** 2026-10-29 (v0.2)

## Contexto

Há dois tipos de dado local: preferências e catálogo pequenos (favoritos, playlists, tema) e uma
fila de downloads com muitos campos, que muda várias vezes por segundo.

## Decisão

- Favoritos, playlists e tema: `SharedPreferencesAsync`, serializados em JSON (chaves `favorites`, `playlists`, `dark_theme`).
- Fila/histórico de downloads: sqflite, banco `appmusic_downloads.db`, tabela `download_jobs`, schema versionado com migrações incrementais em `onUpgrade`.
- URL do conversor Python: `SharedPreferences` **legado** (chave `python_converter_url`).

## Consequências

- Positivas: simples; a fila sobrevive a reinícios.
- Negativas / débito: no Android, `SharedPreferencesAsync` e o `SharedPreferences` legado usam **armazenamentos diferentes** — uma chave gravada por um não é lida pelo outro. Hoje funciona porque cada chave usa sempre a mesma API, mas é fácil de quebrar. Unificar é candidato a ADR futuro.
- `status` é salvo como índice do enum `DownloadJobStatus`: reordenar ou inserir valores no meio corrompe o histórico.
- Testar: migrações v1→v5 com `sqflite_common_ffi`; ida e volta do JSON de playlists/favoritos.
