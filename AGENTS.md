# Allgemeine Projektleitlinien

Diese Leitlinien gelten für das gesamte Repository.

## Backlog und Entwicklungsworkflow

- GitHub Issues in `simonschaluppe/peexcel` sind die zentrale, verbindliche Ablage offener Entwicklungsaufgaben. Keine parallelen Aufgabenlisten, Boards oder zusätzlichen Projektmanagementsysteme pflegen. Analyse und Entscheidungen erfolgen im Chat; der Agent übernimmt die Backlog-Administration auch bei informellen oder per Sprache formulierten Anliegen.
- Vor neuen Issues bestehende Issues auf Überschneidungen und bei Bedarf die Implementierung prüfen. Beschlossene Lösungen kompakt im passenden Issue festhalten und bei späteren Diskussionen aktualisieren. Auch unfertige Ideen mit offenen Fragen aufnehmen. Keine Implementierung ohne ausdrücklichen Auftrag; ein ausreichend spezifiziertes Issue allein ist kein Umsetzungsauftrag.
- Excel/VBA zur Umsetzung durch den Nutzer knapp spezifizieren: Problem/Ziel, beschlossener Ansatz, relevante Variablen und Tabellen, Formeln/Berechnungslogik, offene Fragen. Keine ausführlichen Implementierungsanleitungen, allgemeinen Erklärungen oder redundanten Abnahmekriterien; die Fassadenbegrünung dient als fachliche Orientierung.
- Python/PEXL/Website für Coding-Agenten je nach Komplexität mit Ziel, relevanter bestehender Implementierung, fachlichen/technischen Anforderungen, gegebenenfalls API-Design, Architekturvorgaben, Abgrenzung sowie Abnahmekriterien und Tests spezifizieren. Bestehende Architekturregeln bleiben uneingeschränkt gültig; keine unnötigen Abstraktionen oder parallelen Datenstrukturen. Übergreifende Aufgaben bei Bedarf in verknüpfte Excel- und Python-Issues teilen, damit beide unabhängig bearbeitet werden können.
- Der Agent klassifiziert sukzessive bei der Bearbeitung: Komponente `excel`, `python` oder `cross-platform`; Konzeptreife `idea` (erfasst), `concept` (in Diskussion) oder `ready` (ausreichend konkret). Geeignete bestehende Labels wiederverwenden; `vba` für reine VBA-Aufgaben beibehalten. `backlog` bezeichnet geringe Priorität und ersetzt keine Konzeptreife. Fehlende Labels bei der Einrichtung ergänzen; keine vollständige Umstrukturierung erzwingen.
- Backlog-Abfragen immer anhand aktueller GitHub Issues beantworten: Nummer mit Link, prägnanter Titel, bei Bedarf Lösungsansatz in ein bis zwei Sätzen und offene Entscheidung. Details nur bei Bedarf.
- Informelle Anweisungen: „Ins Backlog aufnehmen“ bedeutet Issue erstellen/aktualisieren; „ausdiskutieren“ bedeutet Zwischenstand und offene Fragen dokumentieren; „So machen wir das“ bedeutet den Beschluss im bereits behandelten Backlog-Thema dokumentieren; „Das mache ich selbst“ bedeutet kompakte manuelle Spezifikation; „Das soll Codex umsetzen“ bedeutet agentengerechte Spezifikation vorbereiten. „Das habe ich erledigt“ erlaubt das Schließen des eindeutig zugeordneten Issues.
- Issues nur nach fachlicher Prüfung schließen oder zusammenführen. Bei einer beauftragten Sichtung zunächst konkrete Vorschläge mit Issue-Links vorlegen; diese sind keine Freigabe zur Änderung. Tatsächlich vorgenommene Änderungen und verbleibende Unsicherheiten offenlegen.

## Website: Redaktion und Zielgruppe

- Die Website ist eine Wissensplattform für Studierende und PEQ-Kompetenzpartnerinnen und -partner mit energietechnischem Hintergrund. Sie soll die Handhabung von PEExcel erleichtern und zum Erkunden seiner Möglichkeiten motivieren.
- Stil der abgenommenen Erklärungsseiten fortführen: zugeschnittene Original-Screenshots mit Rahmen, Nummern und zugehörigen Erläuterungen. Einschübe einheitlich als „Wo im PEExcel?“, „Deklaration“, „Forschung / Experte“ und „Achtung“ kennzeichnen; Zuordnung und Gestaltung stehen im Redaktionsablauf.
- Verständliche Tutorials, aussagekräftige Grafiken, echte Bedienansichten und fachlich belegte besondere Funktionen des Tools hervorheben. Keine unbelegten Alleinstellungsversprechen; technische Zusammenhänge direkt erklären.
- Verbindlicher Redaktionsablauf: [Website-Redaktion](docs/development/website_editorial_workflow.md). Hypothesis-Kommentare auf Aufforderung sammeln, konkrete Aktionen und Materialbedarf hier im Chat vorlegen und erst nach ausdrücklicher Freigabe umsetzen. Kurze Annotationen sind ausreichend; Unklarheiten nicht stillschweigend als freigegeben behandeln.
- Bei Website-Aufträgen bearbeitet der Agent die Quarto-Quellen, zugehörige Assets und redaktionelle Dokumentation. Der Projektverantwortliche übernimmt Quarto-Rendern, Vorschau und Veröffentlichung. Abweichungen nur auf ausdrücklichen Auftrag.

## Review- und Wartungsaufwand

- Bestehende Datenstrukturen und Schnittstellen wiederverwenden. Neue Strukturen sowie zusätzlichen Review- und Wartungsaufwand möglichst gering halten.
- Jede neue persistierte Datenstruktur oder öffentliche Schnittstelle im Implementierungsvorschlag nachvollziehbar begründen: konkreter Nutzen, warum vorhandene Alternativen nicht ausreichen und zusätzlicher Pflegeaufwand einschließlich Erzeugung, Aktualisierung, Kompatibilität und Tests. Das gilt auch für automatisch generierte Artefakte.

## Notebooks und Online-Tutorials

- Neue How-to-Notebooks nur bei konkretem didaktischem Bedarf oder ausdrücklichem Auftrag erstellen; Änderungen erfordern nicht pauschal ein Notebook.
- Dieselben Implementierungsfunktionen wie Anwendung, Skript oder CLI verwenden; keine zweite Implementierung im Notebook pflegen.
- Online-Tutorials: reine Vorbereitungszellen (Imports, Repository-Suche, Pfadeinrichtung) standardmäßig einklappen; Beschriftung „Vorbereitung für lokale Ausführung“ bzw. „Setup for local execution“. Inhaltliche Codezellen standardmäßig sichtbar lassen (`code-fold: false` auf Dokumentebene, `#| code-fold: true` nur für Setup). Gemischte Zellen trennen, damit Datenimport, Beispielparameter, Analyse und Diagrammerzeugung sichtbar bleiben. Ausführbaren Code und gespeicherte Ergebnisse erhalten; dieselbe Darstellung gilt für neue und überarbeitete Tutorials und ihre Downloads.
