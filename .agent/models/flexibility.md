# Thermische Flexibilität

## Bestehender Rechenweg

Stand 1.14.5_dev. [IN](../../data/schemas/1.14.5_dev/IN.csv) wählt Profile und Betriebsparameter. Die [SIM-Formeln](../../data/schemas/1.14.5_dev/SIM.csv) verbinden die thermischen Anforderungen mit der elektrischen Deckung. Die tatsächliche Abgabe verändert die [Temperatur der nächsten Stunde](thermal.md#zustandsübergang-in-sim2).

1. **Betriebsgrenzen.** `is_heating_period` und `is_cooling_period` folgen den ausgewählten Monaten. `Tsetheat_flex` liegt um `flex_heat_dT` über `Tsetheat_min`, `Tsetcool_flex` um `flex_cool_dT` unter `Tsetcool_max`. Für Vorheizen oder Vorkühlen die jeweils andere Betriebsperiode mitprüfen.
2. **Raum und Anlage.** Aus freier Temperatur, Sollwert und Kapazität ergibt sich im Stundenmodell die Wärmemenge bis zur jeweiligen Grenze. Der Mindestbedarf belegt einen Teil der verfügbaren Leistung. Für zusätzliche Wärme `Qh_to_room_flex`, Abwärme, `FLEX_choice_heat_system` und die Restleistung des gewählten Erzeugers prüfen. Für Kälte `Qc_from_room_min`, `Qc_from_room_flex` und `FLEX_choice_cool_system` getrennt verfolgen.
3. **Elektrisches Angebot.** `FLEX_signal_name` bestimmt über `flex_Signals_selected_column` das Profil in `Signals`. In SIM gilt `VRGrid_potential = FLEX_is_used · FLEX_grid_maxpower_Wm2 · Signal`. Das Signal steuert die verfügbare flexible Netzleistung. Auch bei Signal null sind Mindestversorgung und je nach Einstellungen PV-Flexbetrieb möglich.
4. **Tatsächliche Nutzung.** Beispiel System 1. `Qh_flex_1el_potential` wird in `Eh_el1_flex_potential` umgerechnet. `PV_to_Eh_flex_1el` und `VRGrid_to_Eh_flex_1el` ergeben `Eh_flex_1el_final`. Der realisierte Anteil am elektrischen Potenzial bestimmt `Qh_flex_1el_final`. Erst die [verteilte Lieferung](hvac.md) geht in `Ti_final_uncooled` und `Ti_final_cooled` ein.

## Unterschiedliche Regelungsfragen

| Eingriff | Was sich physikalisch ändert | Einordnung |
|---|---|---|
| Flexsignal oder PV-Überschuss | Elektrisches Angebot für zusätzliche Ladung | In SIM vorhanden |
| Sollwertprofil, etwa Nachtabsenkung | Raumseitige Anforderung bei gegebenem Zustand | Konzept [#219](https://github.com/simonschaluppe/peexcel/issues/219) |
| Leistungsgrenze oder Sperre | Verfügbare Erzeugerleistung, auch für den Mindestbedarf | Konzept [#219](https://github.com/simonschaluppe/peexcel/issues/219) |
| Fahrplan nach Klein | Geplante Leistung kann bei verschwindendem momentanen Bedarf positiv sein | Konzept [#210](https://github.com/simonschaluppe/peexcel/issues/210), Verteilung auf u/c offen |

Ein normierter Wert von 0,5 kann je nach Regelung die halbe Leistung erlauben oder sie gezielt anfordern. Bei der Analyse stets klären, was das Profil steuert, welche Leistung als Bezugsgröße dient und ob zusätzliche thermische Deckung zulässig ist.

## Aussagekraft für Lehre und Forschung

- Referenz und Eingriff mit gleichem Wetter, Nutzung, Anlagengrenzen und dokumentierten Anfangszuständen vergleichen. Ein identischer Leistungsfahrplan und ein identisches Komfortband beantworten verschiedene Fragen. Sommer und Winter getrennt untersuchen.
- `SOC_preheat_u`, `SOC_preheat_c` und `SOC_precool_c` zeigen die Position im Temperaturband. Bei Bandbreite null ist der Fehlerersatz 0 kein Nachweis eines leeren Speichers. Für die Speicheränderung in 1R1C bei gleichem C die Temperaturdifferenz zum Referenzlauf mit C multiplizieren und die Zonenflächen beachten.
- Je Zone Zeit bis zur Grenzverletzung und Komfortgradstunden gegenüber demselben zulässigen Band auswerten. Vorziehen, Entlastung während der Sperre, Nachholenergie und Leistungsspitze danach getrennt ausweisen. Strom am Erzeuger und Netzbezug nach PV und Batterie unterscheiden. Bis zu vergleichbaren Speicherzuständen auswerten oder Restenergie angeben.
- `thermal_time_constant_h` in [OUT](../../data/schemas/1.14.5_dev/OUT.csv) ist eine Abschätzung aus effektiver Kapazität und mittleren Verlustleitwerten. Die reale Sperrdauer hängt auch von Wetter, Gewinnen und Startzustand ab. Unterschiede der zeitverzögerten Abgabe aus aktivierten Bauteilen sind mit den heutigen Raumleistungsgrenzen allein nicht identifizierbar. Die Modellwahl bleibt in [#410](https://github.com/simonschaluppe/peexcel/issues/410) offen.

[Stundenvergleich](../testing.md#zonenbilanz) · [Flexibilität in der Wissensplattform](../../website/flexibility.qmd#signal-response)
