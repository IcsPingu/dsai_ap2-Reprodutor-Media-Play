#import "estilo.typ": documento, ev, fonte, tabela

#show: documento.with(
  titulo: "Relatório de revisão do código gerado",
  subtitulo: [Reprodutor Media Play: do projeto recebido na AP1 à versão entregue na AP2],
)

= Síntese da revisão

O código de produção do Reprodutor Media Play passou de 1.262 para cerca de 12.500 linhas, distribuídas em mais de cem módulos pequenos, e ganhou 425 testes automatizados que passam com 90% de cobertura de instruções.#ev[Contagem com `cloc` sobre os arquivos versionados em `009bb84` (último commit da AP1) e `6a24560` (último commit revisado). Testes: `python -m coverage run -m unittest discover -s tests`, executado em 30/11/2026.] Esse é o resultado que consideramos mais relevante da AP2. Os números totais de linhas do repositório, porém, contam outra história: das 69.495 linhas de código que o `cloc` encontra no último commit revisado, 43.092 são catálogos de tradução em JSON. Quem ler o volume total do projeto sem esse recorte vai superestimar o quanto de comportamento foi construído.

A revisão encontrou um código em geral legível, com regras de negócio separadas da interface e validação cuidadosa nas entradas que vêm da rede. Os problemas mais sérios estão em outro lugar: a fila de reprodução embute cada arquivo de áudio inteiro em base64 dentro do componente do navegador, os locks de escrita só valem dentro de um processo, a persistência no Streamlit Community Cloud é temporária por decisão nossa, e parte da estabilidade dos testes de navegador foi obtida repetindo cliques em vez de eliminar a causa. Também registramos que a meta de 100 mil linhas não foi atingida por nenhum dos critérios de contagem que usamos.

Este relatório foi escrito pela equipe da AP2 depois de reler o código, o histórico de commits, as especificações e os registros de sessão. Ele é uma revisão, não uma apresentação do produto, e por isso dedica mais espaço ao que precisa de atenção do que ao que funciona.

= Método e critérios de contagem

Comparamos dois pontos do histórico. O commit `009bb84`, de 06/10/2026, é o último da AP1 e corresponde ao projeto que recebemos dos autores originais, Adan Alexey e Luiz Nicollas. O commit `6a24560`, de 30/11/2026, é o último que revisamos e inclui os onze commits que João Gonçalves enviou no dia 30. Entre os dois há 164 commits.#ev[`git log --oneline 009bb84..6a24560 | wc -l`.]

As linhas foram contadas com o `cloc` 1.90, restrito aos arquivos rastreados pelo Git, o que exclui ambiente virtual, caches, relatórios de cobertura e dependências instaladas. Separamos o repositório em seis categorias, porque somá-las sem distinção mistura coisas de natureza muito diferente:

+ código de produção: `app.py`, `core/`, `ui/`, `api/`, `assets/` e `scripts/`;
+ testes: a pasta `tests/`, incluindo os roteiros do Playwright;
+ catálogos de tradução: `locales/*.json`, que são dados, não lógica;
+ documentação de uso: `docs/ajuda/` e `docs/planejamento/`;
+ especificações e registros: `SPEC/`, `openspec/`, `prompts.md` e `prompts/sessoes/`;
+ arquivos gerados ou de terceiros, que não foram contados: `.coverage`, `coverage.xml`, `__pycache__`, `.venv` e os MP3 herdados da AP1.

Nas próximas seções, "linhas de código" significa sempre a coluna _code_ do `cloc`, isto é, sem linhas em branco e sem comentários. Quando usamos linhas físicas (contadas com `wc -l`), dizemos isso explicitamente.

= Estado inicial do projeto

Recebemos um reprodutor de música em Python com Streamlit, Pygame, Mutagen e Pillow, construído em nove commits entre 01/10 e 06/10/2026 com o agente Google Antigravity e o OpenSpec.#ev[Histórico do repositório original `lnicollas/dsai_ap1-Reprodutor-Media-Play`, clonado em 30/11/2026.] O código funcional somava 1.659 linhas físicas de Python e CSS, ou 1.262 linhas de código pelo `cloc` (1.094 de Python e 168 de CSS).#ev[`wc -l app.py core/*.py ui/*.py assets/style.css` no commit `009bb84` resulta em 1.659. A Issue \#1 do repositório original cita "\~1.658 linhas de código funcional".]

