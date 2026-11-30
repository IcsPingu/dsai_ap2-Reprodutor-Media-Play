# Spec Delta

## Purpose

Reproduzir músicas autorizadas da biblioteca Navidrome por um caminho controlado
pela conta autenticada, sem expor senhas ou URLs autenticadas ao navegador.

## ADDED Requirements

### Requirement: Reprodução autenticada
O sistema SHALL reproduzir uma faixa remota apenas para o dono da conexão,
mantendo credenciais e endereço autenticado fora da resposta ao navegador.

#### Scenario: Faixa remota no player
- **WHEN** o dono inicia a reprodução de uma faixa acessível
- **THEN** o áudio é entregue em fluxo sem incluir senha ou token na URL pública

#### Scenario: Outra conta
- **WHEN** uma conta pede a faixa de outra pelo ID ou URL
- **THEN** a resposta é negada sem revelar metadados, endereço ou áudio

### Requirement: Faixas grandes e seeking
O sistema SHALL limitar conexões, duração e tamanho de resposta e suportar
requisições de intervalo aceitas pelo servidor de origem.

#### Scenario: Buscar ponto no áudio
- **WHEN** o player pede um intervalo de bytes válido
- **THEN** a resposta mantém status e cabeçalhos necessários ao seek sem
  incluir cabeçalhos privados do servidor

### Requirement: Falhas sem vazamento
O sistema SHALL rejeitar redirecionamentos inseguros e respostas não áudio,
encerrar fluxos com erro e omitir segredos dos logs.

#### Scenario: Servidor indisponível durante streaming
- **WHEN** o servidor interrompe a transferência
- **THEN** o player exibe falha recuperável sem alterar o arquivo de origem
