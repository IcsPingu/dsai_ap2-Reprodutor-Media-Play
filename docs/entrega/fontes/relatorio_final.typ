#import "estilo.typ": documento, ev, fonte, tabela

#show: documento.with(
  titulo: "Relatório final da AP2",
  subtitulo: [Evolução do Reprodutor Media Play com desenvolvimento assistido por inteligência artificial],
)

= Contextualização do projeto

Na AP2 recebemos um projeto feito por outra dupla e tivemos de evoluí-lo com apoio de agentes de inteligência artificial. O nosso foi o Reprodutor Media Play, de Adan Alexey e Luiz Nicollas: um reprodutor de música em Python com Streamlit, Pygame, Mutagen e Pillow, com visual inspirado no Windows Media Player. Entregamos o projeto com cerca de dez vezes mais código de produção, 425 testes automatizados, 43 idiomas e integração com servidores Navidrome. Não chegamos à meta de 100 mil linhas que perseguimos na reta final, e uma parte importante deste relatório explica por quê.

A versão que recebemos tinha 1.659 linhas físicas de código funcional, contando Python e CSS, ou 1.262 se descontarmos linhas em branco e comentários.#ev[`wc -l` e `cloc` sobre `app.py`, `core/`, `ui/` e `assets/style.css` no commit `009bb84`, último da AP1. Na Issue \#1 tínhamos estimado "\~1.658 linhas"; a contagem exata dá 1.659.] Era um projeto pequeno e bem organizado para o que se propunha: importar MP3, montar uma biblioteca, criar playlists, editar metadados e tocar as músicas. Os autores tinham feito o trabalho em nove commits, entre 01/10 e 06/10/2026, com o agente Google Antigravity e o OpenSpec para planejar as mudanças.

Trabalhamos no fork `IcsPingu/dsai_ap2-Reprodutor-Media-Play` entre 13/11 e 30/11/2026. O repositório original continua em `lnicollas/dsai_ap1-Reprodutor-Media-Play`.

= Diagnóstico inicial

Antes de mexer no código, rodamos o app e lemos cada arquivo. O app rodava localmente seguindo o README, e a arquitetura em camadas (`app.py`, `core/`, `ui/`) era clara. Encontramos sinais de uso real: duas músicas importadas no repositório e um deploy ativo no Streamlit Community Cloud.

Também encontramos limitações que viraram o ponto de partida do nosso trabalho. A primeira era a reprodução na nuvem. O Pygame toca o áudio na máquina onde o Python roda, então no servidor do Community Cloud não sai som nenhum; o app contornava isso com um `st.audio` simples, sem fila, sem avanço automático e sem controles próprios. A segunda era o formato: só MP3. A terceira era a falta de testes, que tornava arriscada qualquer mudança. A quarta era a identificação das músicas: as faixas importadas apareciam com o nome do arquivo e "Artista Desconhecido". Por fim, todos os usuários compartilhavam a mesma biblioteca, o que numa versão web significa que um visitante via e apagava as músicas do outro.

= Comunicação com os autores originais

Em 09/11 abrimos a Issue \#1 no repositório original, com nossas primeiras impressões e três perguntas.#ev[https://github.com/lnicollas/dsai_ap1-Reprodutor-Media-Play/issues/1, aberta pela conta `IcsPingu` e respondida em 13/11/2026.] Tratamos essa conversa como um levantamento de requisitos: queríamos saber o que os autores consideravam prioritário antes de decidir o que fazer.

A primeira pergunta foi sobre funcionalidades planejadas e não implementadas na AP1. A resposta apontou o suporte limitado a MP3 e a ausência de outros formatos, como WAV, FLAC e AAC. A segunda perguntava se o produto tinha sido pensado para uso local ou web. Os autores explicaram que a proposta original era uma aplicação web, mas que, pelo pouco tempo de desenvolvimento, o projeto também foi adaptado para rodar localmente a partir do repositório clonado. A terceira tratava de manutenção, testes e da experiência de importação, e a resposta destacou a dificuldade de identificar artistas e álbuns a partir dos metadados dos arquivos.

