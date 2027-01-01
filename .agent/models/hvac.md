# Raum, Anlage und Energieflüsse

Geprüft an 1.14.5_dev. Den Pfad über [IN](../../data/schemas/1.14.5_dev/IN.csv), [SIM](../../data/schemas/1.14.5_dev/SIM.csv) und [OUT](../../data/schemas/1.14.5_dev/OUT.csv) verfolgen. Eine Variante bildet eine gemeinsame Versorgungssituation ab. Die beiden [Zonen](thermal.md) haben getrennte Temperaturen und teilen sich die Heizleistung.

## Vom Bedarf zur Lieferung

| Schritt | Heizen | Kühlen |
|---|---|---|
| Raum | `dT_heating_*` aus freier Temperatur und Sollwert. `Qh_to_room_uncooled_min` und `Qh_to_room_cooled_min` sind bereits durch Periode und Raumleistung begrenzt. | `Qc_from_room_min` und `Qc_from_room_flex` beziehen sich nur auf c. |
| Bezugsfläche | `Qh_to_room_min` gewichtet spezifische Zonenanforderungen mit `NFAfrac_u/c` (SIM2 H4:I4). Die Heizkaskade rechnet pro m² Gesamt-NGF. | Kältekaskade pro m² gekühlter NGF. Beim Übergang zur Gesamt-NGF genau einmal mit `NFAfrac_c` gewichten. |
| Mindestdeckung | `Qh_min_wasteheat` → `Qh_min_1el` → `Qh_min_2th` → `Qh_min_3el` → `Qh_min_4th` | `Qc_min_0fc` → `Qc_min_1el` → `Qc_min_2th` → `Qc_min_3el` |
| Zusätzliche Abgabe | `Qh_wasteheat_flex` und elektrische Flexpotenziale, begrenzt durch die [Stromdeckung](flexibility.md) | `Qc_flex_1el`, `Qc_flex_3el` und tatsächliche Stromdeckung |
| Raumseitiges Ergebnis | `Qh_min_excl_distr_losses` und gelieferte Flexwärme ergeben `Qh_total_final`. `Qh_u` und `Qh_c` gehen in die jeweiligen Temperaturen ein. | `Qc_min_excl_losses` und `Qc_flex_excl_losses` ergeben `QC_total_final`. Der Entzug hat hier negatives Vorzeichen. |

`QHmax_room_m2` und `QCmax_room_m2` begrenzen die Übergabe am Raum. Die Erzeuger haben eigene Leistungsgrenzen. Das Preset `emission_system` enthält Raumleistungsgrenzen, etwa 25/20 W/m² für Bauteilaktivierung und 40/30 W/m² für Fußbodenheizung. Daraus folgt noch keine zeitverzögerte Wärmeabgabe.

## Was die heutige Rückverteilung voraussetzt

Für die bedarfsgeführte Heizung werden Mindest- und Flexanteil getrennt nach ihrem jeweiligen spezifischen Zonenbedarf zurückverteilt. Beispiel für den Mindestanteil in u bei positivem Gesamtbedarf, jeweils in Wh/m² der angegebenen Fläche.

```text
Qh_to_room_min = NFAfrac_u · Qh_to_room_uncooled_min
               + NFAfrac_c · Qh_to_room_cooled_min
Mindestlieferung_u = Qh_min_excl_distr_losses · Qh_to_room_uncooled_min / Qh_to_room_min
```

In der Rückverteilung keinen zweiten Flächenfaktor einsetzen. Die Formel für c folgt analog. Die aktuellen `Qh_u/c` berücksichtigen für den flexiblen Anteil die beiden elektrischen Lieferungen. Beim Abgleich mit `Qh_total_final` auch `Qh_flex_wasteheat_final` beachten. `waste_heat_potential` ist im geprüften Schema null.

Bei Bedarf null gibt der entsprechende `IFERROR`-Term null zurück. Für eine vorgegebene Lieferung trotz Bedarf null ist die Verteilung offen ([#210](https://github.com/simonschaluppe/peexcel/issues/210)). Energieerhaltung allein legt die Zuteilung nicht fest. Unterschiedliche Abgabewege einzelner Erzeuger wären aus der summierten Lieferung allein nicht rekonstruierbar.

## Bilanzgrenzen bis OUT

- `Qhed_*` und `Qced_*` enthalten Verteilverluste. Als Beispiel enthält `Eh_min_1el` den Faktor `(1 + QH_distr_loss_1el) · (QH_generation_eff_1el + QH_aux_el_to_th_1el)`. COP, Kehrwert und Hilfsstrom auseinanderhalten. Hilfsstrom bei einer Aufschlüsselung nur einmal zählen.
- `Ec_min_1el` und `Ec_el1_flex_potential` enthalten bereits den gekühlten Flächenanteil. Bei FreeCooling, thermischer Kälte, Hilfsenergie und `Qenv_c_*` die Umrechnung je Pfad nachverfolgen. Für Verluste die Einbeziehung von Abwärme und FreeCooling sowie die Vorzeichen auf beiden Seiten prüfen.
- OUT bildet `QH` aus beiden flächengewichteten Zonenwerten und `QC` aus `QC_c · NFAfrac_c`. `QH_min_u` summiert die Anforderung. `QH_flex_u` zieht diese von der Lieferung ab. Bei Unterdeckung kann eine negative Differenz entstehen. Dasselbe Prinzip für c und die saisonalen Werte prüfen.

[Stündliche Kontrollen](../testing.md#zonenbilanz) · [Heizung](../../website/hvac.qmd#heizung) · [Kühlung](../../website/hvac.qmd#kuehlung)
