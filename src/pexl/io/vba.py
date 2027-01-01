"""Searchable, one-way VBA snapshots. Checking an existing tree needs only Python."""
from __future__ import annotations

from contextlib import contextmanager
import hashlib
from pathlib import Path
import re
import shutil
import tempfile
import xml.etree.ElementTree as ET
import zipfile

_TYPES = {1: "Modul", 2: "Klasse", 3: "UserForm", 100: "Dokument"}
_DEVICE = re.compile(r"(?:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])", re.I)
_DECL = re.compile(
    r"^\s*(?:(?:Private|Public|Friend|Static|Default)\s+)*"
    r"(Sub|Function|Property\s+(?:Get|Let|Set))\s+(\w+)", re.I
)
_DYNAMIC = re.compile(r"""\bonAction\s*=\s*['"](\w+)['"]""", re.I)
_DEPLOY = re.compile(r'^([ \t]*Private Const DEPLOY_PASSWORD As String = )"(?:""|[^"\n])*"[ \t]*$', re.M | re.I)
_SENSITIVE = re.compile(
    r"password|passwort|kennwort|passphrase|(?:^|\W|_)pwd\b|api[ _-]?key|access[ _-]?key|token|secret|authorization"
    r"|-----BEGIN [\w ]*PRIVATE KEY|gh[pousr]_[\w]{20,}|github_pat_|AKIA[A-Z0-9]{16}"
    r"|https?://[^/\s]+:[^/\s]+@|[\w.+-]+@[\w.-]+\.[a-z]{2,}|[a-z]:\\(?:users|benutzer)\\|/(?:users|home)/",
    re.I,
)
_HEADER = re.compile(rb"<!-- pexl-vba-1 ([0-9a-f]{64}) ([0-9a-f]{64}) -->\n")
_RIBBON = "customUI14.xml"


