# Changelog

## [0.1.0] — 2026-12-22
### Adicionado
- Mapa inicial: área segura e caverna em grade com três profundidades.
- Ciclo principal: coletar cristais, escapar, depositar, treinar velocidade.
- Grumo, o monstro perseguidor: patrulha, aviso, perseguição, busca e descanso.
- Glub, o slime inicial: resgate, seguidor e bônus de moedas.
- Corrida com fôlego em teclado, controle e toque; HUD responsiva; português e inglês.
- Salvamento com trava de sessão; proteção contra teleporte, velocidade e prompts à distância.
- Motor simulado, três suítes de teste, robôs de balanceamento e `tools/check.sh`.

### Corrigido durante o desenvolvimento
- Beco sem saída perto da entrada (achado pelo teste de mapa).
- Patrulha do monstro passava pela zona de iniciantes.
- Posição avaliada antes de o personagem entrar no Workspace.
- Da revisão independente: provocar o anti-exploit fazia o monstro desistir; limite de velocidade ignorava fôlego e carga; dava para pular paredes; trava presa ao fechar o servidor durante um carregamento; toque em CORRER perdido no carregamento; textos longos cortados na HUD.
