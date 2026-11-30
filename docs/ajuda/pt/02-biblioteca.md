# Biblioteca

## Exibições
No topo da Biblioteca, escolha **Lista**, **Artistas**, **Álbuns** ou **Gêneros**.
As três últimas mostram uma grade de capas; clique num grupo para ver as faixas, tocar
tudo ou adicionar tudo à fila. A página de um artista lista os álbuns dele; a de um gênero
lista os artistas.

## Filtros e ordenação
Na Lista há filtros de origem, plataforma, formato, artista, álbum, favoritas, metadados
incompletos e **nota mínima**, além da ordenação por título, artista, álbum, duração,
formato ou nota.

## Busca avançada
A caixa de busca entende campos:

| Exemplo | Significado |
|---|---|
| `artist:"pink floyd"` | artista contém a frase |
| `title:=intro` | título exatamente igual |
| `year:1990..1999` | ano no intervalo |
| `dur:<3:30` | menos de 3 min 30 s |
| `plays:>=5` | ouvida 5 vezes ou mais |
| `rating:>=4` | 4 estrelas ou mais |
| `fav:sim` / `lyrics:sim` | favorita / com letra |
| `source:link` / `source:radio` | só links ou rádios |
| `-genre:rock` | exclui rock |
| `a OR b` | uma coisa ou outra |

Erros de sintaxe mostram a posição do problema.

## Notas e favoritas
Cada faixa tem estrelas de 1 a 5 e o botão **Favoritar**. As notas servem para filtrar,
ordenar, buscar e criar playlists inteligentes.

## Editar tags
**✏️ Editar** grava título, artista, álbum, artista do álbum, ano, gênero, número da faixa
e capa no próprio arquivo. O app relê o arquivo para conferir e, se algo falhar, restaura o
original. **🏷️ Editar tags em lote** altera várias faixas de uma vez (campos vazios não
mudam) e também aplica uma nota a todas.

## Links e rádios
Em **📁 Importar Áudios** você pode guardar links de serviços (Spotify, YouTube, Deezer…)
e rádios online. Links abrem no serviço; rádios tocam num player separado.

## Enriquecer com MusicBrainz
Em **Enriquecer metadados (MusicBrainz)**, selecione uma faixa e autorize a consulta.
São enviados apenas título, artista e identificadores; nunca áudio, caminhos locais,
senhas ou tokens. A busca é opcional e usa no máximo três tentativas, limite de uma
requisição por segundo e cache de 24 horas por conta.

Escolha a gravação e o lançamento: álbum, ano e capa seguem o lançamento escolhido.
A capa só é buscada quando você marca **Incluir capa do lançamento**. Cada campo
mostra o valor atual e o proposto; marque somente os que deseja aplicar. O app grava
o arquivo local de forma verificada e registra uma revisão. Em links externos, apenas
os metadados da biblioteca mudam.

**Revisões de metadados** permite desfazer uma revisão aplicada. Se o arquivo ou os
metadados mudaram depois, o desfazer é recusado para não apagar a edição mais recente.
Revisões e cache são privadas da conta, limitadas e removíveis; excluir uma revisão
encerra o desfazer, mas não altera a biblioteca atual. Falhas de rede aparecem na tela
sem modificar a biblioteca.
