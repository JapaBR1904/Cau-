# Arquitetura

## Visão geral
```
Cliente                          Servidor (autoridade)
SprintController --SprintRequest--> MovementService --+
HudController    <--atributos do Player-- SessionService <-- ExpeditionService, UpgradeService
                 <--Feedback (avisos)----------------+      MonsterService
MonsterController <--atributo State do monstro               DataService --> ProfileStore --> DataStore
SlimeController   <--atributos Slime / CarriedSlime
```

Um único laço no servidor (`Main.server.luau`), 10 vezes por segundo, nesta ordem:
validar movimento → monstro → coleta e depósito → enviar estado → salvamento automático.
A ordem importa: nenhum serviço usa uma posição que ainda não foi validada.

## Módulos
| Módulo | Responsabilidade |
|---|---|
| `shared/Config` | Todos os números de balanceamento |
| `shared/CaveLayout` | Mapa em grade: rota, linha de visão, limites, área segura |
| `shared/Economy` | Fórmulas de velocidade, custo e pagamento |
| `shared/Strings` | Textos em inglês e português |
| `server/Core/MonsterBrain` | Máquina de estados do monstro, sem Instances |
| `server/Core/MovementGuard` | Orçamento de distância contra teleporte e velocidade |
| `server/Core/ProfileStore`, `SaveData` | Trava de sessão, novas tentativas, validação do que é salvo |
| `server/Services/SessionService` | Estado de cada jogador; única porta para o cliente |
| `server/Services/ExpeditionService` | Coleta, depósito, captura, resgate do slime |
| `server/Services/MonsterService` | Corpo do monstro: percepção e movimento |
| `server/World/*` | Construção do mapa e do Grumo |

## Contratos
- **Atributos do Player** (escritos só pelo servidor): `DataStatus` (`loading`/`ready`/`temporary`), `Coins`, `SpeedLevel`, `Slime`, `Crystals`, `CarryValue`, `CarriedSlime`, `Hunted`, `Stamina`.
- **Remotes:** `SprintRequest` (cliente → servidor, booleano) e `Feedback` (servidor → cliente: chave de texto e parâmetros).
- **Tags:** `Localized` (TextLabel com atributo `TextKey`) e `Monster` (modelo com atributo `State`).

## Decisões técnicas
**ADR-01. O jogo fica em `slime-escape/`.** O repositório já tinha outro projeto (`documentario/`), que foi preservado. Recomendação: mover para um repositório próprio e privado (veja `SECURITY.md`).

**ADR-02. Mapa em grade de texto, montado por código.** Permite testar conexão e becos, revisar mudanças no Git e não depende de modelos de terceiros. Custo: não aparece no editor do Studio. Revisar quando houver artista de cenário.

**ADR-03. Rota do monstro por busca em largura na grade, não por PathfindingService.** São 225 células: é instantâneo, sem yield, previsível e testável. Custo: só funciona com mapa em grade; ao mudar o ADR-02, este muda junto.

**ADR-04. Estado por atributos, não por remotes.** O Roblox replica sozinho e o cliente não consegue escrever de volta. Sobra um único remote de entrada para proteger.

**ADR-05. Coleta e depósito por posição no servidor, sem `Touched`.** Exploits conseguem forjar `Touched`; a posição validada fecha essa porta e a de teleporte ao mesmo tempo.

**ADR-06. ProfileStore próprio e pequeno.** Cobre trava de sessão, novas tentativas e recusa de dados de versão futura, com teste para cada caso. Alternativa madura: a biblioteca ProfileStore da comunidade. **Trocar por ela antes de vender itens com Robux** é uma opção a discutir na auditoria.

**ADR-07. Falha ao carregar não bloqueia o jogador.** Ele joga uma sessão temporária, é avisado, e nada é gravado por cima do progresso real.

**ADR-08. Sem framework (Knit, React e similares) e sem pacotes externos.** O protótipo não precisa. Reavaliar a HUD se ela passar de duas ou três telas.

**ADR-09. Testes sobre o `.rbxl` montado, em motor simulado (Lune).** Sem Studio no ambiente de nuvem, foi a forma de executar o código real do servidor. Limites em `TESTING.md`.

**ADR-10. `StreamingEnabled` desligado.** O mapa tem cerca de 160 peças; o streaming só traria o risco de a área segura não estar carregada quando o jogador capturado volta para ela. Religar quando o mapa crescer.
