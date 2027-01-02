# Website-Redaktion

Vereinbart am 28.10.2026. Diese Vereinbarung präzisiert die redaktionellen Vorgaben des Website-Umsetzungsplans.

## Auftrag und Zielgruppe

PEExcel ist eine Wissensplattform für Studierende und PEQ-Kompetenzpartnerinnen und -partner mit Hintergrund in Energietechnik. Sie erleichtert die Handhabung des Tools und macht seine Anwendung attraktiv. Fachwissen darf vorausgesetzt werden, Kenntnisse der konkreten Oberfläche nicht.

Erklären, was eine Funktion leistet, wofür sie nützlich ist, wo sie zu finden ist und wie Ergebnisse zu interpretieren sind. Interessante Grafiken, interaktive Darstellungen und besondere Funktionen des Tools gezielt sichtbar machen, etwa das Zusammenspiel von stündlichen Energieflüssen, Flexibilität, Variantenvergleich und Ökobilanz, soweit tatsächlich implementiert. Keine unbelegten USP-Behauptungen. Beispiele sollen nachvollziehbar sein; fachliche Aussagen und grafische Ergebnisse müssen belegbar bleiben.

## Freigabe vor Umsetzung

1. Der Projektverantwortliche annotiert direkt in Hypothesis, kurz und knapp. Markierter Text liefert den Kontext; ein Anforderungsformular ist nicht erforderlich.
2. Auf Aufforderung im Chat liest der Agent die zugänglichen PEExcel-Annotationen der vereinbarten Gruppe seitenübergreifend ein. Kommentare anderer Projekte ausschließen. Annotation-ID, URL, Originalzitat, Kommentar und Änderungszeit für den Abgleich erhalten.
3. Im Chat eine nummerierte Aktionsliste nach Seiten vorlegen: gewünschtes Ergebnis, konkrete vorgeschlagene Änderung, zugehörige Kommentare, offene fachliche Fragen und erforderliche Screenshots oder Grafiken. Zusammengehörige Kommentare dürfen ein Arbeitspaket bilden. Übergreifende Erweiterungen separat ausweisen.
4. Der Projektverantwortliche gibt die Liste oder einzelne Punkte frei, fordert Konkretisierungen, korrigiert Annahmen oder liefert Bildmaterial. Bis dahin ausschließlich lesen, analysieren und Vorschläge ausarbeiten; die betroffenen Seiten noch nicht ändern. Freigabegrenzen auch bei Teilfreigaben beachten.
5. Erst nach Freigabe umsetzen. Fehlende Abbildungen konkret anfordern oder vorhandene Quellen zur Wiederverwendung vorschlagen. Echte Bedienansichten verwenden; keine erfundenen Screenshots oder Berechnungsergebnisse.
6. Der Agent bearbeitet die Quarto-Quellen, zugehörige Assets und redaktionelle Dokumentation. Im Chat hält er die Zuordnung der Rückmeldungen zu den Änderungen, den Prüfstatus und offene Punkte fest. Der Projektverantwortliche rendert die Website, prüft die Quarto-Vorschau und nimmt die Änderungen ab. Der Agent übernimmt Rendern oder Vorschau nur auf ausdrücklichen Auftrag.
7. Der Projektverantwortliche veröffentlicht die abgenommene Fassung und prüft sie. Die Veröffentlichung durch den Agenten braucht einen ausdrücklichen Auftrag. Zugehörige erledigte Annotationen erst nach bestätigter Veröffentlichung im freigegebenen Umfang löschen. Unmittelbar vor dem Löschen IDs und Änderungszeiten mit dem bearbeiteten Stand abgleichen. Neue oder geänderte Kommentare erhalten. Löschung prüfen und berichten.

### Workshop-Aufzeichnungen

