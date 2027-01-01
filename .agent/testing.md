# Gezielte Prüfung

Ab Repository-Wurzel mit der Projektumgebung aus `pyproject.toml`. `python -m pytest -q <Testdatei>`, ggf. `-k <Suchwort>` oder `::test_name`. Erst den passenden Fall aus der [Context Map](context-map.md), bei breiten Änderungen auch `python -m pytest -q`. Übersprungene Tests, fehlende Daten, Extras oder Excel-Zugriff nennen.

## Excel

Auf einer Kopie Referenz und Änderung bei sonst gleichen Eingaben, Wetter, PV, Variante und Rechenstand vergleichen. Randfall prüfen. Bei VBA auch Abbruch, Fehler und gespeicherten Zustand kontrollieren. Python-Tests allein bestätigen weder VBA noch Formeln in der XLSB.

- SIM-Spalte in der ganzen Tabelle prüfen, insbesondere erste und letzte Stunde, Zustandsübergänge und verschobene Bereichsbezüge. Beispielstunden nachrechnen. Einheit, Zeitachse, OUT-Aggregat und tatsächlichen SIM2-Export mit der Definition abgleichen. `tests/test_excel_io.py -k sim2` prüft Import, `tests/test_output_catalog.py -k sim_catalog` den Katalog.
- Preset auf einen bekannten Ausgangsstand anwenden. Geänderte Zielzelle, unveränderte Leerfelder und Aufzeichnung prüfen. `tests/test_lca.py -k preset` deckt `construction_type/Bestand` ab. Weitere Werte direkt zwischen XLSX, CSV und `schema.load_data` vergleichen.
- Bei Schemawechsel die gewünschte Variable in den neuen Metadaten und einem passenden Export prüfen. Ein erfolgreicher Generatorlauf allein belegt keine fachliche Gleichheit.

## Zonenbilanz

Für [Thermik](models/thermal.md), [HVAC](models/hvac.md) und [Flexibilität](models/flexibility.md) jede vorhandene Zone und die gemeinsame Anlage getrennt prüfen. Die folgenden Größen sind Nachrechnungen, keine zusätzlichen SIM-Spalten. Pro Stunde mit Δt = 1 h in Wh/m² rechnen. Leistungsgrenzen in W/m² mit Δt multiplizieren. Vorzeichen aus SIM verwenden.

```text
R_z = C_z · (Ti_final_z − Ti0_z)
    − (QT_z + Qvinf_z + Qvmechvent_z + Qvwindow_z + QS_z + QI_z + Qh_z + Zusatz_z)
Zusatz_u = Qv_nightvent                  Zusatz_c = QC_total_final
R_H = Qh_total_final − NFAfrac_u · Qh_u − NFAfrac_c · Qh_c
R_C = NFAfrac_c · (QC_total_final + Qc_min_0fc + Σ_j Qced_j / (1 + Verlustanteil_j))
```

`z` steht für u bzw. c, `Ti0_z` für `Ti0uncooled` bzw. `Ti0cooled`. Für das heutige 1R1C ein durchgängig gleiches wirksames C je Zone prüfen. Für Kälte j = 1el, 2th, 3el mit den jeweiligen `QC_distr_losses_*`. Bei fehlender Zone keine Temperatur auswerten und prüfen, dass die zugehörigen Ströme null sind. Die Umrechnung auf Strom und Hilfsenergie separat gegenrechnen.

- Für jedes Residuum Maximum und Summe der Absolutwerte prüfen. Mit den jeweiligen Flächen zusätzlich absolute Wh kontrollieren. Beim Jahresvergleich mit `test_heat_balance` die Speicheränderung zwischen Jahresanfang und Jahresende berücksichtigen.
- **Zuordnung separat prüfen.** Bei 75 % u und 25 % c ergeben 12 und 4 Wh/m² Zonenbedarf zusammen 10 Wh/m² Gesamt-NGF. Bei 5 Wh/m² Lieferung ergeben sich für die heutige proportionale Mindestdeckung 6 und 2 Wh/m² je Zone. Auch 5 und 5 würde die Gebäudesumme erfüllen. Dieser Test beschreibt keine Verteilregel für Fahrpläne.
- **Randfälle.** 0, 25 und 100 % Kühlanteil, asymmetrische Gewinne, Bedarf nur in einer Zone, freie Auskühlung und Leistungssprung. Kälte, FreeCooling und Nachtlüftung einzeln und kombiniert prüfen. Bei gleicher Fensterlüftung je m³ darf eine kleinere ungekühlte Fläche allein den spezifischen Nachtvolumenstrom nicht erhöhen.
- **Regelungsvergleiche.** Referenz, Teillast, Sperre und Wiederanlauf stundenweise verfolgen. Bei einer Fahrplananforderung trotz Bedarf null Eingabe, tatsächliche Lieferung und beide Temperaturen prüfen. Die passende Regelung und die Zuschreibung der Wärme müssen für den Test benannt sein.

Gespeicherte Zellwerte, synthetische Gegenrechnungen und neu berechnete Excel-Varianten als unterschiedliche Belege ausweisen. Eine schließende Bilanz eines ungekühlten Falls belegt keine Mischfläche.

## Portierung

Für jeden portierten Baustein einen Excel-Referenzfall mit dokumentierter Modellversion wählen. In Excel und Python dieselben Eingaben, Profile, Einheiten, Zeitschritte und Bilanzgrenzen verwenden. Relevante Zwischenwerte und Jahresgrößen vergleichen. Bei Regelungen zusätzlich Übergänge, Speicherzustände und Lastverläufe prüfen. Die erste abweichende Größe eingrenzen.

Absolute oder relative Toleranzen je Größe fachlich begründen. Abweichungen nahe null gesondert beurteilen. Neue Berechnungsmodi getrennt vom Excel-kompatiblen Fall testen. Ohne passende Referenzdaten die Grenze des Vergleichs offenlegen.

## Reproduzierbarkeit

Bei Katalogen je Stichprobe Variante und Batch, Modell- und Schemastand, Eingaben, Profile und Katalogdaten bis zur Quelle zurückverfolgen. Prüfen, ob Presetfelder tatsächlich belegt sind. Vollständige Spalten allein garantieren keinen reproduzierbaren Lauf. Bei beanspruchter Reproduzierbarkeit eine Variante erneut rechnen und mit den gespeicherten Jahreswerten vergleichen. Fehlende Voraussetzungen benennen.

## Notebook

Zellen und Seiteneffekte vorab prüfen. Mit den angegebenen Daten vom vorgesehenen Arbeitsverzeichnis aus in frischem Kernel ausführen, sofern verfügbar und im Auftrag. Fälle mit Excel, Netzwerk oder Schreibzugriff separat beurteilen. Bei Änderungen gespeicherte Ergebnisse konsistent halten.

Für `notebooks/howto_report_plots.ipynb` aus `notebooks/` den relativen Beispielpfad prüfen. Bei Einheitenänderungen Text, Zahlen, Achse, Bezugsfläche, Sprache und unveränderte Quelldaten vergleichen. `tests/test_plot_contract.py -k unit_conversion` prüft die Funktion. `tests/test_tutorials.py` prüft Website-Tutorials und ersetzt keine Notebook-Ausführung.