A organização era simples e coerente para o tamanho do projeto. O `app.py` (453 linhas físicas) montava a interface; `core/library.py` lia tags ID3, extraía capas e importava arquivos; `core/player.py` mantinha uma thread do Pygame para tocar o áudio; `core/playlist.py` fazia o CRUD das playlists em JSON; `ui/components.py` desenhava a barra de controle; e `assets/style.css` imitava o visual do Windows Media Player. Havia um único conjunto de dados em `storage/`, compartilhado por qualquer pessoa que abrisse o app.

Na leitura inicial, que registramos na Issue \#1 do repositório original, identificamos limitações que orientaram a AP2. O Pygame não toca som num servidor sem placa de áudio, então na nuvem o app dependia de um `st.audio` simples, sem fila nem controles próprios. Só arquivos MP3 eram aceitos. Não havia nenhum teste automatizado. As faixas importadas apareciam com o nome do arquivo e "Artista Desconhecido", porque não existia caminho para completar metadados. O repositório também versionava arquivos `__pycache__`, duas músicas em MP3 cujos nomes indicam que foram baixadas do YouTube e um `library.json` com o caminho de uma pasta pessoal do Windows de um dos autores.

= Arquitetura original e arquitetura atual

A mudança mais importante de arquitetura foi tirar a reprodução do servidor. Na AP1, o Python controlava o áudio pelo Pygame. Na AP2, o áudio toca num componente HTML próprio (`ui/browser_player/index.html` e cinco arquivos JavaScript), que controla tempo, transporte e o fim da fila; o Python apenas entrega a mídia e recebe os eventos de volta.#ev[Docstring de `ui/browser_player.py`: "Browser owns timing, transport and queue completion; Python supplies media". Introduzido em `afe45c5`, de 13/11/2026.] O modo Pygame continua no código, em `core/player.py`, mas o modo web não o usa.

A segunda mudança foi o isolamento por conta. O módulo `core/user_storage.py` guarda as contas num SQLite, com senha derivada por PBKDF2-HMAC-SHA256 com 600 mil iterações, e cria um diretório por conta para biblioteca, mídia, capas, playlists e histórico, todos em JSON gravado de forma atômica. O diretório raiz pode ser trocado pela variável `MEDIA_PLAY_DATA`.

A Tabela 1 resume como as responsabilidades se distribuem hoje.

#figure(
  tabela(
    (auto, auto, 1fr),
    (left, right, left),
    ([Camada], [Linhas], [Responsabilidade]),
    [`app.py`], [584], [Login, barra lateral, roteamento das onze páginas e, ainda, o corpo das páginas de biblioteca e playlists],
    [`core/` (57 arquivos)], [7.488], [Regras de negócio sem dependência do Streamlit: biblioteca, formatos, playlists inteligentes, fila, histórico, letras, podcasts, backup, traduções, integrações],
    [`ui/` (40 arquivos)], [3.267], [Telas em Streamlit e o componente de áudio em HTML e JavaScript],
    [`api/` (9 arquivos)], [498], [API FastAPI opcional sobre o mesmo núcleo; também serve de gateway para tocar faixas do Navidrome],
    [`assets/`], [508], [CSS do tema original e de quatro temas novos],
    [`scripts/`], [169], [Extração de chaves de tradução e cálculo de custo das sessões],
  ),
  caption: [Distribuição do código de produção em `6a24560`],
)
#fonte[contagem da equipe com `cloc --vcs=git`, coluna _code_.]

O núcleo cresceu de forma razoavelmente disciplinada. A maioria dos módulos de `core/` tem entre 40 e 250 linhas de código, um docstring de uma linha que diz o que o módulo faz e funções que podem ser testadas sem a interface. Isso facilitou bastante a escrita dos testes. O ponto fraco é o `app.py`: ele concentra o roteamento e ainda carrega, entre as linhas 326 e 557, toda a página de biblioteca e a de playlists, que não foram extraídas para `ui/` como as demais.

