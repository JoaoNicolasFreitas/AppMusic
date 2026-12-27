---
name: tdd-workflow
description: >-
  Use sempre ao corrigir bugs, erros, regressões ou implementar novas
  funcionalidades no AppMusic (MusicPlay). Aplica Test-Driven Development (TDD)
  estrito em 7 etapas (Identificação, Reprodução, Falha, Correção, Validação,
  Regressão e Documentação) usando Flutter/Dart e pytest sem acesso à rede real.
---

# TDD Workflow — AppMusic (MusicPlay)

Nenhum bug é corrigido e nenhuma lógica nova entra em produção sem antes existir um teste automatizado que **reproduz o problema (ou o requisito) e falha pelo motivo esperado**.

Antes de começar, consulte [AGENTS.md](../../../AGENTS.md) e o documento relevante em `docs/` (`especificacoes.md`, `arquitetura.md`, `contratos.md`, `bugs-conhecidos.md`, `testes.md`).

---

## Fluxo obrigatório para correção de bugs (7 etapas)

### 1. Identificação
- Leia o código real afetado (nunca assuma comportamento sem inspecionar o arquivo).
- Verifique se o bug já está registrado em `docs/bugs-conhecidos.md` (`B-xx`). Se for novo, mapeie causa provável, arquivo/linha e regra de negócio relacionada (`RN-xx` em `docs/especificacoes.md`).
- Se a correção alterar uma regra `RN-xx`, **pare e confirme com o usuário** antes de mudar comportamento.

### 2. Reprodução
- Se o bug já possui teste pulado (`skip: 'B-xx: …'` em Dart ou `@pytest.mark.xfail(strict=True, …)` em Python), remova temporariamente a marca para executá-lo.
- Se ainda não possui teste, crie um teste focado no arquivo que espelha `lib/` (ex.: `appmusic/test/services/download_service_test.dart`, `appmusic/test/screens/library_screen_test.dart` ou `python_converter/tests/test_converter_server.py`).
- Cite o ID no comentário (`// B-xx` ou `// RN-xx`) e nomeie o teste descrevendo o comportamento esperado.
- Isole dependências externas com as ferramentas do projeto:
  - Fakes: `appmusic/test/support/fakes.dart` (`track()`, `job()`, `idsOf()`, `settle()`).
  - Rede isolada (sem internet): `appmusic/test/support/sandboxed_network.dart` (`SandboxedNetwork`).
  - Canais nativos (`appmusic/media_library`, `appmusic/media_deletion`, `appmusic/media_downloader`, `appmusic/js_solver`): `TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(...)` seguindo `docs/contratos.md`.
  - Preferências: `SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty()` e `SharedPreferences.setMockInitialValues({})`.
  - SQLite: `sqfliteFfiInit(); databaseFactory = databaseFactoryFfi;` com `.db` temporário.
  - Plataforma iOS/Android: use injeção por construtor (`AudioLibraryService(isIOS: () => true)`).

### 3. Falha (Red)
- Execute **apenas o teste novo/reproduzido** e confirme que ele **falha exatamente pela causa identificada** (não por erro de compilação ou setup quebrado):
  ```powershell
  # Flutter (dentro de appmusic/)
  flutter test test/caminho/arquivo_test.dart --name "nome do teste"

  # Python (na raiz)
  python -m pytest python_converter/tests/test_converter_server.py -k "nome_do_teste"
  ```
- Se o bug for apenas documentado para correção futura, marque o teste com `skip: 'B-xx: <motivo>'` (Dart) ou `@pytest.mark.xfail(strict=True, reason="B-xx: …")` (Python) para manter a suíte principal verde.

### 4. Correção (Green)
- Implemente a **menor alteração limpa e necessária** compatível com a arquitetura atual (`models/` puro, `services/` sem UI, `AppController` centralizado).
- Evite refatorações paralelas fora do escopo do bug.
- Se alterar código nativo (Kotlin em `MainActivity.kt`/`DownloadManagerBridge.kt`/`JsChallengeBridge.kt` ou Swift em `AppDelegate.swift`), respeite `docs/contratos.md` nos dois lados e extraia lógica pura testável sempre que possível.

### 5. Validação
- Execute novamente o teste criado na etapa 2 e confirme que agora ele **passa**:
  ```powershell
  flutter test test/caminho/arquivo_test.dart --name "nome do teste"
  ```

### 6. Regressão
- Execute análise estática e toda a suíte relacionada (e completa antes de finalizar):
  ```powershell
  # dentro de appmusic/
  flutter analyze
  flutter test

  # na raiz (quando houver mudança no conversor Python)
  python -m pytest python_converter/tests -q
  ```
- Confirme **zero erros** no analyzer e **nenhuma regressão** nos demais testes.
- Para bugs nativos sem emulação direta em Dart, registre explicitamente o passo de verificação manual em aparelho/CI.

### 7. Documentação
- Atualize `docs/bugs-conhecidos.md` (status `✅ corrigido` quando concluído ou nova entrada `B-xx`).
- Se a correção mudou comportamento, regra `RN-xx`, contrato de canal ou cobertura: atualize `docs/especificacoes.md`, `docs/contratos.md`, `docs/arquitetura.md` e/ou `docs/testes.md`.
- Se criou, moveu ou removeu qualquer `.md`, sincronize o mapa em `AGENTS.md`, `CLAUDE.md` e `docs/README.md`.

---

## Fluxo TDD para novas funcionalidades

Aplique o mesmo rigor ao desenvolver qualquer funcionalidade nova:

1. **Especificar antes de codar:** valide a funcionalidade (`F-xx`), regras (`RN-xx`) e contratos necessários em `docs/especificacoes.md` e `docs/contratos.md`. Para decisões estruturais, registre ADR em `docs/adr/`.
2. **Red (teste primeiro):** escreva testes unitários/de widget para o caminho feliz e principais bordas antes de escrever a implementação. Rode e confirme a falha.
3. **Green (implementação mínima):** escreva o código mínimo para todos os novos testes passarem.
4. **Refactor:** limpe duplicações mantendo os testes verdes e a separação de camadas (`models/` → `services/` → `providers/` → `screens/`/`widgets/`).
5. **Regressão completa:** rode `flutter analyze`, `flutter test` (e `pytest` se aplicável).
6. **Documentação sincronizada:** atualize `docs/especificacoes.md`, `docs/arquitetura.md`, `docs/testes.md`, `docs/planejamento.md` e, se houver novos caminhos/documentos, `AGENTS.md` + `CLAUDE.md`.

---

## Critério de conclusão

Nunca declare uma correção ou funcionalidade pronta sem ter:
- [ ] Evidência de falha anterior (Red) e aprovação posterior (Green).
- [ ] `flutter analyze` sem erros e `flutter test` verde (e `pytest` quando aplicável).
- [ ] Documentação e mapas sincronizados com o estado final do código.
