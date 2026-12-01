# Ergebnis der Bereinigung

Aktive Grafiken: website/illustrations/<thema>. Archiv: docs/website/archive.
Build und DE/EN-Verweise sind umgestellt; media wird nicht mehr erzeugt.

Die frühere Seite assessment-explained ist inzwischen ein Quick-Check-Explorer.
Deshalb stehen Bilanzschema und Systemgrenzen gemeinsam auf declaration.

Neu sichtbar:
- research: nationales Bilanzmodell (DE/EN), drei Säulen.
- declaration: Systemgrenzen und Bilanzschema.
- results: erläuterte Energiebeispielbilanz.
- climate: erläuterte THG-Beispielbilanz und SVG-Absenkpfade statt Rasterkopie.
- model: SVG-Energiemodell statt Rasterkopie.

Archiviert bleiben nicht fachlich zuordenbare Beispielwerte, historische
Entwicklungsgrafiken, alternative/überholte Systemgrafiken und ersetzte Screenshots.
Für die neue Einbindung wurde im Bilanzschema nur die kumulierte Budgetperiode
von „Bis 2050“ auf „2025–2075“ korrigiert, entsprechend der bestehenden
Ökobilanz-Erklärung. Der Absenkpfad 2050 und die fachlichen Referenzwerte bleiben
erhalten und sind im Seitentext erläutert. Keine Berechnungslogik geändert.

Die folgende Liste ist die historische Inventur und Zuordnung vor der Umsetzung;
ersetzte energy-model.png, decarbonisation.png, bilanz_thg.svg, dichtekurve.png,
konversionsfaktoren_schema.png, verkehrsgueteklasse.png und die alten Importdialoge
liegen inzwischen ebenfalls im Archiv.

---

# Umsetzung der Bildbibliothek (01.12.2026)

Die folgende Inventur dokumentiert den Stand VOR der Bereinigung. Aktuelle Ablage: website/illustrations nach Themen; nicht verwendete Altgrafiken: docs/website/archive. Keine parallele media-Kopierbibliothek mehr.

# Grafiken-Inventur und redaktioneller Vorschlag

Stand: 01.12.2026. Geprüft wurden die lokalen QMD-Quellen einschließlich englischer
Seiten und Includes, die Ressourcenregel in Quarto und die Kopierlogik in
scripts/website_assets.py. Dies belegt die Verwendung im aktuellen lokalen
Website-Stand, nicht den Zustand des zuletzt veröffentlichten Builds.

## Ablageentscheidung als Vorschlag

- Website-Grafiken einschließlich ihrer bearbeitbaren SVG-Quellen thematisch in
  website/illustrations/ halten. Originalaufnahmen daneben eindeutig als Quellen
  kennzeichnen; eingebettete Originale sind nicht ungenutzter Ballast.
- website/media/ derzeit als bestehende Build-Ausgabe behandeln. Das Skript
  kopiert 14 Handbuchbilder von docs/website/ nach media/manual/, dazu Logo und
  weitere Bilder. Eine Umstellung muss Quellpfade, Kopierlogik und DE/EN-Verweise
  gemeinsam ändern. Keine Dateien isoliert löschen.
- docs/website/ nach einer abgestimmten Migration auf Original-/Archivmaterial
  beschränken; keine zweite laufend gepflegte Website-Grafiksammlung.
- Aktuell keine Ordnerbereinigung oder Umstellung des Builds vorgenommen.

## Priorisierte Einbindung

