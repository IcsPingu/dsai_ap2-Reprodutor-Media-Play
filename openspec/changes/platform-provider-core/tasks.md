# Tasks

## 1. Base compartilhada

- [x] 1.1 Criar `core/secret_key.py` com `KEY_ENV`, `MIN_KEY_LENGTH`, `key_material()`, `fernet()` e `key_fingerprint()`; refatorar `core/navidrome_config.py` para delegar sem alterar mensagens, formato de arquivo ou comportamento. Verificar com os testes existentes do Navidrome, testes de chave ausente/curta/trocada e uma varredura que confirme que a chave nunca é gravada em disco.
- [x] 1.2 Criar `core/providers/errors.py` com `ProviderError` e subclasses (`ConfigError`, `AuthError`, `ForbiddenError`, `NotFoundError`, `RateLimited`, `UnavailableError`, `ProtocolError`, `LimitError`, `UnsupportedCapability`, `ReauthRequired`), campos `code`, `message`, `retryable`, `http_status` e construtor que nunca inclui corpo bruto ou URL autenticada. Verificar com testes de mensagem, `repr`, status e retry para cada subclasse.
- [x] 1.3 Criar `core/providers/normalize.py` com limpeza de texto/HTML/controles, artistas, duração em ms, datas parciais, IDs remotos e URLs públicas de mídia. Verificar com testes de tabela e property tests de idempotência, limites e entradas malformadas.

## 2. Contratos e registry

- [ ] 2.1 Criar `core/providers/base.py` com `Capability`, `AuthMode`, `SupportLevel`, `AccessStatus`, `RemoteTrack`, `RemoteAlbum`, `RemoteArtist`, `RemotePlaylist`, `RemotePage` e `ProviderDescriptor`; validar invariantes no construtor e usar `frozen=True`. Verificar com testes de imutabilidade, campos opcionais, página vazia e descritor inválido.
- [ ] 2.2 Criar `ProviderAdapter` (ABC) com métodos de leitura e implementação padrão que consulta o descritor e lança `UnsupportedCapability` para capacidade ausente. Verificar com um adaptador falso que cobre todos os métodos declarados e recusa os não declarados sem tocar no transporte.
- [ ] 2.3 Criar `core/providers/registry.py` com os oito descritores, hosts de API/auth, taxas conservadoras, tamanhos de página, status de acesso e documentação. Verificar com testes de IDs únicos, hosts sem esquema/porta/caminho, invariantes de suporte x capacidade e ausência de playback protegido.
- [ ] 2.4 Criar `core/providers/pagination.py` com iterador de páginas por cursor/offset, dedupe por `(provider, remote_id)`, limites de páginas/itens e detecção de cursor repetido. Verificar com testes de término, página cheia sem total, cursor repetido, item duplicado e limite excedido.
- [ ] 2.5 Criar `core/providers/mapping.py` com `as_library_record(RemoteTrack)` usando ID `ext_<sha256(provider:remote_id)>`, `source_type="external"`, plataforma do descritor, duração em segundos e fallback de álbum/artista. Verificar com testes de determinismo, campos ausentes, URL inválida e ausência de escrita.

## 3. Credenciais e OAuth

- [ ] 3.1 Criar `core/providers/credentials.py` com `ProviderCredential`, `save_credential`, `load_credential`, `delete_credential`, `mark_reauth_required` e listagem pública; gravar `providers/credentials/<provider>.json` com nonce, fingerprint e ciphertext, usando escrita atômica e `scoped_path`. Verificar com testes de round-trip, isolamento entre contas/provedores, chave ausente/trocada, `repr` redigido, escrita atômica e ausência de tokens no arquivo.
- [ ] 3.2 Criar `core/providers/oauth.py` com `PkcePair`, `create_pkce()`, `authorization_url()`, `save_state()`, `consume_state()`, `exchange_code()`, `refresh_token()` e `revoke_token()`, com endpoints allowlisted, `redirect_uri` vindo de `MEDIA_PLAY_PROVIDER_REDIRECT_URI`, state com hash/TTL e transporte injetado. Verificar com testes de S256, state de uso único/expirado/outra conta, redirect adulterado, escopos normalizados e URL de autorização sem segredo.
- [ ] 3.3 Implementar troca/refresh/revoke com parsing tolerante de token response, rotação de refresh, margem de expiração de 60 s e marcação `reauth_required` em falha. Verificar com testes de rotação, refresh sem novo token, resposta inválida, 401, timeout e ausência de retry em POST.
- [ ] 3.4 Integrar credenciais ao fluxo OAuth: após exchange/refresh válido, salvar atomicamente; ao desconectar, apagar localmente mesmo se revoke falhar. Verificar com testes de falha de revogação, credencial preservada em falha de refresh e remoção completa na desconexão.

