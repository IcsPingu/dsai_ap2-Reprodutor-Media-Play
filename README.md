# Reprodutor Media Play

Reprodutor e organizador de músicas feito em Python com Streamlit. Toca arquivos MP3, WAV e FLAC no navegador, mantém uma biblioteca por conta, monta playlists manuais e por regras, guarda o histórico do que foi ouvido e permite cadastrar links de plataformas de streaming junto aos arquivos locais.

## Autoria

O projeto foi criado na AP1 por **Adan Alexey** e **Luiz Nicollas**, no repositório [lnicollas/dsai_ap1-Reprodutor-Media-Play](https://github.com/lnicollas/dsai_ap1-Reprodutor-Media-Play). A versão original tinha reprodução de MP3 com Pygame, biblioteca com leitura de tags ID3, playlists, edição de metadados, fila de reprodução e uma interface inspirada no Windows Media Player.

Na AP2, entre 13/11 e 30/11/2026, o projeto foi evoluído por **David Tavares** e **João Gonçalves** no fork [IcsPingu/dsai_ap2-Reprodutor-Media-Play](https://github.com/IcsPingu/dsai_ap2-Reprodutor-Media-Play), com apoio dos agentes Codex, Claude Code e OpenCode.

Link de acesso: https://dsai2-media.streamlit.app

## O que mudou na AP2

As mudanças que mais afetam quem usa ou mantém o projeto são estas:

- O áudio toca no navegador, por um componente próprio em HTML e JavaScript, e não mais pelo Pygame no servidor. Isso faz a reprodução funcionar na versão publicada.
- Cada pessoa cria uma conta e tem biblioteca, playlists, histórico e preferências separados.
- A biblioteca aceita MP3, WAV e FLAC, com as tags lidas no formato nativo de cada um.
- Há 425 testes automatizados e integração contínua no GitHub Actions.
- A interface está em 43 idiomas.

O código de produção passou de 1.262 para 12.514 linhas (contagem do `cloc`, sem linhas em branco e comentários). O relatório de revisão detalha a contagem por categoria, inclusive as 43 mil linhas de catálogos de tradução, que são dados e não lógica.

## Levantamento com os autores originais

No início da AP2 abrimos a [Issue #1](https://github.com/lnicollas/dsai_ap1-Reprodutor-Media-Play/issues/1) no repositório original, com nossa análise do projeto e três perguntas. Na análise, registramos o que já funcionava e as limitações: a reprodução não funcionava na nuvem (o Pygame não tem saída de áudio no servidor), não havia testes, os metadados ficavam incompletos e só MP3 era aceito.

As respostas dos autores, em 13/11/2026, e o que fizemos com cada uma:

| Pergunta | Resposta dos autores | O que existe hoje |
|---|---|---|
| Funcionalidades planejadas e não feitas | Faltava suporte a outros formatos, como WAV, FLAC e AAC | WAV e FLAC implementados. AAC não é aceito na biblioteca local, só em episódios de podcast |
| Uso local ou web | A proposta era web; pelo prazo, também foi adaptada para uso local | Reprodução no navegador e contas separadas para o uso web; o uso local continua funcionando |
| Qualidade e manutenção | Dificuldade em identificar artistas e álbuns pelos metadados | Leitura correta das tags por formato, edição de tags no arquivo, edição em lote e sugestões do MusicBrainz com revisão |

## Funcionalidades

**Biblioteca.** Importação por upload de MP3, WAV e FLAC; favoritos; avaliação de 0 a 5 estrelas; filtros por formato, artista, álbum, origem e plataforma; busca avançada (`artist:"pink floyd" year:1970..1979 -genre:jazz`); navegação por artista, álbum e gênero com grade de capas; detecção de duplicatas; organização dos arquivos pelas tags.

**Reprodução.** Fila editável (tocar depois, adicionar ao final, reordenar); ordem aleatória que evita o mesmo artista em sequência; equalizador de 5 bandas com predefinições; normalização de volume; transição suave; letras sincronizadas (LRC) com sincronizador e modo karaokê; visualizador de espectro; marcadores, loop A-B, velocidade e timer para dormir.

**Playlists.** Playlists manuais e inteligentes (por regras combináveis com E/OU); importação e exportação em M3U, PLS e JSON; transferência de playlists com revisão item a item.

**Histórico e descoberta.** Histórico de reproduções confirmadas, estatísticas, retrospectiva mensal ou anual com mapas de calor, recomendações com o motivo de cada sugestão, conquistas e metas semanais; exportação em CSV e no formato do ListenBrainz.

**Conteúdo extra.** Podcasts por RSS ou Atom, com retomada do ponto em que parou; rádios online.

**Conta.** Troca de senha, exclusão da conta, uso de espaço, registro de atividades e backup e restauração em zip.

**Interface.** 43 idiomas, com leitura da direita para a esquerda em árabe, hebraico, persa e urdu; temas clássico, escuro, claro, alto contraste e sépia; ajuste do tamanho do texto; central de ajuda em `docs/ajuda/`.

**Integrações.** Links HTTPS de Spotify, YouTube, YouTube Music, Apple Music, Deezer, SoundCloud, Tidal e Amazon Music, que abrem no próprio serviço (não há streaming nem download dessas plataformas); comparação entre músicas locais e links; sugestões de metadados do MusicBrainz; conexão com um servidor [Navidrome](https://www.navidrome.org/) da própria pessoa, com navegação no catálogo, importação e reprodução.

## Arquitetura e tecnologias

| Tecnologia | Uso |
|---|---|
| Python 3.13 | Linguagem do projeto (versão usada no CI) |
| Streamlit | Interface web |
| HTML e JavaScript | Componente de áudio em `ui/browser_player/` |
| Mutagen | Leitura e gravação de tags (ID3 e Vorbis) |
| Pillow | Capas de álbum |
| Pygame | Modo de reprodução local, mantido da AP1 |
| SQLite | Contas de usuário |
| JSON | Biblioteca, playlists e demais dados de cada conta |
| cryptography | Cifra da senha do Navidrome |
| FastAPI e Uvicorn | API opcional, usada como gateway de reprodução do Navidrome |

As regras de negócio ficam em `core/` e não dependem do Streamlit, o que permite testá-las sem a interface. As telas ficam em `ui/`, e o `app.py` cuida do login, da navegação e do roteamento das páginas. O navegador controla o tempo, a fila e o avanço das faixas; o Python entrega a mídia e registra os eventos.

## Estrutura do repositório

```text
app.py                   Entrada do app: login, navegação e páginas principais
core/                    Regras de negócio (biblioteca, formatos, playlists, fila, histórico, integrações)
ui/                      Telas em Streamlit
ui/browser_player/       Componente de áudio (HTML e JavaScript)
api/                     API FastAPI opcional sobre o mesmo núcleo
assets/                  CSS do tema original e dos temas novos
locales/                 Catálogos de tradução, um JSON por idioma
scripts/                 Extração de chaves de tradução e custo das sessões dos agentes
tests/                   Testes de unidade, de interface e roteiros do Playwright
docs/ajuda/              Guia do usuário em português e inglês
docs/planejamento/       Planejamento da integração com plataformas
docs/entrega/            Relatórios e notas de passagem da AP2
SPEC/                    Especificação de cada funcionalidade da AP2
openspec/                Mudanças maiores no formato OpenSpec
prompts.md               Pedidos feitos aos agentes e respostas, desde a AP1
prompts/sessoes/         Registro diário das sessões, com consumo de tokens
storage/                 Dados de exemplo da AP1 (não usados pelas contas)
```

## Pré-requisitos

- Python 3.13
- Git
- Para os testes de navegador: Playwright com Chromium

## Instalação e execução

```bash
git clone https://github.com/IcsPingu/dsai_ap2-Reprodutor-Media-Play.git
cd dsai_ap2-Reprodutor-Media-Play
python -m venv .venv
source .venv/bin/activate          # no Windows: .venv\Scripts\activate
pip install -r requirements.txt
streamlit run app.py
```

O app abre em `http://localhost:8501`. Na primeira tela, crie uma conta: usuário de 3 a 40 caracteres (letras sem acento, números, `_` ou `-`) e senha de pelo menos 12 caracteres. Cada conta começa com a biblioteca vazia.

A API é opcional. Ela só é necessária para tocar faixas do Navidrome pelo gateway:

```bash
uvicorn api.main:app --port 8000
```

A documentação interativa da API fica em `http://localhost:8000/docs`.

## Configuração do ambiente

Nenhuma variável é obrigatória para o uso básico.

| Variável | Para que serve | Padrão |
|---|---|---|
| `MEDIA_PLAY_DATA` | Pasta das contas e dos dados de cada conta | `storage/private` |
| `MEDIA_PLAY_CREDENTIAL_KEY` | Chave para cifrar a senha do Navidrome (mínimo de 16 caracteres; use um valor longo e aleatório) | sem chave, a conexão não é salva |
| `MEDIA_PLAY_API_BASE_URL` | Endereço da API, para tocar faixas do Navidrome pelo gateway | download direto limitado a 30 MB |
| `MEDIA_PLAY_CORS_ORIGINS` | Origens aceitas pela API | qualquer origem, sem credenciais |

No Streamlit Community Cloud, defina essas variáveis em *Secrets*. Não versione chaves: o arquivo `.streamlit/secrets.toml` está no `.gitignore`.

## Testes

```bash
python -m unittest discover -s tests

pip install playwright
python -m playwright install chromium
python tests/browser_check.py      # áudio real no navegador
python tests/browser_flow.py       # contas, links e playlists mistas
python tests/browser_pages.py      # páginas novas e troca de idioma
```

O GitHub Actions roda, a cada envio, os testes em Ubuntu e Windows, os três roteiros de navegador, a cobertura do diff em relação à AP1 (mínimo de 70%), a verificação de duplicação (máximo de 5%) e a busca por segredos com o gitleaks. Mais detalhes sobre os testes de navegador estão em [`tests/README.md`](tests/README.md).

## Deploy

O app pode ser publicado no Streamlit Community Cloud apontando para a branch `main` e o arquivo `app.py`, com Python 3.13. O `packages.txt` instala as bibliotecas de sistema necessárias. Quem cria o app precisa ter permissão de administrador no repositório.

No Community Cloud os dados são temporários: contas, uploads e histórico são apagados quando o app reinicia ou é publicado de novo, e o app avisa isso na tela de login. Para manter os dados, hospede o app num ambiente com disco durável e aponte `MEDIA_PLAY_DATA` para ele.

Não há registro de publicação desta versão. O endereço que aparecia no README da AP1 é o deploy dos autores originais, com a versão anterior.

## Limitações conhecidas

- Os dados são temporários no Streamlit Community Cloud.
- O componente de áudio recebe cada arquivo da fila codificado em base64, o que pesa com filas longas ou arquivos FLAC grandes.
- O app foi feito para rodar num único processo: os locks de escrita não valem entre instâncias.
- As plataformas de streaming só funcionam como links; não é possível tocar o áudio delas dentro do app. A reprodução remota existe apenas para servidores Navidrome.
- O formato AAC não é aceito na biblioteca local.
- As traduções para os 42 idiomas além do português foram geradas com agentes e não passaram por revisão humana.
- A biblioteca de exemplo em `storage/` vem da AP1 e não aparece dentro das contas.

A lista completa, com evidências, está no relatório de revisão do código.

## Documentação da entrega

- [Relatório de revisão do código](docs/entrega/relatorio_revisao_codigo.pdf)
- [Relatório final da AP2](docs/entrega/relatorio_final.pdf)
- [Notas de passagem para os autores](docs/entrega/HANDOVER.md) ([PDF](docs/entrega/notas_de_passagem.pdf)), com rollback, compatibilidade de dados e dependências
- [Sugestão de descrição do pull request](docs/entrega/PR_DESCRIPTION.md)
- Fontes editáveis dos PDFs, em Typst: [`docs/entrega/fontes/`](docs/entrega/fontes/)
- Especificações: [`SPEC/`](SPEC/) e [`openspec/`](openspec/)
- Pedidos aos agentes: [`prompts.md`](prompts.md); consumo de tokens por sessão: [`prompts/sessoes/`](prompts/sessoes/)
- Planejamento de integração com plataformas: [`docs/planejamento/integracao-plataformas.md`](docs/planejamento/integracao-plataformas.md)

## Como continuar o desenvolvimento

Escreva as regras novas em `core/`, sem importar o Streamlit, e teste ali; a interface em `ui/` deve apenas chamar o núcleo. Toda mensagem exibida passa pela função `t()` com o texto em português, e `python scripts/i18n_extract.py --missing` mostra o que falta traduzir. Para cada funcionalidade, registre uma especificação em `SPEC/` antes do código, ou use o fluxo do OpenSpec em `openspec/` para mudanças maiores.

Antes de novas funcionalidades, recomendamos resolver a persistência durável, servir a mídia por URL em vez de base64 e extrair as páginas de biblioteca e playlists que ainda estão no `app.py`. As notas de passagem trazem a ordem sugerida e o motivo de cada item.
