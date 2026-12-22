# Economia

Fonte da verdade: `src/shared/Config.luau`. Fórmulas: `src/shared/Economy.luau`.

## Entrada de moedas
| Cristal | Onde | Valor |
|---|---|---|
| Azul | raso | 1 |
| Roxo | médio | 3 |
| Dourado | fundo | 8 |

Mochila: 10 cristais. Cada nó volta 20 s depois de coletado e é compartilhado entre os jogadores.
`pagamento = valor × (1 + 0,25 se foi perseguido + 0,10 se tem o Glub)`. Bônus somam; não multiplicam.

## Saída de moedas
Velocidade: `15 × 1,5^nível`, +0,5 de velocidade por nível, máximo 10.

| Nível | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | Total |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Custo | 15 | 23 | 34 | 51 | 76 | 114 | 171 | 256 | 384 | 577 | 1701 |

## Velocidades (studs/s)
| Situação | Nível 0 | Nível 10 |
|---|---|---|
| Andando, vazio / cheio | 16 / 12,8 | 21 / 16,8 |
| Correndo, vazio / cheio | 24 / 19,2 | 31,5 / 25,2 |
| Grumo perseguindo | 18 | 18 |

## Estimativa com robôs (não são jogadores)
`lune run tools/balance <meta> <raridades> <nível>`: um robô, 5 partidas de 10 minutos simulados, medido em 2026-12-22.

| Meta de cristais | Zona | Nível | Moedas/min | Expedições sem captura |
|---|---|---|---|---|
| 3 | raso | 0 | 7,8 | 98% |
| 5 | raso e médio | 0 | 9,3 | 94% |
| 5 | médio e fundo | 0 | 7,2 | 88% |
| 10 | raso e médio | 0 | 9,2 | 89% |
| 10 | todos | 5 | 25,1 | 100% |
| 10 | médio e fundo | 0 | 7,9 | 89% |
| 10 | médio e fundo | 10 | 29,7 | 100% |

O robô foge bem e não erra: leia como **teto**. Um robô anterior, que fugia pelo caminho mais curto mesmo com o monstro no meio, terminava menos de 10% das expedições no nível 0. O jogador real deve ficar entre os dois.

Conclusões provisórias:
- **A velocidade alta anula o Grumo.** O próximo conteúdo precisa de um monstro mais rápido em área mais funda, e não de mais níveis de velocidade.
- **No nível 0, ir fundo não rende mais por minuto do que ficar no raso.** É aceitável no começo, mas o fundo precisa compensar já nos níveis 2 e 3. Medir com pessoas antes de mexer.
- Depois do nível 10 não há onde gastar moedas. É esperado no protótipo.

## Monetização (nada implementado)
Só depois de o ciclo se provar divertido. Candidatos: cosméticos de slime, servidor privado, passe de mochila maior.
Evitar vender proteção contra captura (destrói a tensão) e itens aleatórios pagos.