As três respostas pesaram nas decisões. A primeira entrega da AP2, em 13/11, adicionou WAV e FLAC com leitura correta das tags de cada formato. O AAC ficou de fora da biblioteca local; ele só é aceito em episódios de podcast. A resposta sobre o uso web nos levou a priorizar a reprodução no navegador e as contas separadas, porque sem isso a versão publicada não funcionava de verdade. Para os metadados, implementamos o editor de tags que grava no arquivo, a edição em lote e, já no fim, as sugestões do MusicBrainz, que comparam a faixa com o catálogo público e deixam a pessoa aceitar ou recusar cada campo.#ev[`core/audio_formats.py` (`afe45c5`), `core/tag_editor.py` e `core/metadata_enrichment.py` (`5e703b1`).] Nenhum desses recursos preenche metadados sem confirmação, e o problema de faixas sem tag nenhuma continua dependendo de a música existir no MusicBrainz.

= Planejamento da evolução

Organizamos a evolução em duas fases, mesmo que não as tenhamos nomeado assim na época. A primeira, entre 13 e 19/11, atacou o que o diagnóstico e a Issue apontavam: formatos, reprodução no navegador, contas, organização da biblioteca, CI, playlists inteligentes, fila editável e histórico de reprodução. Cada item teve uma especificação escrita antes do código, em `SPEC/`, e foi entregue em poucos commits.

A segunda fase, entre 27 e 30/11, teve outro motor. Com a base estável, passamos a perseguir uma meta de volume de código, primeiro de 50 mil linhas e depois de 100 mil linhas funcionais. Nessa fase entraram letras sincronizadas, equalizador, recomendações, retrospectiva, podcasts, rádios, os idiomas, os temas e, do lado de João Gonçalves, a correspondência entre plataformas, a transferência de playlists, as tarefas por conta, o MusicBrainz e o Navidrome. Foram 155 commits em quatro dias, contra 9 na primeira fase.#ev[`git log --format=%ad --date=short 009bb84..HEAD | sort | uniq -c`.]

Desde o começo, a ideia que mais nos animava era transformar o reprodutor num lugar onde a pessoa juntasse as músicas que tem no computador com as que ouve no Spotify, no YouTube e em outros serviços. Esse plano mudou bastante no caminho, e a próxima seção conta o motivo.

= Dificuldades técnicas encontradas

A maior dificuldade técnica foi o próprio Streamlit. Ele é ótimo para o que os autores fizeram na AP1: uma interface rápida de montar, em Python, sem precisar escrever front-end. Quando tentamos ir além, esbarramos no modelo dele, em que cada interação reexecuta o script inteiro de cima a baixo. Um player de música precisa justamente do contrário, de um estado que continue vivo enquanto a pessoa navega.

Para ter reprodução contínua, construímos um componente próprio em HTML e JavaScript (`ui/browser_player/`) que guarda o áudio, o tempo e a fila no navegador e só conversa com o Python por eventos. Isso resolveu o som na nuvem, mas trouxe outros problemas. O componente era recriado de vez em quando depois de um rerun, o que interrompia a música; o `browser_check.py` falhava em cerca de uma a cada três execuções até descobrirmos, em 27/11, que o problema aparecia quando o componente rodava dentro de um `@st.fragment`.#ev[`SPEC/2026-11-27-player-sem-remontagem.md` e a correção em `de26d75`.] O valor que o componente devolve ao Python guarda apenas o último evento, então informações como a medição de BPM ou o resultado da sincronização de letras precisaram ir "de carona" no evento seguinte. E, como o Streamlit não oferece uma rota para servir os arquivos de cada conta, o áudio local vai para o navegador codificado em base64, uma solução que funciona com filas pequenas e fica pesada com arquivos grandes.

Outras limitações apareceram em recursos que, num app web comum, seriam simples. Não há execução em segundo plano: as tarefas longas que João implementou, como importações e análises, avançam em passos a cada interação, por isso o módulo se chama `core/jobs.py` e fala em tarefas "cooperativas". Não há armazenamento durável no Community Cloud: contas e uploads somem quando o app reinicia. E os testes de navegador sofrem com os mesmos reruns: um menu suspenso que fecha sozinho, um clique que se perde. Em mais de um caso resolvemos isso repetindo a ação no teste, o que registramos como dívida no relatório de revisão.

= Mudanças de escopo e decisões arquiteturais

