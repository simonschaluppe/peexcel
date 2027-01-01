"""Read the actual input targets and table links absent from a schema export."""
from __future__ import annotations

import re

from pexl.io.excel_com import PEExcelAdapter
from pexl.io.vba import inspection_copy
from .impact import Formula, _external_columns, _graph, _label, _paths

_CELL = re.compile(r"=(?:'((?:[^']|'')+)'|([^'!]+))!(\$?[A-Za-z]+\$?\d+)$")


def _address(cell):
    return f"{cell.Parent.Name}!{cell.Address.replace('$', '')}"


def _formula(value, location):
    # Never include the contents of non-formula cells (e.g. user input).
    return Formula(value if isinstance(value, str) and value.startswith("=") else "", location)


def _check_input(book, name, cell, evidence, warnings):
    try:
        target = book.Names.Item(name).RefersToRange
    except Exception:
        warnings.append(f"Cannot resolve workbook name {name}")
        return
    address = _address(target)
    evidence.append(f"Name {name} -> {address}")
    if address != _address(cell):
        warnings.append(f"{name}: name and table target differ ({address}, {_address(cell)})")
    if not target.HasFormula:
        return
    match = _CELL.fullmatch(str(target.Formula))
    if not match:
        evidence.append(f"{address} is a formula, no simple cell target")
        return
    sheet = (match[1] or match[2]).replace("''", "'")
    source = book.Worksheets(sheet).Range(match[3])
    evidence.append(f"{address} -> {_address(source)} (cell reference)")
    def has_list(r):
        try:
            return r.Validation.Type == 3
        except Exception:
            return False
    if has_list(source) and not has_list(target):
        warnings.append(f"List at {_address(source)}. Direct writes to {address} replace its formula.")


def _read(book, starts, formulas, warnings):
    tables = {t.Name.casefold(): t for s in book.Worksheets for t in s.ListObjects}
    live, evidence = {}, []
    for owner, col in [("IN", "STAGE"), ("OUT", "Live")]:
        table = tables[owner.casefold()]
        ids = table.ListColumns("var_name").DataBodyRange
        data = table.ListColumns(col).DataBodyRange
        names = [row[0] for row in ids.Value2]
        contents = data.Formula
        first_row = data.Row
        for i, name in enumerate(names):
            if not name:
                continue
            key = owner, name
            if key in live:
                raise ValueError(f"Duplicate DEV name {_label(key)}")
            live[key] = _formula(contents[i][0], f"{owner}[{col}] row {first_row + i}")
            if key in starts:
                cell = data.Cells(i + 1, 1)
                evidence.append(f"{_label(key)} {_address(ids.Cells(i + 1, 1))} -> {_address(cell)}")
                _check_input(book, name, cell, evidence, warnings)
    sim = tables["sim"]
    headers = sim.HeaderRowRange.Value2[0]
    for name, value in zip(headers, sim.DataBodyRange.Rows(1).Formula[0]):
        live["SIM", name] = _formula(value, f"SIM[{name}] row 1")
    if set(live) != set(formulas):
        missing = set(formulas) - set(live)
        extra = set(live) - set(formulas)
        raise ValueError(f"DEV/schema mismatch: {len(missing)} missing, {len(extra)} additional variables")
    # Follow structured references from the actual workbook, including helper chains.
    unresolved = []
    seen = set()
    pending = sorted(set(_external_columns(live)), reverse=True)
    while pending:
        owner, name = pending.pop()
        pair = owner.casefold(), name.casefold()
        if pair in seen:
            continue
        seen.add(pair)
        table = tables.get(owner.casefold())
        if table is None:
            unresolved.append(f"{owner}[{name}]")
            continue
        try:
            body = table.ListColumns(name).DataBodyRange
            cell = body.Cells(1, 1)
        except Exception:
            unresolved.append(f"{owner}[{name}]")
            continue
        value = _formula(cell.Formula, _address(cell))
        live[owner, name] = value
        pending.extend(_external_columns({(owner, name): value}))
    if unresolved:
        warnings.append("External columns unavailable: " + ", ".join(unresolved))
    # Compare normalized row formulas at the transition into the hourly model.
    edges, _ = _graph(live, [])
    paths = _paths(edges, starts)
    for key, path in paths.items():
        owner, name = key
        if key not in live or owner in ("IN", "OUT"):
            continue
        if owner == "SIM" and any(k[0] == "SIM" for k in path[:-1]):
            continue
        body = tables[owner.casefold()].ListColumns(name).DataBodyRange
        count = body.Rows.Count
        if count <= 1 or not live[key].text:
            continue
        patterns = {row[0] for row in body.FormulaR1C1}
        evidence.append(f"{_label(key)} {_address(body)} ({count} rows, patterns={len(patterns)})")
        if len(patterns) > 1:
            warnings.append(f"{_label(key)} varies by row. Graph uses first data row only.")
    warnings.append("DEV uses the first data row of table columns. Only listed entry columns checked across rows.")
    return live, evidence


def inspect_dev(book, starts, formulas, warnings):
    """No connection to the user's Excel instance, workbook edits, saves or macros."""
    with inspection_copy(book) as (copy, _):
        with PEExcelAdapter(copy, read_only=True) as adapter:
            try:
                result = _read(adapter.book, starts, formulas, warnings)
            except Exception as exc:
                # A traceback holding COM ranges can keep Excel alive during shutdown.
                message = str(exc) if isinstance(exc, (ValueError, KeyError)) else type(exc).__name__
                exc.__traceback__ = None
                raise RuntimeError(f"Cannot inspect DEV tables: {message}") from None
    return result