Por fim, a pasta `api/` mudou de papel durante a AP2. No início ela foi criada apenas como documentação executável do núcleo, sem fazer parte do produto. Com a integração ao Navidrome feita por João Gonçalves em 30/11, ela passou a ser o caminho recomendado para tocar faixas remotas, por meio de tokens de reprodução assinados e de curta duração.#ev[`api/routes_navidrome.py` e `core/navidrome_playback.py`, commits `ad5fbbb` e `97bb83b`.]

= Funcionalidades preservadas, modificadas e adicionadas

Preservamos o que o projeto já fazia: importação por upload, leitura de tags, capas, edição de metadados, playlists manuais, busca, fila, repetição, ordem aleatória e o tema visual. Os IDs das faixas e das playlists antigas continuam válidos, e o carregamento não reescreve os JSON legados.

Algumas funcionalidades foram modificadas de forma profunda. A reprodução passou para o navegador. A importação aceita MP3, WAV e FLAC, com tags ID3 nos dois primeiros e comentários Vorbis no FLAC.#ev[`core/audio_formats.py`, commit `afe45c5`.] A edição de tags agora grava no próprio arquivo, relê para conferir e restaura uma cópia se algo falhar (`core/tag_editor.py`). A fila virou editável, com posições protegidas para a faixa atual e as anteriores (`core/playback_queue.py`).

As adições foram muitas, e listá-las uma a uma tomaria o relatório. Agrupadas, elas se dividem em cinco frentes: organização da biblioteca (contas, favoritos, filtros, busca avançada, navegação por artista e álbum, duplicatas, avaliações por estrelas); reprodução (equalizador, normalização, letras sincronizadas, visualizador, karaokê, marcadores, rádios e podcasts); uso pessoal (histórico, estatísticas, retrospectiva, recomendações, conquistas, backup da conta); interface (43 idiomas, cinco temas, central de ajuda); e integração (links de oito plataformas, correspondência entre origens, transferência de playlists revisada, sugestões do MusicBrainz e conexão com servidores Navidrome). Cada uma tem especificação própria em `SPEC/`, num total de 47 arquivos.

Em relação ao que os autores pediram na Issue \#1, conferimos no código o que foi atendido. Os formatos WAV e FLAC foram implementados; o AAC citado na resposta dos autores não é aceito na biblioteca local, apenas em episódios de podcast. Para a identificação de artistas e álbuns, existem hoje três caminhos: a leitura correta das tags de cada formato, o editor de tags em lote e as sugestões do MusicBrainz com revisão campo a campo e desfazer.#ev[`core/musicbrainz.py`, `core/metadata_enrichment.py` e `core/metadata_revisions.py`, commit `5e703b1`.] Nenhum desses caminhos preenche metadados sozinho, sem confirmação.

= Qualidade, legibilidade e manutenibilidade

O código gerado com os agentes é, na média, mais fácil de ler do que esperávamos. Os nomes de funções são descritivos, as funções são curtas e a duplicação medida pelo `jscpd` ficou em 0,6% das linhas (19 clones, 144 linhas), bem abaixo do limite de 5% que configuramos no CI.#ev[`npx jscpd@4` com a configuração de `.jscpd.json`, executado em 30/11/2026.] As regras que precisam ser corretas, como avaliação de playlists inteligentes, análise da busca avançada e leitura de LRC, são funções puras com testes de propriedade.

Algumas escolhas pesam contra a manutenção. Os docstrings e nomes estão em inglês, enquanto as mensagens, specs e commits estão em português, o que é aceitável mas exige atenção de quem for continuar. O sistema de tradução usa o texto em português como chave (`t("Salvar")`), uma convenção prática que tem um custo: mudar a redação de uma mensagem em português invalida a chave nos 43 catálogos. Encontramos também mensagens que escaparam da tradução, como `"Arquivo indisponível"` em `ui/browser_player.py`, linha 164.

