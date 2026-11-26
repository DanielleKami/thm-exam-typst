// Musterlösung der Beispielklausur  ->  out/beispiel-loesung.pdf
// Gleicher Inhalt wie klausur.typ, nur der Schalter ist umgelegt (R059).

#import "../src/thm-exam.typ": exam-document

#show: exam-document.with(solution: true, lang: "de")

#include "inhalt.typ"