| Priorität | Grafik | Empfohlene Seite / Vorgehen |
|---|---|---|
| 1 | bilanzschema.svg | assessment-explained.qmd: Überblick vor der Erläuterung der Bilanz; declaration.qmd darauf verlinken. Vorher Zahlen-/Zeitbezug prüfen: Grafik enthält 320 kg, bis 2050 und Faktor Null. |
| 1 | nationales-bilanzmodell-de/en.svg | research.qmd: neuer Abschnitt zur Herleitung der Zielwerte; assessment-explained.qmd verweist dorthin. |
| 1 | standard_systemgrenzen.svg | declaration.qmd: Abgrenzung PEQ, PEQ+M und KN PEQ; fachlich und farblich mit Bilanzschema zusammenführen. |
| 1 | energiebilanz_erklaert.svg | results.qmd: Energiekennzahlen anhand einer erläuterten Beispielbilanz. Beispielstand und Werte kenntlich machen. |
| 1 | emissionsbilanz_erklaert.svg | assessment-explained.qmd bzw. climate.qmd: THG-Budget und Emissionen; Zahlen und Bezugszeitraum vor Verwendung prüfen. |
| 2 | energiemodel_betrieb.svg | model.qmd: prüfen, ob als lesbarere Vektorfassung statt energy-model.png geeignet; keine doppelte Vollgrafik. |
| 2 | bilanz_mobilitaet.svg | mobility-analysis.qmd: nur als Ergänzung zur Unterscheidung Laden/Bilanz/Budget; mit vorhandenen mobility/balances-de/en.svg vergleichen. |
| 2 | bilanz_thg.svg | climate.qmd: Lebenszyklus und biogener Kohlenstoff; Bilanzregeln und Zeitraum erst prüfen. |
| 2 | absenkpfade.svg | climate.qmd bzw. research.qmd: dynamische Faktoren; Datengrundlage, Jahr und Legende ergänzen. |
| 2 | verkehrsleisting.svg | mobility.qmd: Einfluss von Standort/ÖV auf Verkehrsleistung; Datenquelle/Toolversion prüfen und Dateinamen berichtigen. |
| 2 | beispiele.svg | examples.qmd: nur mit zuordenbaren Projekten und belegtem Berechnungsstand. |
| 3 | peq_saeulen.svg | research.qmd: Effizienz, lokale Erneuerbare, Flexibilität; ggf. kompakte Ergänzung. |
| 3 | standard_mit_sauelen.svg | Inhalt überschneidet sich mit Säulen/Systemgrenzen; eine klare Grafik auswählen statt alle einzubauen. |
| 3 | journey.svg | about.qmd: Entwicklungsgeschichte; zeitlich aktualisieren. |
| 3 | dashboard_banner_tiles.png, dashboard_screenshot.png | excel-dashboard.qmd: gegen bereits eingebundene Bedienansichten prüfen; nur bei zusätzlichem Erklärwert. |
| 3 | dichtekurve.png, konversionsfaktoren_schema.png | assessment-explained.qmd: Kontextfaktoren bzw. Umrechnung; Beschriftung/Quelle prüfen. |
| 3 | deklaration_bilanzgrenzen.png | Redundant zu standard_systemgrenzen.svg möglich; keine parallele Ablage ohne Mehrwert. |
| 3 | verkehrsgueteklasse.png | mobility.qmd: mögliche Ergänzung zur Standortwahl; gegen vorhandene Eingabegrafik prüfen. |

Die Empfehlungen zur fachlichen Eignung sind Vorschläge, keine Bestätigung der
Aktualität aller Kennwerte. Keine automatische Einbindung dieser Sammlung.

## Tatsächliche Referenzen je Datei

„Keine direkte QMD-Referenz“ heißt nicht automatisch löschbar: Originalbilder
können in SVG eingebettet sein, Dateien können Build-Quellen sein oder nur als
Quarto-Ressourcen mitkopiert werden. DE und EN sind getrennt aufgeführt.

