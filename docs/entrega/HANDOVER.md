# Notas de passagem: Reprodutor Media Play (AP2)

Para: Adan Alexey e Luiz Nicollas, autores do projeto original.
De: David Tavares e João Gonçalves, equipe da AP2.
Estado descrito: commit `6a24560`, de 30/11/2026, no fork `IcsPingu/dsai_ap2-Reprodutor-Media-Play`.

Versão em PDF: [notas_de_passagem.pdf](notas_de_passagem.pdf).

## 1. Resumo

O projeto continua sendo um app Streamlit em Python, aberto com `streamlit run app.py`, mas mudou em três pontos que afetam quem for mantê-lo. O áudio agora toca no navegador, por um componente próprio, e não mais pelo Pygame no servidor. Cada pessoa tem uma conta, com biblioteca, playlists e histórico separados. E existe uma suíte de 425 testes automatizados que roda no GitHub Actions a cada envio.

Os dados da versão de vocês não foram apagados nem convertidos: `storage/library.json`, `storage/playlists.json` e os arquivos em `storage/media/` estão como estavam. A versão nova grava os dados de cada conta em outra pasta, e por isso voltar ao código da AP1 continua possível sem perda de dados.

## 2. Versão recebida e versão entregue

| Aspecto | Recebido (`009bb84`) | Entregue (`6a24560`) |
|---|---|---|
| Código de produção | 1.262 linhas (1.659 físicas) | 12.514 linhas |
| Testes automatizados | nenhum | 425, com 90% de cobertura |
| Formatos locais | MP3 | MP3, WAV e FLAC |
| Reprodução na web | `st.audio` simples | componente HTML/JS com fila, equalizador e letras |
| Usuários | biblioteca única compartilhada | contas com dados separados |
| Idiomas da interface | português | 43 idiomas |
| Integração externa | nenhuma | links de 8 plataformas, MusicBrainz e Navidrome |
| CI | nenhum | testes em Ubuntu e Windows, navegador, cobertura, duplicação e segredos |

Linhas contadas com `cloc` (sem brancos e comentários). O total do repositório chega a 69.495 linhas, mas 43.092 delas são catálogos de tradução em JSON; o detalhamento está no relatório de revisão.

## 3. Funcionalidades adicionadas e alteradas

Funcionalidades que vocês tinham e que mudaram de comportamento:

- **Reprodução**: no modo web, o navegador controla tempo, fila e avanço automático. O modo Pygame continua em `core/player.py`, mas o app web não o usa.
- **Importação**: aceita MP3, WAV e FLAC. As tags são lidas no formato nativo de cada um (ID3 ou Vorbis). Na versão web, só há upload; a seleção de pasta pelo Tkinter fica restrita ao uso local.
- **Edição de metadados**: grava no próprio arquivo, relê para conferir e restaura o original se algo falhar. Há edição em lote.
- **Fila**: editável (tocar depois, adicionar ao final, subir, descer, remover), com a faixa atual protegida.

Funcionalidades novas, agrupadas por área:

- **Biblioteca**: contas, favoritos, avaliação por estrelas, filtros, busca avançada, navegação por artista, álbum e gênero, duplicatas e limpeza, organização de arquivos pelas tags.
- **Reprodução**: equalizador de 5 bandas, normalização de volume, letras sincronizadas (LRC), sincronizador de letras, karaokê, visualizador, marcadores, loop A-B, velocidade, timer para dormir.
- **Playlists**: playlists inteligentes por regras, importação e exportação em M3U, PLS e JSON, transferência revisada de playlists.
- **Uso pessoal**: histórico de reprodução, estatísticas, retrospectiva, recomendações, conquistas e metas, registro de atividades.
- **Conteúdo extra**: podcasts por RSS e rádios online.
- **Conta**: preferências, troca de senha, exclusão da conta e backup e restauração em zip.
- **Interface**: 43 idiomas (com leitura da direita para a esquerda em árabe, hebraico, persa e urdu), 5 temas, ajuste do tamanho do texto, central de ajuda.
- **Integração**: links de Spotify, YouTube, YouTube Music, Apple Music, Deezer, SoundCloud, Tidal e Amazon Music (só abrem no serviço, sem streaming); correspondência entre músicas locais e links; sugestões de metadados do MusicBrainz; conexão com servidores Navidrome.

Cada funcionalidade tem uma especificação em `SPEC/` ou em `openspec/`.

## 4. Mudanças de arquitetura