O maior problema de manutenibilidade, no entanto, é de escala. Entre 27 e 30/11 entraram 155 commits, 123 deles num único dia, quase todos produzidos com agentes sob uma meta de linhas.#ev[`git log --format=%ad --date=short 009bb84..HEAD | sort | uniq -c`.] Funcionalidades como conquistas, mapa de calor ou registro de atividades estão corretas e testadas, mas cada uma é mais uma superfície para manter. Um reprodutor de música com 11 páginas, 43 idiomas e integrações com MusicBrainz e Navidrome exige mais de quem herda o projeto do que o domínio do problema justificaria. Voltamos a esse ponto na avaliação do uso de IA.

= Problemas identificados durante a revisão

A Tabela 2 reúne os problemas que encontramos ao revisar o estado final. Nenhum deles impede o uso do app, mas todos deveriam ser conhecidos por quem receber o projeto.

#show figure: set block(breakable: true)
#figure(
  tabela(
    (1.3fr, 1.6fr, 1.4fr),
    (left, left, left),
    ([Problema], [Evidência], [Consequência]),
    [Áudio da fila enviado em base64], [`ui/browser_player.py`, linhas 166 a 170: `read_bytes()` e `b64encode` para cada item da fila], [Filas longas ou arquivos FLAC grandes aumentam muito a memória e o tráfego a cada atualização do componente],
    [Locks apenas dentro do processo], [`threading.RLock` em `core/user_storage.py`, linha 143], [Duas instâncias do app sobre o mesmo diretório podem sobrescrever dados uma da outra],
    [Persistência temporária na nuvem], [Decisão registrada em `prompts.md`, sessão de 13/11], [Contas e uploads somem quando o Community Cloud reinicia o app],
    [Sessões da API só em memória], [`api/auth.py`, dicionário `_tokens`], [Reiniciar a API desconecta todos os clientes; não funciona com vários processos],
    [Chave de credenciais derivada por SHA-256 simples], [`core/secret_key.py`, função `fernet`], [A proteção da senha do Navidrome depende de a chave ser longa e aleatória; não há KDF com sal],
    [21 blocos `except Exception`], [`grep` em `core/`, `ui/`, `api/` e `app.py`], [Alguns engolem o erro, como `core/podcasts.py`, linha 147, que ignora falha ao ler a duração],
    [Testes de navegador com repetição de cliques], [Commits `ffe4e97`, `ebdf1c8`, `c34cc98` e `91ec984`], [A instabilidade dos reruns do Streamlit foi contornada, não eliminada],
    [Traduções sem revisão humana], [Catálogos de `locales/` gerados com agente], [Erros de concordância como o corrigido em `982d032` podem existir em outros idiomas],
    [Dados pessoais herdados da AP1], [`storage/library.json` com caminho `C:\Users\luizn\...` e dois MP3 do YouTube em `storage/media/`], [Exposição de um caminho pessoal e de músicas sem licença no repositório],
    [Documentação de sessão inconsistente], [`prompts/sessoes/2026-11-30.md` atribui o pedido a David Tavares; os commits estão sob a conta de João Gonçalves], [Dificulta reconstituir quem pediu cada mudança],
  ),
  caption: [Problemas encontrados na revisão final],
)
#fonte[revisão da equipe sobre o commit `6a24560`.]

Dois desses itens merecem um comentário. O envio do áudio em base64 foi a forma mais direta de fazer o componente tocar arquivos que só existem no servidor, já que o Streamlit não oferece rota própria para servir arquivos de cada conta. Funciona bem com filas curtas de MP3, e foi o que os testes cobriram. A alternativa correta seria servir a mídia por URL autenticada, como já é feito para o Navidrome através da API. Já os dados pessoais da AP1 não foram removidos porque o pedido desta entrega era não apagar dados herdados; recomendamos que os autores decidam se querem mantê-los.

= Correções realizadas durante o desenvolvimento

Parte dos problemas foi encontrada e corrigida ao longo da AP2, e o histórico permite acompanhar cada caso.

