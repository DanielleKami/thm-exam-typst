// Kategorie E – Grafiken & Zeichnungen (R036–R040)
// Bilddateien liegen in src/images/ (PNG, JPG, PDF, SVG).

#import "html-export.typ": is-html-target, exam-html

#let exam-images-dir = "images"

#let exam-image-path(name) = exam-images-dir + "/" + name

// Externes Bild einbinden (R036–R038).
//   #exam-image("mental-models.pdf")
//   #exam-image("angry-bird.jpg", width: 80%)
//   #exam-image("hinox.png", height: 8mm)
//   #exam-image("motorik.pdf", width: 100%)
//   #exam-image("swipe-delete.png", width: 40%, caption: [Abb. 1])
#let exam-image(
  name,
  width: none,
  height: none,
  centered: true,
  caption: none,
) = context {
  let path = exam-image-path(name)
  let img = if width != none {
    image(path, width: width)
  } else if height != none {
    image(path, height: height)
  } else {
    image(path)
  }

  if is-html-target() {
    // R036–R039: <figure>/<img> statt Layout-Wrapper (align würde im HTML entfallen)
    if caption != none {
      exam-html(
        "figure",
        { img; exam-html("figcaption", caption) },
        class: "exam-figure",
      )
    } else {
      exam-html("figure", img, class: "exam-figure")
    }
  } else {
    let body = if centered {
      align(center + horizon, img)
    } else {
      img
    }

    if caption != none {
      block(above: 0.5em, below: 0.6em)[
        #body
        #align(center + horizon)[#text(size: 9.5pt)[#caption]]
      ]
    } else {
      body
    }
  }
}

// Label + Bild in einer Zeile, mehrere nebeneinander (wie Q04: A/B/C mit ∅-Größe).
// Jedes Element: (Label-Inhalt, Dateiname, Höhe oder Breite)
//   #exam-image-line(
//     ([*A* ($diameter = 4 "mm"$):], "hinox.png", 4mm),
//     ([*B* ($diameter = 8 "mm"$):], "hinox.png", 8mm),
//     ([*C* ($diameter = 12 "mm"$):], "hinox.png", 12mm),
//     gap: 3cm,
//   )
#let exam-image-line(..items, gap: 3cm, centered: true, by-height: true) = context {
  if is-html-target() {
    // R040: Label + Bild je Element nebeneinander (Flexbox via CSS)
    exam-html(
      "div",
      {
        for item in items.pos() {
          let img = if by-height {
            image(exam-image-path(item.at(1)), height: item.at(2))
          } else {
            image(exam-image-path(item.at(1)), width: item.at(2))
          }
          exam-html(
            "span",
            {
              exam-html("span", item.at(0), class: "exam-image-label")
              img
            },
            class: "exam-image-cell",
          )
        }
      },
      class: "exam-image-row",
    )
  } else {
    // Jede Zelle (Label + Bild) ist selbst ein grid() und damit block-level -
    // mehrere grids mit h(gap) aneinanderzuhaengen bricht trotzdem vor jedem
    // Block um (siehe Q04: A/B/C standen untereinander statt nebeneinander).
    // Fix: alle Zellen als Spalten EINER aeusseren grid(), analog zu
    // exam-images-row() weiter unten, die aus demselben Grund schon so gebaut ist.
    let cells = items.pos().map(item => {
      let label = item.at(0)
      let name = item.at(1)
      let size = item.at(2)
      let img = if by-height {
        image(exam-image-path(name), height: size)
      } else {
        image(exam-image-path(name), width: size)
      }
      grid(
        columns: (auto, auto),
        column-gutter: 0.25em,
        align: (left + horizon, left + horizon),
        label, img,
      )
    })
    // (auto,) * n statt der Ganzzahl n: eine Zahl als columns: erzwingt gleich
    // breite 1fr-Spalten - dadurch brachen die laengeren Labels (B, C) intern
    // um. Aber auch (auto,)*n reichte nicht: Typst kann die natuerliche Breite
    // eines VERSCHACHTELTEN grid() (Zelle = grid() aus Label + Bild) beim
    // auto-Sizing der aeusseren grid() nicht zuverlaessig ermitteln, dadurch
    // wrappte das Label innerhalb seiner Zelle trotzdem. Fix: jede Zelle mit
    // measure() explizit vermessen und der aeusseren grid() die exakten
    // Breiten geben - kein Raten mehr, garantiert kein Umbruch.
    let widths = cells.map(c => measure(c).width)
    let row = grid(
      columns: widths,
      column-gutter: gap,
      align: (center + horizon,),
      ..cells,
    )
    if centered {
      align(center + horizon, row)
    } else {
      row
    }
  }
}

// R041: Bausteine für UI-Mockups/Layouts direkt in Typst (Karten, Leisten).
// Kein Bildersatz – für einfache Wireframes/Screens in der Aufgabenstellung,
// wenn kein fertiges Bild vorliegt.
//   #mock-card(width: 4cm, height: 2.5cm)[Login]
//   #mock-bar(height: 1cm, fill: luma(230))[Titelleiste]
#let mock-card(body, width: auto, height: auto, fill: white) = box(
  width: width,
  height: height,
  stroke: 0.6pt,
  radius: 2pt,
  fill: fill,
  inset: 6pt,
)[#body]

#let mock-bar(body, width: 100%, height: 1cm, fill: luma(230)) = block(
  width: width,
  height: height,
  fill: fill,
  stroke: 0.6pt,
  inset: (x: 8pt, y: 4pt),
)[#align(horizon)[#body]]

// Mehrere gleiche Bilder nebeneinander (R040) – alle in einer Größe.
//   #exam-images-row("hinox.png", "hinox.png", "hinox.png", height: 12mm)
#let exam-images-row(
  ..names,
  width: none,
  height: none,
  gap: 0.8em,
  caption: none,
) = context {
  let files = names.pos()
  let imgs = files.map(name => {
    if width != none {
      image(exam-image-path(name), width: width)
    } else if height != none {
      image(exam-image-path(name), height: height)
    } else {
      image(exam-image-path(name))
    }
  })

  if is-html-target() {
    let row = exam-html(
      "div",
      { for img in imgs { exam-html("span", img, class: "exam-image-cell") } },
      class: "exam-image-row",
    )
    if caption != none {
      exam-html("figure", { row; exam-html("figcaption", caption) }, class: "exam-figure")
    } else {
      row
    }
  } else {
    let body = grid(
      columns: imgs.len(),
      column-gutter: gap,
      align: (center + horizon,),
      ..imgs,
    )
    if caption != none {
      block(above: 0.5em, below: 0.6em)[
        #body
        #align(center + horizon)[#text(size: 9.5pt)[#caption]]
      ]
    } else {
      body
    }
  }
}
