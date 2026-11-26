// R070.1 – Hilfsfunktionen für semantischen HTML-Export (target: html)

#import "config.typ": solution-color, thm-red

#let is-html-target() = target() == "html"

#let html-elem(tag, attrs: (:), body) = html.elem(tag, attrs: attrs, body)

#let html-span(class, body) = html-elem("span", body, attrs: (class: class))

// Generischer Element-Wrapper mit optionaler CSS-Klasse (R070.1/R070.3).
//   #exam-html("h2", [Titel])                     -> <h2>Titel</h2>
//   #exam-html("div", [ … ], class: "exam-part")  -> <div class="exam-part"> … </div>
#let exam-html(tag, body, class: none, attrs: (:)) = {
  let merged = attrs
  if class != none and class != "" {
    merged.insert("class", class)
  }
  html.elem(tag, attrs: merged, body)
}

// Eingebettetes Stylesheet (self-contained HTML). Typst erzeugt Zeichensatz +
// Viewport automatisch im <head>; das CSS lesen wir aus der Quelle und betten es
// als <style> ein, damit die HTML-Datei ohne Zusatzdateien korrekt aussieht.
// css-path ist wurzel-absolut → braucht `--root .` beim HTML-Build.
#let exam-html-styles(css-path: "/assets/exam-html.css") = html.elem(
  "style",
  read(css-path),
)

// ── Multiple-Choice (R022–R026) ─────────────────────────────────────────────

// Inhalt/Status einer Antwortoption (Option = Inhalt ODER #correct[…]).
// Einzige Definition im Projekt – aufgabentypen.typ importiert sie von hier.
#let opt-body(o) = if type(o) == dictionary { o.body } else { o }

#let opt-correct(o) = type(o) == dictionary and o.at("exam-correct", default: false)

#let html-choice-marker-symbol(multi, is-correct, sol) = {
  if sol and is-correct {
    if multi { "✓" } else { "●" }
  } else {
    "○"
  }
}

#let html-choice-item(opt, multi, sol) = {
  let is-correct = opt-correct(opt)
  let b = opt-body(opt)
  let cls = "exam-choice"
  if sol and is-correct {
    cls = cls + " exam-choice-correct"
  }
  html-elem("li", [
    #html-span("exam-choice-marker", html-choice-marker-symbol(multi, is-correct, sol))
    #html-span(
      "exam-choice-text",
      if sol and is-correct { text(fill: solution-color)[#b] } else { b },
    )
  ], attrs: (class: cls))
}

#let html-choices-list(items, multi, horizontal, sol) = {
  let ul-class = "exam-choices"
  if multi {
    ul-class = ul-class + " exam-choices-multi"
  }
  html-elem(
    "ul",
    items.map(o => html-choice-item(o, multi, sol)).join(),
    attrs: (
      class: ul-class,
      "data-layout": if horizontal { "horizontal" } else { "vertical" },
    ),
  )
}