- `app.py` virou o roteador das 11 páginas, mas ainda contém o corpo das páginas de biblioteca e playlists (linhas 326 a 557).
- `core/` passou de 3 para 57 módulos. As regras de negócio não dependem do Streamlit, o que permite testá-las isoladamente.
- `ui/` reúne as telas e o componente de áudio em `ui/browser_player/` (`index.html` e cinco arquivos `.js`).
- `core/user_storage.py` guarda as contas num SQLite (`accounts.sqlite`, senha com PBKDF2-HMAC-SHA256 e 600 mil iterações) e cria um diretório por conta com JSON gravado de forma atômica.
- `api/` é uma API FastAPI opcional sobre o mesmo núcleo. Ela não é necessária para usar o app, exceto para tocar faixas do Navidrome pelo gateway.
- `locales/` contém um catálogo JSON por idioma. A chave de cada mensagem é o próprio texto em português, usado com `t("...")` (`core/i18n.py`).
- `tests/` e `.github/workflows/ci.yml` são novos.

## 5. Dependências

| Pacote | Situação | Arquivo |
|---|---|---|
| `streamlit` | atualizado de `>=1.30.0` para `>=1.50.0,<2` | `requirements.txt` |
| `pygame`, `mutagen`, `Pillow` | mantidos | `requirements.txt` |
| `cryptography>=42.0` | novo, cifra a senha do Navidrome | `requirements.txt` |
| `tzdata>=2024.1` | novo, base de fusos usada pelo histórico (horário de São Paulo) | `requirements.txt` |
| `fastapi`, `uvicorn` | novos, para a API opcional | `requirements.txt` |
| `httpx`, `soundfile`, `coverage`, `diff-cover`, `hypothesis` | novos, para os testes | `requirements.txt` |
| `playwright` | novo, só para testes de navegador (instalado à parte) | CI |

Todas as dependências estão num único `requirements.txt`, separadas por comentários: as do app, as da API opcional e as dos testes. O `packages.txt` (bibliotecas do sistema para o Streamlit Community Cloud) não mudou. Nenhuma dependência foi removida.

## 6. Instalação e execução

Pré-requisitos: Python 3.13 (a versão usada no CI) e Git.

```bash
git clone https://github.com/IcsPingu/dsai_ap2-Reprodutor-Media-Play.git
cd dsai_ap2-Reprodutor-Media-Play
python -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -r requirements.txt
streamlit run app.py
```

O navegador abre em `http://localhost:8501`. Na primeira tela, crie uma conta: usuário de 3 a 40 caracteres (letras sem acento, números, `_` ou `-`) e senha de pelo menos 12 caracteres. A conta começa vazia.

Para usar a API opcional (necessária só para o gateway do Navidrome):

```bash
uvicorn api.main:app --port 8000      # documentação em http://localhost:8000/docs
```

## 7. Variáveis de ambiente

Nenhuma é obrigatória para o uso básico.

| Variável | Para que serve | Padrão |
|---|---|---|
| `MEDIA_PLAY_DATA` | Pasta onde ficam contas, mídia e dados de cada conta | `storage/private` |
| `MEDIA_PLAY_CREDENTIAL_KEY` | Chave para cifrar a senha do Navidrome; mínimo de 16 caracteres, use um valor longo e aleatório | sem chave, a conexão com o Navidrome não é salva |
| `MEDIA_PLAY_API_BASE_URL` | Endereço da API, para o player usar o gateway do Navidrome | sem API, download direto limitado a 30 MB |
| `MEDIA_PLAY_CORS_ORIGINS` | Origens aceitas pela API | qualquer origem, sem credenciais |
| `BROWSER_EXECUTABLE` | Navegador já instalado para os testes do Playwright | Chromium do Playwright |

No Streamlit Community Cloud, essas variáveis podem ser definidas em *Secrets*. Nunca versione a `MEDIA_PLAY_CREDENTIAL_KEY`: o arquivo `.streamlit/secrets.toml` já está no `.gitignore`.

## 8. Testes

```bash
python -m unittest discover -s tests              # 425 testes, cerca de 2 minutos

pip install playwright
python -m playwright install chromium
python tests/browser_check.py                     # áudio real no Chromium
python tests/browser_flow.py                      # contas, links e playlists mistas
python tests/browser_pages.py                     # páginas novas e troca de idioma
```

Para medir a cobertura como o CI:

```bash
python -m coverage run -m unittest discover -s tests
python -m coverage report
diff-cover coverage.xml --compare-branch=009bb84 --fail-under=70   # depois de: python -m coverage xml
```

