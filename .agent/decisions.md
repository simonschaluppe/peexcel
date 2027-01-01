# Welche Quelle entscheidet?

| Frage | Maßgeblicher Beleg |
|---|---|
| Woran orientieren wir neue Entwürfe? | [Zielbild](vision.md) für langfristige Leitlinien, konkretes Issue für fachliche Beschlüsse. Offene Optionen sind weder Zusagen noch Nachweise einer Implementierung. |
| Was rechnet Excel tatsächlich? | Formel bzw. eingebettetes VBA der betreffenden XLSB und reproduzierbarer Rechenlauf. Schemaexporte dokumentieren einen bestimmten Stand. Bei Abweichungen Version und Exportzeitpunkt klären. |
| Was enthält ein Projekt? | Konkreter Export, Variantenidentität und Rechenstand. Die Existenz einer Definition im Schema garantiert keinen exportierten Wert. |
| Was unterstützt Python? | Implementierung, aktive Imports in `src/pexl/schema/current.py` und einschlägiger Test. Ein Beispiel kann ältere Daten verwenden. |
| Was ist freigegeben? | Versionshinweise und Asset des [GitHub-Release](https://github.com/simonschaluppe/peexcel/releases). Für offene Vorhaben gelten [Issues](https://github.com/simonschaluppe/peexcel/issues). Ältere Codex-Aufträge, Sitzungsnotizen und Pläne unter `docs/development/` sind historische Quellen. |

## Grenzen der Nachweise

- Für den Variablenkatalog haben `website/_quarto.yml` und `scripts/output_catalog.py` Vorrang. `docs/development/output_catalog.md` nennt einen älteren Schemastand und beschreibt den Pre-Render-Schritt noch als deaktiviert.
- `docs/development/issue_schema_export_com.md` beschreibt einen Vorschlag für `ExportSchema` über COM. Der belegte CLI-Weg in `src/pexl/cli.py` beginnt mit dem vorliegenden Export oder Datensatz.
- `TSD_index` ist im Projektleser `src/pexl/io/excel.py` ausdrücklich nicht unterstützt. Mehrere Stundenexporte getrennt einlesen, siehe `Project.from_files`.
- Maßgeblich bleibt das eingebettete VBA der Ziel-XLSB. Der [versionierte Auszug](../excel/vba/index.md) zeigt den sichtbaren Code der gespeicherten DEV-Mappe mit maskierten Werten. [Aktualität prüfen](workflows.md#vba-auszug). Für abweichende Stände und Laufzeitverhalten die Prüflücke benennen.

Nur bei dauerhaft geänderten Zuständigkeiten oder Verträgen anpassen. Fachliche Beschlüsse zum jeweiligen Issue gehören dorthin.
