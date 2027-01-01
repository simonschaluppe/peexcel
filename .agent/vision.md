# Zielbild für PEXL

Diese Leitlinien aus dem Interview helfen bei Entwurfsentscheidungen. Für aktuelle Fähigkeiten gelten [Implementierung und Belege](decisions.md). Das Zielbild allein erteilt keinen Entwicklungsauftrag.

## Rollen

PEXL soll Forschung, Lehre und praktische Planungsstudien tragen. Der wissenschaftliche Schwerpunkt ist die stündliche Energieflexibilität von Gebäuden und Quartieren. Eigene Regelstrategien sollen sich anhand von Lastverläufen, Komfort, Endenergie, Primärenergie und Treibhausgasbilanz vergleichen lassen.

- **PEExcel** dient in der Übergangszeit als Referenz, Einstieg und Werkzeug für die klimaaktiv-Nachweisführung. Deklarationsvorgaben wie Nutzungsannahmen und CO₂-Faktoren als solche kenntlich machen. Ihre Eignung für freie Studien separat prüfen.
- **PEXL in Python** soll die vollständige Simulation eigenständig ausführen können. Der im Interview genannte Zeithorizont von ein bis zwei Jahren ist eine Orientierung. Das Ende der Excel-Pflege ist offen.
- **Wissensvermittlung** trennt die wissenschaftliche Herleitung des Standards, die Bedienung des Nachweistools und die Arbeit mit Python. Für Hintergründe auf PEQ-HiGrube verweisen, für Bedienung auf die passende Anleitung und für Experimente auf ausführbare Beispiele. Die spätere Aufteilung der Websites bleibt offen.

## Modellierung

Archetypen, frühe Entwürfe und konkrete Gebäude sollen dasselbe Modell mit unterschiedlich detaillierten Eingaben nutzen. Presets erleichtern den Einstieg. Studierende sollen selbst simulieren und Parameter variieren können. Ob das Zweizonenmodell detaillierte Betriebsanalysen mit Monitoring trägt, ist offen.

Für die thermische Konzeptbewertung gelten folgende Leitlinien ([fachlicher Kontext in #412](https://github.com/simonschaluppe/peexcel/issues/412)).

- Eine Variante beschreibt eine gemeinsame Versorgungssituation. Der Projektname gruppiert Varianten. Energetisch unabhängige Versorgungen getrennt simulieren. Dabei entfällt eine mögliche elektrische Kopplung, sofern sie nicht gesondert untersucht wird.
- Die [zwei thermischen Zonen](models/thermal.md) ermöglichen Teilkühlung im Quartier. Lüftungsart und Nutzung können innerhalb beider Zonen variieren. Die bisherige Aufteilung beibehalten, solange kein konkreter Anwendungsfall weitere unabhängige Zustände erfordert.
- Für Forschungsfragen zuerst kontrollierte Varianten mit identischen Randbedingungen vergleichen. Räumliche Zonen, Zahl der Speicher je Zone und Regelung sind getrennte Entscheidungen. Ein Vergleich von Heizkörper, Fußbodenheizung und TABS braucht eine belegbare Abgabedynamik.
- Bei Erweiterungen den Erkenntnisgewinn gegen zusätzliche IN- und OUT-Größen, SIM-Spalten, Presets, Profilkombinationen, Berichte, Migration und Pflege durch einen Hauptmaintainer abwägen. Zusätzliche Stundenwerte lassen sich zählen. Laufzeit und Speicherverbrauch am realen Workbook messen.

Energieausweisdaten möglichst vollständig übernehmen. Abweichende Bezugsflächen und Umrechnungen transparent halten. Unter standardisierten Randbedingungen die Größenordnung der Ergebnisse vergleichen und Abweichungen erklären. Ein eigenes Monatsbilanzverfahren ist nicht beschlossen.

## Portierung

Schrittweise von beiden Seiten zur stündlichen Simulation vorarbeiten. Eingaben und Profile eigenständig aufbereiten, aus vorhandenen Ergebnissen einzelne Bewertungen nachrechnen. Die [Excel-Vergleichsrechnung](testing.md#portierung) sichert den Übergang ab. Mindestens ein Rechenweg soll den Excel-Stand näherungsweise reproduzieren.

Eingaben, physikalische Berechnung, Regelung, Bewertung und Darstellung fachlich trennen. Zuerst eigene Regelstrategien pro Zeitschritt ermöglichen. Weitere Engines, allgemeine Plugin-Systeme und Hardware-in-the-Loop sind keine Voraussetzungen für die erste Umsetzung.

## Daten

Eine erste Simulation soll nach Installation ohne Excel, weitere Downloads oder externe Dienste laufen. Dafür nötige Referenzdaten mitliefern. Eigene Wetterdaten und Nutzungsprofile über dieselben Eingabewege zulassen.

Der separate, wachsende **Simulationskatalog** dient dem Nachschlagen, Variantenvergleich und der Forschung. Er soll Archetypen und konkrete Projekte aufnehmen können. Ein Auswahlassistent könnte verfügbare Kombinationen aus den berechneten Varianten ableiten. Die Simulation soll auch ohne Katalog funktionieren.

Für Jahresdaten Parquet bevorzugen. Konfiguration, verwendete Presets, IN und OUT erhalten. Stundenreihen bei Bedarf für einzelne Varianten neu erzeugen. Für wissenschaftliche Arbeiten im Sinne von FAIR den verwendeten Stand mit Quellen, Modellversion und Datengrundlagen auffindbar und reproduzierbar halten, auch wenn der Katalog weiterwächst. [Prüfung der Reproduzierbarkeit](testing.md#reproduzierbarkeit)
