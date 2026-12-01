# Evolução da AP2: reprodução no navegador, contas, testes e integrações

Sugestão de descrição para o pull request de `IcsPingu/dsai_ap2-Reprodutor-Media-Play` (branch `main`) para `lnicollas/dsai_ap1-Reprodutor-Media-Play` (branch `main`). Os links abaixo apontam para a branch `main` do fork. Antes de abrir o PR, confira se a branch de origem ainda está no commit `6a24560` mais as alterações de documentação da entrega; se houver commits novos, atualize os números das seções de testes e de rollback.

---

## Contexto

Este PR devolve aos autores, Adan Alexey e Luiz Nicollas, o Reprodutor Media Play evoluído na AP2 por David Tavares e João Gonçalves, entre 13/11 e 30/11/2026, com apoio dos agentes Codex, Claude Code e OpenCode.

O ponto de partida foi a [Issue #1](https://github.com/lnicollas/dsai_ap1-Reprodutor-Media-Play/issues/1), em que os autores apontaram três prioridades: suporte a outros formatos além do MP3, uso como aplicação web e dificuldade de identificar artistas e álbuns pelos metadados. A primeira fase da AP2 atacou essas três prioridades; a segunda ampliou o produto com novas funcionalidades e integrações.

## Resumo das mudanças

- O áudio passa a tocar no navegador, por um componente próprio em `ui/browser_player/`. O Pygame continua no código para o uso local, mas não é usado no modo web.
- Cada pessoa cria uma conta (SQLite, senha com PBKDF2) e tem biblioteca, playlists e histórico separados.
- A biblioteca aceita MP3, WAV e FLAC.
- 425 testes automatizados e CI no GitHub Actions.
- 164 commits; o código de produção passa de 1.262 para 12.514 linhas (`cloc`, sem brancos e comentários).

## Funcionalidades entregues

- **Biblioteca**: contas, favoritos, estrelas, filtros, busca avançada, navegação por artista, álbum e gênero, duplicatas, organização de arquivos pelas tags, edição de tags no arquivo e em lote.
- **Reprodução**: fila editável, equalizador, normalização, letras sincronizadas com sincronizador e karaokê, visualizador, marcadores, loop A-B, velocidade e timer para dormir.
- **Playlists**: manuais e inteligentes; importação e exportação em M3U, PLS e JSON; transferência revisada.
- **Uso pessoal**: histórico, estatísticas, retrospectiva, recomendações, conquistas, metas e registro de atividades.
- **Conteúdo extra**: podcasts por RSS e rádios online.
- **Conta**: preferências, troca de senha, exclusão e backup em zip.
- **Interface**: 43 idiomas, 5 temas, ajuste de texto e central de ajuda.
- **Integrações**: links de 8 plataformas (sem streaming), correspondência entre origens, sugestões do MusicBrainz e servidores Navidrome.

Cada funcionalidade tem especificação em `SPEC/` ou `openspec/`.

## Alterações arquiteturais

- `core/` passou de 3 para 57 módulos sem dependência do Streamlit.
- `ui/` concentra as telas; `app.py` faz login, navegação e roteamento (as páginas de biblioteca e playlists ainda estão nele).
- `core/user_storage.py` isola os dados por conta em `MEDIA_PLAY_DATA/users/<hash>/`, com JSON gravado de forma atômica.
- `api/` é uma API FastAPI opcional; é necessária apenas para tocar faixas do Navidrome pelo gateway.
- `locales/` traz um catálogo de tradução por idioma.

Dependências novas, todas no `requirements.txt`: `cryptography` e `tzdata` para o app, `fastapi` e `uvicorn` para a API opcional e as ferramentas de teste. O `streamlit` passou a exigir `>=1.50.0,<2`. Nenhuma dependência foi removida.

## Testes e validações

Executado em 30/11/2026, sobre `6a24560`:

- [x] `python -m unittest discover -s tests`: 425 testes aprovados, 1 ignorado
- [x] Cobertura total de 90%; cobertura do diff contra `009bb84` de 91% (o CI exige 70%)
- [x] Duplicação de 0,6% com `jscpd` (o CI exige até 5%)
- [x] `tests/browser_check.py`, `tests/browser_flow.py` e `tests/browser_pages.py` aprovados no Chromium
- [x] GitHub Actions verde: testes em Ubuntu e Windows, navegador, cobertura, duplicação e `gitleaks`
- [ ] Publicação no Streamlit Community Cloud: não há registro de deploy desta versão

## Impactos de compatibilidade

- `storage/library.json`, `storage/playlists.json`, `storage/media/` e `storage/covers/` não são alterados.
- O app web exige login, e a biblioteca antiga não aparece dentro das contas; os arquivos podem ser importados de novo.
- Faixas antigas sem origem são tratadas como locais, e os IDs de faixas e playlists não mudam.
- O deploy da AP1 continua funcionando com o código antigo; para publicar esta versão é preciso Python 3.13 e as novas dependências.
- No Community Cloud, contas e uploads são temporários.

## Rollback

O repositório não tem tags. Pontos seguros:

| Commit | Estado |
|---|---|
| `009bb84` | Versão final da AP1 |
| `628c858` | Fim da primeira fase da AP2 (formatos, contas, player web, playlists inteligentes, fila e histórico) |
| `f408217` | Antes dos commits de 30/11 (transferências, tarefas, MusicBrainz e Navidrome) |
| `6a24560` | Estado deste PR, antes da documentação de entrega |

Antes de voltar, copie a pasta de dados (`MEDIA_PLAY_DATA`, por padrão `storage/private`) e anote a `MEDIA_PLAY_CREDENTIAL_KEY`. Para desfazer o merge sem reescrever o histórico, use `git revert -m 1 <commit do merge>`. O procedimento completo está em [`docs/entrega/HANDOVER.md`](https://github.com/IcsPingu/dsai_ap2-Reprodutor-Media-Play/blob/main/docs/entrega/HANDOVER.md), seção 12.

## Consumo de tokens

Há registro apenas das sessões do Claude Code (modelo `claude-opus-5-5`) em 27, 28 e 29/11: 1.168 tokens de entrada, 1.144.338 de saída, 1.909.062 de escrita de cache e 217.102.499 de leitura de cache, com custo estimado de US$ 81,58 pelo preço de tabela da API. Não há registro para o Codex, o OpenCode nem o Antigravity da AP1. Detalhes em `prompts/sessoes/` e na seção 14 das notas de passagem.

## Limitações conhecidas

- Dados temporários no Streamlit Community Cloud.
- Áudio da fila enviado ao navegador em base64; filas longas pesam.
- Um único processo: os locks de escrita não valem entre instâncias.
- Plataformas de streaming só como links; reprodução remota apenas com Navidrome.
- AAC não é aceito na biblioteca local.
- Traduções geradas com agentes, sem revisão humana.

## Documentação da entrega

- [Relatório de revisão do código](https://github.com/IcsPingu/dsai_ap2-Reprodutor-Media-Play/blob/main/docs/entrega/relatorio_revisao_codigo.pdf)
- [Relatório final](https://github.com/IcsPingu/dsai_ap2-Reprodutor-Media-Play/blob/main/docs/entrega/relatorio_final.pdf)
- [Notas de passagem](https://github.com/IcsPingu/dsai_ap2-Reprodutor-Media-Play/blob/main/docs/entrega/HANDOVER.md) ([PDF](https://github.com/IcsPingu/dsai_ap2-Reprodutor-Media-Play/blob/main/docs/entrega/notas_de_passagem.pdf))
- [README](https://github.com/IcsPingu/dsai_ap2-Reprodutor-Media-Play/blob/main/README.md)
- Fontes Typst dos PDFs: [`docs/entrega/fontes/`](https://github.com/IcsPingu/dsai_ap2-Reprodutor-Media-Play/tree/main/docs/entrega/fontes)
