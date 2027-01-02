# Zentrale Bildbibliothek

Aktive Website-Grafiken werden hier nach Themen gepflegt. Deutsche und englische
Seiten verwenden dieselben Originalaufnahmen beziehungsweise sprachspezifische
SVGs. `branding/` enthält Logos, `workflow/` Einstieg und Ablauf,
`declaration/` Nachweis und Systemgrenzen, `balances/` Bilanzgrafiken.
Weitere Themenordner entsprechen den Fachseiten.

Keine zweite media-Kopie: Quarto übernimmt illustrations als Ressource;
website_assets.py kopiert diese Bibliothek nur für abweichende Ausgabeordner.
Nicht verwendete ältere Vorlagen liegen außerhalb der Website unter
docs/website/archive. Originalbilder neben nummerierten SVGs bleiben erhalten.

Das Bilanzschema ist in declaration.qmd und en/declaration.qmd eingebunden.
Die kumulierte Budgetbeschriftung wurde auf 2025–2075 berichtigt; der
Dekarbonisierungspfad bis 2050 bleibt erhalten. Das unveränderte Original
liegt im Archiv. Nationale Bilanzmodelle stehen auf beiden Forschungsseiten.
Die Zahlen aus Schulungsgrafiken werden im Begleittext als Beispiele bzw.
versionsbezogene Referenzen gekennzeichnet.

## Herkunft und bisherige Bearbeitung

Die folgenden Notizen dokumentieren die Herkunft; ältere Pfade sind über die
Inventur in docs/development/website_graphics_audit.md auf die neue Ablage
zurückzuführen.

# Stufengrafik

## Mobilität: zweisprachige Lehrgrafiken (30.11.2026)

`mobility/calculation-de.svg`, `calculation-en.svg`, `balances-de.svg` und
`balances-en.svg` sind editierbare SVG-Quellen. Grundlage sind die vom
Projektverantwortlichen im Chat bereitgestellten Folien, unverändert archiviert
als `mobility/source-calculation.png` und `source-balances.png`.
Die Diagramme sind übersetzt und verdichtet; die räumliche Hierarchie der Originale bleibt erhalten: Datengrundlagen oben, Berechnung mittig, Projekteingaben unten und Bedarf/Deckung innerhalb abgegrenzter Bilanzbereiche rechts;
sie beanspruchen keine pixelgetreue Wiedergabe oder vollständige Formelabbildung.
Die Modellfolie enthält keine sichtbare Toolversionsnummer. Der 70-%-Ansatz wird gemäß den ergänzend gelieferten Bedienansichten als Deklarationsannahme beziehungsweise Grenze ohne zusätzlichen Nachweis erläutert.

Nutzen der vier SVGs: skalierbarer Text, zwei Sprachen und Zusatzinformationen
bei Hover/Tastaturfokus; die vorhandenen Rasterbilder leisten das nicht.
Die SVGs werden direkt gepflegt und mit den bestehenden Quarto-Ressourcen kopiert.
Keine zusätzliche Datenstruktur, öffentliche API, JavaScript-Abhängigkeit oder
Build-Generierung. Bei fachlichen Änderungen beide Sprachpaare abgleichen,
SVG-XML prüfen und Desktop-/schmale Ansicht sowie Tastaturfokus kontrollieren.
Die `<object>`-Einbettung erhält SVG-Interaktion; Direktlinks bieten Großansicht
und Download. Wichtige Aussagen stehen zusätzlich sichtbar im Seitentext.

Der interne Materialplan mit Excel-Vorbereitung und Prüfschritten steht in
`docs/development/mobility_teaching_preparation.md`.


`peq-stufen.png` ist ein Ausschnitt aus Seite 4 von
`docs/PEQ Nachweistool 2026-10-14.pdf`. Die bisherige GitHub-Bildreferenz der README
war bei der visuellen Prüfung nicht erreichbar. Die Originaldarstellung aus der
Schulung erhält Icons, Farben und fachliche Beschriftungen; keine neue Grafiklogik.

Reproduktion mit Poppler aus dem Repository-Verzeichnis:

```powershell
pdftoppm -f 4 -singlefile -scale-to 3200 -x 1440 -y 510 -W 1500 -H 930 -png "docs/PEQ Nachweistool 2026-10-14.pdf" website/illustrations/peq-stufen
```