| Datei | Direkte QMD-Verwendung |
|---|---|
| docs/website/absenkpfade.svg | Keine direkte QMD-Referenz |
| docs/website/beispiele.svg | Keine direkte QMD-Referenz |
| docs/website/bilanz_mobilitaet.svg | Keine direkte QMD-Referenz |
| docs/website/bilanz_thg.svg | Keine direkte QMD-Referenz |
| docs/website/dashboard_banner_tiles.png | Keine direkte QMD-Referenz |
| docs/website/dashboard_screenshot.png | Keine direkte QMD-Referenz |
| docs/website/decarbonisation.png | Keine direkte QMD-Referenz |
| docs/website/deklaration_bilanzgrenzen.png | Keine direkte QMD-Referenz |
| docs/website/deklarationen.svg | Keine direkte QMD-Referenz |
| docs/website/dichtekurve.png | Keine direkte QMD-Referenz |
| docs/website/dispatch.png | Keine direkte QMD-Referenz |
| docs/website/dynamic-assessment.png | Keine direkte QMD-Referenz |
| docs/website/emissionsbilanz_erklaert.svg | Keine direkte QMD-Referenz |
| docs/website/energiebilanz_erklaert.svg | Keine direkte QMD-Referenz |
| docs/website/energiemodel_betrieb.svg | Keine direkte QMD-Referenz |
| docs/website/energy-model.png | Keine direkte QMD-Referenz |
| docs/website/excel-dashboard.png | Keine direkte QMD-Referenz |
| docs/website/excel-overview.png | Keine direkte QMD-Referenz |
| docs/website/ihr_weg_zum_peq.svg | Keine direkte QMD-Referenz |
| docs/website/journey.svg | Keine direkte QMD-Referenz |
| docs/website/konversionsfaktoren_schema.png | Keine direkte QMD-Referenz |
| docs/website/lifecycle.png | Keine direkte QMD-Referenz |
| docs/website/logo.png | Keine direkte QMD-Referenz |
| docs/website/mobility-boundary.png | Keine direkte QMD-Referenz |
| docs/website/nationales_bilanzmodell.svg | Keine direkte QMD-Referenz |
| docs/website/operational-emissions.png | Keine direkte QMD-Referenz |
| docs/website/peq_saeulen.svg | Keine direkte QMD-Referenz |
| docs/website/presets.png | Keine direkte QMD-Referenz |
| docs/website/programmteam.svg | Keine direkte QMD-Referenz |
| docs/website/quick-start.png | Keine direkte QMD-Referenz |
| docs/website/schleife.svg | Keine direkte QMD-Referenz |
| docs/website/standard_mit_sauelen.svg | Keine direkte QMD-Referenz |
| docs/website/standard_systemgrenzen.svg | Keine direkte QMD-Referenz |
| docs/website/thermal-model.png | Keine direkte QMD-Referenz |
| docs/website/tool-workflow.png | Keine direkte QMD-Referenz |
| docs/website/variant-comparison.png | Keine direkte QMD-Referenz |
| docs/website/verkehrsgueteklasse.png | Keine direkte QMD-Referenz |
| docs/website/verkehrsleisting.svg | Keine direkte QMD-Referenz |
| website/illustrations/balances/nationales-bilanzmodell-de.svg | Keine direkte QMD-Referenz |
| website/illustrations/balances/nationales-bilanzmodell-en.svg | Keine direkte QMD-Referenz |
| website/illustrations/bilanzschema.gif | Keine direkte QMD-Referenz |
| website/illustrations/bilanzschema.svg | Keine direkte QMD-Referenz |
| website/illustrations/deklarationen.svg | website/projekte-nachweisen.qmd<br>website/en/projekte-nachweisen.qmd |
| website/illustrations/flexibility-study.png | website/flexibility.qmd<br>website/en/flexibility.qmd |
| website/illustrations/hvac/heizung-original.png | Keine direkte QMD-Referenz |
| website/illustrations/hvac/heizung.svg | website/hvac.qmd<br>website/en/hvac.qmd |
| website/illustrations/hvac/kuehlung-original.png | Keine direkte QMD-Referenz |
| website/illustrations/hvac/kuehlung.svg | website/hvac.qmd<br>website/en/hvac.qmd |
| website/illustrations/hvac/lueftung-original.png | Keine direkte QMD-Referenz |
| website/illustrations/hvac/lueftung.svg | website/hvac.qmd<br>website/en/hvac.qmd |
| website/illustrations/ihr_weg_zum_peq.svg | website/projekte-nachweisen.qmd<br>website/en/projekte-nachweisen.qmd |
| website/illustrations/logo.png | Keine direkte QMD-Referenz |
| website/illustrations/migration/export.png | website/migration.qmd<br>website/en/migration.qmd |
| website/illustrations/migration/import-auswahl.png | Keine direkte QMD-Referenz |
| website/illustrations/migration/import-fertig.png | website/migration.qmd<br>website/en/migration.qmd |
| website/illustrations/migration/import-pv.png | Keine direkte QMD-Referenz |
| website/illustrations/migration/import.png | website/migration.qmd<br>website/en/migration.qmd |
| website/illustrations/migration/simulation.png | website/migration.qmd<br>website/en/migration.qmd |
| website/illustrations/migration/varianten.png | website/migration.qmd<br>website/en/migration.qmd |
| website/illustrations/mobility/balances-de.svg | website/mobility.qmd |
| website/illustrations/mobility/balances-en.svg | website/en/mobility.qmd |
| website/illustrations/mobility/calculation-de.svg | website/mobility.qmd |
| website/illustrations/mobility/calculation-en.svg | website/en/mobility.qmd |
| website/illustrations/mobility/inputs-charging.svg | website/mobility.qmd<br>website/en/mobility.qmd |
| website/illustrations/mobility/inputs-location.svg | website/mobility.qmd<br>website/en/mobility.qmd |
| website/illustrations/mobility/inputs-thresholds.svg | website/mobility.qmd<br>website/en/mobility.qmd |
| website/illustrations/mobility/inputs-vehicles.svg | website/mobility.qmd<br>website/en/mobility.qmd |
| website/illustrations/mobility/source-balances.png | Keine direkte QMD-Referenz |
| website/illustrations/mobility/source-calculation.png | Keine direkte QMD-Referenz |
| website/illustrations/mobility/source-charging.png | Keine direkte QMD-Referenz |
| website/illustrations/mobility/source-location.png | Keine direkte QMD-Referenz |
| website/illustrations/mobility/source-vehicles.png | Keine direkte QMD-Referenz |
| website/illustrations/mobility-results.png | website/mobility-analysis.qmd<br>website/en/mobility-analysis.qmd |
| website/illustrations/mobprofiles.png | website/mobility.qmd<br>website/en/mobility.qmd |
| website/illustrations/named-ranges/developer-sheets.png | Keine direkte QMD-Referenz |
| website/illustrations/named-ranges/developer-sheets.svg | website/simulation-variables.qmd<br>website/en/simulation-variables.qmd |
| website/illustrations/named-ranges/name-box.png | Keine direkte QMD-Referenz |
| website/illustrations/named-ranges/name-box.svg | website/simulation-variables.qmd<br>website/en/simulation-variables.qmd |
| website/illustrations/peq-stufen.png | website/index.qmd<br>website/en/index.qmd |
| website/illustrations/programmteam.svg | website/projekte-nachweisen.qmd<br>website/en/projekte-nachweisen.qmd |
| website/illustrations/pv/profile-original.png | Keine direkte QMD-Referenz |
| website/illustrations/pv/profile.svg | website/pv.qmd<br>website/en/pv.qmd |
| website/illustrations/pv/skalierung-original.png | Keine direkte QMD-Referenz |
| website/illustrations/pv/skalierung.svg | website/pv.qmd<br>website/en/pv.qmd |
| website/illustrations/quick-start.png | Keine direkte QMD-Referenz |
| website/illustrations/ribbon/development.png | website/excel-navigation.qmd<br>website/en/excel-navigation.qmd |
| website/illustrations/ribbon/legacy.png | website/excel-navigation.qmd<br>website/en/excel-navigation.qmd |
| website/illustrations/ribbon/start.png | website/excel-navigation.qmd<br>website/en/excel-navigation.qmd |
| website/illustrations/ribbon/variants.png | website/excel-navigation.qmd<br>website/variants.qmd<br>website/en/excel-navigation.qmd<br>website/en/variants.qmd |
| website/illustrations/ribbon/verification.png | website/excel-navigation.qmd<br>website/en/excel-navigation.qmd |
| website/illustrations/ribbon1.12.7.png | Keine direkte QMD-Referenz |
| website/illustrations/ribbon1.14.1_dev.png | Keine direkte QMD-Referenz |
| website/illustrations/schleife.svg | website/excel-overview.qmd<br>website/en/excel-overview.qmd |
| website/illustrations/stadtwien.png | website/about.qmd<br>website/en/about.qmd |
| website/illustrations/thermal_model.svg | Keine direkte QMD-Referenz |
| website/illustrations/thermisches_modell.svg | website/envelope.qmd<br>website/en/envelope.qmd |
| website/illustrations/userflexmodel.svg | website/systems.qmd<br>website/en/systems.qmd |
| website/illustrations/variants/project-import.png | Keine direkte QMD-Referenz |
| website/illustrations/variants/project-import.svg | website/migration.qmd<br>website/variants.qmd<br>website/en/migration.qmd<br>website/en/variants.qmd |
| website/illustrations/variants/pv-import.png | Keine direkte QMD-Referenz |
| website/illustrations/variants/pv-import.svg | website/migration.qmd<br>website/en/migration.qmd |
| website/illustrations/variants/save.png | Keine direkte QMD-Referenz |
| website/illustrations/variants/save.svg | website/variants.qmd<br>website/en/variants.qmd |
| website/illustrations/workbook/overview-de.svg | website/excel-overview.qmd |
| website/illustrations/workbook/overview-en.svg | website/en/excel-overview.qmd |
| website/media/components.png | website/climate.qmd<br>website/components.qmd<br>website/en/climate.qmd<br>website/en/components.qmd |
| website/media/logo.png | website/index.qmd<br>website/en/index.qmd |
| website/media/manual/decarbonisation.png | website/climate.qmd<br>website/en/climate.qmd |
| website/media/manual/dispatch.png | website/systems.qmd<br>website/en/systems.qmd |
| website/media/manual/dynamic-assessment.png | website/systems.qmd<br>website/en/systems.qmd |
| website/media/manual/energy-model.png | website/model.qmd<br>website/en/model.qmd |
| website/media/manual/excel-dashboard.png | website/excel-dashboard.qmd<br>website/en/excel-dashboard.qmd |
| website/media/manual/excel-overview.png | Keine direkte QMD-Referenz |
| website/media/manual/lifecycle.png | website/climate.qmd<br>website/model.qmd<br>website/en/climate.qmd<br>website/en/model.qmd |
| website/media/manual/mobility-boundary.png | Keine direkte QMD-Referenz |
| website/media/manual/operational-emissions.png | website/climate.qmd<br>website/en/climate.qmd |
| website/media/manual/presets.png | website/presets.qmd<br>website/en/presets.qmd |
| website/media/manual/quick-start.png | website/excel-overview.qmd<br>website/en/excel-overview.qmd |
| website/media/manual/thermal-model.png | website/excel-dashboard.qmd<br>website/en/excel-dashboard.qmd |
| website/media/manual/tool-workflow.png | website/excel-navigation.qmd<br>website/en/excel-navigation.qmd |
| website/media/manual/variant-comparison.png | website/comparison.qmd<br>website/en/comparison.qmd |
| website/media/mobility.png | Keine direkte QMD-Referenz |

