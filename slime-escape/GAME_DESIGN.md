# Game design

## Promessa em uma frase
"Só mais um cristal": quanto mais fundo e mais carregado, maior o prêmio e menor a chance de escapar.

## Ciclo principal (1 a 2 minutos)
1. Entrar na caverna pela área segura.
2. Pegar cristais. Os mais fundos valem mais; cada um deixa você 2% mais lento.
3. O Grumo percebe você, **avisa por 0,8 s** e persegue.
4. Correr (gasta fôlego), quebrar a linha de visão ou cruzar a saída.
5. Na área segura, os cristais viram moedas. Escapar de uma perseguição paga +25%.
6. Treinar velocidade e voltar mais fundo.

Se for pego: perde o que carregava e volta à área segura na hora. Moedas, níveis e slimes nunca são perdidos.

## Pilares
- **Ganância contra medo.** Toda decisão nova deve reforçar esta tensão.
- **Captura justa.** Sempre há aviso, sempre há rota (o mapa não tem becos; um teste garante).
- **Entender em 10 segundos.** Uma dica contextual no topo da tela substitui tutorial.
- **Bom com amigos, possível sozinho.** Jogadores não colidem nem se atrapalham; o monstro pode trocar de alvo.

## Elementos do protótipo
| Elemento | Regra |
|---|---|
| Área segura | Depósito automático; o monstro não entra. |
| Caverna | 15×15 células de 16 studs: rasa (cristal azul, 1), média (roxo, 3), funda (dourado, 8). |
| Glub (slime inicial) | Fica no fundo. É resgatado carregando-o até a saída; depois segue o dono e dá +10% de moedas. |
| Grumo (monstro) | Vê a 45 studs sem parede no meio; ouve a 14, ou a 24 se a pessoa estiver correndo. Cansa após 14 s. |
| Fôlego | Cerca de 4,5 s de corrida; volta a encher após 1 s de pausa. |

## Decisões de design e o que foi questionado
- **Carregar o slime até a saída**, em vez de comprá-lo em ovo ou sorteio: faz do primeiro colecionável uma história de fuga. Também evita itens aleatórios pagos, que têm regras próprias no Roblox e restrição em alguns países.
- **"Treinamento" é a compra de velocidade** nesta fase. Clicar ou correr em esteira para subir atributo é comum no gênero, mas compete com a mecânica principal. Só entra se o playtest mostrar falta de objetivo entre expedições.
- **Sem combate.** A fantasia é escapar. Armas diluiriam a tensão.
- **Sem dano ou morte na captura.** Voltar em menos de um segundo reduz a frustração e a desistência.

## Hipóteses a validar com pessoas reais
1. A primeira expedição dá certo para quem nunca jogou?
2. As pessoas voltam para o fundo depois de serem pegas?
3. O aviso de 0,8 s é percebido no celular?
4. Com a velocidade no máximo, o Grumo ainda assusta? Os robôs indicam que **não** (veja `ECONOMY.md`).

## Nome e arte
"Glub", "Grumo" e os modelos são criações do projeto, feitos com peças básicas. O nome "SLIME ESCAPE!" é genérico: antes de investir em marca, pesquisar no Roblox jogos com nome igual ou parecido.
