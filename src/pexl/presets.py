"""Apply versioned Excel presets to scenarios."""
from __future__ import annotations

import pandas as pd

from pexl.model.scenario import Scenario
from pexl.schema import current, load_data
from pexl.schema._presets import _PRESET_METADATA, _preset_layout


def apply(
    scenario: Scenario, table: str, preset: str, *, version: str | None = None
) -> None:
    """Apply a named column from a packaged preset table (e.g. construction_type/Hol).

    Blank cells leave existing inputs intact, as in Excel. Variable names
    refer to the canonical IN schema, independent of Python attribute names.
    """
    data = load_data(table, version=version)
    header = list(data.columns)
    if "var_name" not in header or "PRESETS>" not in header:
        raise ValueError(f"{table!r} is not a preset table")
    start, rows = _preset_layout(header, data["var_name"], table)
    if preset not in header[start:]:
        raise KeyError(f"Unknown preset {table}/{preset}")

    column = data[preset]
    updates = {}
    for name, index in rows.items():
        value = column.iloc[index]
        if name in _PRESET_METADATA or pd.isna(value) or value == "":
            continue
        attr = current.ATTR_NAME_MAP.get(name)
        if attr is None or getattr(current.SCHEMA_META, attr).source != "IN":
            raise ValueError(f"Preset {table}/{preset} references unknown input {name!r}")
        if isinstance(value, str) and value in {"#N/A", "#REF!", "#VALUE!", "#DIV/0!", "#NUM!",
                                                 "#NAME?", "#NULL!"}:
            raise ValueError(f"Preset {table}/{preset} has an Excel error for {name!r}: {value}")
        updates[attr] = value
    recorded = current.ATTR_NAME_MAP.get(f"preset_recorded_{table}")
    if recorded is not None:
        updates[recorded] = preset
    vars(scenario.v).update(updates)
