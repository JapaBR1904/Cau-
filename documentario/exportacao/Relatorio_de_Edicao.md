# Relatório de edição: *Vozes da Resistência: A Revolta de Manuel Congo (1838)*

História · Prof. Nicolas Labriola · 2º EM B · ETEC · 27/11/2026

## 1. Entregas (pasta `documentario/exportacao/`)

| Arquivo | Conteúdo |
|---|---|
| `Revolta_de_Manuel_Congo_FINAL.mp4` | Vídeo final: **6min24s**, H.264 High, 1920×1080, 16:9, 30 fps, AAC 48 kHz estéreo 192 kbps, *faststart*, **180 MB** |
| `Legendas.srt` | 85 legendas, sincronizadas com a linha do tempo do vídeo final (também gravadas na imagem do MP4) |
| `Referencias.txt` | Bibliografia, sites, créditos de cada imagem (com link), trilha e fontes tipográficas |
| `Relatorio_de_Edicao.md` | Este relatório |

Os arquivos originais estão preservados sem alteração em `documentario/originais/`.

## 2. Estrutura do documentário

| Tempo | Bloco | Gravação | Conteúdo visual |
|---|---|---|---|
| 0:00–0:16 | Abertura | — | Mapa de 1839, título, 6 integrantes, professor, disciplina, turma |
| 0:16–1:00 | Cap. 1: Sociedade escravista no Vale do Paraíba | 1000382169 | Mapa de 1839 (Vassouras e Paty do Alferes), Calixto, Rugendas |
| 1:00–1:26 | Cap. 2: Café e trabalho escravizado | 1000380028 | Duas fotografias de Marc Ferrez |
| 1:26–2:08 | Cap. 3: Manuel Congo | 1000382137 (Cauã) | Rugendas (*Navio negreiro*), mapa; aviso de que não há retratos |
| 2:08–2:50 | Cap. 4: Mariana Crioula | 1000382134 (Cauã) | Só o aluno; aviso de que não há retratos |
| 2:50–3:08 | Cap. 5: A fuga coletiva de 1838 | 1000382171 | Rugendas (floresta) |
| 3:08–3:49 | Cap. 6: Por que um quilombo? | 1000382175 | Debret, Rugendas (floresta, detalhe) |
| 3:49–4:27 | Cap. 7: Reação de senhores e autoridades | 1000382174 | Rugendas (*Capitão do mato*) |
| 4:27–5:19 | Cap. 8: Repressão e destino | 1000381675 | 2 notas históricas, Igreja Matriz de Vassouras |
| 5:19–5:41 | Cap. 9: O que a revolta revela (reflexão final) | 1000380031 | Marc Ferrez |
| 5:41–6:24 | Créditos | — | Integrantes, referências, sites, imagens, trilha |

A ordem dos capítulos foi definida pela transcrição do conteúdo, não pelo nome dos arquivos. Cada capítulo abre com uma cartela de 2,4 s. Durante a fala, a gravação vertical aparece emoldurada à esquerda, sem cortes nem deformação. À direita ficam o número do capítulo, o título e a pergunta do roteiro do professor. As imagens históricas entram em tela cheia por cima, com a voz do aluno continuando, e cada uma traz legenda de autoria e data.

## 3. O que foi feito

**Vídeo**
- As 9 gravações são verticais, com resoluções entre 474×850 e 480×864 e taxas de quadro diferentes (10 fps, 24 fps, ~30 fps e VFR). Todas foram padronizadas em 30 fps e 484×860 e enquadradas numa moldura sobre fundo texturizado (paleta marrom, bege e preto).
- A exposição foi corrigida por clipe, a partir da luminância média medida. Três vídeos claros foram escurecidos levemente e o vídeo 8, mais escuro, foi clareado. Também houve aquecimento discreto de cor, saturação a 90%, redução leve de ruído e nitidez suave. Os rostos não foram alterados.
- Tipografia: Cormorant Garamond e EB Garamond nos títulos e créditos, Inter nas legendas.
- Transições: escurecimento curto (0,35 s) entre blocos e fusões nas imagens. Sem efeitos chamativos.

**Cortes**
- Os cortes foram feitos pelos *timestamps* de cada palavra. Só se encurtaram pausas acima de 0,75 s (ficam 0,45 s). Houve três cortes internos, nos capítulos 1, 6 e 7, todos cobertos por imagem histórica.
- Não havia erros de gravação nem trechos repetidos. **Nenhuma fala foi removida.** Todas as 759 palavras transcritas estão no vídeo.

**Áudio**
- Cada voz passou por filtro passa-altas (85 Hz), redução de ruído FFT, compressão leve e normalização EBU R128 em duas passagens para −16 LUFS. O vídeo 5 era o mais baixo (−30,9 LUFS) e foi igualado aos demais.
- A trilha usa Satie (*Gymnopédie nº 1*) até o capítulo 7, com fusão para Chopin (*Noturno em mi menor, op. 72*). O volume abaixa automaticamente sob as vozes (*sidechain*) e volta nas cartelas, na abertura e nos créditos.

