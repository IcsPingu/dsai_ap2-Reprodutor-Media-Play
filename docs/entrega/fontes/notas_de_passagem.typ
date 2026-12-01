#import "estilo.typ": documento, ev, fonte, tabela

#show: documento.with(
  titulo: "Notas de passagem",
  subtitulo: [Reprodutor Media Play: orientações para os autores originais receberem a versão da AP2],
)

= Resumo das mudanças

Estas notas são para Adan Alexey e Luiz Nicollas, que recebem de volta o Reprodutor Media Play depois da AP2. Elas descrevem o estado do commit `6a24560`, de 30/11/2026, no fork `IcsPingu/dsai_ap2-Reprodutor-Media-Play`. A mesma informação está em `docs/entrega/HANDOVER.md`, para consulta no próprio repositório.

O projeto continua sendo um app Streamlit em Python, aberto com `streamlit run app.py`, mas mudou em três pontos que afetam quem for mantê-lo. O áudio agora toca no navegador, por um componente próprio, e não mais pelo Pygame no servidor. Cada pessoa tem uma conta, com biblioteca, playlists e histórico separados. E existe uma suíte de 425 testes automatizados que roda no GitHub Actions a cada envio.

Os dados da versão de vocês não foram apagados nem convertidos. Os arquivos `storage/library.json`, `storage/playlists.json` e o conteúdo de `storage/media/` estão como estavam, e a versão nova grava os dados de cada conta em outra pasta. Por isso, voltar ao código da AP1 continua possível sem perder dados.

= Versão recebida e versão entregue

A Tabela 1 compara as duas versões nos aspectos que mais mudam o uso e a manutenção.

#figure(
  tabela(
    (1fr, 1.2fr, 1.5fr),
    (left, left, left),
    ([Aspecto], [Recebido (`009bb84`)], [Entregue (`6a24560`)]),
    [Código de produção], [1.262 linhas (1.659 físicas)], [12.514 linhas],
    [Testes automatizados], [nenhum], [425, com 90% de cobertura],
    [Formatos locais], [MP3], [MP3, WAV e FLAC],
    [Reprodução na web], [`st.audio` simples], [componente HTML e JavaScript com fila, equalizador e letras],
    [Usuários], [biblioteca única compartilhada], [contas com dados separados],
    [Idiomas da interface], [português], [43 idiomas],
    [Integração externa], [nenhuma], [links de 8 plataformas, MusicBrainz e Navidrome],
    [Integração contínua], [nenhuma], [testes em Ubuntu e Windows, navegador, cobertura, duplicação e segredos],
  ),
  caption: [Comparação entre a versão recebida e a entregue],
)
#fonte[`cloc` sobre os dois commits, coluna _code_; `coverage`; README.]

O total do repositório chega a 69.495 linhas, mas 43.092 delas são catálogos de tradução em JSON. O detalhamento por categoria e os critérios de contagem estão no relatório de revisão do código.

= Funcionalidades adicionadas e alteradas

Quatro funcionalidades de vocês mudaram de comportamento. A reprodução, no modo web, passou a ser controlada pelo navegador, que cuida do tempo, da fila e do avanço automático; o modo Pygame continua em `core/player.py`, mas o app web não o usa. A importação aceita MP3, WAV e FLAC e lê as tags no formato nativo de cada um, e na versão web só há upload, porque a seleção de pasta pelo Tkinter só faz sentido no uso local. A edição de metadados grava no próprio arquivo, relê para conferir e restaura o original se algo falhar, inclusive em lote. A fila ficou editável, com a faixa atual protegida.

As funcionalidades novas se agrupam em sete áreas. Na biblioteca, há contas, favoritos, estrelas, filtros, busca avançada, navegação por artista, álbum e gênero, detecção de duplicatas e organização de arquivos pelas tags. Na reprodução, equalizador de cinco bandas, normalização de volume, letras sincronizadas, sincronizador de letras, karaokê, visualizador, marcadores, loop A-B, velocidade e timer para dormir. Nas playlists, regras inteligentes, importação e exportação em M3U, PLS e JSON e transferência revisada. No uso pessoal, histórico, estatísticas, retrospectiva, recomendações, conquistas e registro de atividades. Como conteúdo extra, podcasts por RSS e rádios online. Na conta, preferências, troca de senha, exclusão e backup em zip. Na interface, 43 idiomas, cinco temas, ajuste do tamanho do texto e uma central de ajuda.

Na parte de integração, a biblioteca aceita links de Spotify, YouTube, YouTube Music, Apple Music, Deezer, SoundCloud, Tidal e Amazon Music, que só abrem no próprio serviço, sem streaming. Há ainda a comparação entre músicas locais e links, as sugestões de metadados do MusicBrainz e a conexão com servidores Navidrome. Cada funcionalidade tem uma especificação em `SPEC/` ou em `openspec/`.