A integração com plataformas de streaming é o exemplo mais claro de como o escopo mudou. Seria injusto atribuir essa mudança só ao Streamlit. Mesmo num front-end sem nenhuma dessas limitações, Spotify, Apple Music, Tidal e Amazon Music não permitem tocar a música completa fora dos seus próprios players, porque o áudio é protegido por DRM e licenciado para esses aplicativos. O YouTube Music e o Amazon Music nem têm API pública de catálogo. As APIs que existem exigem cadastro de aplicativo, autenticação OAuth da pessoa, respeito a cotas e, no caso do Tidal e do SoundCloud, aprovação do serviço.#ev[`docs/planejamento/integracao-plataformas.md`, seção 2, com a situação de cada plataforma.] Para dois estudantes com duas semanas, isso já tornava inviável qualquer coisa além de catálogo e links.

O Streamlit somou-se a essas restrições. Fluxos OAuth precisam de redirecionamentos e de estado guardado entre requisições, os SDKs de reprodução das plataformas esperam controlar a página, e a falta de armazenamento durável impede guardar com segurança os tokens de cada pessoa. Diante disso, tomamos três decisões, em momentos diferentes.

A primeira, em 13/11, foi continuar no Streamlit. O agente perguntou se tínhamos uma hospedagem com disco durável e sugeriu um serviço externo como o Supabase para guardar contas e arquivos. Respondemos que não podíamos refazer o projeto em outra plataforma e que aceitávamos dados temporários no Community Cloud. A proposta de empacotar o app num container também foi retirada.#ev[`prompts.md`, sessão "AP2, 2026-11-13, Web, contas, organização e CI".] Mais tarde descartamos também a ideia de escrever um cliente web separado, em HTML e JavaScript, consumindo a API: queríamos que toda a evolução ficasse no código que recebemos, e não num segundo aplicativo.

A segunda foi tratar as plataformas como links. Em 16/11, a biblioteca passou a aceitar links HTTPS de oito serviços, misturados aos arquivos locais nas mesmas playlists, com validação do endereço e abertura no próprio serviço. Não há streaming nem download, e a reprodução local simplesmente pula os links e avisa quantos ficaram de fora.#ev[`SPEC/2026-11-16-platform-links-integration.md`.] Sobre essa base vieram a correspondência entre músicas locais e links e a transferência revisada de playlists.

A terceira foi buscar uma integração em que a reprodução fosse possível. O Navidrome é um servidor de música que a própria pessoa instala e que expõe a API aberta Subsonic. Em 30/11, João Gonçalves implementou a conexão por conta, com a senha cifrada no servidor, a navegação pelo catálogo, a importação explícita de faixas e a reprodução por um gateway da nossa API, que emite tokens assinados de cinco minutos para o navegador nunca receber a senha.#ev[Commits `48a387e`, `e3e235e`, `ad5fbbb`, `97bb83b` e `5250392`.] Junto veio um planejamento para integrar os catálogos das plataformas comerciais em modo somente leitura, do qual apenas o começo do núcleo (`core/providers/`) foi escrito.

= Estratégia de desenvolvimento assistido por IA

Os registros mostram três agentes ao longo da AP2. Na primeira fase, os commits de David Tavares indicam o Codex; o commit de integração que João Gonçalves enviou em 16/11 não informa o agente. Na segunda fase, David trabalhou com o Claude Code, usando o modelo Claude Opus 5.5, e João usou o OpenCode, com o modelo Big Pickle, nos incrementos de 29 e 30/11.#ev[Trailer `Agent:` dos commits e cabeçalhos de `prompts/sessoes/*.md`.] Combinamos algumas regras de trabalho com os agentes, que foram sendo escritas à medida que os problemas apareciam: specs antes do código, testes junto com cada funcionalidade, CI verde antes de seguir, nenhuma alegação de "validado" sem evidência e, por pedido nosso, commits apenas com autoria humana.

Essas regras funcionaram melhor em alguns momentos que em outros. Quando o pedido era curto e a spec estava escrita, o agente entregava código coeso e testado, e a revisão era rápida. Quando o pedido reunia muitas coisas, como a lista de dezessete funcionalidades de 28/11, cada item saía correto isoladamente, mas a nossa revisão ficou mais superficial. Também cometemos erros de processo. A regra de limitar cada commit a 400 linhas foi abandonada no fim, quando passamos a priorizar volume. E a remoção das linhas de coautoria dos commits exigiu reescrever o histórico e forçar o envio para o GitHub, algo que preferiríamos ter evitado configurando isso desde o começo.

= Utilização de especificações e agentes