Die kleine abgeleitete Abbildung wird versioniert, damit normale Website-Builds
keine zusätzliche PDF-Render-Abhängigkeit benötigen. Bei Änderungen an der
Quellfolie den Ausschnitt neu erzeugen, visuell prüfen und gemeinsam aktualisieren.
Die Original-PDF bleibt unverändert und ist auf der Downloadseite verfügbar.


## Forschungsbeispiele und Bediengrafiken

`mobprofiles.png` und `userflexmodel.svg` sind bereitgestellte Originalgrafiken.
`schleife.svg` zeigt den Bearbeitungszyklus. Die drei Deklarationsgrafiken
`deklarationen.svg`, `ihr_weg_zum_peq.svg` und `programmteam.svg` wurden unverändert
aus `docs/website/` übernommen, damit alle Website-Ressourcen im Quarto-Projekt liegen.
Diese Dateien werden als Quellen gepflegt, nicht bei jedem Build neu erzeugt.

Die zwei zusätzlichen PNGs sind feste Ausschnitte aus den vom Autor bereitgestellten
Papern: `flexibility-study.png` aus Schneider et al. (2025), DOI
10.3390/designs9060123, S. 20, Abb. 11; `mobility-results.png` aus Schneider und
Baptista (2025), DOI 10.1109/EEEIC/ICPSEurope64998.2025.11169136, S. 6, Abb. 7.
Sie erhalten Originalachsen und Legenden; deutsche Erläuterungen und Quellenlinks
stehen in den QMD-Seiten. Die Ausschnitte vermeiden unleserliche Ganzseiten und
benötigen keine PDF-Abhängigkeit beim regulären Website-Build. Bei Quellenänderungen
neu ausschneiden, visuell prüfen und Bildunterschriften gemeinsam aktualisieren.
Es gibt kein neues Datenschema und keine aus den Bildern abgeleitete Berechnung.

Reproduktion mit Poppler (PDF-Pfade auf die lokalen Originale setzen):

```powershell
pdftoppm -f 20 -singlefile -scale-to 3000 -x 583 -y 583 -W 1417 -H 817 -png $declarationPdf website/illustrations/flexibility-study
pdftoppm -f 6 -singlefile -scale-to 3000 -x 150 -y 200 -W 1800 -H 1833 -png $mobilityPdf website/illustrations/mobility-results
```

## Migration: Varianten exportieren und importieren

`migration/varianten.png`, `migration/export.png`, `migration/import.png`,
`migration/import-auswahl.png`, `migration/import-pv.png`,
`migration/import-fertig.png` und `migration/simulation.png` sind
unveränderte Screenshots, die der Projektverantwortliche im Chat bereitgestellt
hat. Sie zeigen eine Entwicklungsfassung (`ka_PEQ_Nachweistool_DEV…`); eine genaue
Versionsnummer ist in den Aufnahmen nicht sichtbar. Deshalb wird keine konkrete
Versionsnummer behauptet. Die Reihenfolge und Bildunterschriften stehen in
`website/migration.qmd`.

Die sieben statischen Dateien ergänzen die bisher fehlenden Bedienansichten.
Vorhandene Grafiken zeigen diese Auswahl- und Importbefehle nicht. Es entsteht
kein neues Metadatenschema und keine zusätzliche Build-Abhängigkeit. Bei Änderungen
der Oberfläche die Bilder ersetzen, die Anleitung abgleichen und die gerenderte
Seite einschließlich Vergrößerung prüfen. Der lokale Prüfablauf steht im
Notebook `notebooks/howto_migration_preview.ipynb`.

Export und Import zeigen unterschiedliche Beispielprojekte. Die Abschlussmeldung
nennt eine Quelldatei `ka_examples_v1.09.xlsx`; dies ist keine Versionsangabe
der ausführenden Tool-Arbeitsmappe.

## Redaktionelle Bedienansichten: PV und Haustechnik

Die unveränderten, vom Projektverantwortlichen bereitgestellten PNGs liegen unter
`pv/*-original.png` und `hvac/*-original.png`. Die fünf gleichnamigen SVG-Dateien
zeigen definierte Ausschnitte mit einer separaten Ebene aus Rahmen und nummerierten
Markierungen. Die Original-Pixel werden unverändert eingebettet. Es werden weder
Zellwerte retuschiert noch Bedienelemente erfunden. Die Erläuterungen zu 1–3 stehen
auf der jeweiligen QMD-Seite; Alternativtexte beschreiben die markierten Bereiche.