= Mudanças de arquitetura

O `app.py` virou o roteador das onze páginas, mas ainda contém o corpo das páginas de biblioteca e playlists, entre as linhas 326 e 557. A pasta `core/` passou de três para 57 módulos, com regras de negócio que não dependem do Streamlit e podem ser testadas isoladamente. A pasta `ui/` reúne as telas e o componente de áudio em `ui/browser_player/`, formado por um `index.html` e cinco arquivos JavaScript.

As contas ficam num SQLite (`accounts.sqlite`), com senha derivada por PBKDF2-HMAC-SHA256 com 600 mil iterações, e cada conta tem um diretório próprio com JSON gravado de forma atômica (`core/user_storage.py`). A pasta `api/` é uma API FastAPI opcional sobre o mesmo núcleo. Ela não é necessária para usar o app, exceto para tocar faixas do Navidrome pelo gateway. As traduções ficam em `locales/`, um JSON por idioma, e usam o próprio texto em português como chave, por meio da função `t()` de `core/i18n.py`. As pastas `tests/` e `.github/workflows/` são novas.

= Dependências

Nenhuma dependência foi removida, e todas estão num único `requirements.txt`, separadas por comentários entre as do app, as da API opcional e as dos testes. O `packages.txt`, com as bibliotecas de sistema para o Streamlit Community Cloud, não mudou. As alterações estão na Tabela 2.

#figure(
  tabela(
    (1.3fr, 1.6fr, 1fr),
    (left, left, left),
    ([Pacote], [Situação], [Arquivo]),
    [`streamlit`], [atualizado de `>=1.30.0` para `>=1.50.0,<2`], [`requirements.txt`],
    [`pygame`, `mutagen`, `Pillow`], [mantidos], [`requirements.txt`],
    [`cryptography>=42.0`], [novo, cifra a senha do Navidrome], [`requirements.txt`],
    [`tzdata>=2024.1`], [novo, base de fusos usada pelo histórico], [`requirements.txt`],
    [`fastapi`, `uvicorn`], [novos, para a API opcional], [`requirements.txt`],
    [`httpx`, `soundfile`, `coverage`, `diff-cover`, `hypothesis`], [novos, para os testes], [`requirements.txt`],
    [`playwright`], [novo, só para testes de navegador], [instalado à parte],
  ),
  caption: [Dependências adicionadas e atualizadas],
)
#fonte[diferença dos arquivos de requisitos entre `009bb84` e `6a24560`.]

= Instalação e execução

O app precisa de Python 3.13, a versão usada no CI, e do Git. A instalação local é a mesma em Linux, macOS e Windows, mudando apenas a ativação do ambiente virtual:

```
git clone https://github.com/IcsPingu/dsai_ap2-Reprodutor-Media-Play.git
cd dsai_ap2-Reprodutor-Media-Play
python -m venv .venv
source .venv/bin/activate      # no Windows: .venv\Scripts\activate
pip install -r requirements.txt
streamlit run app.py
```

O navegador abre em `http://localhost:8501`. Na primeira tela, é preciso criar uma conta, com usuário de 3 a 40 caracteres (letras sem acento, números, `_` ou `-`) e senha de pelo menos 12 caracteres. A conta começa vazia.

A API opcional só é necessária para o gateway do Navidrome. Depois de iniciada, a documentação interativa fica em `http://localhost:8000/docs`:

```
uvicorn api.main:app --port 8000
```

= Variáveis de ambiente

Nenhuma variável é obrigatória para o uso básico. A Tabela 3 descreve as que existem.

#figure(
  tabela(
    (auto, 1fr, 0.75fr),
    (left, left, left),
    ([Variável], [Para que serve], [Padrão]),
    [`MEDIA_PLAY_DATA`], [Pasta das contas, da mídia e dos dados de cada conta], [`storage/private`],
    [`MEDIA_PLAY_CREDENTIAL_KEY`], [Chave para cifrar a senha do Navidrome; no mínimo 16 caracteres, de preferência longa e aleatória], [sem chave, a conexão não é salva],
    [`MEDIA_PLAY_API_BASE_URL`], [Endereço da API, para o player usar o gateway do Navidrome], [download direto até 30 MB],
    [`MEDIA_PLAY_CORS_ORIGINS`], [Origens aceitas pela API], [qualquer origem, sem credenciais],
    [`BROWSER_EXECUTABLE`], [Navegador já instalado para os testes do Playwright], [Chromium do Playwright],
  ),
  caption: [Variáveis de ambiente reconhecidas pelo projeto],
)
#fonte[`core/`, `api/` e `tests/`, busca por `MEDIA_PLAY_` e `BROWSER_EXECUTABLE`.]

