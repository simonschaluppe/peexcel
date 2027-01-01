# Abläufe nach Aufgabe

## Entwicklung

Für größere Änderungen oder neue öffentliche Funktionen. Kleine lokale Korrekturen direkt umsetzen und gezielt prüfen.

1. **Bedarf prüfen.** Ziel und konkreten Anwendungsfall benennen. Vorhandene Funktionen, Aufrufer und Tests auf Überschneidungen prüfen. Bei fraglichem Nutzen begründet widersprechen und die kleinste tragfähige Lösung empfehlen. Eigene Vorschläge begründen keinen Folgeauftrag.
2. **Entwurf zeigen.** Vor dem ersten größeren Eingriff höchstens eine Bildschirmseite im Chat. Bestand und Vorschlag unterscheiden, je betroffenem Modul die Verantwortung nennen. Kurze Signaturen und eine Aufrufkette zeigen, etwa `Einstieg(…) → Aufbereitung(…) → Ergebnis`. Erklären, wo künftig eine fachliche Änderung ansetzt. Bei neuen APIs oder Datenformaten [Pflegeaufwand](conventions.md#schnittstellen) angeben.
3. **Schrittweise umsetzen.** Fachlich zusammenhängende, einzeln prüfbare Änderungen bilden. Bei wesentlichen Änderungen des Entwurfs die betroffenen Signaturen und Aufrufwege im Chat aktualisieren. Routinedetails selbst entscheiden. Grundlegende Architekturwechsel oder ungeklärte fachliche Annahmen vor dem betroffenen Schritt gemeinsam klären.
4. **Gegenprüfen.** Doppelte Logik, zusätzliche öffentliche Zugänge, Abhängigkeiten und Vereinfachungsmöglichkeiten prüfen. Gezielte Tests ausführen. Den fachlichen Unterschied zum Ausgangsstand und verbleibende Unsicherheiten nennen.
5. **Übergeben.** Kurz zeigen, was sich wo geändert hat und was wiederverwendet wurde. Dauerhafte Zusammenhänge am bestehenden Ort nachführen. Signaturen aus dem Code lesen, keine separaten API-Inventare oder Fortschrittsdateien anlegen.

## Presets

1. Tabelle, Version, Spalte rechts von `PRESETS>` und Zeile `var_name` bestimmen. Für `construction_type` in `data/schemas/<Version>/data/construction_type.csv` nachschlagen. Mit `Import-Csv -Delimiter ';'` gezielt filtern. Gegen `IN.csv` und das gleichnamige Blatt in `data/exports/schemas/schema_<Version>.xlsx` prüfen. Änderungen an der Quelle in der Entwicklungsmappe beginnen, anschließend [Schema](#schema) neu ableiten.
2. `src/pexl/presets.py` (`apply`) nimmt den Spaltenkopf, z. B. `Hol`. Leerzellen lassen Werte bestehen. `version` wählt Paketdaten, die Prüfung der IN-Namen erfolgt gegen das aktive Schema. SCEN verwendet dagegen `dropdown_name`, für `Custom *` gilt der [VBA-Vertrag](../docs/development/batch_api.md).
3. Für die Website liest `src/pexl/schema/_presets.py` direkt die Schema-XLSX. Python lädt paketierte Tabellen mit `schema.load_data`. Standardauswahl in `src/pexl/io/converter.py` ist `LCA_Komponenten` und `construction_type`, soweit vorhanden. `data_sheets` ersetzt diese Auswahl. Katalogsichtbarkeit garantiert keine paketierte Tabelle.

## VBA-Auszug

1. Aus der Repository-Wurzel `pexl export-vba --dev --check` ausführen. Die Prüfung vergleicht die SHA-256 der gespeicherten DEV-XLSB und den Inhalt des gesamten Auszugs einschließlich Index. Sie benötigt weder Excel noch COM. Exitcode 1 bedeutet fehlende, abweichende oder nicht lesbare Daten. Zuerst `git diff -- excel/vba` und `git status --short -- excel/vba` prüfen.
2. Für einen neuen Auszug unter Windows mit Excel, `peexcel[batch]` und freigegebenem VBA-Projektzugriff `pexl export-vba --dev` verwenden. Der Befehl liest eine temporäre Kopie ohne Makros, Ereignisse oder Linkaktualisierung und schließt sie ohne Speichern. Die DEV-Datei und die eigene KI-Arbeitskopie bleiben geschlossen. Für eine Probe `--output-dir` mit einem frischen Verzeichnis angeben.
3. Der Export ersetzt nur leere oder intakte generierte Verzeichnisse. Bei lokal veränderten Dateien getrennt exportieren und Unterschiede klären. Der Generator maskiert die bekannte Blattschutzkonstante. Weitere verdächtige Fundstellen stoppen den Export. Inhalte vor dem Commit auch manuell auf sensible Angaben prüfen. Keine Rohkopie ins Repository übernehmen.
4. Erneut `pexl export-vba --dev --check` ausführen. Änderungen an DEV und zugehörigem Auszug gemeinsam versionieren. Bei geändertem Ablauf [Wegweiser](vba.md) kontrollieren. Für den Exporter `python -m pytest -q tests/test_vba.py tests/test_batch.py` ausführen.

Der Schema-Export ist unabhängig. Ein exportiertes Schema belegt keinen VBA-Stand. Bei einem Release die tatsächlich ausgelieferte XLSB gesondert prüfen.

## Schema

1. Export und Zielversion abgleichen. CLI aus der Repository-Wurzel, Platzhalter ersetzen. Den vollständigen relativen XLSX-Pfad verwenden, da die Kurzform in `src/pexl/cli.py` direkt unter `data/exports` sucht.
2. `pexl create-schema -f data/exports/schemas/schema_<Version>.xlsx` schreibt den Datensatz und erzeugt Bindings. Bei bestehendem Datensatz stattdessen `pexl create-schema -d <Version>`. Für eine Probe frische Zielordner über `--dataset-dir` (bei Datei) und `--generated-dir` angeben. `--replace` nur für beabsichtigtes Überschreiben verwenden. `schema.create` entfernt veraltete CSV-Ressourcen im generierten Versionsordner.
3. `data/schemas/<Version>/` enthält u. a. IN, OUT, SIM (aus SIM2), Charttabellen und `AUDIT.json`. `src/pexl/schema/generated/` enthält `excel_*`, `timeseries_*`, `reports_*` und `src/pexl/schema/generated/data/<normalisierte_Version>/`. Generatoren korrigieren, generierte Dateien nicht einzeln pflegen.
4. `pexl schema-diff <alt> <neu>` gezielt filtern. Einheiten, `CHART_metadata` und Presetwerte separat prüfen, siehe `TABLE_KEYS` und `DEFAULT_COMPARE_COLS` in `src/pexl/validate/schema.py`. Beim bewussten Wechsel alle drei Importe in `src/pexl/schema/current.py` zusammen prüfen und in neuem Python-Prozess testen. `create` schaltet sie nicht um. Der Ordner `data/schemas/current` bestimmt die aktive Version nicht.

## Variablen prüfen

Vor einer Umbenennung aus der Repository-Wurzel `pexl impact PV_profile_name` ausführen. Der Befehl nutzt das aktive Schema aus `src/pexl/schema/current.py`, den zugehörigen Preset-Export, den [VBA-Auszug](#vba-auszug) und Python unter `src/pexl`. Die Offline-Prüfung benötigt `openpyxl` aus dem Extra `analysis` oder `batch`. Sie schreibt keine Dateien ins Projekt.

- `pexl impact PV_profile_name --dev` ergänzt die tatsächlichen Zellziele, IN[STAGE], OUT[Live], SIM und referenzierte Hilfsspalten. Dazu öffnet der Befehl unter Windows mit Excel und dem Extra `batch` eine temporäre schreibgeschützte Kopie der gespeicherten DEV. Makros, Ereignisse und Linkupdates sind deaktiviert. Die Prüfung benötigt keinen Zugriff auf das VBA-Projekt.
- `--json` liefert alle gefundenen Ziele mit je einem kürzesten Pfad, Fundstellen und Grenzen. In Python liefert `from pexl.validate.impact import analyze_impact` mit `analyze_impact("PV_profile_name", dev=True)` dieselben Daten. Die Textansicht zeigt eine Auswahl. Direkte Namensverweise und indirekte Rechenfolgen getrennt bewerten. Generierte Bindings über den [Schema-Ablauf](#schema) aktualisieren.
- Der Graph zeigt mögliche Abhängigkeiten über Namen und strukturierte Tabellenverweise, auch in bedingten Formelzweigen. SIM und OUT sind getrennte Größen. Der Offline-Lauf endet im PV-Beispiel bei `IN[PV_id]`. Erst die Mappe ergänzt den Weg über `pv_profiles[Selected]` und `SIM[PV_yield]` bis `OUT[PEI_sub_PV]`. Für stündliche Tabellen zählt die erste Formel. Der DEV-Lauf vergleicht zusätzlich die Zeilenmuster der ausgewiesenen Einstiegsspalten.
- VBA-, Python- und Menübandtreffer sind Prüfhinweise. Dynamische Aufrufe, lokale Zelladressen, unbenannte Zeilen und nicht exportierte Daten können weitere Abhängigkeiten enthalten. Hinweise unter `unresolved` beziehen sich auf den gesamten analysierten Bestand. Bei fehlenden Quellen, veraltetem VBA-Auszug oder unterschiedlichen Schemaständen zuerst den Stand klären.

## Migration

[Projektmigration](../website/migration.qmd) und Schemavergleich sind getrennte Vorgänge. Alte XLSB behalten, ausgewählte Varianten als XLSX exportieren, in neuer Mappe importieren. PV-Profile separat zuordnen, Wetter, Importprotokoll und Eingaben prüfen, neu rechnen und vergleichen. Keine Berechnungsblätter übertragen.

## Abschlussarbeiten

Anwendung und wissenschaftliche Auswertung sollen mit einem passenden Beispiel und Referenzdaten ohne Git-Vorkenntnisse gelingen. Vom konkreten Untersuchungsziel zum ersten eigenen Rechenlauf führen. Für Parameterstudien Eingaben, Variation und Auswertung sichtbar machen.

Eigene Erweiterungen möglichst außerhalb des Kerns erproben. Bei Änderungen am Kern bietet sich ein Fork an. Für die Abgabe genügen ein identifizierbarer Ausgangsstand, nachvollziehbare Änderungen, Datenquellen und Annahmen, ein ausführbares Beispiel und ein überprüfbares Referenzergebnis. Pull Requests sind für direkte Mitarbeit sinnvoll und keine Voraussetzung für die Abgabe. Übernahme nach fachlicher und technischer Prüfung durch den Maintainer.

## Website

Vor neuen Inhalten den konkreten Informationsbedarf prüfen. Fehlt Wissen oder wird der vorhandene Abschnitt nicht gefunden? Zuerst einen direkten Verweis an der Stelle der Frage, eine bessere Überschrift oder eine Ergänzung erwägen. Neue Seiten und Navigationspunkte nur bei verbleibendem Bedarf. Pro Aussage eine maßgebliche Quelle pflegen, für verschiedene Zielgruppen passende Einstiege verlinken.

Bei Bedienproblemen den tatsächlichen Klickweg und den Toolstand prüfen. Bei wiederkehrenden Fragen zu Version, Migration oder Variantenvergleich zuerst `website/download.qmd`, `website/migration.qmd` bzw. `website/comparison.qmd` heranziehen. Die fachliche Herleitung, verbindliche Deklarationswerte und frei wählbare Forschungsannahmen klar unterscheiden.

[Redaktionsablauf](../docs/development/website_editorial_workflow.md) für Studierende und PEQ-Kompetenzpartnerinnen und -partner befolgen. Echte zugeschnittene Bedienansichten mit Rahmen, Nummern und Erläuterungen, belegte Funktionen und die vier vereinbarten Einschübe verwenden. Hypothesis-Kommentare nur auf Aufforderung sammeln, Aktionen und Materialbedarf im Chat vorlegen, ausschließlich ausdrücklich freigegebene Punkte umsetzen.

Quarto-Quellen, Assets und redaktionelle Dokumentation bearbeiten. `website/_quarto.yml` definiert Tutorials, Vorbereitung durch `scripts/stage_web_demo.py` und `scripts/output_catalog.py` sowie Englisch über `scripts/render_english_site.py`. Rendern, Vorschau und Veröffentlichung übernimmt der Projektverantwortliche, außer bei ausdrücklichem Auftrag.

## Release

Empfohlene Prüfung aus [Changelog](../CHANGELOG.md), [Downloadseite](../website/download.qmd) und lokaler Tag-Historie, keine belegte automatische Freigabe.

- `git tag --sort=-creatordate`, Release-Hinweise und tatsächliches Asset mit Toolversion und passendem Schema abgleichen. `pyproject.toml` enthält eine eigene Paketversion. DEV und Stable auseinanderhalten.
- [Migration](#migration), Excel-Vergleich und Python-Tests durchführen. Kompatibilität, Änderungen und Einschränkungen im Changelog pflegen. Downloadlinks auf Deutsch und Englisch abgleichen.
- Vorbereitung endet vor Tag, Push, Release-Upload und Website-Veröffentlichung, sofern diese Schritte nicht beauftragt sind.
