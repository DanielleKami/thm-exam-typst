// Englische Studentenversion  ->  out/beispiel-en.pdf
// Zeigt R070.4: Template-Texte (Titel, Kopf-/Fußzeile, Hinweise, Punktetabelle)
// schalten über lang: um; die Aufgabentexte selbst bleiben unverändert.

#import "../src/thm-exam.typ": exam-document

#show: exam-document.with(solution: false, lang: "en")

#include "inhalt.typ"
