# Player web sem remontagem ao navegar e editar a fila

Data: 2026-11-27
Pedido: resolva (player remontado de forma intermitente após o histórico de reprodução)

## Problema
Desde 628c858 o componente de áudio roda dentro de `@st.fragment`. Cada evento do
componente (play, pausa, seek, troca de faixa) dispara um rerun do fragmento que, no
corpo do fragmento, chama `st.rerun()` de escopo do app. A instrumentação mostrou que
essa cadeia fragmento → rerun completo às vezes faz o Streamlit descartar e recriar o
iframe: o elemento `<audio>` é recriado e a reprodução é interrompida. O
`browser_check.py` falhava em cerca de 1 a cada 3 execuções; em 769c134 passava 8 de 8.

## Decisão
- O evento do componente passa a ser tratado no callback `on_change` do widget,
  antes do rerun, e não no corpo do fragmento.
- Eventos de transporte que alteram o estado do player chamam `st.rerun()` dentro do
  callback: o Streamlit converte o rerun do fragmento em um único rerun completo, sem
  interromper uma execução em andamento.
- Confirmações de escuta em segundo plano continuam restritas ao fragmento (não fecham
  editores em outras abas); só a aba Histórico recebe rerun completo para atualizar
  as métricas.
- Erros de gravação do histórico no callback são guardados na sessão e exibidos no
  fragmento.
- A deduplicação por `sequence`, a validação no servidor e o fluxo de
  acknowledgements continuam iguais.

## Fora de escopo
- Mudanças no JavaScript do componente ou nas regras de contagem do histórico.

## Critérios de aceite
- `browser_check.py` passa em execuções repetidas, inclusive "Returning to library
  remounted the player" e "Tocar depois" sem recarregar a mídia.
- `browser_flow.py` e os testes unitários continuam passando.
- Testes unitários cobrem o callback: transporte pede rerun completo, confirmação de
  histórico fora da aba Histórico não pede, sequência repetida é ignorada.
