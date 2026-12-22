# SLIME ESCAPE! — instruções para agentes

Jogo Roblox multiplayer: entrar na caverna, pegar cristais, fugir do monstro, depositar na área segura, evoluir.
O usuário decide; o ChatGPT cuida de estratégia e auditoria; o Claude é o engenheiro principal. Responder em português.

## Leia primeiro
1. `PROGRESS.md`: estado atual, pendências e o que ainda não foi verificado.
2. `ARCHITECTURE.md`: módulos, fluxo de dados e decisões técnicas (ADRs).
3. Conforme a tarefa: `GAME_DESIGN.md`, `ECONOMY.md`, `SECURITY.md`, `TESTING.md`, `ROADMAP.md`.

## Comandos
- `rokit install`: instala as ferramentas. `rojo serve`: sincroniza com o Studio.
- `./tools/check.sh`: formatação, tipos, build e testes. **Precisa passar antes de cada commit.**
- `lune run tools/balance 10 123 0`: estimativa de balanceamento com robô.

## Regras do código
- `--!strict` em tudo. Comentários e documentação em português; identificadores em inglês.
- Números de gameplay só em `src/shared/Config.luau`. Textos só em `src/shared/Strings.luau`, sempre em `en` e `pt`.
- O servidor decide tudo. Remote novo só se não houver alternativa, com validação de tipo, limite de taxa e registro em `SECURITY.md`.
- Regra de jogo sem Instances vai em `src/server/Core` (testável); `Services` liga a regra ao motor.
- Entre checar e creditar um item não pode haver yield (`task.wait`, DataStore, `WaitForChild`).
- Mudou o comportamento? Atualize teste, `CHANGELOG.md` e `PROGRESS.md` no mesmo commit.

## Limites
- Não publicar o jogo, não gastar dinheiro ou Robux e não apagar trabalho sem autorização do usuário.
- Não usar modelos da Toolbox com scripts nem personagens, nomes ou mapas de outros jogos.
- Nunca relatar como testado o que só passou no motor simulado: diga qual dos dois foi.