**Legendas**
- Transcrição com Whisper large-v3, depois revisada. Correções de grafia: "cafeíra" → "cafeeira", "maus tratos" → "maus-tratos", "batadas" → "chibatadas" e maiúscula em "Revolta de Manuel Congo".
- Cada legenda tem no máximo 2 linhas e 47 caracteres por linha. Texto branco com contorno escuro, sem sobreposição de tempo entre legendas.

## 4. Auditoria final (medida no arquivo exportado)

| Verificação | Resultado |
|---|---|
| Duração entre 5 e 8 min | ✅ 6min24s (384,4 s), incluindo abertura e créditos |
| Formato | ✅ H.264 High, 1920×1080, 30 fps, yuv420p, AAC 48 kHz |
| Integridade (decodificação completa com FFmpeg) | ✅ nenhum erro |
| Nove tópicos presentes e na ordem pedida | ✅ conferido pela transcrição |
| Nomes na abertura e nos créditos | ✅ grafia e ordem exatas (conferido em quadros renderizados) |
| Loudness | ✅ −16,4 LUFS integrado. Capítulos entre −16,0 e −15,9 LUFS. Pico −4,2 dBFS |
| Trilha × voz | ✅ trilha a ~−37,6 LUFS sob a fala (cerca de 21 dB abaixo da voz) e −26,8 LUFS nas cartelas |
| Legendas cobrem todas as falas | ✅ 759 de 759 palavras. 85 legendas. Sem sobreposições. Menor duração 0,82 s |
| Imagens | ✅ todas em domínio público ou CC BY-SA, com autoria e data na tela e em `Referencias.txt` |

**Limites desta verificação (o que não pude fazer):**
- **Eu não consigo ouvir o áudio.** A clareza das vozes foi avaliada por medições (loudness, picos e confiança da transcrição), não pela audição. Assistam ao vídeo inteiro com som antes de entregar.
- A sincronia das legendas vem dos *timestamps* de palavra do Whisper, conferidos em quadros amostrados, não por exibição contínua.
- **Só consigo confirmar a identidade do Cauã** (capítulos 3 e 4, como informado). Nas gravações aparecem **6 pessoas diferentes** (os capítulos 1 e 2, 6 e 7, e 3 e 4 são das mesmas pessoas), o que bate com 6 integrantes. Mas não tenho como saber o nome de cada um.

## 5. Pontos históricos que precisam da atenção do grupo

As falas dos alunos **não foram alteradas**. Onde a fala diverge da fonte consultada, a correção aparece como **"Nota histórica"** na tela:

1. **Cap. 8, "150 chibatadas":** segundo os autos do processo, sete réus foram condenados a **650 açoites** (50 por dia) e três anos com gonzo de ferro ao pescoço. Três modelos de transcrição ouviram "150", então a legenda segue o que foi dito e a nota informa o número documentado.
2. **Cap. 8, "fugido no dia 11 de novembro de 1838":** a fuga começou na **noite de 5 para 6 de novembro**. O dia 11 é a data do confronto com a Guarda Nacional. A nota na tela esclarece.
3. **Caps. 7 e 8, "Serra de Santa Catarina":** a fonte consultada diz que os fugitivos se esconderam nas matas da **fazenda** Santa Catarina e que seguiram rumo às serras da Estrela e da Taquara. O nome "Serra de Santa Catarina" não foi confirmado nessa fonte. Não há nota na tela. Vale o grupo conferir.
4. **Cap. 6, intenção de formar um quilombo:** alguns historiadores discutem se o objetivo era mesmo formar um quilombo ou negociar melhores condições. A fala não está errada, mas o professor pode tocar nesse ponto.
5. **PDF, item "Consequências: impactos posteriores":** as gravações tratam das consequências imediatas (julgamento, punições, execução) e da reflexão no cap. 9. Os impactos de longo prazo são pouco explorados. Não acrescentei falas, como pedido.

## 6. Referências

A bibliografia nos créditos traz as obras **indicadas** no verbete da Wikipédia que consultei para conferir os fatos. **Eu não li esses livros.** Se o grupo usou outras fontes para escrever o roteiro, elas devem ser incluídas nos créditos e em `Referencias.txt`.

## 7. Privacidade e arquivos do projeto

- Os vídeos, o áudio e as transcrições dos alunos **não foram publicados** em nenhum serviço externo. A transcrição rodou localmente.
- Organização: `originais/` (intocados), `recursos/` (imagens, fontes, música, gráficos), `audio/`, `legendas/`, `projeto/` (scripts Python e FFmpeg reproduzíveis), `exportacao/`.