## Byte-identische Kopien

- docs/website/decarbonisation.png = website/media/manual/decarbonisation.png
- docs/website/deklarationen.svg = website/illustrations/deklarationen.svg
- docs/website/dispatch.png = website/media/manual/dispatch.png
- docs/website/dynamic-assessment.png = website/media/manual/dynamic-assessment.png
- docs/website/energy-model.png = website/media/manual/energy-model.png
- docs/website/excel-dashboard.png = website/media/manual/excel-dashboard.png
- docs/website/excel-overview.png = website/media/manual/excel-overview.png
- docs/website/ihr_weg_zum_peq.svg = website/illustrations/ihr_weg_zum_peq.svg
- docs/website/lifecycle.png = website/media/manual/lifecycle.png
- docs/website/logo.png = website/illustrations/logo.png = website/media/logo.png
- docs/website/mobility-boundary.png = website/media/manual/mobility-boundary.png
- docs/website/operational-emissions.png = website/media/manual/operational-emissions.png
- docs/website/presets.png = website/media/manual/presets.png
- docs/website/programmteam.svg = website/illustrations/programmteam.svg
- docs/website/quick-start.png = website/illustrations/quick-start.png = website/media/manual/quick-start.png
- docs/website/schleife.svg = website/illustrations/schleife.svg
- docs/website/thermal-model.png = website/media/manual/thermal-model.png
- docs/website/tool-workflow.png = website/media/manual/tool-workflow.png
- docs/website/variant-comparison.png = website/media/manual/variant-comparison.png

