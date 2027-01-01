# PEXL im Arbeitsablauf

## Stand der Portierung

Die hier beschriebene Batch-Simulation rechnet in Excel. Python kann einzelne fachliche Berechnungen bereits selbst ausführen, etwa `recalculate` in `src/pexl/lca.py`. Die vollständige eigenständige Stundensimulation ist ein [Entwicklungsziel](vision.md#portierung).

## Excel

Die XLSB ist der vollständige Arbeitsstand mit Modell, VBA, Varianten, gemeinsam genutzten Daten und Ergebnissen. Entwicklung in `excel/development/ka_PEQ_Nachweistool_DEV.xlsb`, Tooldatei unter `excel/tool/ka_PEQ_Nachweistool.xlsb`. Für einen konkreten Nachweis den freigegebenen Stand prüfen ([Download](../website/download.qmd)).

- [Varianten](../website/variants.qmd) gruppiert der Projektname. Eingaben in der Variante und anschließend die Mappe speichern. Gemeinsame Profile und Katalogeinträge haben keine eigene historische Kopie pro Variante. Änderungen wirken beim Neuberechnen. Gespeicherte Ergebnisse können älter sein.
- IN enthält Eingaben und abgeleitete Größen. Die stündliche SIM-Tabelle verknüpft sie mit Profilen und Zuständen. OUT enthält u. a. aggregierte Ergebnisse. Verfolge die konkrete Formel, auch zwischen IN-Größen und innerhalb von SIM.
- Für eine Stunde den Übergang von [Zonen und freier Temperatur](models/thermal.md) über [Raumanforderung, Erzeuger und tatsächliche Abgabe](models/hvac.md) zum nächsten Zustand verfolgen. Bei [Flexibilität](models/flexibility.md) die elektrische Deckung zwischen Potenzial und Lieferung beachten. Die Beschreibungen nennen den geprüften Stand. Für eine andere Version zuerst die betroffenen Formeln abgleichen.
- Beispiel aus `data/schemas/1.14.5_dev`, jeweils per `var_name` auffindbar. `weather_index` wählt den Wetterblock für `Ta`, `Ta_annual_avg` mittelt `sim[Ta]`. `PV_yield` nutzt `pv_profiles[@Selected]`, Skalierung, Wirkungsgrad und Flächenbezug. `PV_to_user` begrenzt die Direktnutzung durch Ertrag und Bedarf. [Wetter und PV-Import](../website/interfaces.qmd).
- Bei [Flexibilität](../website/flexibility.qmd#signal-response) Signal, Vorstunden, Sollwertband, Temperatur und tatsächliche Aufnahme gemeinsam prüfen. Die Freigabe allein bestimmt die Last nicht. Beispiel `Qh_to_room_flex` und `Qh_flex_1el_potential` in SIM. Winter und Sommer getrennt vergleichen. Aus Jahressummen lässt sich keine Netzspitze ableiten.

## Batch

`src/pexl/batch.py` orchestriert, `src/pexl/io/excel_com.py` ruft Excel/VBA auf. SCEN oder externe Liste mit `Scenario Name` und `Base Scenario` → ausgewählte Zeile → `RunScenariosAutomated(reloadBase)` → IN/STAGE und OUT/Live → gesicherte Projektexporte. Windows und Excel erforderlich. Für Presetabgleich, Basiswechsel, Checkpoint und Recovery gilt der [Batch-Vertrag](../docs/development/batch_api.md). Bei unklarem COM-Fehler den Ausführungszustand klären.

## Simulationskatalog

`run_batch` schreibt standardmäßig Jahresergebnisse und Eingaben, Stundenexporte sind optional. `export_annual_batch` in `src/pexl/io/parquet.py` überführt IN und OUT der in `batch.json` verzeichneten Jahresdateien in Parquet. `combine_annual_batches` führt Bestände zusammen. Die Kombination aus `batch` und `scenario_name` identifiziert den Fall. Das Batch-Manifest und die zugehörigen Excel-Grundlagen sind für die [Rekonstruktion](testing.md#reproduzierbarkeit) gesondert zu prüfen.

## Python

- `src/pexl/io/excel.py` (`read_project`) liest Jahresprojekte mit IN-/OUT-Szenariospalten. Der Spaltenkopf identifiziert die Variante im `Project`. Im Stundenexport mit SIM2 erwartet der Reader genau IN/STAGE, bevorzugt OUT/Live und leitet die Identität aus dem Dateinamen ab. Bei fehlendem Live ist nur eine eindeutige Ersatzspalte mit Warnung möglich.
- `src/pexl/model/scenario.py` trennt `.v` (Skalare), `.timeseries` und `.legacy` (unbekannte Werte bei tolerantem Import, vom regulären Export ausgeschlossen). `Project.from_excel`, `from_files` und `to_excel` stehen in `src/pexl/model/project.py`. Für große Jahresbatches siehe `src/pexl/io/parquet.py`.
- `src/pexl/reporting/` bereitet gespeicherte Werte auf. Beispiel `reporting.primary_energy_balance(project)` → `frame` und `series` → `pexl.plot.reports.render`. Die Berechnung in Excel wird dadurch nicht wiederholt. Bei abweichenden Werten erst Auswahl, Quellversion und [Bilanzgrenze](glossary.md) prüfen, dann Darstellung.
