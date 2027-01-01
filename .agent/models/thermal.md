# Thermisches Gebäudemodell

Geprüft an 1.14.5_dev. [IN](../../data/schemas/1.14.5_dev/IN.csv) enthält die Eingaben und abgeleiteten Größen, [SIM](../../data/schemas/1.14.5_dev/SIM.csv) die stündlichen Formeln. Bei Änderungen die [Zielversion](../context-map.md) und die DEV-XLSB prüfen. Die [Modellierungsleitlinien](../vision.md#modellierung) erklären die Systemgrenze.

## Warum zwei Zonen?

Das ursprüngliche Einzonenmodell konnte eine Fläche ganz oder gar nicht kühlen. Die zweite Zone ermöglicht Teilkühlung bei gemeinsamer Versorgung. Jede vorhandene Zone hat einen eigenen Temperaturzustand (1R1C). Zwischen beiden wird kein Wärmeaustausch angesetzt. Die [Heizungsanlage](hvac.md) koppelt die Bedarfsdeckung.

| Größe | u | c |
|---|---|---|
| Aktive Kühlung einschließlich FreeCooling | keine | möglich |
| Heizung | möglich | möglich |
| Zusätzliche Fenster-Nachtauskühlung | möglich | keine |
| NGF-Anteil | `NFAfrac_u` | `NFAfrac_c` |
| Temperaturschritt | `Ti0uncooled` → `Ti_passive_uncooled` → `Ti_final_uncooled` | `Ti0cooled` → `Ti_passive_cooled` → `Ti_final_cooled` |

Die Zuordnung beschreibt die Ausstattung. Eine momentan abgeschaltete Kälteanlage verschiebt keine Flächen zwischen den Zonen. Bei 0 oder 100 % Kühlanteil gibt es nur eine aktive Zone. Die fehlende Temperatur ist in Excel absichtlich `#N/A`. Ihre Energiebeiträge müssen null sein.

## Sieben Nutzungen, vier Lüftungsanteile

Wohnen, Büro, Bildung sekundär und primär, Lebensmittelhandel, sonstiger Handel und sonstige Nutzung liefern Flächen, Raumhöhen und Profile. Für jede Nutzung i mit NGF Aᵢ und Kühlanteil cᵢ (`cool_share_*`) gilt `NFA_cooled = Σ Aᵢ·cᵢ`. Die komplementären Anteile 1−cᵢ bilden u. `NFV_u` und `NFV_c` berücksichtigen zusätzlich die Raumhöhen. Die Presets `cooling_modes` und `vent_modes` steuern verschiedene Merkmale.

Mit mechanischem Anteil mᵢ (`vent_share_mechanical_*`) verteilt Excel das Volumen jeder Nutzung über vier Produkte. IN summiert die Teilvolumina je Kombination und teilt durch `NFV_total`.

| IN-Größe | Gewicht innerhalb der Nutzung |
|---|---|
| `Vent_share_window_uncooled` | (1−mᵢ)·(1−cᵢ) |
| `Vent_share_window_cooled` | (1−mᵢ)·cᵢ |
| `Vent_share_mech_uncooled` | mᵢ·(1−cᵢ) |
| `Vent_share_mech_cooled` | mᵢ·cᵢ |

Bei 50 % mechanischer Lüftung und 50 % Kühlung innerhalb **derselben** Nutzung entstehen vier Viertel. Eine tatsächliche Konzentration aller mechanisch belüfteten Räume auf c geht aus den beiden Randanteilen allein nicht hervor. `test_NFV_shares` prüft die Summe. Die vier Anteile erzeugen keine weiteren Temperaturzustände.

In SIM gehen nutzungsweise Volumenströme und die jeweilige Wärmerückgewinnung in `ACH_mechvent_therm_u/c` ein. Die reguläre Fensterlüftung `Qvwindow_u/c` ist in beiden Zonen möglich. Die zusätzliche Nachtlüftung hat einen eigenen Pfad über `Night_schedule`, `Night_use`, `ACH_nightvent` und `Qv_nightvent`. Für ihren Flächenbezug die Summe in `ACH_night_m3` getrennt prüfen ([#258](https://github.com/simonschaluppe/peexcel/issues/258)).

## Zustandsübergang in SIM2

1. In der geprüften DEV-XLSB initialisiert H25:I25 vorhandene Zonen mit `Tsetheat_min`. H26:I26 übernimmt LY25:LZ25. Bis Zeile 8784 folgt jeweils die Endtemperatur der Vorstunde. Keine Rückführung von Stunde 8760 auf Stunde 1. Der VBA-Schemaexport in `a_Export` liest die **erste** Datenzeile. Aus der exportierten Startformel lässt sich die Rekursion nicht ablesen.
2. `dT_uncooled/cooled` ist Außen- minus Anfangstemperatur. Je Zone ergeben Infiltration, mechanische und Fensterlüftung, Transmission, solare und interne Gewinne die passive Änderung. `QT_u/c` nutzt denselben spezifischen Transmissionsleitwert. `QI_u/c` folgt den Nutzungsanteilen, die solaren Gewinne berücksichtigen die Verschattung.
3. `Ti_passive_*` verwendet `heat_capacity_effective_m2`. Bedarf und Endtemperatur verwenden `heat_cap_eff_uncooled_m2` bzw. `heat_cap_eff_cooled_m2`. Beide sind im geprüften IN vom gemeinsamen Wert abgeleitet. Die Presets `building_mass` liefern 60, 124 oder 204 Wh/(m² K). Vor einer getrennten Parametrierung alle drei Rechenschritte gemeinsam prüfen.
4. Nach der [Deckung](hvac.md) addiert u die tatsächliche Heizung und Nachtlüftung, c die tatsächliche Heizung und vorzeichenbehaftete Kühlung. Erst `Ti_final_*` geht in die nächste Stunde ein. Nachtlüftung in diesem Rechenweg genau einmal verbuchen.

[Zonenbilanz und Grenzfälle](../testing.md#zonenbilanz) · [Gebäudehülle](../../website/envelope.qmd) · [Lüftung](../../website/hvac.qmd#lueftung)