## Konkret umgesetzt

Eine neue bearbeitbare, zweisprachige SVG-Fassung des nationalen
Allokationsschemas unter website/illustrations/balances/. Die einzige gefundene
Quelldatei namens nationales_bilanzmodell.svg liegt unter docs/website/ und
enthält den Allokationsteil als eingebettetes PNG; sie bleibt unverändert.
Die neue Fassung bildet diesen Teil als Vektorgrafik ab, nicht die gesamte
breite Originalfolie mit Österreich-Vergleich.

Farben aus bilanzschema.svg: Gebäude/PEQ im Betrieb #950F53, Mobilität/PEQ+M
#F59C00, flexible EE-Überschüsse #00B050, KN-PEQ-Grenze #3BACBE.
Die verschachtelten Systemgrenzen sind ausdrücklich beschriftet. Die 60/40-
Anteile bleiben als Szenarioangaben aus der Quelle gekennzeichnet.
Einbindung auf Seiten erfolgt erst nach Abstimmung der obigen Platzierungen.

bilanzschema.svg und die neuen SVGs sind von der allgemeinen Git-Ignore-Regel
ausgenommen. Andere bisher ignorierte Quellen müssen vor einer Einbindung
gezielt versioniert werden. Keine Quellgrafiken gelöscht oder verschoben.