No Streamlit Community Cloud, essas variáveis podem ser definidas em _Secrets_. A `MEDIA_PLAY_CREDENTIAL_KEY` nunca deve ser versionada, e o arquivo `.streamlit/secrets.toml` já está no `.gitignore`.

= Execução dos testes

Os testes de unidade e de interface não precisam de nada além do `requirements.txt` e levam cerca de dois minutos. Os de navegador precisam do Playwright e de um Chromium: `browser_check.py` toca áudio real, `browser_flow.py` percorre contas, links e playlists mistas, e `browser_pages.py` abre as páginas novas e troca o idioma.

```
python -m unittest discover -s tests

pip install playwright
python -m playwright install chromium
python tests/browser_check.py
python tests/browser_flow.py
python tests/browser_pages.py
```

Para medir a cobertura como o CI faz, rode `python -m coverage run -m unittest discover -s tests`, depois `python -m coverage xml` e, por fim, `diff-cover coverage.xml --compare-branch=009bb84 --fail-under=70`. Na nossa última execução, em 30/11/2026, foram 425 testes aprovados e um ignorado, 90% de cobertura total, 91% de cobertura do diff, 0,6% de duplicação e os três testes de navegador aprovados. O GitHub Actions estava verde no commit `6a24560`.

= Compilação e deploy

Não há etapa de compilação, porque o app é Python interpretado. Para publicar no Streamlit Community Cloud, quem cria o app precisa ter permissão de administrador no repositório: basta entrar em `share.streamlit.io` com a conta do GitHub, escolher o repositório, a branch `main` e o arquivo `app.py`, selecionar Python 3.13 nas configurações avançadas e, se necessário, definir as variáveis em _Secrets_. O `packages.txt` instala as bibliotecas do sistema.

Não há registro de publicação da versão da AP2. A URL que aparecia no README antigo é a do deploy de vocês, com a versão da AP1. No Community Cloud, contas, uploads e histórico são apagados quando o app reinicia ou é publicado de novo, e o app avisa isso no login. Para guardar dados de forma permanente, é preciso hospedar num ambiente com disco durável e apontar `MEDIA_PLAY_DATA` para ele.

= Compatibilidade com os dados da versão original

A versão nova não altera `storage/library.json`, `storage/playlists.json`, `storage/media/` nem `storage/covers/`. O app web exige login, e cada conta usa a pasta `MEDIA_PLAY_DATA/users/` seguida de um hash do nome do usuário. Por isso a biblioteca antiga não aparece dentro das contas; para usá-la, basta importar de novo os arquivos de áudio numa conta.#ev[`core/user_storage.py`, funções `user_directory` e `scoped_path`.]

Faixas antigas sem o campo de origem são tratadas como arquivos locais, e os IDs de faixas e playlists não mudam. Os campos novos, como origem, estrelas e BPM, só são gravados no próximo salvamento normal, porque o carregamento não reescreve arquivos.

= Riscos conhecidos e limitações

O risco mais visível é a persistência temporária no Community Cloud, já descrita na seção anterior. Logo depois vem o desempenho da fila: o componente recebe cada arquivo da fila codificado em base64, o que deixa o app lento e pesado em memória com filas longas ou arquivos FLAC grandes.#ev[`ui/browser_player.py`, linhas 166 a 170.] O app também não está preparado para várias instâncias, porque os locks de escrita são do módulo `threading` e só valem dentro de um processo; duas instâncias sobre a mesma pasta de dados podem sobrescrever uma à outra.

A API guarda as sessões em memória (`api/auth.py`), então reiniciá-la desconecta todos os clientes. A chave de cifra da senha do Navidrome é derivada com SHA-256, sem sal (`core/secret_key.py`), e a proteção depende de a `MEDIA_PLAY_CREDENTIAL_KEY` ser longa e aleatória. Spotify, YouTube e as demais plataformas não tocam dentro do app, apenas abrem por link; a reprodução remota só funciona com servidores Navidrome. O formato AAC não é aceito na biblioteca local, apenas em episódios de podcast.

Há ainda riscos de qualidade. Os 42 catálogos de tradução além do português foram gerados com agentes e não passaram por revisão humana. Alguns testes de navegador repetem cliques para contornar reruns do Streamlit e podem falhar de forma intermitente. Por fim, `storage/library.json` contém o caminho de uma pasta pessoal do Windows, e `storage/media/` guarda dois MP3 cujos nomes indicam origem no YouTube. Mantivemos os dois arquivos como recebemos, e cabe a vocês decidir se devem ser removidos.

