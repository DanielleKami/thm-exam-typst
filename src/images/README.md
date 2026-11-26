# `src/images/` — Bilder für Aufgaben

Hier liegen die Bilddateien, die `grafiken.typ` einbindet. Unterstützt werden
PNG, JPG, PDF und SVG (R036). Der Pfad wird ohne `images/`-Präfix angegeben,
`exam-image-path()` ergänzt ihn (R037).

```typst
#import "../src/grafiken.typ": exam-image, exam-image-line, exam-images-row

#exam-image("demo-wireframe.svg", width: 70%)
#exam-image("demo-ablauf.svg", width: 100%, caption: [Abb. 1: Ablauf])
#exam-image-line(([*A*:], "demo-marker.svg", 6mm), ([*B*:], "demo-marker.svg", 10mm))
```

## Was hier im Repository liegt

Nur die `demo-*.svg` der Beispielklausur. Sie sind für dieses Projekt
gezeichnet worden und stehen unter derselben MIT-Lizenz wie der übrige Code.

**Bilder aus echten Klausuren gehören nicht hierher ins Repository.** Lege sie
lokal in diesem Ordner ab — `.gitignore` schließt alles außer `demo-*` aus,
damit Vorlesungsgrafiken, Screenshots und andere fremde Inhalte nicht
versehentlich veröffentlicht werden.