## Umgesetzte Pfadänderungen

| Bisher | Jetzt |
|---|---|
| docs/website/absenkpfade.svg | website/illustrations/climate/absenkpfade.svg |
| docs/website/beispiele.svg | docs/website/archive/beispiele.svg |
| docs/website/bilanz_mobilitaet.svg | docs/website/archive/bilanz_mobilitaet.svg |
| docs/website/bilanz_thg.svg | website/illustrations/climate/bilanz_thg.svg |
| docs/website/dashboard_banner_tiles.png | docs/website/archive/dashboard_banner_tiles.png |
| docs/website/dashboard_screenshot.png | docs/website/archive/dashboard_screenshot.png |
| docs/website/decarbonisation.png | website/illustrations/climate/decarbonisation.png |
| docs/website/deklarationen.svg | website/illustrations/declaration/deklarationen.svg |
| docs/website/deklaration_bilanzgrenzen.png | docs/website/archive/deklaration_bilanzgrenzen.png |
| docs/website/dichtekurve.png | website/illustrations/balances/dichtekurve.png |
| docs/website/dispatch.png | website/illustrations/systems/dispatch.png |
| docs/website/dynamic-assessment.png | website/illustrations/systems/dynamic-assessment.png |
| docs/website/emissionsbilanz_erklaert.svg | website/illustrations/balances/emissionsbilanz_erklaert.svg |
| docs/website/energiebilanz_erklaert.svg | website/illustrations/balances/energiebilanz_erklaert.svg |
| docs/website/energiemodel_betrieb.svg | website/illustrations/model/energiemodel_betrieb.svg |
| docs/website/energy-model.png | website/illustrations/model/energy-model.png |
| docs/website/excel-dashboard.png | website/illustrations/dashboard/excel-dashboard.png |
| docs/website/excel-overview.png | docs/website/archive/excel-overview.png |
| docs/website/ihr_weg_zum_peq.svg | website/illustrations/declaration/ihr_weg_zum_peq.svg |
| docs/website/journey.svg | docs/website/archive/journey.svg |
| docs/website/konversionsfaktoren_schema.png | website/illustrations/balances/konversionsfaktoren_schema.png |
| docs/website/lifecycle.png | website/illustrations/climate/lifecycle.png |
| docs/website/logo.png | website/illustrations/branding/logo.png |
| docs/website/mobility-boundary.png | docs/website/archive/mobility-boundary.png |
| docs/website/nationales_bilanzmodell.svg | docs/website/archive/nationales_bilanzmodell.svg |
| docs/website/operational-emissions.png | website/illustrations/climate/operational-emissions.png |
| docs/website/peq_saeulen.svg | website/illustrations/declaration/peq_saeulen.svg |
| docs/website/presets.png | website/illustrations/presets/presets.png |
| docs/website/programmteam.svg | website/illustrations/declaration/programmteam.svg |
| docs/website/quick-start.png | website/illustrations/workflow/quick-start.png |
| docs/website/schleife.svg | website/illustrations/workflow/schleife.svg |
| docs/website/standard_mit_sauelen.svg | docs/website/archive/standard_mit_sauelen.svg |
| docs/website/standard_systemgrenzen.svg | website/illustrations/declaration/standard_systemgrenzen.svg |
| docs/website/thermal-model.png | website/illustrations/model/thermal-model.png |
| docs/website/tool-workflow.png | website/illustrations/workflow/tool-workflow.png |
| docs/website/variant-comparison.png | website/illustrations/examples/variant-comparison.png |
| docs/website/verkehrsgueteklasse.png | website/illustrations/mobility/verkehrsgueteklasse.png |
| docs/website/verkehrsleisting.svg | docs/website/archive/verkehrsleisting.svg |
| website/illustrations/bilanzschema.gif | docs/website/archive/bilanzschema.gif |
| website/illustrations/bilanzschema.svg | website/illustrations/balances/bilanzschema.svg |
| website/illustrations/deklarationen.svg | website/illustrations/declaration/deklarationen.svg |
| website/illustrations/flexibility-study.png | website/illustrations/flexibility/flexibility-study.png |
| website/illustrations/ihr_weg_zum_peq.svg | website/illustrations/declaration/ihr_weg_zum_peq.svg |
| website/illustrations/logo.png | website/illustrations/branding/logo.png |
| website/illustrations/mobility-results.png | website/illustrations/mobility/mobility-results.png |
| website/illustrations/mobprofiles.png | website/illustrations/mobility/mobprofiles.png |
| website/illustrations/peq-stufen.png | website/illustrations/standard/peq-stufen.png |
| website/illustrations/programmteam.svg | website/illustrations/declaration/programmteam.svg |
| website/illustrations/quick-start.png | website/illustrations/workflow/quick-start.png |
| website/illustrations/ribbon1.12.7.png | docs/website/archive/ribbon1.12.7.png |
| website/illustrations/ribbon1.14.1_dev.png | docs/website/archive/ribbon1.14.1_dev.png |
| website/illustrations/schleife.svg | website/illustrations/workflow/schleife.svg |
| website/illustrations/stadtwien.png | website/illustrations/branding/stadtwien.png |
| website/illustrations/thermal_model.svg | docs/website/archive/thermal_model.svg |
| website/illustrations/thermisches_modell.svg | website/illustrations/model/thermisches_modell.svg |
| website/illustrations/userflexmodel.svg | website/illustrations/systems/userflexmodel.svg |
| website/media/components.png | website/illustrations/components/components.png |
| website/media/logo.png | website/illustrations/branding/logo.png |
| website/media/mobility.png | docs/website/archive/mobility.png |
| website/media/manual/decarbonisation.png | website/illustrations/climate/decarbonisation.png |
| website/media/manual/dispatch.png | website/illustrations/systems/dispatch.png |
| website/media/manual/dynamic-assessment.png | website/illustrations/systems/dynamic-assessment.png |
| website/media/manual/energy-model.png | website/illustrations/model/energy-model.png |
| website/media/manual/excel-dashboard.png | website/illustrations/dashboard/excel-dashboard.png |
| website/media/manual/excel-overview.png | docs/website/archive/excel-overview.png |
| website/media/manual/lifecycle.png | website/illustrations/climate/lifecycle.png |
| website/media/manual/mobility-boundary.png | docs/website/archive/mobility-boundary.png |
| website/media/manual/operational-emissions.png | website/illustrations/climate/operational-emissions.png |
| website/media/manual/presets.png | website/illustrations/presets/presets.png |
| website/media/manual/quick-start.png | website/illustrations/workflow/quick-start.png |
| website/media/manual/thermal-model.png | website/illustrations/model/thermal-model.png |
| website/media/manual/tool-workflow.png | website/illustrations/workflow/tool-workflow.png |
| website/media/manual/variant-comparison.png | website/illustrations/examples/variant-comparison.png |
