# Semantische Offline-Übersetzung

## Ziel

Die Klausurtexte werden direkt von Deutsch nach Englisch oder Französisch
übersetzt. Während der Übersetzung verlassen weder Aufgaben noch Lösungen den
Rechner. Es gibt keinen Cloud-Dienst und keinen automatischen Cloud-Fallback.

Standard sind die direkten Modelle **OPUS-MT DE->EN und DE->FR**, ausgeführt mit
**CTranslate2 INT8**. Sie sind auf Satzübersetzung spezialisiert, deutlich kleiner
und auf CPU wesentlich schneller als ein generatives 4B-Modell.

## Einmaliges Setup

Im Projektordner einmalig ausführen:

   ```powershell
   .\install-opus.cmd
   ```

Nur dieser Setup-Schritt benötigt Internet. Er lädt beide direkten OPUS-MT-
Modelle und konvertiert sie nach CTranslate2 INT8. Die spätere Übersetzung läuft
ausschließlich mit lokalen Dateien unter `tools/models`.

## Übersetzen

```powershell
# Deutsch -> Englisch und Französisch
.\translate.ps1 -Languages en,fr

# alle Zieldateien neu erzeugen
.\translate.ps1 -Languages en,fr -Force

# gleichwertige just-Rezepte
.\tools\just.exe translate-all
.\tools\just.exe translate-force
```

Die Ergebnisse liegen als `src/aufgaben/*.en.typ` und `*.fr.typ` vor. Danach
können die PDFs wie gewohnt gebaut werden:

```powershell
.\build.ps1 -Languages en,fr
```

## Nachweis „ohne Cloud“

- Der Standardpfad verwendet keine HTTP-Adresse und keinen Cloud-Client.
- Fehlt ein lokales OPUS-Modell, bricht die Übersetzung ab.
- `translate.ps1` lädt zur Laufzeit nichts herunter.

Praktischer Abnahmetest:

1. Modell einmalig installieren.
2. WLAN deaktivieren beziehungsweise Netzwerkkabel trennen.
3. `.\translate.ps1 -Languages en,fr -Force` ausführen.
4. Die erzeugten Typst-Dateien und PDFs prüfen.

## Warum die Übersetzung nicht Wort für Wort erfolgt

Vor dem Modellaufruf bleiben rein strukturelle Typst-Zeilen vollständig lokal.
Mehrzeilige Prosa wird zu vollständigen Sätzen verbunden. OPUS-MT übersetzt den
gesamten sichtbaren Satz als Sequenz und nicht Wort für Wort. Typst-Makros,
Formeln, Code, Klammern und Maße werden lokal geschützt und anschließend exakt
restauriert. Bei einer syntaxreichen Zeile werden nur die zusammenhängenden
natürlichsprachlichen Phrasen zwischen den Strukturelementen übersetzt.

## Qualitätskontrolle

Auch ein gutes lokales Modell garantiert keine fachlich perfekte Übersetzung.
Vor Freigabe einer Klausur sollten insbesondere Fachbegriffe, Negationen,
Punktwerte und Musterlösungen zweisprachig gegengelesen werden. Generierte
Dateien werden bewusst im Repository versioniert, damit Änderungen reviewbar
bleiben.

## Andere Backends

TranslateGemma und Argos sind keine installierten Standardmodelle mehr. Der
Projektstandard und die dokumentierten Befehle verwenden ausschließlich OPUS-MT.
