// Französische Studentenversion  ->  out/beispiel-fr.pdf
// Zeigt R070.4: Template-Texte (Deckblatt, Kopf-/Fußzeile, Hinweise,
// Punktetabelle) kommen aus src/i18n.toml und schalten über lang: um.
// Die Aufgabentexte selbst übersetzt ein separater Schritt (siehe README).

#import "../src/thm-exam.typ": exam-document

#show: exam-document.with(solution: false, lang: "fr")

#include "inhalt.typ"
