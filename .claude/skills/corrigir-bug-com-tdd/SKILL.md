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

**O bug já tem teste?** A tabela no topo de `docs/bugs-conhecidos.md` aponta o arquivo e o nome.
Nesse caso o teste existe e está marcado `skip: 'B-xx: …'` (Dart) ou `@pytest.mark.xfail(strict=True, …)` (Python):
remova a marca, rode e veja falhar. Pule para o passo 3.

Se não tem:

- Arquivo: `appmusic/test/<pasta espelhada de lib>/<arquivo>_test.dart` (ex.: `test/providers/app_controller_test.dart`).
- Nome descreve o comportamento correto; comentário cita o ID: `// B-01`.
- Reaproveite `test/support/fakes.dart` (fakes de biblioteca, exclusão, downloads e player; `track()`, `job()`, `settle()`) e `test/support/sandboxed_network.dart` (HTTP local; todo o resto bloqueado).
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
- Se não for corrigir agora, marque o teste com `skip: 'B-xx: <motivo>'` / `xfail(strict=True)` para a suíte continuar verde, e registre o bug com o nome do teste. `flutter test --run-skipped` mostra todos os bugs abertos falhando.

## 3. Corrigir

Menor mudança que faz o teste passar. Bug em Kotlin sem teste Dart possível: extraia a lógica para função pura testável (JUnit em `android/app/src/test/`) ou documente o teste manual no item do bug.

## 4. Verificar

```powershell
cd appmusic; flutter analyze; flutter test
cd ..; python -m pytest python_converter/tests -q
```

Tudo verde, sem novos avisos do analyzer (os `deprecated_member_use` de `material.dart` vêm do Flutter ≥ 3.47 e já existiam).

## 5. Registrar

- Em `docs/bugs-conhecidos.md`, troque o status na tabela do topo para `✅ corrigido em <commit>`.
- Se o comportamento documentado mudou, ajuste `docs/especificacoes.md` e sincronize `AGENTS.md` e `CLAUDE.md`.
- Atualize a tabela "Situação atual" em `docs/testes.md` se um alvo passou a ter cobertura.

> Veja também a skill completa de 7 etapas (bugs e novas funcionalidades) em `.agents/skills/tdd-workflow/SKILL.md`.
