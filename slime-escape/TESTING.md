# Testes

## Automáticos
`./tools/check.sh` executa formatação (StyLua), tipos estritos (luau-lsp), build (Rojo) e três suítes em paralelo.

| Suíte | O que cobre |
|---|---|
| `unit` | Economia, mapa, textos, limitador, fôlego, anti-exploit, cérebro do monstro, dados |
| `server` | O servidor inteiro com jogadores andando: ciclo, captura, slime, compra, exploits, DataStore |
| `bots` | Partida com 12 robôs por 5 minutos simulados: erros, moedas criadas do nada, falsos positivos |

**Como funciona:** o Lune abre o `.rbxl` montado e executa os scripts reais do servidor. Nomes e tipos de propriedades são conferidos contra a base de reflexão do Roblox. Tempo, sinais, DataStore e movimento são simulados em `tests/lib/engine.luau`.

**O que isto NÃO prova:** física do Humanoid, animação, HUD, toque, latência, colisão entre grupos, prompts reais, desempenho e DataStore de verdade. Todo o código em `src/client` só passou por verificação de tipos.

## Roteiro manual no Studio (pendente)
Anote resultado e data em `PROGRESS.md`. Mantenha o **Output** aberto: qualquer erro em vermelho reprova.

**Sozinho (Play)**
- [ ] Nasce na área segura; mapa, placas e caverna aparecem.
- [ ] O Grumo anda sem tombar, afundar ou travar nas quinas por 3 minutos, inclusive sobre o pedestal do slime.
- [ ] Cristal some ao chegar perto; HUD mostra quantidade e valor; velocidade cai.
- [ ] Cruzar a linha verde paga o valor mostrado.
- [ ] Grumo avisa (olhos brancos), persegue (vermelhos), borda da tela fica vermelha, câmera treme.
- [ ] Ser pego devolve à área segura sem a carga.
- [ ] Shift corre, a barra de fôlego desce e volta.
- [ ] Glub: resgatar, levar na cabeça, entregar; depois ele segue o jogador.
- [ ] Treinar com e sem moedas; o preço no aviso muda.
- [ ] Resetar o personagem com carga: a carga some.
- [ ] Andar 5 minutos sem nenhum "puxão" de volta (falso positivo do anti-exploit).

**Dois jogadores (Test > Clients and Servers)**
- [ ] Um não empurra o outro; só um pega cada cristal.
- [ ] O monstro troca de alvo; cada um vê o slime do outro.

**Celular (Device Emulator, aparelho pequeno e tablet)**
- [ ] Tocar em CORRER antes de os dados carregarem funciona depois do carregamento.
- [ ] Botão CORRER não cobre o de pulo; nada sai da tela; textos legíveis.

**Idioma (Test > Player Emulator)**
- [ ] `pt-br` mostra português; `en-us`, inglês.

**Latência (Studio Settings > Network > Incoming Replication Lag = 0,2)**
- [ ] Correr e virar bastante sem ser puxado de volta.

**Dados (precisa de um lugar publicado como privado e de "Enable Studio Access to API Services")**
- [ ] Sair e entrar mantém moedas, nível e slime.
- [ ] Sem acesso à API: aviso de sessão temporária, e o jogo funciona.
