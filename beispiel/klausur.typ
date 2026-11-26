// Studentenversion der Beispielklausur  ->  out/beispiel.pdf
// Entspricht exam.tex im LaTeX-Template.
//
// Bauen:
//   typst compile --features html --root . --font-path fonts \
//       beispiel/klausur.typ out/beispiel.pdf

#import "../src/thm-exam.typ": exam-document

// solution: false = Studentenversion   |   lang: "de" | "en" | "fr"
#show: exam-document.with(solution: false, lang: "de")

#include "inhalt.typ"
