# PEExcel / PEXL

Gilt im gesamten Repository. Fachliche Korrektheit geht vor Tokenersparnis.

## Einstieg pro Auftrag

1. Auftrag, Zielversion und vorhandene Änderungen prüfen. Nur passende Zeilen der [Context Map](.agent/context-map.md) laden, z. B. `rg '^Ab Repository|^\| (Aufgabe|Presets)' .agent/context-map.md`. Für Fachfragen gezielt nach Thermik, HVAC oder Flexibilität suchen. In PowerShell z. B. `Select-String -Path .agent/context-map.md -Encoding utf8 -Pattern '^Ab Repository|^\| (Aufgabe|Thermik)'`.
2. Mit der dort genannten Quelle beginnen. Symbole, Variablennamen und Tests gezielt suchen, Treffer und Ausgaben begrenzen. Nur bei konkreter Abhängigkeit oder Widerspruch vertiefen. Keine pauschale Lektüre aller Agentendateien oder erneute Gesamtanalyse. Bei Notebooks zuerst nur relevante Zellquellen lesen.
3. Bedarf kritisch prüfen. Wenn eine bestehende Funktion, ein besserer Verweis oder eine kleinere Änderung genügt, das konkret zeigen. Bestehende Namen, Strukturen, Skripte und Tests nutzen. Änderungen auf den Auftrag begrenzen.
4. Bei größeren Änderungen den [Entwicklungsablauf](.agent/workflows.md#entwicklung) anwenden. Vorab im Chat betroffene Module, kurze Signaturen und Aufrufwege zeigen. In prüfbaren Schritten arbeiten, grundlegende Richtungsentscheidungen gemeinsam treffen. Kleine Korrekturen direkt erledigen.
5. Bei fachlichen Untersuchungen wiederverwendbares Modellwissen erkennen. Nach fachlicher Abstimmung Modellbeschreibung, begründete Leitlinien und Prüfregeln am jeweils zuständigen Ort nachführen. Bei dauerhaften Architektur- oder Workflowänderungen betroffene Verweise und Regeln aktualisieren. Ergebnis, Prüfungen, Lücken und Risiken knapp berichten.

## Verbindliche Regeln nach Aufgabe

- Offene Aufgaben ausschließlich in [GitHub Issues](https://github.com/simonschaluppe/peexcel/issues) pflegen. Keine parallelen Backlogs oder Statusdateien. Bei Untersuchungen Befunde zuerst im Chat besprechen. [Freigabe für Issue-Inhalte, Struktur und Umsetzung](.agent/conventions.md#issues) getrennt beachten. Nur mit ausdrücklichem Auftrag implementieren.
- Bei Architekturfragen [Zielbild](.agent/vision.md) und [Ist-Stand](.agent/architecture.md) unterscheiden. [Neue Schnittstellen und persistierte Strukturen](.agent/conventions.md#schnittstellen) begründen. [Notebookregeln](.agent/conventions.md#notebooks) auch für Downloads anwenden.
- Website nach [Redaktionsablauf](docs/development/website_editorial_workflow.md) und [Zuständigkeiten](.agent/workflows.md#website). Hypothesis erst nach ausdrücklicher Freigabe umsetzen. Rendern, Vorschau und Veröffentlichung nur auf ausdrücklichen Auftrag.

## Nachschlagen bei Bedarf

[Datenfluss](.agent/architecture.md) · [Namen und Bilanzgrenzen](.agent/glossary.md) · [Abläufe](.agent/workflows.md) · [Tests](.agent/testing.md) · [Quellen und Beleggrenzen](.agent/decisions.md)