O player era remontado de forma intermitente depois que o histórico de reprodução entrou, em `628c858`: o `browser_check.py` falhava em cerca de uma a cada três execuções. A investigação, registrada em `SPEC/2026-11-27-player-sem-remontagem.md`, mostrou que reruns completos disparados de dentro de um `@st.fragment` às vezes faziam o Streamlit recriar o iframe do áudio. A correção em `de26d75` tirou o componente do fragmento e passou a tratar os eventos no callback do widget.

No mesmo dia, o CI estava vermelho por dois motivos: um teste resolvia o caminho do `app.py` em relação à pasta errada, e o `browser_flow.py` perdia a seleção de uma regra quando um rerun fechava o menu suspenso. O commit `ffe4e97` corrigiu o primeiro e contornou o segundo com até três tentativas. Esse padrão de repetir a ação se repetiu depois, em `ebdf1c8`, `c34cc98` e `91ec984`, e por isso o listamos como dívida.

Em 29/11, a fusão do trabalho de João Gonçalves com o nosso quebrou o CI de um jeito que não tinha relação com o código das funcionalidades: o novo painel de correspondências mostrava o título editado dentro de um expansor fechado, e o teste de navegador encontrava esse elemento oculto antes do visível. A correção em `6820ef1` filtrou apenas elementos visíveis. No mesmo rebase, `52ed7c5` completou 18 chaves de tradução que os commits dele criaram e que faltavam nos catálogos de árabe, hebraico e persa.

Houve também correções de processo. Em 28/11 removemos as linhas de coautoria de 30 commits reescrevendo o histórico com `filter-branch` e enviando com `push --force-with-lease`, a pedido da própria equipe, que queria apenas a autoria humana nos commits. A operação foi feita com uma branch de segurança local (`backup/antes-remover-coautoria`), mas mudou os hashes desses commits, e qualquer referência antiga a eles deixou de valer.

= Segurança, tratamento de exceções e validação

As entradas que vêm de fora do app são tratadas com cuidado acima do que um projeto deste porte costuma ter. Links de plataformas só são aceitos com HTTPS, sem credenciais na URL e com nome de host válido, e hosts parecidos como `open.spotify.com.example.org` não recebem a marca do Spotify (`core/sources.py`). Os feeds de podcast passam por proteção contra SSRF, recusando endereços privados e locais, e não aceitam XML com DOCTYPE ou entidades (`core/podcast_feed.py`). As consultas ao MusicBrainz não seguem redirecionamentos e respeitam o limite de requisições do serviço (`core/musicbrainz.py`). O cliente Subsonic valida DNS e IP do servidor informado pelo usuário e nunca escreve no servidor remoto (`core/subsonic_client.py`).

A restauração de backup verifica um manifesto com checksum, limita o tamanho total a 2 GB e o número de arquivos a 10 mil, e recusa entradas cuja taxa de compressão sugira uma bomba zip (`core/backup.py`, constantes `MAX_TOTAL`, `MAX_FILES` e `MAX_RATIO`). O registro de atividades da conta remove segredos e caminhos antes de gravar (`core/activity.py`). A senha do Navidrome é guardada cifrada com Fernet e só pode ser salva se o servidor tiver a variável `MEDIA_PLAY_CREDENTIAL_KEY` com pelo menos 16 caracteres.

Os limites estão nos pontos já citados na Tabela 2: a derivação da chave de cifra sem sal, os tokens da API em memória e os locks por processo. O CI roda o `gitleaks` em todo push, e o job estava verde no último commit revisado. Não encontramos chaves, senhas ou tokens versionados.

= Testes, cobertura e resultados verificados

O projeto recebido não tinha testes. Hoje há 64 arquivos `test_*.py` e 13 módulos auxiliares, com 6.678 linhas de código Python, que somam 425 testes de unidade, de interface com o `AppTest` do Streamlit e de propriedade com Hypothesis. Além deles, três roteiros do Playwright (`browser_check.py`, `browser_flow.py` e `browser_pages.py`) abrem o app num Chromium real, criam contas, importam os três formatos e conferem o áudio, a fila, as playlists mistas e a troca de idioma.