Erzeugung: `python scripts/website_editorial_figures.py`. Das Skript verwendet nur
die Python-Standardbibliothek. Das Notebook `notebooks/howto_editorial_figures.ipynb`
ruft dieselbe Funktion auf und rendert die betroffenen Seiten. Bei neuen Screenshots
Originale ersetzen, Ausschnitt und Rahmenkoordinaten im Skript anpassen, SVGs neu
bauen und zusammen mit Bildunterschriften visuell prüfen. Die SVGs werden versioniert,
damit normale Quarto-Builds keine zusätzliche Bildaufbereitung benötigen. Die
Originale sind für reproduzierbare Ausschnitte notwendig; bestehende Bilder zeigen
diese konkreten Bedienfelder nicht. Es wird kein neues fachliches Datenschema erzeugt.

Die Aufnahmen zeigen eine Entwicklungsfassung ohne ablesbare genaue Versionsnummer.
Es sind unterschiedliche Beispielkonfigurationen; insbesondere ist die Heizungsaufnahme
nicht das im Text erklärte Fernwärme-/Spitzenlastbeispiel. Die PV-Aufnahme zeigt einen
manuell geänderten Dachflächenanteil, der von der sichtbaren Preset-Bezeichnung abweicht.
Der PV-Import-Ausschnitt zeigt die Profilnamen und ersten Stunden, nicht alle 8.760 Werte.

### Annotierte Mobilitätseingaben – Überarbeitung nach Freigabe

`source-location.png`, `source-vehicles.png` und `source-charging.png` sind die am 30.11.2026 vom Projektverantwortlichen gelieferten Originalaufnahmen. Keine sichtbare bestätigte Versionsnummer. `inputs-location.svg`, `inputs-vehicles.svg`, `inputs-charging.svg` und `inputs-thresholds.svg` betten die unveränderten PNG-Bytes ein und ergänzen ausgeschnittene Ansichten mit nummerierten Rahmen. Keine Retusche oder Änderung von Excel-Werten. Bildtitel, Alternativtexte und nummerierte Erläuterungen werden auf beiden Sprachseiten gepflegt. Kein zusätzlicher Build-Schritt; bei Austausch einer Quelle die zugehörigen Overlays und beide Erläuterungen aktualisieren. SVG-Einbettung entspricht dem vorhandenen Muster der PV-Bediengrafiken.

Die Farbsprache lautet: Blau/Eingabe, Violett gestrichelt/Annahme oder Datengrundlage, Gelb/Berechnung, Grün/Ergebnis. Die Kategorie wird zusätzlich ausgeschrieben. Die Tabellenzugehörigkeit IN ist kein Synonym für Benutzereingabe. Hover- und Fokustexte nennen geprüfte IN-/SIM-/OUT-Kennungen aus Schema 1.13.3; ohne gesicherte Toolversion keine Zelladressen. Bei Änderungen SVG-XML, Kennungen und Originaleinbettung prüfen. Herkunfts- und Bearbeitungsnotizen gehören ausschließlich in diese interne Dokumentation.

## Benannte Bereiche: Navigation zu IN und OUT

`named-ranges/name-box.png` und `developer-sheets.png` sind die am 30.11.2026 gelieferten Originalaufnahmen; eine genaue Toolversion ist nicht sichtbar. Die gleichnamigen SVGs betten die PNG-Bytes unverändert ein und markieren Namensfeld/Zielzelle beziehungsweise Entwicklerblätter-Schaltfläche. Nummerierte Bilder werden in DE und EN mit übersetzten Erläuterungen wiederverwendet. Die vorhandene Rasteransicht allein hebt die Bedienziele nicht hervor; die SVG-Overlays folgen dem bestehenden Muster und benötigen keine neue Build-Abhängigkeit. Bei Oberflächenänderungen Original und Overlay gemeinsam aktualisieren.

## PEXL-Arbeitsdatei: Einführung (01.12.2026)

