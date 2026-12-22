# Progresso

**Atualizado em:** 2026-12-22 · **Versão:** 0.1.0 · **Etapa:** 0, protótipo (veja `ROADMAP.md`)

## Situação
Código do protótipo completo. **Nunca foi aberto no Roblox Studio.** O próximo passo é o roteiro manual de `TESTING.md`.

| Item | Código | Motor simulado | Studio |
|---|---|---|---|
| Mapa e área segura | feito | passou | pendente |
| Coleta, depósito e perda | feito | passou | pendente |
| Monstro (decisão e rota) | feito | passou | pendente |
| Monstro (física e aparência) | feito | não cobre | pendente |
| Slime inicial | feito | passou (servidor) | pendente |
| Corrida e fôlego | feito | passou (servidor) | pendente |
| Treino de velocidade | feito | passou | pendente |
| HUD, toque, efeitos e tradução | feito | só tipos e chaves de texto | pendente |
| Salvamento | feito | passou (DataStore falso) | pendente |
| Anti-exploit | feito | passou | pendente com latência real |
| 12 jogadores | feito | passou (robôs) | pendente |

## Auditoria do ambiente (2026-12-22)
- Contêiner Linux na nuvem. Sem Roblox Studio, que não roda em Linux.
- Nenhum projeto, modelo ou imagem de Roblox no repositório. Existia só `documentario/`, preservado sem alterações.
- Rojo, Lune, StyLua e luau-lsp instalados no ambiente temporário; as versões estão em `rokit.toml` (o `rokit install` ainda não foi testado).

## Decisões pendentes do usuário
1. Repositório próprio e privado para o jogo (o atual é público).
2. Nome definitivo.
3. Quem testa no Studio, ou liberar uma pasta do computador para o Claude.

## Riscos em aberto
- Física do Grumo: Humanoid R15 só com a raiz. Se tombar ou travar, a alternativa é movê-lo por CFrame ancorado.
- Falsos positivos do anti-exploit com latência real.
- Com velocidade alta, o Grumo deixa de ser ameaça.
- Sem sons, a tensão deve parecer menor do que poderia ser.
