# Mobilitätseinführung – interne Vorbereitung, 30.11.2026

## Stand und Abnahme

Lokale Entwürfe: `website/mobility.qmd`, `website/en/mobility.qmd` und vier
SVG-Quellen in `website/illustrations/mobility/`. Keine Veröffentlichung.
Die beiden gelieferten Folien bleiben dort als Originalquellen erhalten.
Die bestehende Forschungsabbildung wird nicht in vermeintliche Messdaten
umgewandelt. Ein späteres interaktives Ergebnisdiagramm benötigt echte Exporte.

## Material aufnehmen – nacheinander

1. Arbeitskopie des verwendeten XLSB-Nachweistools unter
   `notebooks/local_exports/mobility-teaching/` speichern, beispielsweise
   `Mobilitaet_Lehre_v1.13.3_2026-11-30.xlsb` (Version anpassen).
   Dieser bestehende lokale Exportbereich ist von Git ausgeschlossen.
   Die Tooldatei nicht in XLSX umspeichern: das würde Makros entfernen.
2. Projekt `Mobilität Lehre` und Ausgangsvariante `M00_Referenz` verwenden.
   Eingaben prüfen, rechnen, mit „Aktuelle Eingabe speichern“ sichern und die
   gesamte Arbeitsmappe speichern. Tatsächliche Version und Verfahren notieren.
3. Zuerst Screenshots des Mobilitätsblatts liefern: Berechnungsverfahren,
   Standort/Maßnahmen, Fahrzeuggruppen und EV-Anteil, Ladeinfrastruktur,
   Batteriekapazität sowie alle Mindestladestände und Bidirektional-Schalter.
   Vollständige Beschriftungen und Werte erhalten; Zuschnitt folgt redaktionell.
4. Vor weiteren Varianten die aktiven Parameter gemeinsam prüfen. Nicht
   voraussetzen, dass ein unflexibler Modus als eigener Schalter existiert.
   Eine geeignete Änderung kann der Entlade-Mindestladestand bei ansonsten
   identischen Einstellungen sein. Modellschalter und Wirkung zuerst bestätigen.
5. Für denselben Sommer- und Winterausschnitt Dashboard aktualisieren und
   Zeitachse, EV-SoC, Lade-/Entladeflüsse und Netzbezug erfassen. Tagesausschnitt
   zuerst, Woche als Ergänzung. Externe Ladung separat ausweisen, wenn nicht
   im selben Diagramm verfügbar. Fehlende Kanäle nicht als null behandeln.
6. Varianten mit sprechenden Namen speichern, Unterschiede notieren und
   Jahreskennzahlen einschließlich Verluste und Vollzyklen gegenüberstellen.
7. Die gewählten Varianten über die vorhandene Variantenverwaltung als
   Projekt-XLSX exportieren. Dies ist ein Import-/Exportformat, kein Ersatz
   für das ausführbare XLSB-Tool. Vor Weitergabe in einer Kopie derselben
   Toolversion importieren, neu rechnen und Eingaben/Ergebnisse vergleichen.

## Späterer Download

Bevorzugt den geprüften Projektvarianten-Export anbieten, zusammen mit Verweis
auf das vorhandene Nachweistool und die Importanleitung. Damit wird keine
zweite Toolkopie dauerhaft gepflegt. Für einen sofort öffnungsfähigen Kursstand
kann zusätzlich eine geprüfte XLSB-Arbeitsmappe bereitgestellt werden.

Nach Abnahme die freizugebenden Dateien im bestehenden Bereich
`data/exports/mobility-teaching/` als Quellen ablegen; anschließend den bestehenden
Asset-Kopierschritt `scripts/website_assets.py` um genau diese Dateien ergänzen.
Publikationsziel: `website/downloads/mobility/`. Die Downloadablage ist generiert
und ignoriert, daher nicht als einzige Quelle benutzen. Dateigröße und Eignung
für die bestehende GitHub-Auslieferung vor Übernahme prüfen.

Noch keine Downloadlinks einbauen: Es existieren noch keine geprüften
Lehrdateien. Später beide Sprachen mit demselben Export und erforderlicher
Toolversion verlinken. Enthaltene Varianten, Bezugsflächen, Zeiträume und
Rechenstand in der Downloadbeschreibung nennen. Keine zusätzliche Datenbank
oder ein neues Projektformat einführen.

## Darstellung und fachliche Rückfragen

- Kurze sichtbare Kernaussage je Scrollabschnitt; Details aufklappbar.
- SVGs DE/EN parallel pflegen. Nummerierte Original-Screenshots ergänzen, sobald
  das reale Lehrbeispiel vorliegt. Keine leeren Screenshot-Platzhalter im Vortrag.
- Stundenprofile später aus echten Exporten mit bestehenden Plotfunktionen
  aufbereiten; zunächst nur eine Nutzung, ein Zeitraum und wenige Flüsse zeigen.
- Vor-Ort-, externe und Entlade-Mindestgrenzen erläutern; deren Einstellbarkeit
  und die Priorität zwischen EV, stationärem Speicher und Gebäude bestätigen.
- Schemahinweis zur Rückspeisung nur für Wohnen gilt für geprüftes 1.13.3,
  nicht ungeprüft für die vom Lehrenden verwendete Version.

## Lokale Prüfung

SVG-XML, Sprachfassungen und referenzierte Schema-Kennungen prüfen. Beide
Quarto-Seiten rendern und im Browser ansehen; SVGs öffnen und Hover/Tab testen.
Erst nach Abnahme veröffentlichen; dieser Vorbereitungsauftrag veröffentlicht nichts.

## Freigegebene Überarbeitung

Umgesetzt: formaler Einstieg mit österreichischem Bilanzierungsansatz und nutzungsbezogenem Budget, formale DE/EN-Überschriften, räumliche Hierarchie der Diagramme, eindeutige Kategorien, geprüfte Schema-Kennungen in Hover-/Fokustexten und vier nummerierte Originalansichten. Produktionshinweise aus beiden Seiten und Diagrammen entfernt; fachlicher Forschungslink bleibt in der Vertiefung.

Die gelieferten Eingaben zeigen 0 kW Stationsleistung und deaktivierte bidirektionale Nutzung. Vor der Ergebnisproduktion beide Einstellungen passend zum Referenzfall prüfen. Die 70 % sind eine Deklarationsannahme/-grenze, kein bloßer unverbindlicher Beispielwert. Für exakte Zelladressen weiterhin die konkrete Excel-Version bestätigen. Neue Bilder sind bereits vorhanden; ausstehend sind echte berechnete Ergebnisansichten. Veröffentlichung bleibt separat.
