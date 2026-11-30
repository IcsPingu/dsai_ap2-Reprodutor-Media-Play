# Conexão Navidrome por conta

Data: 2026-11-30

## Escopo
- Uma conexão por conta em `navidrome/connection.json`, dentro do namespace da conta.
  Nenhum arquivo local é alterado ao salvar, atualizar ou remover a conexão.
- `MEDIA_PLAY_CREDENTIAL_KEY` é obrigatória. A chave Fernet é derivada de
  `sha256(chave)`; o registro guarda apenas domínio, usuário, nonce, fingerprint e
  ciphertext. Sem chave, a gravação é recusada; com chave trocada, a leitura falha
  sem sobrescrever o registro antigo.
- A UI fica em **⚙️ Configurações → Segurança → 🔌 Navidrome**. Testar usa `ping`
  antes de qualquer gravação; salvar exige **Salvar nesta conta** e a confirmação
  **Sim, exigir chave de credenciais**. A senha nunca entra em `session_state`,
  widget com chave, log ou mensagem de erro.
- O cliente Subsonic usa apenas HTTPS público: host resolvido com `getaddrinfo` e
  todos os IPs globais, redirects manuais revalidados (máximo três), parâmetros
  `u/t/s/v/c/f` com salt aleatório, timeout de 10 s, JSON até 2 MB, áudio até
  30 MB e cabeçalhos filtrados na resposta.
- Erros são categorizados e traduzidos, sem URL completa, senha, token ou salt.
  Backups comuns não incluem `navidrome/`; excluir a conta remove a conexão.

## Aceite
- Testes de conexão cobrem isolamento entre contas, chave ausente/trocada,
  atualização sem perda de nonce, remoção, URL inválida e segredo nunca em texto puro.
- Testes de cliente cobrem SSRF (IP literal e DNS privado), porta não padrão,
  redirects para outro host/limite, payload inválido, limite de tamanho,
  autenticação recusada, range e filtragem de cabeçalhos.
- AppTest cobre teste sem gravação, duas confirmações obrigatórias, gravação
  cifrada, remoção e erro de autenticação sem vazar segredo.
- 35 chaves novas semeadas nos 41 catálogos; `test_i18n.py` e extração sem faltas.