`workbook/overview-de.svg` und `workbook/overview-en.svg` zeigen die im Chat
freigegebene Übersicht zu Arbeitsmappe, Projekten, Varianten, gemeinsamen Daten
und Import/Export. Grundlage sind die vom Projektverantwortlichen bestätigten
Architekturprinzipien und der im Chat abgenommene Grafikentwurf, angeregt durch
die bereitgestellte Schulungsfolie „Tool overview“. Keine Bedienansicht und
keine Behauptung einer bestimmten Toolversion; eigene Daten sind ausdrücklich
auf unterstützende Funktionen beschränkt.

Die beiden SVGs ermöglichen skalierbare, übersetzte Beschriftungen; die
Schulungsfolie allein bildet den Arbeitsmappenrahmen nicht entsprechend ab.
Sie werden direkt gepflegt, ohne Generator oder neue Build-Abhängigkeit, und
über die vorhandene Quarto-Bildverarbeitung eingebunden. Bei Änderungen beide
Sprachfassungen abgleichen, XML und Bildverweise prüfen sowie die Darstellung
in der Website-Vorschau kontrollieren. Die Texte auf den Seiten erläutern die
Grafik zusätzlich; ein Direktlink öffnet sie in voller Größe.

## Variantendialoge (01.12.2026)

`variants/save.png`, `project-import.png` und `pv-import.png` sind die
unveränderten, im Chat bereitgestellten Originalaufnahmen. Die gleichnamigen
SVGs betten diese Bilder ein und ergänzen Rahmen und Nummern, ohne Inhalte der
Bedienansichten zu verändern. Die genaue Toolversion ist nicht angegeben.
Die vorhandenen Ribbon-Ausschnitte werden wiederverwendet; ihre Versionszuordnung
steht auf der Orientierungsseite. Die deutschen Dialogbeschriftungen bleiben
auch auf den englischen Seiten erhalten und werden im Begleittext erläutert.

Die SVGs ermöglichen skalierbare Markierungen ohne weitere Bildkopien pro Sprache.
Sie werden direkt gepflegt; kein Generator und keine zusätzliche Build-Abhängigkeit.
Bei neuen Dialogversionen Original und Markierungen gemeinsam ersetzen, XML,
Bildverweise und Beschriftungen in beiden Sprachen prüfen.

## Nationales Bilanzmodell und Grafiken-Inventur (01.12.2026)

Die vollständige Verwendungsliste und der Vorschlag zur Ablagebereinigung stehen
in `docs/development/website_graphics_audit.md`. Keine Bestandsdateien wurden
verschoben oder gelöscht; die bestehende Kopierlogik bleibt bestehen.

`balances/nationales-bilanzmodell-de.svg` und `-en.svg` sind die bearbeitbare
Neufassung des Allokationsteils aus `docs/website/nationales_bilanzmodell.svg`.
Die Originalfolie enthält diesen Teil als eingebettetes PNG und bleibt erhalten.
Keine neue Berechnung; die 60/40-Anteile sind ausdrücklich Angaben des gezeigten
Szenarios. Die Farben stammen aus `bilanzschema.svg`: #950F53 Gebäude,
#F59C00 Mobilität, #00B050 flexible Überschüsse und #3BACBE KN-PEQ-Grenze.
Die Systemgrenzen sind zusätzlich beschriftet und verschachtelt.

Die SVG-Fassungen ermöglichen gezielte Farb-/Textpflege und eine englische
Beschriftung, die die eingebettete Rasterquelle nicht bietet. Direkt pflegen,
kein Generator und keine neue Build-Abhängigkeit. Bei Änderungen DE/EN
abgleichen, Quellenbezug und Bilanzgrenzen kontrollieren, XML und gerenderte
Grafik prüfen. Einbindung in Seiten ist zunächst nur vorgeschlagen.

## Abnahme dieser Bereinigung

