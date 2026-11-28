# Importar bibliotecas do iTunes/Música e Rhythmbox

Data: 2026-11-28

## Escopo
- Importar `Library.xml` do iTunes/Apple Música (plist) e `rhythmdb.xml` do Rhythmbox.
- Lê, sem abrir arquivos: título, artista, álbum, gênero, ano, nota (0–100 → 0–5),
  número de reproduções, última reprodução, favoritos e playlists.
- Correspondência com a biblioteca atual pela mesma regra do importador de playlists
  (caminho com mapeamento, nome do arquivo, título + artista).
- Aplica nota e favoritos às faixas encontradas, cria as playlists e (opcional) adiciona as
  reproduções como histórico importado (`source: "import"`), sem duplicar ao importar de novo.
- Limites: 20 MB, 50.000 faixas; XML com DOCTYPE externo/entidades é recusado.

## Critérios de aceite
- Testes dos dois formatos, mapeamento, idempotência e limites; AppTest da guia.
