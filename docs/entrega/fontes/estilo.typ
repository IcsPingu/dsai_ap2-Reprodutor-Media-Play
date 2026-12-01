// Identidade visual comum aos documentos de entrega da AP2.
// A4, Liberation Serif 12 pt, margens 3/3/2/2 cm, espaçamento 1,5, tudo em preto.

#let autores = ("David Tavares", "João Gonçalves")

#let documento(titulo: "", subtitulo: "", data: "Novembro de 2026", sumario: true, corpo) = {
  set document(title: titulo, author: autores)
  set text(font: "Liberation Serif", size: 12pt, lang: "pt", region: "br", fill: black, hyphenate: true)
  set par(justify: true, leading: 1.0em, spacing: 1.0em, first-line-indent: (amount: 1.25cm, all: true))
  set list(indent: 1.25cm, body-indent: 0.5em, spacing: 1.0em)
  set enum(indent: 1.25cm, body-indent: 0.5em, spacing: 1.0em)
  show link: set text(fill: black)
  show raw: set text(font: "Liberation Mono", size: 10pt, fill: black)
  show raw.where(block: true): it => block(width: 100%, inset: (left: 1.25cm, y: 0.4em), breakable: false, {
    set par(justify: false, leading: 0.55em, first-line-indent: 0pt)
    set text(size: 9.5pt)
    it
  })

  set heading(numbering: "1.1")
  show heading: set text(size: 12pt, fill: black)
  show heading.where(level: 1): it => block(above: 2.2em, below: 1.2em, sticky: true, {
    set par(first-line-indent: 0pt, justify: false)
    text(weight: "bold", upper(it))
  })
  show heading.where(level: 2): it => block(above: 1.8em, below: 1.0em, sticky: true, {
    set par(first-line-indent: 0pt, justify: false)
    text(weight: "bold", it)
  })
  show heading.where(level: 3): it => block(above: 1.5em, below: 0.9em, sticky: true, {
    set par(first-line-indent: 0pt, justify: false)
    text(weight: "regular", style: "italic", it)
  })

  set table(stroke: none, inset: (x: 5pt, y: 4.5pt))
  show table: set par(justify: false, leading: 0.55em, first-line-indent: 0pt, spacing: 0.55em)
  show table: set text(size: 10.5pt)
  show table: it => { show raw: set text(size: 9pt); it }
  show figure.where(kind: table): set figure.caption(position: top)
  show figure: set block(breakable: false)
  set figure.caption(separator: [. ])
  show figure.caption: it => {
    set par(first-line-indent: 0pt, justify: false, leading: 0.55em)
    set text(size: 10.5pt)
    it
  }
  show footnote.entry: it => {
    set par(first-line-indent: 0pt, justify: false, leading: 0.5em)
    set text(size: 10pt)
    it
  }

  // Capa sóbria, sem número de página.
  set page(paper: "a4", margin: (top: 3cm, left: 3cm, bottom: 2cm, right: 2cm), numbering: none)
  {
    set par(first-line-indent: 0pt, justify: false)
    align(center, {
      text(size: 12pt, upper(autores.join("\n")))
      v(1fr)
      text(size: 14pt, weight: "bold", upper(titulo))
      v(1.2em)
      if subtitulo != "" { text(size: 12pt, subtitulo) }
      v(1fr)
      text(size: 12pt)[Projeto original de Adan Alexey e Luiz Nicollas]
      v(0.6em)
      text(size: 12pt)[Avaliação Parcial 2 (AP2)]
      v(4cm)
      text(size: 12pt, data)
    })
  }
  pagebreak()

  // A contagem inclui a capa; o número aparece a partir da segunda folha, no canto superior direito.
  set page(
    numbering: "1",
    header: context align(right, text(size: 10pt, counter(page).display())),
    header-ascent: 40%,
    footer: [],
  )
  if sumario {
    {
      set par(first-line-indent: 0pt)
      show outline.entry.where(level: 1): set text(weight: "bold")
      outline(title: [SUMÁRIO], indent: 1.25cm, depth: 2)
    }
    pagebreak()
  }
  corpo
}

// Nota de evidência: aponta o commit, arquivo ou comando que sustenta uma afirmação.
#let ev(texto) = footnote(texto)

// Fonte de tabela no padrão ABNT, logo abaixo da tabela.
#let fonte(texto) = {
  set par(first-line-indent: 0pt, justify: false, leading: 0.55em)
  set text(size: 10pt)
  v(-0.4em)
  [Fonte: #texto]
}

// Tabela com filetes horizontais apenas (topo, cabeçalho e base).
#let tabela(colunas, alinhamento, cabecalho, ..linhas) = table(
  columns: colunas,
  align: alinhamento,
  table.hline(stroke: 0.8pt),
  table.header(..cabecalho.map(c => text(weight: "bold", c))),
  table.hline(stroke: 0.5pt),
  ..linhas,
  table.hline(stroke: 0.8pt),
)
