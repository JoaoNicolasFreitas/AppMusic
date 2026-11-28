# 0002 — MediaStore como fonte da verdade da biblioteca

- **Status:** Aceito (retroativo)
- **Data:** 2026-10-29 (v0.2)

## Contexto

As músicas podem chegar ao aparelho por download no app, cópia por cabo, outros apps etc.
Manter um banco próprio de faixas exigiria sincronização constante com o sistema.

## Decisão

O app **não guarda faixas**. A lista é lida do MediaStore a cada `refreshLibrary`, e o `_ID` do
MediaStore é o identificador da faixa em todo o app (favoritos, playlists, fila, capa em cache).
Downloads são **gravados no MediaStore** (coleção de áudio, álbum `Downloads`) para aparecerem
como qualquer outra música.

## Alternativas consideradas

- **Banco próprio de faixas (sqflite)** — duplicaria o estado e quebraria com arquivos movidos/apagados fora do app.
- **Pasta privada do app** — músicas sumiriam ao desinstalar e não apareceriam em outros players.

## Consequências

- Positivas: biblioteca sempre condizente com o aparelho; música baixada é visível em outros players.
- Negativas: IDs podem mudar se o MediaStore for reconstruído (favoritos/playlists ficam órfãos — filtrados silenciosamente, RN-01); cada atualização relê tudo.
- Testar: filtros e limpeza de metadados em `AudioLibraryService.scan` com canal simulado.
