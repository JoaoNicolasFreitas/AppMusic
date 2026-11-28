# Documentação do AppMusic

| Documento | Quando ler |
|---|---|
| [especificacoes.md](especificacoes.md) | O que o app faz: funcionalidades (`F-xx`) e regras de negócio (`RN-xx`) |
| [arquitetura.md](arquitetura.md) | Como as camadas se conectam, fluxos, banco e preferências |
| [contratos.md](contratos.md) | Canais Flutter ↔ Kotlin e API HTTP do conversor Python |
| [adr/](adr/README.md) | Por que as coisas são como são; como registrar uma decisão nova |
| [testes.md](testes.md) | Como rodar testes, o que está coberto, o que testar a seguir |
| [bugs-conhecidos.md](bugs-conhecidos.md) | Bugs (`B-xx`) e débitos (`D-xx`) mapeados, aguardando teste + correção |
| [planejamento.md](planejamento.md) | Fases do trabalho e status |

## Manter a documentação viva

- Mudou comportamento → atualize `especificacoes.md` (e o ID da regra no teste).
- Mudou contrato de canal/API → atualize `contratos.md` nos dois lados.
- Mudou schema do banco → atualize a tabela em `arquitetura.md`.
- Decisão de arquitetura → novo ADR.
- Qualquer um dos acima que mude **onde encontrar algo** ou **uma regra para a IA** → atualize o `CLAUDE.md` da raiz.
