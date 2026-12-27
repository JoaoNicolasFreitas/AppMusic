---
name: alterar-contrato-nativo
description: Use ao criar, renomear ou mudar argumentos/retorno de um método de MethodChannel/EventChannel entre Flutter e Kotlin no AppMusic, ou ao mudar rotas/parâmetros do servidor do conversor Python. Evita quebras que só aparecem em tempo de execução.
---

# Alterar contrato nativo no AppMusic

Contratos entre Dart, Kotlin e Python **não são checados pelo compilador**. Uma ponta mudada
sozinha vira `MissingPluginException`, `PlatformException` ou `ClassCastException` só no aparelho.

## Checklist

1. **Leia o contrato atual** em `docs/contratos.md` (canal, método, argumentos, retorno, códigos de erro).
2. **Teste Dart primeiro**: simule o canal com `setMockMethodCallHandler` devolvendo o formato **novo** e escreva o teste do serviço Dart (`AudioLibraryService`, `MediaDeletionService` ou `DownloadService`). Veja falhar.
3. **Altere todos os lados afetados no mesmo commit**:
   - Dart: `appmusic/lib/services/*.dart` (nome do canal é string constante no topo da classe).
   - Android (Kotlin): `MainActivity.kt` (`media_library`, `media_deletion`), `DownloadManagerBridge.kt` (`media_downloader`) ou `JsChallengeBridge.kt` (`js_solver`).
   - iOS (Swift): `appmusic/ios/Runner/AppDelegate.swift` (`IosMediaLibraryStore`, `IosDownloadImporter`, `IosJsChallengeBridge`).
   - Python: `python_converter/converter_server.py` **e** quem consome (`DownloadResolver._resolveFromPythonServer`).
4. **Argumentos sempre como mapa** (`{'id': x}`), lidos no Kotlin com `call.argument<T>("chave")`. Não use argumento posicional (ver D-01 em `docs/bugs-conhecidos.md`).
5. **Erros**: devolva `result.error("codigo_snake_case", mensagem_em_portugues, null)` e documente o código.
6. **Trabalho pesado no Kotlin** (I/O, demux) não deve bloquear a thread principal (ver B-05) — use thread de fundo e responda `result` na main.
7. **Atualize `docs/contratos.md`** com a tabela nova. Se mudou um fluxo, ajuste `docs/arquitetura.md`.
8. **Verifique**: `cd appmusic; flutter analyze; flutter test`. Se tiver aparelho/emulador, `flutter run` e exercite o fluxo.
