---
name: corrigir-bug-com-tdd
description: Use ao corrigir qualquer bug no AppMusic (um B-xx de docs/bugs-conhecidos.md ou um bug novo). Garante teste de regressão antes da correção, no lugar certo, com canais nativos simulados, e registra o resultado na documentação.
---

# Corrigir bug com TDD no AppMusic

Nunca corrija antes de ter um teste que reproduz o bug e **falha**.

## 1. Localizar

- O bug já está em `docs/bugs-conhecidos.md`? Use o ID (`B-xx`). Se não, adicione uma entrada nova com o próximo número, severidade, arquivo:linha e o teste esperado.
- Procure a regra afetada (`RN-xx`) em `docs/especificacoes.md`. Se a correção **muda** uma regra, pare e pergunte ao humano.

## 2. Escrever o teste que falha

- Arquivo: `appmusic/test/<pasta espelhada de lib>/<arquivo>_test.dart` (ex.: `test/providers/app_controller_test.dart`).
- Nome descreve o comportamento correto; comentário cita o ID: `// B-01`.
- Dependências externas:
  - **Canais nativos** (`appmusic/media_library`, `appmusic/media_deletion`, `appmusic/media_downloader`):
    ```dart
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('appmusic/media_library');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => <Object?>[]);
    ```
    Formato de cada método: `docs/contratos.md`.
  - **Preferências:** `SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();` e, para a API legada, `SharedPreferences.setMockInitialValues({})`.
  - **sqflite:** `sqflite_common_ffi` em `dev_dependencies` (`sqfliteFfiInit(); databaseFactory = databaseFactoryFfi;`).
  - Classe que cria a dependência internamente (ver D-03)? Adicione parâmetro opcional no construtor com o padrão atual — refatoração mínima, sem mudar comportamento.
- Rode só esse teste e **confirme que falha pelo motivo certo**:
  ```powershell
  cd appmusic; flutter test test/caminho/arquivo_test.dart --name "nome do teste"
  ```

## 3. Corrigir

Menor mudança que faz o teste passar. Bug em Kotlin sem teste Dart possível: extraia a lógica para função pura testável (JUnit em `android/app/src/test/`) ou documente o teste manual no item do bug.

## 4. Verificar

```powershell
cd appmusic; flutter analyze; flutter test
```

Tudo verde, sem novos avisos do analyzer.

## 5. Registrar

- Em `docs/bugs-conhecidos.md`, marque o item: `✅ corrigido — teste: <arquivo> › <nome do teste>`.
- Se o comportamento documentado mudou, ajuste `docs/especificacoes.md` e, se for o caso, o `CLAUDE.md`.
- Atualize a tabela "Situação atual" em `docs/testes.md` se um alvo passou a ter cobertura.