Executamos tudo localmente em 30/11/2026, sobre o commit `6a24560`. O resultado está na Tabela 3.

#figure(
  tabela(
    (1.4fr, 1fr, 1.6fr),
    (left, left, left),
    ([Verificação], [Resultado], [Observação]),
    [Testes de unidade e interface], [425 aprovados, 1 ignorado], [Na primeira execução, 57 falharam por falta do pacote `cryptography`, adicionado ao `requirements.txt` em 30/11 e ainda não instalado no nosso ambiente],
    [Cobertura total], [90%], [`coverage report` sobre `app`, `core`, `ui`, `api` e `scripts`],
    [Cobertura do diff contra a AP1], [91%], [`diff-cover` contra `009bb84`; o CI exige no mínimo 70%],
    [Duplicação], [0,6%], [`jscpd`; o CI falha acima de 5%],
    [`browser_check.py`], [Aprovado], [Áudio real no Chromium],
    [`browser_flow.py`], [Aprovado], [Contas, links e playlists mistas],
    [`browser_pages.py`], [Aprovado], [Páginas novas e troca de idioma],
    [GitHub Actions], [Verde em `6a24560`], [Testes em Ubuntu e Windows, navegador, cobertura, duplicação e `gitleaks`],
  ),
  caption: [Verificações executadas na revisão],
)
#fonte[execução da equipe em 30/11/2026.]

Os módulos com menor cobertura são justamente os mais antigos ou os mais ligados à interface: `ui/components.py` (41%), `core/player.py` (63%), `core/navidrome_browser.py` (68%) e o próprio `app.py` (73%). O caso do `core/player.py` é esperado, porque o modo Pygame não roda no CI sem dispositivo de áudio. Os testes também não cobrem duas coisas importantes: o comportamento no Community Cloud, onde nunca validamos uma publicação desta versão, e a disponibilidade real dos serviços externos, que nos testes são sempre simulados.

= Análise quantitativa

A Tabela 4 mostra o tamanho do projeto antes e depois, por categoria. É a tabela que recomendamos usar para qualquer comparação.

#figure(
  tabela(
    (1.6fr, auto, auto, auto),
    (left, right, right, right),
    ([Categoria], [AP1 (`009bb84`)], [AP2 (`6a24560`)], [Arquivos hoje]),
    [Código de produção (Python, JS, HTML, CSS)], [1.262], [12.514], [114],
    [Testes], [0], [6.730], [78],
    [Catálogos de tradução (JSON)], [0], [43.092], [42],
    [Documentação de uso], [0], [821], [21],
    [Especificações, registros de sessão e README], [357], [4.263], [97],
    [Configuração de agentes (`.agents/`)], [1.936], [1.936], [12],
    [Dados de exemplo, CI e configurações], [29], [139], [7],
    [Total], [3.584], [69.495], [371],
  ),
  caption: [Linhas de código por categoria antes e depois da AP2],
)
#fonte[`cloc` por pasta sobre cópias limpas (`git archive`) dos dois commits.]

Pelo diff entre os dois commits, a AP2 adicionou 16.971 linhas de Python (produção e testes), 1.033 de JavaScript, HTML e CSS, 43.114 de JSON e 4.771 de Markdown.#ev[`cloc --git --diff 009bb84 6a24560`, linhas _added_.] O código de produção cresceu cerca de dez vezes e os testes saíram do zero para mais da metade do tamanho da produção. Já o total de quase 70 mil linhas é inflado pelas traduções, que respondem por 62% dele.

Quanto à meta de 100 mil linhas que guiou a segunda metade da AP2, ela não foi atingida. Pelo critério que o próprio planejamento do projeto adotou, que conta apenas aplicação e testes e exclui traduções e documentação, temos cerca de 19.200 linhas.#ev[`docs/planejamento/integracao-plataformas.md`, seção 1, e a sessão de 30/11 em `prompts.md`.] Mesmo incluindo tudo o que o `cloc` encontra, o total fica em 69.495.