def _sha(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _screen(name: str, text: str) -> None:
    for number, line in enumerate(text.split("\n"), 1):
        if _SENSITIVE.search(line):
            # Report only the location. Never interpolate suspect content into an exception.
            raise ValueError(f"Review potentially sensitive text in {name}, line {number}")


def _redact(name: str, text: str) -> str:
    if name == "d_Deploy":
        text = _DEPLOY.sub(r'\1"[REDACTED]"', text)
        # Allow only the reviewed declaration and use, not other literals or comments.
        scan = re.sub(
            r'(?im)^[ \t]*(?:Private Const DEPLOY_PASSWORD As String = "\[REDACTED\]"'
            r'|ws\.Protect Password:=DEPLOY_PASSWORD)[ \t]*$', "", text,
        )
    else:
        scan = text
    _screen(name, scan)
    return text


def _render(modules: dict[str, tuple[int, str, str]], actions: list[tuple[str, str, str]],
            ribbon: str, source_hash: str) -> dict[str, bytes]:
    """Build the complete reviewed set in memory before touching the destination."""
    _screen(_RIBBON, ribbon)
    try:
        xml = ET.fromstring(ribbon)
    except ET.ParseError as exc:
        raise ValueError("Invalid customUI14.xml") from exc
    files = {_RIBBON: ribbon.encode("utf-8")}
    lines = [
        "# VBA der Entwicklungsmappe", "",
        f"SHA-256 der gespeicherten XLSB \x60{source_hash}\x60", "",
        "Generierte Suchhilfe. Sichtbarer VBA-Text mit Zeilennummern ab 1 und maskierten "
        "sensiblen Werten. Änderungen an der Quelle vornehmen. Kein Reimport.", "",
        "| Komponente | Typ | Blatt | Zeilen | Deklarationen |",
        "|---|---|---|---:|---:|",
    ]
    symbols: dict[str, list[str]] = {}
    procedures = []
    dynamic = []
    seen = set()
    for name in sorted(modules, key=str.casefold):
        kind, sheet, source = modules[name]
        if (not re.fullmatch(r"\w+", name) or name.casefold() in seen
                or kind not in _TYPES or _DEVICE.fullmatch(name)):
            raise ValueError("Invalid VBA component name, type or duplicate")
        seen.add(name.casefold())
        file = f"{name}.vba"
        entries = []
        if source:
            source = _redact(name, source)
            files[file] = source.encode("utf-8")
        for i, line in enumerate(source.split("\n"), 1):
            location = f"[{name}:{i}]({file}#L{i})"
            match = _DECL.match(line)
            if match:
                symbol = match[2]
                symbols.setdefault(symbol.casefold(), []).append(location)
                entries.append(f"- {location} {match[1]} **{symbol}**")
            if not line.lstrip().startswith("'"):
                dynamic.extend((location, target) for target in _DYNAMIC.findall(line))
        link = f"[{name}]({file})" if source else name
        lines.append(f"| {link} | {_TYPES[kind]} | {sheet} | {source.count(chr(10))} | {len(entries)} |")
        if entries:
            procedures.extend(["", f"### {name}", "", *entries])

    def targets(symbol: str) -> str:
        return ", ".join(symbols.get(symbol.casefold(), [])) or "**offen**"

    lines += ["", "## Menüband", "",
              "Zuordnung nach Namen. Mehrere Treffer und offene Ziele im Aufrufkontext prüfen.", "",
              "| Element | Tag | Ereignis | Ziel | Fundstelle |", "|---|---|---|---|---|"]
    for node in xml.iter():
        for key, value in node.attrib.items():
            if key.startswith(("on", "get", "loadImage")):
                control = node.get("id", "Ribbon")
                lines.append(f"| {control} | {node.get('tag', '')} | {key} | {value} | {targets(value)} |")
    lines += ["", "## Dynamische Menüaktionen", ""]
    for location, target in dynamic:
        lines.append(f"- {location} → {target} → {targets(target)}")
    lines += ["", "## Blatt-Schaltflächen", ""]
    for sheet, shape, target in actions:
        lines.append(f"- {sheet} ({modules[sheet][1]}) · {shape} → {target} → {targets(target)}")
    lines += ["", "## Deklarationen", "", "Per Textmuster ermittelt. Leere Module stehen nur in der Übersicht.",
              *procedures, ""]
    index = "\n".join(lines)
    _screen("index.md", index)
    files["index.md"] = index.encode("utf-8")
    files["index.md"] = f"<!-- pexl-vba-1 {source_hash} {_tree_hash(files)} -->\n".encode() + files["index.md"]
    return files


def _tree_hash(files: dict[str, bytes]) -> str:
    digest = hashlib.sha256()
    for key in sorted(files):
        digest.update(key.encode("utf-8") + b"\0" + hashlib.sha256(files[key]).digest())
    return digest.hexdigest()


def _snapshot_hash(folder: Path) -> str:
    """Validate all tracked bytes, including the index below its own signature."""
    if folder.is_symlink() or folder.resolve() != folder.absolute():
        raise ValueError("Expected a regular snapshot directory")
    files = {}
    for path in folder.iterdir():
        if path.is_symlink() or not path.is_file() or (
            path.name not in {"index.md", _RIBBON} and path.suffix != ".vba"
        ):
            raise ValueError("Unexpected content in VBA output directory")
        files[path.name] = path.read_bytes()
    index = files.get("index.md", b"")
    match = _HEADER.match(index)
    if not match:
        raise ValueError("Missing or invalid VBA snapshot header")
    files["index.md"] = index[match.end():]
    if _tree_hash(files) != match[2].decode():
        raise ValueError("VBA snapshot modified. Review local changes before exporting.")
    return match[1].decode()


def check_vba(workbook: str | Path, *, output_dir: str | Path) -> bool:
    """Check the saved XLSB and all generated files offline, without opening Excel."""
    try:
        return _snapshot_hash(Path(output_dir)) == _sha(Path(workbook))
    except (OSError, ValueError):
        return False


def _read_copy(copy: Path):
    from .excel_com import PEExcelAdapter

    with PEExcelAdapter(copy, read_only=True) as adapter:
        return adapter.read_vba()


@contextmanager
def inspection_copy(workbook: str | Path):
    """Share the checked, disposable XLSB copy between read-only Excel inspections."""
    source = Path(workbook).resolve(strict=True)
    if source.suffix.lower() != ".xlsb":
        raise ValueError("Expected an XLSB file")
    digest = _sha(source)
    with tempfile.TemporaryDirectory(prefix="pexl-inspect-") as tmp:
        copy = Path(tmp) / "DEV_KI.xlsb"
        shutil.copyfile(source, copy)
        if _sha(copy) != digest:
            raise RuntimeError("Workbook changed during copy")
        try:
            with zipfile.ZipFile(copy) as archive:
                if any(n.lower().startswith("xl/macrosheets/") for n in archive.namelist()):
                    raise ValueError("XLM macro sheets are not supported")
        except zipfile.BadZipFile as exc:
            raise ValueError("Expected a PEExcel workbook with customUI14.xml") from exc
        yield copy, digest
        if _sha(copy) != digest or _sha(source) != digest:
            raise RuntimeError("Workbook changed during inspection")


def export_vba(workbook: str | Path, *, output_dir: str | Path) -> Path:
    """Export a saved PEExcel XLSB via a disposable copy. Return the Markdown index."""
    source = Path(workbook).resolve(strict=True)
    target = Path(output_dir).absolute()
    if target.is_symlink() or target.resolve() != target:
        raise ValueError("Expected a regular output directory")
    if target.exists() and any(target.iterdir()):
        _snapshot_hash(target)
    with inspection_copy(source) as (copy, digest):
        try:
            with zipfile.ZipFile(copy) as archive:
                ribbon = archive.read(f"customUI/{_RIBBON}").decode("utf-8-sig").replace("\r\n", "\n")
        except KeyError as exc:
            raise ValueError("Expected a PEExcel workbook with customUI14.xml") from exc
        modules, actions = _read_copy(copy)
        files = _render(modules, actions, ribbon, digest)

    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=target.parent, prefix=".vba-") as tmp:
        stage = Path(tmp) / "new"
        stage.mkdir()
        for filename, data in files.items():
            (stage / filename).write_bytes(data)
        if not check_vba(source, output_dir=stage):
            raise RuntimeError("Workbook changed or snapshot verification failed")
        previous = Path(tmp) / "previous"
        if target.exists():
            if any(target.iterdir()):
                _snapshot_hash(target)
                if (target / "index.md").read_bytes() == files["index.md"]:
                    return target / "index.md"
            target.rename(previous)
        try:
            stage.rename(target)
        except OSError:
            if previous.exists():
                previous.rename(target)
            raise
    return target / "index.md"