- Methoden-/Forschungsseiten: nationales Bilanzmodell und drei Säulen.
- Deklaration: Systemgrenzen und Bilanzschema, mit Erklärung der Bezugszeiträume.
- Ergebnisse: Energiebeispielbilanz; Ökobilanz: THG-Beispiel und SVG-Absenkpfade.
- Modell: bearbeitbare Energieflussgrafik ersetzt die Rasterfassung.
- Flexible Überschüsse im Bilanzschema ebenfalls grün (#00B050).
- Historische und fachlich noch nicht zugeordnete Grafiken bleiben im Archiv.

## THG-Blatt: Eingaben und kumulierter Verlauf (01.12.2026)

climate/thg-construction, thg-services, thg-boundaries und thg-cumulative:
Die *-source.png sind unveränderte, vom Nutzer bereitgestellte Screenshots.
Die SVGs betten jeweils das Original ein und ergänzen Rahmen und Nummern.
Keine Toolversion sichtbar. Die kumulierte Ergebnisansicht reicht bis 2050.
DE/EN verwenden dieselben Originale mit übersetzten Erläuterungen im Seitentext.
Keine berechneten Werte oder Beschriftungen in den Originalen verändert.
Bei Erneuerung die SVG-Markierungen an das neue Bild anpassen und beide
Sprachfassungen sowie die Darstellung kontrollieren.

## Ökobilanz: Modellierung und Analyse (01.12.2026)

Die Lebenszyklusdarstellung verwendet die unveränderte deutsche Originalgrafik
climate/lifecycle.png und die englische Originalabbildung lifecycle-en.png aus
Schneider et al., Declaration-Ready Climate-Neutral PEDs, Preprint, Abbildung 2:
https://www.preprints.org/manuscript/202509.1033 (abgerufen 01.12.2026).
Bildquelle: https://www.preprints.org/frontend/picture/ms_xml/manuscript/4ce9224ddda97db89da1192c2fc62da2/preprints-176137-g002.png
Die vereinfachten lifecycle-method-Neuzeichnungen wurden auf Nutzerwunsch entfernt.
Originalgrafiken nicht vereinfachend neu zeichnen; Änderungen im Begleittext erläutern.
thg-budget und thg-comparison verwenden unveränderte Nutzerscreenshots vom
01.12.2026; *-source.png erhalten die Originale, SVGs ergänzen nummerierte Rahmen.
Keine Toolversion sichtbar. Die englische Seite erklärt die deutschen Originale.
Die Komponentenabbildung wird gemeinsam mit components.qmd referenziert, nicht dupliziert.

Im THG-Vergleich markieren die Punkte 2–5 die Balken der mittleren Variante.


## Workshop Ökobilanz und Tool-Migration (04.12.2026)

Die Ausschnitte stammen aus der lokalen Workshop-Aufzeichnung vom 04.12.2026.
Die Aufnahme zeigt **1.14.3_dev**. Menüpfad und Diagrammblatt der Vergleichsanleitung
sind auch in der Arbeitsmappe am Release-Tag **v1.14.2** hinterlegt. Die
deutschen Originalbeschriftungen werden in beiden Sprachfassungen erklärt.

| Datei | Videoposition |
|---|---|
| `variants/vergleich-menue.png` | 00:38:57 |
| `variants/vergleich-auswahl.png` | 00:39:06 |
| `climate/thg-vergleich-blattreiter.png` | 00:42:24 |
| `migration/import-protokoll.png` | 00:18:02 |
| `climate/konstruktionstyp-auswahl.png` | 00:02:15 |

Die Bilder sind zugeschnitten und nummeriert. Im Auswahldialog wurden die
Projekt- und Variantennamen abgedeckt. Bei Änderungen der Bedienoberfläche
Ausschnitte und nummerierte Erläuterungen in den deutschen und englischen
Quarto-Quellen gemeinsam aktualisieren.

**Verschattung** (‘shading/’): Schema aus dem Projektbestand und zwei Originalansichten des Bauphysik-Blatts, vom Projektteam bereitgestellt. Die Screenshots zeigen keine Versionsnummer. Bei geänderten Eingabefeldern beide Sprachfassungen der Hüllenseite prüfen.

Die Ausschnitte in flexibility/signal-selection.jpg (21:13), signal-response.jpg (24:18) und signal-tradeoff.jpg (33:40) stammen aus der Aufzeichnung »2026-12-12 NDK Signale«. Signalblatt und Dashboard zeigen PEXL 1.14.4_dev, der Jahresvergleich das Signallabor-Notebook. Bei Änderungen der Signalauswahl oder Diagrammachsen die nummerierten Ausschnitte und die Bildlegenden beider Sprachfassungen gemeinsam prüfen.

Die SVGs presets/envelope-preset.svg und presets/envelope-auswahl.svg enthalten nummerierte Originalausschnitte der MidSklin-Aufzeichnung vom 14.12.2026 (01:13:22 und 01:14:08, PEXL 1.14.4_dev). Bei Änderungen der Preset-Tabelle oder Schnellauswahl beide Sprachfassungen prüfen. Der Signallabor-Jahresvergleich signal-tradeoff.jpg ist aus der Anleitung entfernt.


Die schematische Quartiersansicht in branding/quartier.svg ist eine sprachneutrale Vektorgrafik für beide Startseiten des PEXL-Portals. Sie zeigt keine Rechenergebnisse. Die Diagramme wohnhaus/netz-{B,H}-{de,en}.svg zeigen dagegen den simulierten Netzbezug des Wiener Fünfgeschossers am 22. März, Wetter Wien 2020. Die Downloadkopie enthält die unveränderten Tabellen des geprüften Excel-Exports ohne lokale Speicherpfade, persönliche Autorenfelder oder Office-Add-ins. Bei Aktualisierungen die Stundenwerte aus PEXL Stable 1.14.2 für B/W und H/HW mit beispiele/Wien-5G-1.14.2.xlsx erneut berechnen, Diagramme und Werte in wissen.qmd und examples.qmd in beiden Sprachen prüfen.


### Photovoltaik und Flexibilität am Wiener Fünfgeschosser

Die Stundenprofile in pv/wien-{HW,S}-{de,en}.svg und flexibility/wien-{HW,F}-{de,en}.svg zeigen den 22. März im Modelljahr „Wien 2020“. pv/profilvergleich-{de,en}.svg zeigt den monatlichen Netzbezug S abzüglich HW. Für eine Aktualisierung die Varianten HW, S, OW50 und F aus beispiele/Wien-5G-1.14.2.xlsx mit Stable 1.14.2 rechnen. Die 8.760 Stundenwerte in Wh/m² NGF mit 2,4795 auf kWh für das Gebäude umrechnen. Die Achsen und Zeitbereiche in beiden Reitern gleich halten. Mischprofil und normierter Import sind separate Rechenkontrollen.

Die sieben Bedienansichten pv/wien-{modus,flaeche,sued,ertrag}.png und flexibility/wien-{signal,band,pv}.png sind Ausschnitte der Excel-Blätter PV und Energieflexibilität aus diesen Vergleichen. Bei Layoutwechseln am geprüften Toolstand neu aufnehmen. Die Grafik zum externen Signal gehört zum eigenständigen Winterbeispiel.

### Bedienansichten der Modellierung am Wiener Wohnhaus

Die zehn PNG-Dateien unter model/wien-*.png zeigen Variante HW aus beispiele/Wien-5G-1.14.2.xlsx in PEXL Stable 1.14.2. Beide Sprachen verwenden dieselben Excel-Ansichten. Zur Aktualisierung HW in einer Arbeitskopie laden, berechnen und die Jahreswerte mit dem Referenzexport abgleichen. Nur die jeweiligen Eingabebereiche als PDF ausgeben und daraus PNG-Ausschnitte ohne Zeilen- und Spaltenköpfe erstellen. Die Zahlen in Excel sind je nach Feld unterschiedlich gerundet.

| Excel-Blatt | Ausschnitte |
|---|---|
| Quartier | standort, flaechen, sanierung |
| Nutzungsparameter | nutzung, gleichzeitig |
| Bauphysik | bauteile, kapazitaet, lux |
| Heizung und Warmwasser | erzeuger, warmwasser |

Für den Vergleich B/H die Hüllparameter gemeinsam prüfen, für B/W und H/HW die Heizsysteme. Die Mobilitätsansichten zeigen einen gesonderten Fall. Der MIV bleibt im Wiener Beispiel ausgeschaltet.

### Jahresbilanz, Dashboard und Variantenvergleich am Wiener Wohnhaus

Die Diagramme in `wohnhaus/` verwenden die Varianten aus `beispiele/Wien-5G-1.14.2.xlsx` und das Wetterprofil „Wien 2020“. Für eine Aktualisierung mit dem ausgewiesenen PEXL-Stand simulieren, alle Differenzen vor dem Runden bilden und die deutschen und englischen SVGs sowie die Kennwerte in beiden QMD-Fassungen gemeinsam prüfen. Die Farben stammen aus `farben.css`. Die Schraffur kennzeichnet im Bezugsvergleich die Referenz und in der PV-Bilanz die Einspeisung.

- `bilanz-{strom,pv}` zeigt für HW und F die direkte und flexible PV-Nutzung. Der Netzbezug ergänzt sie zum Strombedarf, die Einspeisung zum PV-Ertrag. OUT-Jahreswerte in kWh/(m² NGF·a) mit 2,4795 auf MWh/a für das Gebäude umrechnen.
- `bezug-{0322,0104}` zeigt am 22. März und 4. Jänner jeweils HW und F auf der Skala 0–30 kW. Je Stunde `Grid_to_building_min` und `VRGrid_to_building` in Wh/m² NGF addieren. Der Faktor 2,4795 ergibt die Stundenenergie in kWh und damit den Zahlenwert des Stundenmittels in kW.
- `vergleich-{jahr,spitze}` vergleicht B mit W und H mit HW. Für jede Variante die Summe der 8.760 Stundenenergien mit `Grid_total_flexandnotflex` abgleichen und das höchste Stundenmittel samt Zeitintervall bestimmen.

### Ladeprofile und THG-Bilanz im Sechsgeschosser

Die Dateien `mobility/6g-{basis,pv}-{de,en}.svg` und `climate/6g-{basis,pv}-{de,en}.svg` verwenden die Exporte `data/exports/examples/Bsp_San_6G.xlsx` und `Bsp_San_6G_pv.xlsx` aus PEXL 1.13.1_dev. Bei beiden ist der MIV aktiv, das externe Signal aus. Der dritte Export `Bsp_San_6G_flex.xlsx` liefert die Signalvariante für die Tabelle in `flexibility.qmd`. Für die Zuordnung zählen die beiden Schalter im Blatt IN.

- Ladeprofile aus SIM2 nach `hour_of_the_day` über jeweils 365 Werte mitteln. Für diese beiden Fälle sind die drei Beiträge `Grid_to_Eev_min`, `Eev_min − Grid_to_Eev_min` und `PV_to_Eev_flex`. Dieselbe Skala von 0 bis 2,5 W/m² NGF verwenden. Die Jahressummen mit den jeweiligen OUT-Werten und die gesamte lokale Ladung mit `EUIev_el` abgleichen.
- THG-Beiträge aus OUT in kg CO₂eq/m² BGF über 50 Jahre kumulieren. Von Baukonstruktion und Fahrzeugherstellung über Gebäudenetzbezug und negative Einspeisegutschrift zum saldierten Mobilitätsbetrieb gehen. TGA und signalgesteuerter Gebäudebezug sind in diesen beiden Exporten null. Den Endwert mit `GWP_lc_total` und der Ergebnistabelle `gwp_ee.csv` prüfen.
- Die Diagramme übernehmen die Farben aus `farben.css`. Werte in beiden Sprachfassungen erst nach der Aggregation runden. Beim Austausch der Exporte die Bilanzgrenzen und die bisher mit null belegten Beiträge erneut prüfen.

### Gebäudevergleich

Die Originalplaketten v7-peq.webp, v7-peqm.webp und v7-knpeq.webp in branding/ stammen aus dem freigegebenen Gebäudevergleich. Die Gebäudeskizzen entstehen in gebaeude/gebaeude.js für die gewählte Modellgeometrie. Der dargestellte PV-Anteil dient zur Orientierung. Für die Bilanzen zählen die vorberechneten Werte. Die Diagrammfarben werden in farben.css gepflegt.

### Deklaration und Prüfschritte

Die drei Plaketten in `branding/` sind dieselben wie im Gebäudevergleich. Die Stufenfarben in `fachseiten.css` kommen aus `farben.css`. Die Kürzel `peq`, `peqm` und `knpeq` in den Quarto-Reitern beider Fassungen von `declaration.qmd` dienen als direkte Linkziele. `_nachweis.html` öffnet anhand der Sprungmarke den passenden Quarto-Reiter.

- `declaration/saldo-{HW,F}-{de,en}.svg` zeigt die Differenz zwischen Projektwert und Zielwert im Export `beispiele/Wien-5G-1.14.2.xlsx`. Für beide Varianten `PEI_saldo_project − PEI_saldo_target` mit `PEI_balance` und hier zusätzlich mit `PEI_virtual_supply − PEI_demand` abgleichen. Nur die aktive Variante ist in der PEQ-Farbe hervorgehoben. Beide Grafiken haben dieselbe Nullachse und Teilung von −1,5 bis +0,5 kWh PE/(m² NGF·a). Beschriftungen auf drei Dezimalstellen runden. Beim Versionswechsel auch die Statusformeln in OUT und die Kurztexte im Deklarationsblatt am Grenzwert vergleichen.
- `declaration/hw-pe.png` und `hw-status.png` stammen aus dem Blatt 🏆Deklaration der neu berechneten Variante HW in Stable 1.14.2. Die Auswahl steht beim Auslesen auf „Auswählen“. Der MIV ist ausgeschaltet. Für eine neue Ansicht dieselbe Variante mit unveränderten Parametern prüfen und die Druckbereiche für Import/Export und Status ohne Spalten- und Zeilenköpfe lokal als PDF ausgeben.
- `declaration/audit-werte.png` zeigt den vorhandenen Prüfbericht der unveränderten Stable-Arbeitsmappe 1.14.2 mit den ersten drei Einträgen ab Label_de. Der Ausschnitt gehört zu einem separaten Stand. Die darin sichtbaren Referenzwerte sind keine allgemeine Vorgabenliste. Die Nummern für beide Blattansichten werden über die Klasse `blattbild` in Quarto gesetzt. Bei neuem Bildausschnitt die Positionen in `fachseiten.css` kontrollieren.

## Python · Einstieg und Tutorials

Die SVG-Paare in `python/` zeigen dieselben Werte auf Deutsch und Englisch.
`wien` vergleicht `Grid_total_flexandnotflex × NFA_total / 1000` in MWh/a
und `PEI_saldo_project − PEI_saldo_target` in kWh PE/(m² NGF·a) für HW und F.
`pv` zeigt `PV_total × NFA_total / 1000` für HW, S und OW50. Quelle ist der
[Wiener Export 1.14.2](../beispiele/Wien-5G-1.14.2.xlsx).
`f7` zeigt die ersten 1.200 Rangstunden beider getrennt sortierten Dauerlinien
aus [Aspern F7](../tutorial_netzlast.ipynb), Export 1.13.1_dev. Für die Zählung
ab 100 kW werden alle 8.760 Stunden berücksichtigt. Bei Änderungen die Bilder,
die Textalternativen und die gespeicherten Notebook-Ausgaben zusammen prüfen.

### Galerie und Parameterstudie

`python/galerie/vergleich.svg` zählt die unterschiedlichen IN-Felder ohne
`project_scenario_name` in den Paaren HW/F, HW/S und OW50/S. Für `schnitt.svg`
die Variante HW mit `section_layout_from_scenario(s, seed=42)` und `render_svg`
verwenden. Der Sankey-Ausschnitt zeigt die Pfade aus `HEATING_SYSTEM` für das
erste Szenario von `Project.example()`. Die Breite folgt den Flüssen.
`carpet.svg` fasst den konventionellen Netzbezug aus Aspern F7 nach Tagesstunde
in 52 aufeinanderfolgenden Abschnitten zusammen. `dauer.svg` zeigt die sortierten
Stundenmittel beider Richtungen über 8.760 Stunden. Die Standardberichte
verwenden die vorhandenen Grafiken und interaktiven Ansichten in `assets/results`.

`plan.svg` zeigt drei Gruppen mit je zehn Systemkombinationen und drei Paaren
pro Zeile. Die Farben unterscheiden die Flexibilitätseinstellungen. Die CSV
`website/beispiele/GWB_5G-180.csv` ist ein Auszug der vollständigen SCEN-Zeilen
aus `data/exports/typologies/building_sector/scenarios_5400_SCEN.csv`. Maßgeblich
sind die Präfixe `GWB_5G|1945-59|`, `GWB_5G|1960-79|` und `GWB_5G|1980-89|`.
Reihenfolge, Spalten und Werte erhalten. Die Auswahl im Browser liest allein den
Schlüssel in der ersten Spalte und gibt jeweils die ganze Zeile aus. Nach Änderungen
`tests/test_tutorials.py` und die CSV-Exporte für 2, 6 und 180 Zeilen prüfen.