O projeto chegou com o OpenSpec configurado, e mantivemos dois formatos de especificação. As specs curtas em `SPEC/`, uma por funcionalidade e com data no nome, somam 47 arquivos e descrevem o problema, as regras, os casos de borda e o que fica fora do escopo. As mudanças maiores, como a biblioteca unificada, o toolkit entre plataformas e o Navidrome, seguiram o fluxo completo do OpenSpec, com proposta, design, specs e lista de tarefas em `openspec/changes/`, e duas delas já foram arquivadas.

Os registros de conversa ficaram em `prompts.md`, que guarda cada pedido como foi escrito e a resposta do agente, e em `prompts/sessoes/`, com um arquivo por dia a partir de 27/11. Para as sessões do Claude Code, criamos o `scripts/session_cost.py`, que lê as transcrições locais e soma tokens e custo estimado. Esses registros foram úteis para escrever este relatório, mas não são perfeitos: o arquivo de 30/11 atribui a David um pedido cujos commits estão na conta de João, e as sessões dos outros agentes não registram consumo.

= Funcionalidades efetivamente entregues

Preferimos descrever o que mudou para quem usa o app a listar cada recurso; a relação completa está no README e nas specs. Hoje a pessoa cria uma conta e passa a ter biblioteca, playlists e histórico próprios. Ela importa MP3, WAV e FLAC, ou cadastra links de oito plataformas, e organiza tudo com favoritos, estrelas, filtros, busca avançada e navegação por artista, álbum e gênero. A música toca no navegador, com fila editável, equalizador, letras sincronizadas, modo karaokê e visualizador, e continua tocando enquanto ela navega pelas páginas.

O app também guarda o que ela ouve e devolve isso em histórico, estatísticas, retrospectiva, recomendações explicadas e metas semanais. Há podcasts por RSS, rádios online, backup da conta em zip, cinco temas visuais, 43 idiomas e uma central de ajuda. Do lado das integrações, ela pode comparar músicas locais com links, transferir playlists com revisão item a item, pedir sugestões de metadados ao MusicBrainz e conectar um servidor Navidrome próprio.

Não temos registro de uma versão publicada da AP2. O deploy no Community Cloud exige permissão de administrador no repositório, e não há registro de publicação desta versão; a URL que aparecia no README é a dos autores, com a versão da AP1.

= Resultados quantitativos e qualitativos

A Tabela 1 resume os números que verificamos em 30/11/2026, sobre o último commit (`6a24560`).

#figure(
  tabela(
    (1.8fr, auto, auto),
    (left, right, right),
    ([Indicador], [AP1], [AP2]),
    [Código de produção (linhas, sem brancos e comentários)], [1.262], [12.514],
    [Código de testes (linhas)], [0], [6.678],
    [Catálogos de tradução (linhas de JSON)], [0], [43.092],
    [Total de linhas contadas pelo `cloc`], [3.584], [69.495],
    [Testes automatizados], [0], [425],
    [Cobertura de instruções], [não havia], [90%],
    [Commits], [9], [164],
    [Especificações em `SPEC/`], [0], [47],
  ),
  caption: [Indicadores antes e depois da AP2],
)
#fonte[`cloc` sobre cópias limpas de `009bb84` e `6a24560`; `coverage`; `git log`.]

A meta de mais de 100 mil linhas não foi atingida, e é importante dizer por qual critério estamos medindo. No planejamento de 30/11 combinamos contar apenas código funcional, isto é, aplicação e testes, excluindo traduções, documentação e qualquer código sem uso.#ev[`docs/planejamento/integracao-plataformas.md`, seção 1.] Por esse critério temos 19.192 linhas. Se contarmos tudo o que o `cloc` encontra no repositório, chegamos a 69.495, mas 43.092 delas são traduções, que adicionamos em parte justamente porque cada idioma rendia perto de 800 linhas.

Explicar por que não chegamos lá é, para nós, uma das lições da AP2. Um reprodutor de música tem um núcleo funcional delimitado: importar, organizar, tocar, montar playlists. Depois de resolver formatos, reprodução na web, contas, fila e histórico, cada nova funcionalidade fica mais distante do que alguém precisa num player. Sistemas de gestão crescem naturalmente porque cada processo de negócio traz cadastros, regras e relatórios novos; um player não tem essa reserva. Para multiplicar por sessenta o código que recebemos sem produzir funcionalidades redundantes ou complexidade artificial, precisaríamos das integrações reais com as plataformas, e elas dependem de credenciais, aprovações e licenças que não tínhamos. O planejamento de João estimava entre 84 e 114 mil linhas para essas doze frentes de integração, e escrevemos apenas o começo da primeira.

