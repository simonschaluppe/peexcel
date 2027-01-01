# Namen, Einheiten und Grenzen

Erste Anlaufstelle für Fachbegriffe ist das [Anwenderglossar](../website/glossary.qmd). Für Implementierungsfragen die tatsächliche Version des [Variablenkatalogs](../website/simulation-variables.qmd) wählen.

| Suchbegriff | Verbindungsstelle |
|---|---|
| IN, OUT | `var_name` als Excel-Name, Metadaten `unit` und `Formel` im jeweiligen CSV. `current.ATTR_NAME_MAP` bildet auf Python-Attribute ab, `SCHEMA_META` enthält die Herkunft. |
| STAGE, Live | Aktive Spalten von IN bzw. OUT im Batch und beim Stundenexport einer Variante. Für dauerhaft gespeicherte Varianten die jeweiligen Spaltenköpfe prüfen. |
| SIM, SIM2 | SIM-Spalten per strukturiertem Bezug, z. B. `SIM[Ta]`. Im Schemaexport enthält SIM2 Definitionen (`Unit`, `Formula`), im Stundenexport Simulationsreihen. Registry über `TIMESERIES_ATTR_NAME_MAP` und `TIMESERIES_META`. |
| Weather, PV | Blatt `Wetter`, Auswahl im Quartier. `weather_name` und `weather_index` prüfen. Im PV-Import sind „Varianten“ Profile. Zeitreihenfolge und Zuordnung kontrollieren. |
| NGF, BGF | `NFA_total` bzw. `GFA_total` in m². Bei spezifischen Werten Flächenbezug, Zeitbasis und Energieart mitführen. Eine leere Einheit ist nicht automatisch dimensionslos. |
| u, c | [Zonen](models/thermal.md) ohne bzw. mit aktiver Kühlung. Beide können heizen. `NFAfrac_u` und `NFAfrac_c` beziehen sich auf die Gesamt-NGF, die vier `Vent_share_*` auf das Nettovolumen `NFV_total`. |
| Leistung, Energie, Zustand | W/m² × Δt in h ergibt Wh/m². Die Stundenformeln setzen häufig Δt = 1 h voraus. `Ti0*` bezeichnet den Beginn, `Ti_final_*` das Ende der Stunde. |
| Heiz- und Kühlenergie | In [SIM und OUT](models/hvac.md) jeweils Bilanzgrenze und Vorzeichen nachverfolgen. `Qc_from_room_min` ist eine positive Anforderung, `QC_total_final` ein negativer Beitrag zum Raum. |
| Flexibilität | [Anforderung, Potenzial und Lieferung](models/flexibility.md) auseinanderhalten. `SOC_preheat_u`, `SOC_preheat_c` und `SOC_precool_c` sind dimensionslose Temperaturpositionen im Sollwertband. |

[Ergebnisse](../website/results.qmd#kennzahlen) und [Deklaration](../website/declaration.qmd) getrennt prüfen.

- PV-Eigenverbrauch bezieht sich auf Erzeugung, Energie-Autonomie auf Bedarf. Bezug, Eigenverbrauch, Speicher und externe Mobilitätsladung sauber abgrenzen. kW und kWh unterscheiden.
- `PEI_balance` in `OUT.csv` nachschlagen. Konversions- und Kontextfaktoren sowie Vorzeichen beachten. Eine Plot-Annotation aus sichtbaren Beiträgen kann vom gespeicherten Saldo abweichen.
- THG mit Zeitraum, Fläche, Bau, Betrieb, Mobilität, Gutschriften und Budget ausweisen, soweit enthalten. `reporting.gwp_ee` und `gwp_ee_detail` haben unterschiedliche Grenzen, siehe `src/pexl/reporting/__init__.py`. Fehlende Werte nicht mit Null gleichsetzen.
