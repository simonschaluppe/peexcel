# VBA im Plusenergie-Excel

## Einstieg

1. Zielstand klären. `pexl export-vba --dev --check` prüft den [Index und Modultext](../excel/vba/index.md) gegen die **gespeicherte DEV-XLSB**. Bei Abweichung [Aktualisierung](workflows.md#vba-auszug) prüfen. Für Tool, KI-Kopie oder Release erst die Prüfsumme abgleichen. Ungespeicherte Änderungen sind im Auszug nicht sichtbar.
2. Im Index nach Blattname, Menüband-ID, Tag oder Prozedur suchen. Von der Fundstelle zu Definition **und Aufrufern** gehen. Ein Beispiel aus der Repository-Wurzel ist `rg -ni 'OnVariantMenuClick|load_IN_Column|WriteValToStageCellReference' excel/vba -g '*.vba'`.
3. Ein Name kann mehrere Definitionen haben, etwa `CompareSelectedScenarios` in `i_UIRibbon` und `i_compare`. Modul, Aufrufkontext und tatsächlichen Einstieg prüfen. Eine fehlende VBA-Aufrufstelle beweist keine ungenutzte Funktion. Auch Formeln, definierte Namen, Ereignisse und Python können sie verwenden.

## Wo anfangen?

| Frage | Einstieg und Aufrufweg | Worauf achten? |
|---|---|---|
| Menüband oder Blatt-Schaltfläche | [Ribbon-XML](../excel/vba/customUI14.xml) → [i_UIRibbon](../excel/vba/i_UIRibbon.vba) → Callback und `control.Tag`. Für erzeugte Menüs `BuildVariantLoadMenuV2` oder `BuildPresetMenu` prüfen. Blatt-Schaltflächen separat im Index suchen. | Bei Blatt-Ereignissen den VBA-Codenamen aus dem Index verwenden. Das sichtbare Ergebnisblatt ist getrennt von der Tabelle OUT. |
| Variante laden | `OnVariantMenuClick` → [a_Load](../excel/vba/a_Load.vba) `load_IN_Column` → `WriteValToStageCellReference` → `ResolveStageTargetCell` | KA 1/2, Ersatz fehlender Werte durch Default. STAGE kann auf eine Eingabezelle verweisen. Direktes Überschreiben kann die Formel zerstören. Cache nur bei unveränderter Zielstruktur wiederverwenden. |
| Variante speichern | [a_Save](../excel/vba/a_Save.vba) `save` → `SaveColumnToTable` | Laden ruft standardmäßig `save` auf. Je nach Optionen werden Presetaufzeichnungen bereinigt, IN[STAGE] und OUT[Live] in Variantenspalten übernommen. Dateispeicherung gesondert prüfen. |
| Presets | Blatt `Worksheet_Change` → `HandlePresetSelectionChange`, Menü `OnRibbonPresetChoice` oder Batch → [a_Presets](../excel/vba/a_Presets.vba) | Tabellenpresets rechts von `PRESETS>`, Dropdown-Zuordnung über `dropdown_name`. Leere Werte lassen die Eingabe bestehen. Individuelle Presets über `LoadPreset` und Tabelle `presets`. |
| Simulation aus Python | [COM-Adapter](../src/pexl/io/excel_com.py) `run_scenario` → [a_Batch_Simulation](../excel/vba/a_Batch_Simulation.vba) `RunScenariosAutomated` → `ScenarioBatch` → `capture_scenario` in Python | [Batch-Vertrag](../docs/development/batch_api.md) für Basiswechsel, Speicherflags und Fehler. Ein Logeintrag allein meldet dem Aufrufer keinen Fehlschlag. |
| Import und Export | [a_Import](../excel/vba/a_Import.vba) `ImportScenario` und `ImportCustomProfiles`. [a_Export](../excel/vba/a_Export.vba) `ExportProject`, `Export_Schema`, `Export_Timestep_Data` → `ExportMultipleTablesToSingleWorkbook` | Spaltendefinitionen in `a__definitions`. Profile sind variantenübergreifend. Das SIM-Schema enthält nur die Formel der ersten Datenzeile je Spalte. |

## Grenzen und Nebenwirkungen

- Für Analysen zuerst Text lesen. Auch Prüfmakros können LOG leeren, Zellen färben oder Blätter aktivieren. `b_log`, `CLogScope`, `b_AppState` und `CAppStateGuard` bei Seiteneffekten mitprüfen.
- Änderungen nur an einer getrennten KI-Kopie und nach Auftrag. Vorlagenbereinigung, Variantenlöschung und Deployment wirken auf Daten der Arbeitsmappe. Für die Übernahme in DEV gesonderte Freigabe abwarten.
- Die KI-Kopie dient der internen Prüfung. Für neue Arbeiten vom aktuellen DEV-Stand ausgehen. Nach freigegebener Übernahme nur die geprüfte DEV zur Ansicht verlinken und den Git-Stand für eine mögliche Rücknahme nennen. Eine manuelle Vorprüfung der KI-Kopie ist dafür nicht erforderlich.
- Der Auszug ist generiert. Leere Komponenten stehen nur im Index. Enthalten sind sichtbare Codezeilen, keine vollständigen Formularentwürfe, Binärdaten oder Projektverweise. Zeilen und Menüzielnamen sind Suchhilfen, keine Laufzeitnachweise. Keine Änderungen aus dem Auszug zurückimportieren.