## 4. Transporte e resiliência

- [ ] 4.1 Criar `core/providers/transport.py` com `HttpRequest`, `HttpResponse`, `HttpTransport` e validação de HTTPS/porta/host/allowlist/DNS público; usar `urllib` com SSL padrão e `opener`/`resolver`/`clock`/`sleep`/`random` injetáveis. Verificar com testes de host não permitido, IP privado, userinfo, fragmento, HTTP, timeout e resposta válida.
- [ ] 4.2 Implementar redirects manuais (máximo 3), headers permitidos, limite de corpo/resposta, leitura em chunks e fechamento garantido. Verificar com testes de redirect seguro, redirect para host externo, cadeia longa, corpo gigante e conexão interrompida.
- [ ] 4.3 Implementar retry somente para GET em rede/timeout/429/5xx, backoff exponencial com jitter, `Retry-After` em segundos/data limitado a 60 s e contador de tentativas. Verificar com relógio falso: sucesso após falha, esgotamento, 429, 500, 400 sem retry e POST sem retry.
- [ ] 4.4 Criar `core/providers/ratelimit.py` com token bucket, `acquire()` com espera máxima de 2 s e `RateLimited.retry_after`, e orçamento diário SQLite atômico opcional. Verificar com testes de rajada, reposição, concorrência, espera máxima, orçamento esgotado e virada do dia.
- [ ] 4.5 Criar `core/providers/cache.py` com SQLite por conta, chave SHA-256, ETag/Last-Modified, TTL, `no-store`, 304, limite por entrada (1 MB), total (50 MB) e eviction LRU. Verificar com testes de hit/miss, revalidação, isolamento entre contas, no-store, entrada grande, eviction e corrupção do banco.
- [ ] 4.6 Adicionar ao transporte o uso opcional de cache/rate limit sem acoplamento: o adaptador fornece `provider`, `account` e política; o transporte devolve `HttpResponse` e metadados de cache. Verificar com testes de composição e de falha do cache sem derrubar a requisição.

## 5. Contrato, segurança e fechamento

- [ ] 5.1 Criar `tests/providers/contract.py` com `assert_provider_contract(adapter)` e um adaptador falso de referência que cobre busca, página, dedupe, capacidade ausente, normalização e erros. Verificar que o adaptador falso passa e que adaptadores deliberadamente quebrados falham com mensagens claras.
- [ ] 5.2 Criar fixtures sanitizadas em `tests/providers/fixtures/` para os oito descritores e respostas representativas, sem Authorization, cookies, tokens, IDs privados ou query strings assinadas. Verificar com um teste que varre as fixtures e recusa padrões de segredo.
- [ ] 5.3 Adicionar testes de segurança: tokens fora de `repr`/`str`/logs, state de uso único, cache sem cruzar contas, redirect bloqueado, backup sem `providers/`, chave trocada sem sobrescrita e nenhuma chamada de rede real na suíte. Verificar com execução isolada e inspeção de arquivos temporários.
- [ ] 5.4 Documentar no `README.md` a arquitetura do núcleo, a configuração de `MEDIA_PLAY_CREDENTIAL_KEY`/`MEDIA_PLAY_PROVIDER_REDIRECT_URI`, os limites e o fato de que nenhum provedor real está conectado nesta fase. Verificar que o texto não promete playback ou escrita remota.
- [ ] 5.5 Executar `python -m unittest discover -s tests`, `python -m compileall app.py core ui api tests`, `python scripts/i18n_extract.py` (ou comando equivalente do projeto), `git diff --check`, varredura de segredos e `npx --yes @fission-ai/openspec validate platform-provider-core --strict`. Verificar que a suíte passa sem rede e que nenhum dado real foi alterado.

## Workflow follow-up

- Revisar o diff e a cobertura do contrato antes de solicitar arquivamento.
- Arquivar somente após todas as tarefas verificadas e o change validado.
- Commitar localmente; push somente sob pedido explícito.