Do ponto de vista qualitativo, ficamos satisfeitos com o que a base permite. O núcleo está separado da interface, quase todo coberto por testes, e o CI verifica testes em Ubuntu e Windows, testes de navegador, cobertura, duplicação e vazamento de segredos a cada envio. Ficamos menos satisfeitos com o tamanho do escopo, que tornou o projeto mais difícil de manter do que precisava ser.

= Consumo de tokens e recursos

Só temos registros de consumo para as sessões do Claude Code, gerados pelo `scripts/session_cost.py` a partir das transcrições locais. Os valores em dólar são estimativas pelo preço de tabela da API da Anthropic, e não o valor efetivamente cobrado, que depende do plano de assinatura usado. A Tabela 2 reproduz os números registrados.

#figure(
  tabela(
    (auto, 1fr, 1fr, 1fr, 1.2fr, auto),
    (left, right, right, right, right, right),
    ([Data], [Entrada], [Saída], [Escrita de cache (1 h)], [Leitura de cache], [US\$ estimado]),
    [27/11], [226], [88.086], [318.575], [14.520.065], [7,22],
    [28/11], [846], [954.675], [1.192.445], [185.541.795], [65,74],
    [29/11], [96], [101.577], [398.042], [17.040.639], [8,62],
    [Total], [1.168], [1.144.338], [1.909.062], [217.102.499], [81,58],
  ),
  caption: [Tokens do modelo `claude-opus-5-5` registrados por dia],
)
#fonte[`prompts/sessoes/2026-11-27.md`, `2026-11-28.md` e `2026-11-29.md`. A escrita de cache de 5 minutos foi zero nos três dias.]

O padrão da tabela mostra como o trabalho com agentes consome recursos: a entrada nova é mínima, e quase todo o volume vem da releitura do contexto já guardado em cache, que cresce a cada passo de uma sessão longa. O dia 28/11, em que fizemos 123 commits, concentra 80% do custo estimado.

Não temos números para o Codex, usado entre 13 e 19/11, nem para o OpenCode, usado por João em 29 e 30/11, nem para o Antigravity da AP1. Preferimos deixar essa lacuna explícita a estimar valores sem base.

= Limitações e trabalhos futuros

As limitações que mais afetam quem for usar o app são a persistência temporária no Community Cloud, o envio do áudio em base64, que pesa com filas longas, e o fato de o app não estar preparado para rodar em mais de um processo. Também há traduções que ninguém da equipe revisou e testes de navegador que ainda dependem de repetir cliques. Esses pontos estão detalhados, com evidência, no relatório de revisão do código.

Se continuássemos, faríamos três coisas antes de qualquer funcionalidade nova. Mudaríamos a hospedagem para um ambiente com disco durável, ou ligaríamos o app a um armazenamento externo. Passaríamos a servir a mídia por URL autenticada, aproveitando a API que já existe. E reduziríamos o escopo, decidindo com os autores quais recursos valem a pena manter. Só depois retomaríamos o plano de integração com as plataformas, começando pelo Deezer, que tem API pública e prévia oficial de 30 segundos, como o próprio planejamento sugere.

= Considerações finais

A AP2 nos ensinou mais sobre trabalhar com agentes do que sobre reprodutores de música. Vimos que um agente bem orientado escreve código bom e testes melhores do que faríamos com o mesmo tempo, mas também que ele não sabe dizer quando parar. Quem decide se uma funcionalidade vale a pena somos nós, e uma meta de linhas atrapalha essa decisão. Se fôssemos começar de novo, definiríamos a meta pelo que o usuário consegue fazer, revisaríamos cada entrega com mais calma e escolheríamos a plataforma de execução já pensando no que o produto precisaria ser, e não só no que era.

Também ficou claro que receber um projeto de outra equipe é diferente de começar do zero. Os autores fizeram escolhas que faziam sentido no tempo que tinham, e a Issue \#1 nos ajudou a entender quais delas eram limitações aceitas e quais eram desejos que não deu tempo de atender. Esperamos que eles encontrem no projeto devolvido uma base útil, e que as notas de passagem ajudem a decidir o que manter.
