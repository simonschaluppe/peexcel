"""Static evidence for a potential rename. Text occurrences are not calculation edges."""
from pathlib import Path
import re
import xml.etree.ElementTree as ET
from zipfile import BadZipFile

from openpyxl import load_workbook
from openpyxl.utils.exceptions import InvalidFileException

from pexl.io.vba import _DECL, _DYNAMIC, _RIBBON, check_vba
from pexl.schema import current
from pexl.schema._presets import _preset_layout


def _presets(path, match, hits):
    wb = load_workbook(path, read_only=True, data_only=False)
    count = 0
    try:
        for sheet in wb:
            rows = iter(sheet.rows)
            header = [cell.value for cell in next(rows, ())]
            if "PRESETS>" not in header or "var_name" not in header:
                continue
            count += 1
            index = header.index("var_name")
            data = list(rows)
            start, keys = _preset_layout(header, (r[index].value for r in data), sheet.title)
            for name, pos in keys.items():
                if match.fullmatch(name):
                    hits.append(f"Preset {path.name} {sheet.title}!{data[pos][index].coordinate}")
                for cell in data[pos][start:]:
                    if isinstance(cell.value, str) and match.search(cell.value):
                        hits.append(f"Preset text {path.name} {sheet.title}!{cell.coordinate}")
    finally:
        wb.close()
    return count


def _sheet_events(folder, formulas, hits):
    # A sheet-level event is a review candidate, not proof it handles this specific cell.
    index = folder / "index.md"
    if not index.is_file():
        return
    sheets = {text.partition("!")[0].strip("='") for text in formulas if "!" in text}
    for row in index.read_text(encoding="utf-8").splitlines():
        cols = row.split(" | ")
        if len(cols) < 4 or cols[1] != "Dokument" or cols[2] not in sheets:
            continue
        module = re.search(r"\((\w+\.vba)\)", cols[0])
        if module and (folder / module[1]).is_file():
            lines = (folder / module[1]).read_text(encoding="utf-8-sig").splitlines()
            for n, line in enumerate(lines, 1):
                decl = _DECL.match(line)
                if decl and decl[2].lower().startswith("worksheet_"):
                    hits.append(f"Possible sheet event {cols[2]} {module[1]}:{n} {decl[2]}")


def _vba(folder, match, hits, warnings):
    procedures = {}
    controls = {}
    selected = set()
    profile_args = set()
    lookups = {}
    for path in sorted(folder.glob("*.vba")):
        proc, case = "", ""
        source = path.read_text(encoding="utf-8-sig")
        for use in re.finditer(r'TableLookup\("IN",\s*"IN",\s*_\s*(\w+),\s*"var_name"', source, re.I):
            lookups[use[1].casefold()] = f"{path.name}:{source.count(chr(10), 0, use.start()) + 1}"
        for line, text in enumerate(source.splitlines(), 1):
            if text.lstrip().startswith("'"):
                continue
            decl = _DECL.match(text)
            if decl:
                proc, case = decl[2], ""
                procedures.setdefault(proc.casefold(), []).append(f"{path.name}:{line}")
            block = re.match(r'\s*Case\s+"([^"]+)"', text, re.I)
            if block:
                case = block[1]
            menu = re.search(r'\bBuildPresetMenu\s+"([^"]+)"', text, re.I)
            if menu:
                controls[proc.casefold()] = menu[1]
            if match.search(text):
                hits.append(f"VBA {path.name}:{line} {proc}")
                selected.add(proc.casefold())
                for arg, value in re.findall(r'(\w+)\s*:=\s*"([^"]+)"', text):
                    if match.fullmatch(value):
                        profile_args.add(arg.casefold())
                if proc.casefold() == "presetconfig" and case:
                    selected.add("preset:" + case.casefold())
    for arg in sorted(profile_args & lookups.keys()):
        hits.append(f"Possible VBA lookup {lookups[arg]} {arg} -> IN[var_name], scenario column at runtime")
    if not procedures:
        warnings.append("Missing VBA procedures")
    try:
        ribbon = ET.parse(folder / _RIBBON)
    except (OSError, ET.ParseError):
        warnings.append(f"Missing or invalid {folder.name}/{_RIBBON}")
        return
    for node in ribbon.iter():
        control = node.get("id", "Ribbon")
        tag = node.get("tag", "")
        for event, callback in node.attrib.items():
            if not event.startswith(("on", "get", "loadImage")):
                continue
            key = callback.casefold()
            menu = controls.get(key)
            linked = menu and "preset:" + menu.casefold() in selected
            if linked or key in selected or match.search(tag) or match.search(control):
                trail = f"Ribbon {control} {event} -> {callback}"
                if tag:
                    trail += f" tag={tag}"
                if linked:
                    trail += f' -> BuildPresetMenu("{menu}") -> PresetConfig'
                hits.append(trail)
                if key not in procedures:
                    warnings.append(f"Missing VBA callback {callback} for {control}")
    if any(v.startswith("preset:") for v in selected):
        # The buttons are emitted by VBA rather than declared in customUI14.xml.
        script = folder / "i_UIRibbon.vba"
        if script.is_file():
            text = script.read_text(encoding="utf-8-sig")
            for name in sorted(set(_DYNAMIC.findall(text))):
                if name.casefold() == "onribbonpresetchoice":
                    where = procedures.get(name.casefold())
                    if where:
                        hits.append(f"Dynamic preset action {name} ({', '.join(where)}), tag at runtime")
                    else:
                        warnings.append(f"Missing dynamic VBA callback {name}")


def source_hits(root: Path, directory: Path, book: Path, match, hits, warnings, formulas):
    sources = []
    folder = root / "excel/vba"
    if folder.is_dir():
        if not check_vba(book, output_dir=folder):
            warnings.append("VBA snapshot unverified or stale (check pexl export-vba --dev --check)")
        _vba(folder, match, hits, warnings)
        _sheet_events(folder, formulas, hits)
        sources.append("VBA")
    else:
        warnings.append("Missing excel/vba snapshot and Ribbon")
    if not book.is_file():
        warnings.append(f"Missing {book.name}")
    path = root / "data/exports/schemas" / f"schema_{directory.name}.xlsx"
    try:
        count = _presets(path, match, hits)
        if count:
            sources.append(f"{count} preset tables")
        else:
            warnings.append(f"No preset tables in {path.name}")
    except (OSError, BadZipFile, InvalidFileException, ValueError, KeyError) as exc:
        warnings.append(f"Missing or invalid presets {path.name} ({type(exc).__name__})")
    code = root / "src/pexl"
    if not code.is_dir():
        warnings.append("Missing src/pexl")
        return sources
    sources.append("Python src/pexl")
    for path in sorted(code.rglob("*.py")):
        generated = "generated" in path.relative_to(code).parts
        if generated and not path.stem.endswith("_" + current.SCHEMA_VERSION):
            continue
        lines = [str(n) for n, line in enumerate(path.read_text(encoding="utf-8-sig").splitlines(), 1)
                 if match.search(line)]
        if lines:
            kind = "Generated" if generated else "Python"
            hits.append(f"{kind} {path.relative_to(root).as_posix()}:{','.join(lines)}")
    return sources
