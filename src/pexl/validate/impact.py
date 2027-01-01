"""Trace uses of a variable without conflating annual and hourly quantities."""
from __future__ import annotations

from collections import defaultdict, deque
from dataclasses import dataclass
from pathlib import Path
import re

from openpyxl.formula import Tokenizer
from openpyxl.formula.tokenizer import TokenizerError

from pexl.io.csv_io import read_dataset_dir
from pexl.schema import _normalize_version_name, current
from .schema import FORMULA_COLUMNS, TABLE_KEYS
from ._impact_sources import source_hits


@dataclass(frozen=True)
class Formula:
    text: str
    location: str


# Preserve both dimensions of an Excel reference, including for duplicate SIM/OUT names.
Key = tuple[str, str]


def _label(key: Key) -> str:
    table, name = key
    return f"{table}[{name}]"


def _active_dir(root: Path) -> Path:
    base = root / "data/schemas"
    choices = [p for p in base.glob("*") if p.is_dir()
               and _normalize_version_name(p.name) == current.SCHEMA_VERSION]
    if len(choices) != 1:
        raise ValueError(f"Expected one dataset for {current.SCHEMA_VERSION} under {base}")
    return choices[0]


def _schema(directory, match, hits, warnings):
    tables = read_dataset_dir(directory, strict=False)
    formulas = {}
    for table, field in FORMULA_COLUMNS.items():
        key = TABLE_KEYS[table]
        if table not in tables or not {key, field}.issubset(tables[table]):
            warnings.append(f"Missing {table}.csv or required columns {key}, {field}")
            continue
        for line, row in enumerate(tables[table].fillna("").to_dict("records"), 2):
            name = str(row[key]).strip()
            if not name:
                continue
            loc = f"{table}.csv:{line}"
            if (table, name) in formulas:
                raise ValueError(f"Duplicate {table}[{name}] at {loc}")
            formulas[table, name] = Formula(str(row[field]), loc)
    for table, frame in tables.items():
        for col in frame:
            if col in (FORMULA_COLUMNS.get(table), TABLE_KEYS.get(table)):
                continue
            for i, value in frame[col].dropna().items():
                if match.search(str(value)):
                    hits.append(f"Metadata {table}.csv:{i + 2} ({col})")
    return formulas


def _operands(text):
    """Excel tokens, excluding strings. Normalize only known export artifacts."""
    text = text.strip().removeprefix("=")
    if re.fullmatch(r"[^'!]+'!\$?[A-Za-z]+\$?\d+", text):
        text = "'" + text  # leading apostrophe lost in exported sheet references
    text = re.sub(r'#NV\b', '#N/A', text, flags=re.I).replace("#BEZUG!", "#REF!")
    try:
        tokens = Tokenizer("=" + text).items
    except (TokenizerError, ValueError, IndexError):
        return [], ["unparsed formula"]
    refs, flags = [], set()
    for token in tokens:
        if token.subtype == "RANGE":
            refs.append(token.value)
        elif token.subtype == "ERROR" and token.value.upper() == "#REF!":
            flags.add("broken #REF!")
        elif token.type == "FUNC" and token.value.upper() in {
            "INDIRECT(", "INDIREKT(", "OFFSET(", "BEREICH.VERSCHIEBEN(",
        }:
            flags.add("dynamic reference")
    return refs, sorted(flags)


def _structured(ref: str, owner: str):
    """Resolve table and column labels in Table[Col], [@Col] and [[A]:[B]]."""
    table, sep, body = ref.partition("[")
    if not sep or "!" in table or not body.endswith("]"):
        return None
    # Excel escapes reserved characters in headers, e.g. prices[@[Bezug '[€']]].
    parts = re.findall(r"\[((?:'.|[^'\[\]])+)\]", "[" + body)
    cols = [re.sub(r"'([\[\]'@#])", r"\1", c.removeprefix("@"))
            for c in parts if c != "@" and not c.startswith("#")]
    if not cols:
        return None
    return (table or owner, cols)


def _external_columns(formulas):
    for (owner, _), cell in formulas.items():
        for ref in _operands(cell.text)[0]:
            structured = _structured(ref, owner)
            if structured and structured[0].upper() not in FORMULA_COLUMNS:
                table, columns = structured
                for col in columns:
                    yield table, col


