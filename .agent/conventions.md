# Arbeitskonventionen

## Issues

GitHub Issues in `simonschaluppe/peexcel` sind verbindlich. Analyse und Entscheidungen im Chat, Administration durch den Agenten. Für Abfragen aktuelle Issues samt relevanten Kommentaren lesen und Nummer mit Link, Kurztitel, ggf. Ansatz in ein bis zwei Sätzen und offene Entscheidung nennen. Vor Neuanlage Überschneidungen und bei Bedarf Implementierung prüfen. Bei einem Backlog-Auftrag auch unfertige Ideen mit offenen Fragen aufnehmen.

| Aussage | Auftrag |
|---|---|
| Ins Backlog aufnehmen | Issue erstellen oder aktualisieren |
| Untersuchen oder ausdiskutieren | Befunde, Belege und offene Fragen zunächst im Chat vorstellen |
| Struktur, Links oder Labels anlegen | Im freigegebenen Umfang gliedern und verknüpfen. Analyse und Formelskizzen erst nach inhaltlicher Freigabe veröffentlichen |
| So machen wir das | Beschluss im behandelten Issue festhalten |
| Das mache ich selbst | Knappe manuelle Spezifikation |
| Das soll Codex umsetzen | Agentengerechte Spezifikation vorbereiten |
| Das habe ich erledigt | Schließen des eindeutig zugeordneten Issues nach fachlicher Prüfung erlaubt |

Bei Sichtung zuerst Vorschläge mit Issue-Links vorlegen. Das ist keine Änderungsfreigabe. Einen bereits erteilten Auftrag zum Eintragen oder Aktualisieren direkt ausführen. Im Issue den aktuellen Stand kompakt vor ältere Entwürfe stellen, Prüfbeobachtungen von Lösungsvorschlägen trennen und offene Entscheidungen erhalten. Die Freigabe zur Dokumentation umfasst keine Implementierung. Schließen und Zusammenführen erfordern fachliche Prüfung. Änderungen und verbleibende Unsicherheiten offenlegen.

- Excel/VBA für den Nutzer knapp wie bei der Fassadenbegrünung spezifizieren. Problem, Ziel, Ansatz, Variablen, Tabellen, Formeln und offene Fragen genügen. Ausführliche Anleitungen, allgemeine Erklärungen und redundante Abnahmekriterien weglassen.
- Python/PEXL/Website je nach Komplexität mit Ziel, Ist-Code, Anforderungen, ggf. API und Architektur, Abgrenzung, Abnahme und Tests spezifizieren. Bei Bedarf unabhängig bearbeitbare Excel- und Python-Issues verknüpfen.
- Schrittweise klassifizieren. Komponente `excel`, `python` oder `cross-platform`, Reife `idea` (erfasst), `concept` (Diskussion) oder `ready` (konkret). Bestehende Labels nutzen, `vba` für reine VBA-Aufgaben behalten. `backlog` kennzeichnet geringe Priorität zusätzlich zur Reife. Fehlende Labels bei der Einrichtung ergänzen, keine pauschale Umstrukturierung.

## Schnittstellen

Für einen einzelnen Hauptmaintainer entwerfen. Fachliche Variablennamen über Excel, Schema, Python und Forschungsdaten hinweg beibehalten, soweit möglich. Eine interne Modulgrenze rechtfertigt allein keine neue Nomenklatur. Bei Umbenennungen betroffene Exporte, Aufrufer und Kompatibilität prüfen. Abhängigkeiten und Erweiterungsmechanismen erst bei konkretem Bedarf einführen.

Für jede neue persistierte Struktur oder öffentliche Schnittstelle schon im Vorschlag konkreten Nutzen, Grenzen vorhandener Alternativen und Pflegeaufwand für Erzeugung, Aktualisierung, Kompatibilität und Tests erklären. Das gilt auch für generierte Artefakte. Unnötige Abstraktionen und parallele Datenstrukturen vermeiden.

## Notebooks

Neue How-tos nur bei konkretem didaktischem Bedarf oder ausdrücklichem Auftrag. Dieselben Funktionen wie in Anwendung, Skript oder CLI aufrufen. Ausführbarkeit und gespeicherte Ergebnisse erhalten.

Für Python auf der Website gilt die [Aufgabenteilung zwischen Quarto und How-to](../docs/development/website_editorial_workflow.md#python-für-studium-und-projektarbeit). Kurze Quarto-Seiten dürfen Codeauszüge einklappen. Pro Aufgabe eine ausführbare Anleitung mit der Funktion pflegen.

Vollständige Notebook-Tutorials und ihre Downloads zeigen den fachlichen Code (`code-fold: false` auf Dokumentebene). Nur reine Setup-Zellen für Imports, Repository-Suche und Pfade mit `#| code-fold: true` und „Vorbereitung für lokale Ausführung“ bzw. „Setup for local execution“ einklappen. Gemischte Zellen trennen. Datenimport, Parameter, Analyse und Diagramme bleiben sichtbar.

Nur ausgewählte Quellen lesen, z. B. in PowerShell ab Repository-Wurzel

```powershell
$n = Get-Content -Raw notebooks/howto_report_plots.ipynb | ConvertFrom-Json
$n.cells[0,1,3,4] | ForEach-Object { $_.source -join '' }
```
