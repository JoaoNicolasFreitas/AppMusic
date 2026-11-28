# 0003 — Estado global com um `AppController` (ChangeNotifier)

- **Status:** Aceito (retroativo)
- **Data:** 2026-10-29 (v0.2)

## Contexto

App pequeno, cinco abas que compartilham a mesma lista de faixas, catálogo e player.

## Decisão

Um único `AppController extends ChangeNotifier` criado em `app.dart`, passado **por construtor**
para todas as telas e redesenhado via `AnimatedBuilder`. `DownloadService` também é um
`ChangeNotifier`, exposto por `controller.downloadService`. Sem Provider/Riverpod/Bloc.
Os serviços são injetáveis pelo construtor do `AppController`.

## Alternativas consideradas

- **Provider/Riverpod/Bloc** — mais estrutura do que o tamanho do app pedia na época.

## Consequências

- Positivas: zero dependências de estado; fácil de seguir.
- Negativas: qualquer `notifyListeners` redesenha o app inteiro; o controller tende a crescer.
- Testar: `AppController` é testável com fakes dos serviços e `SharedPreferencesAsync` em memória. Se for proposta a troca para uma lib de estado, escrever um novo ADR.