= Procedimento de rollback

O repositório não tem tags. A Tabela 4 lista os commits que servem de ponto seguro para voltar, e recomendamos criar tags para eles antes de qualquer mudança.

#figure(
  tabela(
    (auto, auto, 1fr),
    (left, left, left),
    ([Commit], [Data], [Estado]),
    [`009bb84`], [06/10/2026], [Versão final da AP1, como recebida],
    [`628c858`], [19/11/2026], [Fim da primeira fase da AP2: formatos, contas, player web, playlists inteligentes, fila e histórico],
    [`f408217`], [29/11/2026], [Antes dos onze commits de 30/11 (transferências, tarefas, MusicBrainz e Navidrome)],
    [`6a24560`], [30/11/2026], [Estado descrito nestas notas],
  ),
  caption: [Pontos de restauração no histórico],
)
#fonte[`git log`; todos são ancestrais de `6a24560` (`git merge-base --is-ancestor`).]

```
git tag ap1-final 009bb84
git tag ap2-fase1 628c858
git tag ap2-antes-navidrome f408217
git tag ap2-entrega 6a24560
git push origin --tags
```

Antes de voltar a qualquer versão, recomendamos três cuidados:

+ parar o app;
+ copiar a pasta de dados (`MEDIA_PLAY_DATA`, por padrão `storage/private`) e a pasta `storage/` inteira, e, se possível, baixar o backup em zip de cada conta em _Configurações_;
+ anotar as variáveis de ambiente em uso, porque sem a mesma `MEDIA_PLAY_CREDENTIAL_KEY` a senha do Navidrome salva não pode ser lida.

Para testar uma versão antiga sem mexer na `main`, o caminho mais seguro é criar uma branch a partir dela:

```
git switch -c rollback-ap1 009bb84
pip install -r requirements.txt
streamlit run app.py
```

Para desfazer mudanças na própria `main` sem reescrever o histórico, use `git revert` no intervalo desejado e abra um pull request. Não recomendamos `git reset --hard` seguido de `push --force` numa branch compartilhada.

O efeito sobre os dados depende do destino. Ao voltar para `009bb84`, a AP1 lê apenas `storage/library.json` e `storage/playlists.json`, que a versão nova não altera; as contas criadas na AP2 continuam na pasta de dados e reaparecem se o código novo for restaurado. Ao voltar para uma versão intermediária da AP2, vale saber que os formatos de dados sempre foram ampliados com campos novos, sem remoção, e que versões anteriores ignoram o que não conhecem. Ainda assim, não garantimos isso para todos os módulos, e o recomendado é restaurar sempre o código e a cópia dos dados do mesmo momento. A configuração cifrada do Navidrome só existe a partir de `48a387e`, e uma versão anterior simplesmente não a lê. O branch `backup/antes-remover-coautoria`, citado nos registros de sessão, existe só na máquina de David Tavares e não deve ser usado como referência.

= Orientações para manutenção futura

Toda mensagem da interface passa pela função `t()`, com o texto em português como argumento. Depois de editar uma mensagem, o comando `python scripts/i18n_extract.py --missing` mostra o que falta traduzir, e os testes de i18n falham se algum catálogo ficar incompleto. As regras novas devem ficar em `core/`, sem importar o Streamlit, e ser testadas ali; a interface em `ui/` deve apenas chamar o núcleo. Para mudanças grandes, o fluxo do OpenSpec já está configurado em `openspec/`, e para as pequenas uma spec curta em `SPEC/` com a data no nome é suficiente.

O CI exige cobertura do diff de pelo menos 70% contra `009bb84` e duplicação abaixo de 5%, configurada em `.jscpd.json`. Como prioridades, sugerimos, nesta ordem: persistência durável, servir a mídia por URL em vez de base64, extrair as páginas restantes do `app.py`, revisar os blocos `except Exception` e decidir com calma quais funcionalidades valem a pena manter.

= Consumo de tokens e custos documentados

Só há registro de consumo para as sessões do Claude Code, com o modelo `claude-opus-5-5`, geradas pelo `scripts/session_cost.py` a partir das transcrições locais. Os valores em dólar são estimativas pelo preço de tabela da API, e não o valor cobrado. Não há registro de tokens nem de custo para o Codex, usado entre 13 e 19/11, para o OpenCode com o modelo Big Pickle, usado em 29 e 30/11, nem para o Google Antigravity da AP1.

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
  caption: [Tokens registrados nas sessões do Claude Code],
)
#fonte[registros de 27, 28 e 29/11 em `prompts/sessoes/`.]
