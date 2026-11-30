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
