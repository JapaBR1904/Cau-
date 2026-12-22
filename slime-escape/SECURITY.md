# Segurança

Princípio: o cliente só informa **uma** intenção ("quero correr"). Todo o resto o servidor observa.

| Ameaça | Defesa | Teste automático |
|---|---|---|
| Inventar moedas, níveis ou itens | Não existe remote para isso; atributos mudados no cliente não replicam | — |
| Spam ou lixo em `SprintRequest` | Só aceita `true`; 8 pedidos/s com rajada de 12 | sim |
| Teleporte e velocidade alterada | `MovementGuard`: orçamento de 1,25× a velocidade que o servidor concedeu (inclui fôlego e carga); devolve à última posição válida | sim |
| Pular através de parede | Salto grande é cobrado pelo caminho andando na grade | sim |
| Provocar correções para o monstro desistir | O monstro usa a última posição válida, mesmo sob correção | sim |
| Ficar dentro da parede, voar sobre a caverna, NaN | `CaveLayout.isPlayable` | sim |
| Ignorar a correção de posição | Enquanto a posição não é confiável, não coleta, não deposita e não usa prompts | sim |
| Acionar `ProximityPrompt` de longe | Distância conferida no servidor | sim |
| Dois jogadores no mesmo cristal | Nó fica indisponível antes do crédito, sem yield no meio | sim |
| Duplicar trocando de servidor | Trava de sessão no DataStore; quem perde a trava não grava e é desconectado | sim |
| Duplicar saindo e voltando rápido | Uma operação por jogador de cada vez no servidor | sim |
| Servidor fechar durante o carregamento | Espera terminar e devolve a trava | sim |
| Falha do DataStore apagar progresso | Sessão temporária que nunca é gravada | sim |
| Save corrompido ou de versão futura | `SaveData.sanitize`; versão futura é recusada | sim |
| Bloquear corredor com o corpo | Jogadores não colidem entre si | não |

## Limites conhecidos
- Até 1,25× da velocidade concedida passa sem ser notado, e quem fica parado acumula 4 s de folga (perto de 80 a 120 studs em campo aberto). É o preço de não punir quedas curtas de conexão.
- Uma queda de conexão maior que cerca de 4 s em movimento puxa o jogador honesto de volta.
- O servidor não verifica altura dentro da área segura nem voo baixo dentro da caverna. Nenhum dos dois dá vantagem relevante hoje.
- Não há banimento nem relatório: violações só são contadas em `guard.violations`. Punir automaticamente antes de medir falsos positivos em produção seria arriscado.
- Se um servidor cair, o jogador pode esperar até 5 minutos para entrar de novo (duração da trava).

## Repositório público
`JapaBR1904/Cau-` é público: qualquer pessoa pode ler o código do servidor e as regras do anti-exploit, ou copiar o jogo. A segurança não depende de segredo, mas **recomenda-se um repositório privado antes do lançamento**.

## Regras de conteúdo
Nenhum modelo, plugin ou áudio de terceiros foi usado. Antes de aceitar algum: abrir, procurar scripts, `require` com número e código ofuscado, e registrar a origem aqui.
