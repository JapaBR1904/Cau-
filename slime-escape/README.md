# SLIME ESCAPE! (nome provisório)

Jogo multiplayer para Roblox: entre na caverna, pegue cristais, escape do Grumo e volte à área segura para evoluir.

**Estado:** protótipo da mecânica principal. O servidor foi testado em um motor simulado; **falta o primeiro teste no Roblox Studio** (veja `TESTING.md`).

## Como abrir no Roblox Studio

Você precisa do [Roblox Studio](https://create.roblox.com/) e do [Rokit](https://github.com/rojo-rbx/rokit), que instala as ferramentas nas versões certas.

```bash
cd slime-escape
rokit install
rojo build default.project.json -o build/SlimeEscape.rbxl
```

Abra `build/SlimeEscape.rbxl` no Studio e aperte **Play**. O mapa é criado quando o jogo começa, então o editor aparece vazio antes disso.

Comece sempre por esse arquivo, e não por um lugar vazio: algumas propriedades (iluminação e streaming) podem não ser aplicadas pela sincronização ao vivo.

Para editar o código com sincronização ao vivo, rode `rojo serve` e conecte pelo plugin do Rojo no Studio (`rojo plugin install`).

## Controles

| Ação | Teclado | Controle | Celular |
|---|---|---|---|
| Correr | segurar Shift | segurar L2 | botão CORRER (liga/desliga) |
| Treinar / resgatar | segurar E | segurar X | tocar no aviso |

Cristais são coletados ao chegar perto. O depósito é automático ao cruzar a linha verde.

## Estrutura

```
default.project.json   mapeamento do Rojo
src/shared/            configuração, economia, mapa em grade, textos
src/server/Core/       regras puras (monstro, fôlego, anti-exploit, dados)
src/server/Services/   ligação das regras com o Roblox
src/server/World/      construção do mapa e do monstro
src/client/            HUD, controles, efeitos e tradução
tests/  tools/         testes automáticos e scripts de verificação
```

`./tools/check.sh` roda formatação, tipos, build e testes (Linux, macOS ou Git Bash no Windows).