def _graph(formulas, warnings):
    # The visualization's var_name-only graph collapses e.g. SIM and OUT PV_to_Egrid.
    columns = defaultdict(dict)
    names = defaultdict(list)
    for key in formulas:
        table, name = (part.casefold() for part in key)
        if name in columns[table]:
            raise ValueError(f"Ambiguous variable {_label(key)}")
        columns[table][name] = key
        if key[0] in ("IN", "OUT"):
            names[name].append(key)
    edges = defaultdict(set)
    flags = defaultdict(list)
    external = set()
    for key, cell in formulas.items():
        refs, problems = _operands(cell.text)
        if problems:
            flags[key].extend(problems)
        for ref in refs:
            struct = _structured(ref, key[0])
            if not struct:
                if "[" in ref:
                    flags[key].append(f"unresolved table or row {ref}")
                    continue
                parents = names.get(ref.casefold(), [])
                if len(parents) > 1:
                    flags[key].append(f"ambiguous name {ref}")
                    continue
            else:
                table, labels = struct
                lookup = columns.get(table.casefold(), {})
                if not lookup and table.upper() not in FORMULA_COLUMNS:
                    external.add(ref)
                    flags[key].append(f"external column {ref}")
                    continue
                labels = [c.casefold() for c in labels]
                if not all(c in lookup for c in labels):
                    flags[key].append(f"unresolved column {ref}")
                    continue
                if len(labels) == 2 and "]:" in ref:
                    if table.upper() not in FORMULA_COLUMNS:
                        # The loaded subset does not establish a physical column order.
                        flags[key].append(f"partial external range {ref}")
                    else:
                        keys = list(lookup)
                        a, b = sorted(keys.index(c) for c in labels)
                        labels = keys[a:b+1]
                parents = [lookup[c] for c in labels]
            for parent in parents:
                if parent != key:
                    edges[parent].add(key)
    if external:
        warnings.append(f"External references without definitions ({len(external)}): "
                        + ", ".join(sorted(external)[:3]))
    return edges, flags


def _paths(edges, starts):
    """One reproducible shortest path per target, even with feedback loops."""
    paths = {start: [start] for start in starts}
    queue = deque(starts)
    while queue:
        node = queue.popleft()
        for target in sorted(edges.get(node, ())):
            if target not in paths:
                paths[target] = paths[node] + [target]
                queue.append(target)
    return paths


def analyze_impact(variable: str, *, root: str | Path = ".", dev: bool = False) -> dict:
    """Find source occurrences and possible downstream effects in the active repository."""
    variable = variable.strip()
    if not variable:
        raise ValueError("Expected a variable name")
    root = Path(root)
    directory = _active_dir(root)
    match = re.compile(r"(?<!\w)" + re.escape(variable) + r"(?!\w)", re.I)
    hits, warnings = [], []
    formulas = _schema(directory, match, hits, warnings)
    starts = [k for k in formulas if k[1].casefold() == variable.casefold()]
    if not starts:
        raise ValueError(f"{variable!r} not found in {directory}. " + " ".join(warnings))
    if len(starts) > 1:
        warnings.append("Multiple definitions. Tracing each table separately.")
    book = root / "excel/development/ka_PEQ_Nachweistool_DEV.xlsb"
    sources = [k for k in FORMULA_COLUMNS if any(t == k for t, _ in formulas)]
    sources += source_hits(root, directory, book, match, hits, warnings,
                           [formulas[k].text for k in starts])
    evidence = []
    schema_locations = {_label(k): formulas[k].location for k in starts}
    if dev:
        from ._impact_excel import inspect_dev
        formulas, evidence = inspect_dev(book, starts, formulas, warnings)
    else:
        warnings.append("Schema only: SIM first row. External table formulas and cell targets require --dev.")
    edges, flags = _graph(formulas, warnings)
    results = []
    for start in starts:
        paths = _paths(edges, [start])
        for key, path in paths.items():
            if key in flags and len(path) <= 2:
                warnings.append(f"{_label(key)} ({formulas[key].location}): {', '.join(flags[key])}")
        results.append({
            "definition": _label(start), "schema": schema_locations[_label(start)],
            "location": formulas[start].location,
            "formula": formulas[start].text,
            "dependents": [
                {"target": _label(k), "location": formulas[k].location,
                 "path": list(map(_label, path)), "formula": formulas[k].text}
                for k, path in paths.items() if k != start
            ],
        })
    return {
        "variable": variable, "schema": directory.name, "dev": dev,
        "results": results, "hits": hits, "sources": sources, "excel": evidence,
        "unresolved": [{"variable": _label(k), "location": formulas[k].location, "reasons": v}
                       for k, v in flags.items()],
        "warnings": warnings,
    }


def format_impact(report: dict) -> str:
    """Keep the CLI compact, including a full example path to an annual output."""
    lines = [f"Impact {report['variable']} | {report['schema']} | " + ("DEV" if report["dev"] else "offline")]
    for item in report["results"]:
        lines.append(f"\n{item['definition']}  {item['schema']}  {item['formula']}")
        deps = item["dependents"]
        direct = [d for d in deps if len(d["path"]) == 2]
        indirect = [d for d in deps if len(d["path"]) > 2]
        lines.append(f"Direct formula uses ({len(direct)})")
        lines.extend(f"  {d['target']}  {d['location']}" for d in direct[:12])
        lines.append(f"Potential indirect effects ({len(indirect)})")
        shown = set()
        for entry in indirect:
            table = entry["target"].partition("[")[0]
            if table not in shown and len(shown) < 6:
                lines.append("  " + " -> ".join(entry["path"]))
                shown.add(table)
    lines.append("\nSource references")
    lines.extend(f"  {s}" for s in report["hits"][:18] + report["excel"])
    lines.append("Checked: " + ", ".join(report["sources"]))
    lines += [f"! {s}" for s in report["warnings"]]
    if report["unresolved"]:
        lines.append(f"! {len(report['unresolved'])} formulas with limitations across the dataset")
    lines.append("Use --json for all matches, shortest paths and limitations.")
    return "\n".join(lines)