Os 164 commits da AP2 se dividem assim entre as identidades do Git: 142 da conta `sayydaviid`, todos com a indicação de agente Claude Code; 8 da identidade `Tavares`, dos quais um indica o Codex; e 14 da conta `IcsPingu`, sem indicação de agente nos commits, mas com o registro de sessão de 30/11 apontando o OpenCode.#ev[`git shortlog -sne 009bb84..HEAD` e o trailer `Agent:` das mensagens de commit.] As duas primeiras identidades são de David Tavares e a terceira, de João Gonçalves.

= Dívidas técnicas e limitações restantes

Algumas dívidas são de arquitetura e só se resolvem com uma decisão maior. A persistência real exige um disco durável ou um serviço externo, que decidimos não adotar. Servir mídia por URL autenticada em vez de base64 exige um servidor de arquivos ao lado do Streamlit, e a API já seria um ponto de partida. Executar mais de uma instância exige trocar os locks em memória por locks de arquivo ou por um banco. Nenhuma dessas mudanças é pequena.

Outras são de acabamento e cabem num trabalho incremental: extrair as páginas de biblioteca e playlists do `app.py`, revisar os 21 blocos `except Exception`, trocar as repetições dos testes de navegador por esperas pelo estado real do Streamlit, aceitar AAC na biblioteca local e passar a chave de cifra por uma derivação com sal. O pacote `core/providers/` também está incompleto: o plano em `openspec/changes/platform-provider-core/` prevê doze módulos, e apenas `errors.py` e `normalize.py` foram escritos.

Há ainda limitações que não dependem de nós. Nenhuma das oito plataformas de streaming reconhecidas permite tocar o áudio completo fora dos seus próprios players, por causa de DRM, licenciamento e termos de uso. O que o app faz com Spotify, YouTube e as demais é guardar e abrir links. A única integração com reprodução de fato é com servidores Navidrome, que são instalados pelo próprio usuário e expõem uma API aberta.

= Avaliação crítica do uso de inteligência artificial

Os agentes foram decisivos para a quantidade de trabalho entregue. Sem o Codex, o Claude Code e o OpenCode, não teríamos escrito em pouco mais de duas semanas o player no navegador, as contas, os testes e as integrações que hoje funcionam. Eles também acertaram em coisas que nos interessavam: escreveram testes junto com o código, respeitaram as specs quando elas existiam antes, e várias vezes recusaram declarar como validado algo que não tinham conseguido verificar, como o deploy público ou a disponibilidade dos serviços externos.

O custo apareceu de três formas. A primeira foi a facilidade de produzir volume: com uma meta de linhas no horizonte, o agente entrega funcionalidade após funcionalidade sem questionar se ela faz sentido para um reprodutor de música, e nós aceitamos mais do que deveríamos. Os 30 catálogos de idiomas adicionados em 28 e 29/11 são o exemplo mais claro: são úteis, mas foram escolhidos em boa parte porque adicionavam cerca de 800 linhas cada um. A segunda foi a confiança excessiva em traduções e textos que nenhum de nós consegue revisar, como os catálogos em tailandês, bengali ou suaíli. A terceira foi a tendência de contornar sintomas: quando um teste de navegador falhava por um rerun do Streamlit, a primeira solução proposta era repetir o clique, e só investigamos a causa a fundo no caso do player remontado.

Também aprendemos que o agente depende muito da qualidade do pedido. As melhores partes do projeto, como o player no navegador e o histórico de reprodução, nasceram de pedidos curtos, com spec escrita antes e critérios de aceite claros. As piores nasceram de pedidos amplos, como "implemente esses 17 itens", em que a revisão humana de cada item ficou rasa.

= Conclusão

O projeto que devolvemos é muito maior e mais testado do que o que recebemos, e a base dele, com núcleo separado da interface, testes e CI, permite que os autores originais continuem a partir daqui. O que não devolvemos é um produto pronto para muitos usuários na nuvem: para isso, a próxima etapa precisa resolver persistência, servir mídia por URL e reduzir o escopo ao que de fato será mantido. Recomendamos começar pelos itens da Tabela 2, nessa ordem, antes de acrescentar novas funcionalidades.
