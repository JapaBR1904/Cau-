# Relatório de edição: *Vozes da Resistência: A Revolta de Manuel Congo (1838)*

História · Prof. Nicolas Labriola · 2º DS B · ETEC · 27/11/2026

## 1. Entregas (pasta `documentario/exportacao/`)

| Arquivo | Conteúdo |
|---|---|
| `Revolta_de_Manuel_Congo_FINAL.mp4` | Vídeo final: **5min25s**, H.264 High, 1920×1080, 16:9, 30 fps, AAC 48 kHz estéreo 192 kbps, *faststart*, **161 MB** |
| `Legendas.srt` | 83 legendas, sincronizadas com a linha do tempo do vídeo final (também gravadas na imagem do MP4) |
| `Referencias.txt` | Bibliografia, sites, créditos de cada imagem (com link), trilha e fontes tipográficas |
| `Relatorio_de_Edicao.md` | Este relatório |

Os arquivos originais estão preservados sem alteração em `documentario/originais/`.

## 2. Estrutura do documentário

| Tempo | Bloco | Gravação | Conteúdo visual |
|---|---|---|---|
| 0:00–0:12 | Abertura | — | Mapa de 1839, título, 6 integrantes, professor, disciplina, turma (2º DS B) |
| 0:12–0:53 | Cap. 1: Sociedade escravista no Vale do Paraíba | 1000382169 | Mapa de 1839 (Vassouras e Paty do Alferes), Calixto, Rugendas |
| 0:53–1:16 | Cap. 2: Café e trabalho escravizado | 1000380028 | Duas fotografias de Marc Ferrez |
| 1:16–1:55 | Cap. 3: Manuel Congo | 1000382137 (Cauã) | Rugendas (*Navio negreiro*), mapa; aviso de que não há retratos |
| 1:55–2:35 | Cap. 4: Mariana Crioula | 1000382134 (Cauã) | Só o aluno; aviso de que não há retratos |
| 2:35–2:50 | Cap. 5: A fuga coletiva de 1838 | 1000382171 | Rugendas (floresta) |
| 2:50–3:25 | Cap. 6: Por que um quilombo? | 1000382175 | Debret, Rugendas (floresta, detalhe) |
| 3:25–3:56 | Cap. 7: Reação de senhores e autoridades | 1000382174 | Rugendas (*Capitão do mato*) |
| 3:56–4:46 | Cap. 8: Repressão e destino | 1000381675 | 2 notas históricas, Igreja Matriz de Vassouras |
| 4:46–5:05 | Cap. 9: O que a revolta revela (reflexão final) | 1000380031 | Marc Ferrez |
| 5:05–5:25 | Créditos | — | Integrantes, referências, sites, imagens, trilha |

A ordem dos capítulos foi definida pela transcrição do conteúdo, não pelo nome dos arquivos. Para caber no limite de 5min30s, não há cartelas separadas entre capítulos: o número, o título e a pergunta de cada capítulo aparecem ao lado do aluno durante a fala. Durante a fala, a gravação vertical aparece emoldurada à esquerda, sem cortes nem deformação. À direita ficam o número do capítulo, o título e a pergunta do roteiro do professor. As imagens históricas entram em tela cheia por cima, com a voz do aluno continuando, e cada uma traz legenda de autoria e data.

## 3. O que foi feito

**Vídeo**
- As 9 gravações são verticais, com resoluções entre 474×850 e 480×864 e taxas de quadro diferentes (10 fps, 24 fps, ~30 fps e VFR). Todas foram padronizadas em 30 fps e 484×860 e enquadradas numa moldura sobre fundo texturizado (paleta marrom, bege e preto).
- A exposição foi corrigida por clipe, a partir da luminância média medida. Três vídeos claros foram escurecidos levemente e o vídeo 8, mais escuro, foi clareado. Também houve aquecimento discreto de cor, saturação a 90%, redução leve de ruído e nitidez suave. Os rostos não foram alterados.
- Tipografia: Cormorant Garamond e EB Garamond nos títulos e créditos, Inter nas legendas.
- Transições: escurecimento curto (0,35 s) entre blocos e fusões nas imagens. Sem efeitos chamativos.

**Cortes**
- Os cortes foram feitos pelos *timestamps* de cada palavra. Pausas acima de 0,45 s foram encurtadas para 0,28 s, para caber no limite de 5min30s.
- Nos vídeos 6 e 7, os alunos liam a pergunta em voz alta antes de responder. Essa leitura foi cortada porque a pergunta já aparece escrita na tela. **Nenhuma informação foi removida:** todas as 744 palavras das respostas estão no vídeo.

**Áudio**
- Cada voz passou por filtro passa-altas (85 Hz), redução de ruído FFT, compressão leve e normalização EBU R128 em duas passagens para −16 LUFS. O vídeo 5 era o mais baixo (−30,9 LUFS) e foi igualado aos demais.
- A trilha usa Satie (*Gymnopédie nº 1*) até o capítulo 7, com fusão para Chopin (*Noturno em mi menor, op. 72*). O volume abaixa automaticamente sob as vozes (*sidechain*) e volta nas cartelas, na abertura e nos créditos.

**Legendas**
- Transcrição com Whisper large-v3, depois revisada. Correções de grafia: "cafeíra" → "cafeeira", "maus tratos" → "maus-tratos", "batadas" → "chibatadas" e maiúscula em "Revolta de Manuel Congo".
- Cada legenda tem no máximo 2 linhas e 47 caracteres por linha. Texto branco com contorno escuro, sem sobreposição de tempo entre legendas.

## 4. Auditoria final (medida no arquivo exportado)

| Verificação | Resultado |
|---|---|
| Duração máxima de 5min30s | ✅ 5min25s (325,4 s), incluindo abertura e créditos |
| Formato | ✅ H.264 High, 1920×1080, 30 fps, yuv420p, AAC 48 kHz |
| Integridade (decodificação completa com FFmpeg) | ✅ nenhum erro |
| Nove tópicos presentes e na ordem pedida | ✅ conferido pela transcrição |
| Nomes na abertura e nos créditos | ✅ grafia e ordem exatas (conferido em quadros renderizados) |
| Loudness | ✅ −16,2 LUFS integrado. Capítulos entre −16,0 e −15,8 LUFS. Pico −4,1 dBFS |
| Trilha × voz | ✅ trilha cerca de 21 dB abaixo da voz durante a fala; sobe na abertura e nos créditos |
| Legendas cobrem todas as falas | ✅ 744 de 744 palavras. 83 legendas. Sem sobreposições. Menor duração 0,82 s |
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