Resultado na nossa última execução, em 30/11/2026: 425 testes aprovados e 1 ignorado, 90% de cobertura total, 91% de cobertura do diff, 0,6% de duplicação e os três testes de navegador aprovados. O GitHub Actions estava verde no commit `6a24560`.

## 9. Compilação e deploy

Não há etapa de compilação: o app é Python interpretado.

Para publicar no Streamlit Community Cloud, quem cria o app precisa ter permissão de administrador no repositório. Os passos são: entrar em share.streamlit.io com a conta do GitHub, escolher o repositório, a branch `main` e o arquivo `app.py`, selecionar Python 3.13 nas configurações avançadas e definir as variáveis da seção 7 em *Secrets*, se forem usadas. O `packages.txt` instala as bibliotecas de sistema.

Não há registro de publicação da versão da AP2. A URL que aparecia no README antigo é a do deploy de vocês, com a versão da AP1.

No Community Cloud, contas, uploads e histórico são apagados quando o app reinicia ou é publicado de novo. O app avisa isso no login. Para guardar dados de forma permanente, é preciso hospedar em um ambiente com disco durável e apontar `MEDIA_PLAY_DATA` para ele.

## 10. Compatibilidade com os dados da versão original

- `storage/library.json`, `storage/playlists.json`, `storage/media/` e `storage/covers/` não são alterados pela versão nova.
- O app web exige login, e cada conta usa a pasta `MEDIA_PLAY_DATA/users/<hash do usuário>/`. Por isso a biblioteca antiga não aparece dentro das contas. Para usá-la, importe de novo os arquivos de áudio numa conta.
- Faixas antigas sem o campo de origem são tratadas como arquivos locais, e os IDs de faixas e playlists não mudam.
- Os campos novos (origem, estrelas, BPM, etc.) só são gravados no próximo salvamento normal. O carregamento não reescreve arquivos.

## 11. Riscos conhecidos e limitações

- **Persistência temporária** no Community Cloud, como explicado na seção 9.
- **Áudio em base64**: o componente recebe cada arquivo da fila codificado em base64 (`ui/browser_player.py`, linhas 166 a 170). Filas longas ou arquivos FLAC grandes deixam o app lento e pesado em memória.
- **Um processo só**: os locks de escrita são `threading` (`core/user_storage.py`). Duas instâncias sobre a mesma pasta de dados podem sobrescrever uma à outra.
- **API**: as sessões ficam em memória (`api/auth.py`), então reiniciar a API desconecta todos.
- **Chave de cifra**: `core/secret_key.py` deriva a chave com SHA-256, sem sal. A proteção depende de `MEDIA_PLAY_CREDENTIAL_KEY` ser longa e aleatória.
- **Plataformas de streaming**: não há reprodução de Spotify, YouTube e afins, só links. A reprodução remota só funciona com servidores Navidrome.
- **AAC**: não é aceito na biblioteca local, apenas em episódios de podcast.
- **Traduções**: os 42 catálogos além do português foram gerados com agentes e não passaram por revisão humana.
- **Testes de navegador**: alguns repetem cliques para contornar reruns do Streamlit, e podem falhar de forma intermitente.
- **Dados herdados**: `storage/library.json` contém o caminho de uma pasta pessoal do Windows, e `storage/media/` tem dois MP3 baixados do YouTube. Mantivemos os dois como recebemos; avaliem se querem removê-los.

## 12. Rollback

O repositório não tem tags. Os commits abaixo são pontos seguros para voltar; recomendamos criar tags para eles antes de qualquer mudança:

| Commit | Data | Estado |
|---|---|---|
| `009bb84` | 06/10/2026 | Versão final da AP1, como recebida |
| `628c858` | 19/11/2026 | Fim da primeira fase da AP2: formatos, contas, player web, playlists inteligentes, fila e histórico |
| `f408217` | 29/11/2026 | Antes dos onze commits de 30/11 (transferências, tarefas, MusicBrainz e Navidrome) |
| `6a24560` | 30/11/2026 | Estado descrito nestas notas |

```bash
git tag ap1-final 009bb84
git tag ap2-fase1 628c858
git tag ap2-antes-navidrome f408217
git tag ap2-entrega 6a24560
git push origin --tags
```

Antes de voltar a qualquer versão:

1. Pare o app.
2. Faça uma cópia da pasta de dados (`MEDIA_PLAY_DATA`, por padrão `storage/private`) e de `storage/` inteira. Se possível, baixe também o backup em zip de cada conta em *Configurações*.
3. Anote as variáveis de ambiente em uso, principalmente a `MEDIA_PLAY_CREDENTIAL_KEY`: sem ela, a senha do Navidrome salva não pode ser lida.

Para testar uma versão antiga sem mexer na `main`, crie uma branch a partir dela:

```bash
git switch -c rollback-ap1 009bb84
pip install -r requirements.txt
streamlit run app.py
```

Para desfazer as mudanças na `main` sem reescrever o histórico, use `git revert` no intervalo desejado e abra um pull request. Evite `git reset --hard` seguido de `push --force` em branch compartilhada.

Efeito sobre os dados em cada caso:

- **Voltar para `009bb84`**: a AP1 lê só `storage/library.json` e `storage/playlists.json`, que a versão nova não altera. As contas criadas na AP2 continuam na pasta de dados e reaparecem se o código novo for restaurado.
- **Voltar para uma versão intermediária da AP2**: os formatos de dados foram sempre ampliados com campos novos, sem remover campos. Versões mais antigas ignoram o que não conhecem, mas não garantimos isso para todos os módulos. Restaure sempre o código e a cópia dos dados do mesmo momento.
- **Navidrome**: a configuração cifrada só existe a partir de `48a387e`. Uma versão anterior simplesmente não a lê.

O branch local `backup/antes-remover-coautoria`, mencionado nos registros de sessão, existe só na máquina de David Tavares e não deve ser usado como referência.

## 13. Orientações para manutenção futura

- Toda mudança de mensagem na interface passa por `t("texto em português")`. Depois de editar, rode `python scripts/i18n_extract.py --missing` para ver o que falta traduzir; os testes de i18n falham se algum catálogo ficar incompleto.
- Escreva a regra nova em `core/` sem importar o Streamlit, e teste ali. A interface em `ui/` deve só chamar o núcleo.
- Para mudanças grandes, use o fluxo do OpenSpec já configurado em `openspec/`. Para as pequenas, uma spec curta em `SPEC/AAAA-MM-DD-nome.md` basta.
- O CI exige cobertura do diff de pelo menos 70% contra `009bb84` e duplicação abaixo de 5% (`.jscpd.json`). Se a referência da AP1 deixar de fazer sentido, troque o `--compare-branch` em `.github/workflows/ci.yml`.
- Prioridades que sugerimos, em ordem: persistência durável, servir mídia por URL em vez de base64, extrair as páginas restantes do `app.py`, revisar os blocos `except Exception` e decidir com calma quais funcionalidades valem a pena manter.

## 14. Consumo de tokens e custos documentados

Só há registro de consumo para as sessões do Claude Code (modelo `claude-opus-5-5`), gerado por `scripts/session_cost.py` a partir das transcrições locais. Os valores em dólar são estimativas pelo preço de tabela da API, não o valor cobrado.

| Data | Entrada | Saída | Escrita de cache 5 min | Escrita de cache 1 h | Leitura de cache | US$ estimado |
|---|---:|---:|---:|---:|---:|---:|
| 27/11/2026 | 226 | 88.086 | 0 | 318.575 | 14.520.065 | 7,22 |
| 28/11/2026 | 846 | 954.675 | 0 | 1.192.445 | 185.541.795 | 65,74 |
| 29/11/2026 | 96 | 101.577 | 0 | 398.042 | 17.040.639 | 8,62 |
| **Total** | 1.168 | 1.144.338 | 0 | 1.909.062 | 217.102.499 | 81,58 |

Fontes: `prompts/sessoes/2026-11-27.md`, `2026-11-28.md` e `2026-11-29.md`.

Não há registro de tokens nem de custo para o Codex (13 a 19/11), para o OpenCode com o modelo Big Pickle (29 e 30/11) nem para o Google Antigravity usado na AP1.

## Documentos relacionados

- [Relatório de revisão do código](relatorio_revisao_codigo.pdf)
- [Relatório final](relatorio_final.pdf)
- [Sugestão de descrição do pull request](PR_DESCRIPTION.md)
- [Planejamento de integração com plataformas](../planejamento/integracao-plataformas.md)
- Registros de sessão: [`prompts.md`](../../prompts.md) e [`prompts/sessoes/`](../../prompts/sessoes/)
- Issue de levantamento com os autores: https://github.com/lnicollas/dsai_ap1-Reprodutor-Media-Play/issues/1