Aus einer Workshop-Aufzeichnung entsteht ein Quarto-Abschnitt für eine bestehende
Wissensseite oder bei einem eigenständigen Thema eine neue Quarto-Seite. Prüfe die
vorhandenen Seiten zuerst. Die Aktionsliste nennt je Ergänzung die Zielseite und
den Zielabschnitt, die fachlichen und versionsbezogenen Prüfpunkte sowie die
benötigten Abbildungen. Lege den Quarto-Entwurf bis zur Freigabe lokal ab.
Dokumentiere zu Workshop-Abbildungen auch die Aufzeichnung und die Videoposition.
Für die Übernahme, Vorschau, Abnahme und Veröffentlichung gilt der Ablauf oben.

## Darstellung und Bildablage

### Python für Studium und Projektarbeit

Die Wissensplattform zeigt, wie Masterstudierende und Projektmitarbeitende mit PEXL eine eigene Untersuchung aufsetzen. Die Galerie zeigt ein Ergebnis oder einen Versuchsplan. Erste Schritte führen bis zum ersten prüfbaren Ergebnis. Das Datenmodell verbindet Projekt, Variante, Eingaben, Ergebnisse und optionale Stundenreihen mit dem Variablenkatalog. Parameterstudien führen vom Vergleichspaar zur Serie. Auswertungen unterscheiden Standardberichte und weiterführende Analysen. Kurze Einstiege dürfen auf derselben Quarto-Seite stehen.

- Je Beispiel zuerst eine konkrete Aufgabe und eine echte Darstellung. Datenquelle, Modellversion und benötigten Export knapp nennen. Über das Ergebnis zum passenden Code und zum ausführbaren Notebook verlinken. Fachliche Interpretation und Bedienung bleiben auf der zuständigen Fachseite.
- Die Quarto-Seite bleibt von Hand wartbar. Kurze Codebeispiele dürfen aufklappbar sein. Pro Aufgabe eine maßgebliche ausführbare Anleitung im Repository pflegen. Bei Änderungen der Funktion das How-to mit seinen Beispieldaten prüfen und den Webauszug abgleichen. Keine zweite vollständige Anleitung für die Website verfassen.
- Bestehende eigenständige Tutorials bleiben bis zur geprüften Ablösung verlinkt. In vollständigen Notebook-Anleitungen bleibt Fachcode sichtbar (`format.html.code-fold: false`). Nur die technische Vorbereitung wird als „Vorbereitung für lokale Ausführung“ bzw. „Setup for local execution“ eingeklappt. Deutsche Notebooks auf englischen Seiten mit (DE) kennzeichnen. Frühere Adressen, Downloads und Querverweise beim Übergang testen.
- Die Website führt keine Notebooks aus. Gespeicherte Ausgaben und Grafiken stammen aus einem geprüften Lauf. Die vollständige Batchsimulation benötigt Windows, Excel und VBA. Ein Versuchsplan enthält Szenariodefinitionen. Ergebniswerte nur aus einem zugeordneten Rechenlauf zeigen. Vor dem Hochskalieren eines Batches die variierten Eingaben und das Referenzergebnis an einem kleinen Ausschnitt prüfen.
- Der Katalog beschreibt Felder einer bestimmten Version. Maßgeblich für eine Auswertung sind die im konkreten Export enthaltenen Werte und Kanäle. Abgeleitete IN-Felder und Metadaten bei einem Variantenvergleich kenntlich machen. Berichte einzeln anhand der verfügbaren Funktionen und Quelldaten prüfen.
- Schemaprüfung und Websitepflege bleiben in der Projektdokumentation. Technische Details stehen im [Publikationsablauf](publication.md). Die fünf kurzen Seiten führen von der Galerie über Erste Schritte, Datenmodell und Parameterstudien zu Auswertungen. Dort liegt das Verzeichnis unter `#tutorials`. Frühere Downloadnamen beziehen ihren Code über `TUTORIAL_ALIASES` aus der gepflegten Quelle. Für die Aufgabenteilung gilt [#432](https://github.com/simonschaluppe/peexcel/issues/432).

### Abbildungen und Erläuterungen

- Ein kurzer grüner PEExcel-Hinweis mit Icon kann am Anfang den Ort im Menüband oder Arbeitsblatt erklären. Grüne Blöcke ansonsten sparsam für kompakte Bedienrezepte, nicht als durchgängiger Hintergrund langer Tutorials.
- Bestehende Klassen wiederverwenden: `excel-operation` für kurze Bedienhinweise, `excel-action` für tatsächliche Klickbefehle, `excel-menu` für Blatt-/Menübezeichnungen. Erklärungen und Abbildungen im normalen Seitenfluss.
- Zusammenhängende Erläuterungen statt Telegrammstil. Technische Begriffe präzise verwenden; notwendige fachliche Rückfragen vor der Umsetzung klären.
- Illustrationen thematisch unter `website/illustrations/<thema>/` ablegen. Vorhandene Ablagen und Ressourcen wiederverwenden; Herkunft, sichtbaren Versionsbezug und Pflegehinweise in `website/illustrations/README.md` festhalten.
- Quellen unterstützen die Erklärung. Die Wissensplattform soll selbst verständlich sein und die Schulungsunterlagen als Lernmedium ablösen; nicht „die Schulung sagt …“ als Argument oder Autorität verwenden. Verweise bei Bedarf als Quellenfußnote.

## Technischer Abruf und Pflege

`scripts/collect_website_annotations.ps1` liest ausschließlich über die bestehende Hypothesis-Such-API. Es verwendet den lokal mit Windows DPAPI verschlüsselten Token unter `~/.hypothesis-token.dpapi`, gibt ihn nicht aus und schreibt oder löscht keine Annotationen. Die vereinbarte Gruppe ist `Q4qRzANo`; gefiltert wird auf die veröffentlichte PEExcel-Website. Andere Gruppen oder Vorschau-URLs nur bei vereinbartem Bedarf ergänzen.

Das ausführbare `notebooks/howto_website_editorial.ipynb` ruft dasselbe Skript auf und zeigt die Kommentare zur redaktionellen Auswertung. Der Abruf verwendet die unveränderten API-Annotationen statt eines neuen Datenschemas. Eine optionale lokale Momentaufnahme im bereits ignorierten `notebooks/local_exports/` bewahrt IDs und Änderungszeiten für eine Abnahme über mehrere Sitzungen. Sie enthält private Kommentare, gehört nicht in Git oder öffentliche Website-Downloads und wird pro Redaktionsrunde neu erzeugt. Vor Löschungen den aktuellen Serverstand erneut lesen. Keine neue Datenbank, kein automatischer Löschjob und keine zusätzliche öffentliche Schnittstelle.

Pflege: Bei API-Änderungen das interne Abrufskript und Notebook gemeinsam aktualisieren. Pagination, Gruppeneinschränkung und URL-Filter bei Änderungen prüfen. Der Token bleibt ausschließlich lokal; bei fehlendem oder ungültigem Zugang abbrechen, ohne ihn in Fehlermeldungen auszugeben.

## Verbindlicher Stil für weitere PEExcel-Erklärungsseiten

Am 28.10.2026 vom Projektverantwortlichen abgenommen: Die Seiten zu PV, Haustechnik,
Modellübersicht und thermischer Hülle sind das redaktionelle Muster für weitere
Erklärungsseiten. Reale Screenshots auf relevante Bereiche zuschneiden, Eingaben
mit erklärenden Rahmen und Nummern markieren und die Nummern unmittelbar darunter
erläutern. Originalwerte erhalten, Abbildungen vergrößerbar machen und pro Thema ablegen.

Für wichtige Einschübe diese vier Bezeichnungen und Bedeutungen einheitlich verwenden:

| Kategorie | Zweck | Darstellung mit vorhandenen Mitteln |
|---|---|---|
| **Wo im PEExcel?** | Orientierung: Menüband, Gruppe, Blatt und konkrete Befehle | Kurzer grüner `excel-operation`-Block mit PEExcel-Icon, üblicherweise einmal am Anfang |
| **Deklaration** | Anforderungen oder Abweichungen für den Nachweis; Modellierbarkeit und Nachweisregeln trennen | `declaration-note` mit deutlich sichtbarem Titel „Deklaration“ |
| **Forschung / Experte** | Vertiefung zu Modellannahmen, Methodik, Daten oder weitergehenden Analysen | Quarto `callout-note`, Titel „Forschung / Experte“, bei längeren Vertiefungen `collapse=true` |
| **Achtung** | Konkrete Fehlbedienung, unzulässige Kombination oder wichtige Interpretationsgrenze | Quarto `callout-warning`, Titel „Achtung“; die konkrete Konsequenz im Text nennen |

Keine neuen Farben oder Varianten je Seite erfinden; Kategorien müssen auch anhand
des Titels erkennbar sein. Laufende Tutorials nicht vollständig in Einschübe setzen.
Bestehende Seiten bei der nächsten redaktionellen Bearbeitung an diese Benennung
angleichen; die Vereinbarung allein löst keinen ungeprüften websiteweiten Umbau aus.

Für Anfänger auf Fachseiten aufklappbare Auswahlhilfen vorsehen: **„Noch keine eigenen
Werte? Standardfälle nutzen“**. Beschreiben, für welche Situation ein vorhandenes Preset
gedacht ist, z. B. „Wenn dein Quartier …, beginne mit …“, und in den zentralen
versionsbezogenen Katalog unter „Nachschlagen“ verlinken. Dies ist eine Anforderung
an die geplante Preset-Erweiterung, noch keine Bestätigung bereits implementierter
Kataloge oder fachlicher Eignung einzelner Standardfälle.

## Gebäudevergleich im Portal

Beide Sprachfassungen von `assessment-explained.qmd` verwenden dieselbe Anwendung in `website/gebaeude/`. Texte für Einstieg und weiterführende Links stehen in Quarto, Feldbeschriftungen in `oberflaeche.js` und die variablen Hinweise in `vergleich.js`. Die Legenden und ihre Farbschlüssel stehen in `berichte.js`, die Farbwerte in `website/farben.css`. Der reguläre Quarto-Vorlauf stellt Plotly aus der Python-Installation lokal bereit. Die ältere Bestandsanalyse läuft weiter unter `assets/assessment-explained/`.

`v7.json` enthält den numerischen Auszug aus dem Gebäudesektormodell, `scenarios_v7.parquet`, PEXL 1.13.1_dev. Bei einem Katalogwechsel die sieben Dimensionen in der Reihenfolge von `dims` prüfen. Je Kombination gibt es genau eine Zeile. Die Reihenfolge entspricht dem kartesischen Produkt mit der Speichermasse als schnellster Achse. Die Spalten in `keys` sind mit `scales` skalierte vorzeichenbehaftete 32-Bit-Werte, je Spalte vom niederwertigsten zum höchstwertigen Byte gruppiert und gemeinsam gzip- und Base64-kodiert. Prüfen mit `python -m pytest -q tests/test_website.py -k building_comparison`.

Die Summen und die Zuordnung zur Quelle vor einer Aktualisierung getrennt kontrollieren. `heat`, `strom` und `pv` entsprechen `QH`, `EUI_el_total` und `PV_total`. `end` summiert Strom, Fernwärme, Gas, Biomasse und sonstige Energieträger. Die negative Dichtekorrektur steht im Bedarfsstapel als Betrag. Die PEQ-Differenz bleibt `PEI_balance` aus V7. Der Schlüssel `gis` enthält den separat korrigierten Projektwert für den Vergleich mit PEXL GIS. Die Korrektur betrifft in diesem Datenstand nur erneuerbare Fernwärme. Bei einem Wechsel der Zielerreichung zeigt das Portal den Prüfhinweis. Die CSV dient der Auswertung und enthält keine PEXL-Projektdatei.
