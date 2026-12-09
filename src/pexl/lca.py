"""Recalculate embodied GWP for a PEQ-Nachweistool scenario."""
from __future__ import annotations

from math import isclose, isfinite

import pandas as pd

from pexl.model.scenario import Scenario
from pexl.schema import current, load_data


# Rows 17–43 on THG. The separate window entry contributes to the subtotal
# even though OUT only exports the window-frame and glazing detail.
_CONSTRUCTION = (
    "wall", "windows", "roof_flat", "roof_pitched", "floor", "ceiling",
    "terrace", "basement_ceiling", "fundament", "ceil_to_air",
    "wall_earth_contacted", "internal_wall_load", "internal_wall_nonload",
    "ceiling_topfloor", "wall_ec_unheated", "basement_floor_unheated",
    "columns", "internal_wall_unheated", "unheated_horizontal", "balconies",
    "windowframe", "windowglazing", "garage_horizontal", "garage_columns",
    "other_1", "other_2", "other_3",
)
_TES_BASE = {"HCDHW": "HCDHW", "ventilation": "ventilation",
             "plumbing": "plumbing", "electric": "electro"}
# THG uses the selected catalog row's unit for individually modelled plants.
# For PV, battery and solar thermal, the input has a defined physical quantity.
_TES_EQUIPMENT = {
    "PV": "m²pv", "boreholes": None, "ahu_1": None, "ahu_2": None,
    "buffer_storage": None, "BESS": "kwh", "energy_1": None, "energy_2": None,
    "solarthermal": "m²st",
}
_PHASES = {
    "A1A3": ("GWP Fossil Errichtung[kg/FU]", "GWP Biogenic Errichtung [kg/FU]"),
    "B4": ("GWP Fossil Instandsetzung [kg/FU]", "GWP Biogenic Instandsetzung [kg/FU]"),
    "C1C4": ("GWP Fossil End-of_use [kg/FU]", "GWP Biogenic End-of_use [kg/FU]"),
}
_TOTALS = ("GWP Fossil Gesamt[kg/FU]", "GWP Biogenic Gesamt [kg/FU]")
_UNIT = "Funct. Unit [FU]"


def _blank(value) -> bool:
    return bool(pd.isna(value)) or (isinstance(value, str) and not value.strip())


def _number(value, label: str) -> float:
    try:
        number = float(value)
    except (TypeError, ValueError, OverflowError):
        raise ValueError(f"{label}: expected a finite number, got {value!r}") from None
    if not isfinite(number):
        raise ValueError(f"{label}: expected a finite number, got {value!r}")
    return number


def _flag(value, label: str) -> bool:
    if isinstance(value, str):
        value = value.strip().casefold()
        if value in {"true", "wahr", "1", "1.0"}:
            return True
        if value in {"false", "falsch", "0", "0.0"}:
            return False
    elif not _blank(value) and value in (0, 1):
        return bool(value)
    raise ValueError(f"{label}: expected a boolean, got {value!r}")


def _unit(value) -> str:
    if _blank(value):
        return ""
    key = str(value).strip().casefold().replace(" ", "").replace("m2", "m²").rstrip(".")
    return {"lfm": "m", "stück": "stk"}.get(key, key)


def _phase_factors(
    component: pd.Series, active_phases: dict[str, bool], label: str
) -> dict[str, tuple[float, float]]:
    factors = {}
    for phase, columns in _PHASES.items():
        if not active_phases[phase]:
            factors[phase] = (0.0, 0.0)
            continue
        values = []
        for index, column in enumerate(columns):
            value = component[column]
            if _blank(value):
                # The standard catalog stores absent phases as blank Excel cells.
                # Confirm that they have no residual impact using the LCA total.
                other_values = [component[pair[index]] for pair in _PHASES.values()]
                known = sum(_number(v, label) for v in other_values if not _blank(v))
                total = _number(component.get(_TOTALS[index]), f"{label}, {_TOTALS[index]}")
                if not isclose(total, known, rel_tol=1e-9, abs_tol=1e-9):
                    raise ValueError(f"{label}: missing GWP factor {column!r}")
                value = 0.0
            values.append(_number(value, f"{label}, {column}"))
        factors[phase] = tuple(values)
    return factors


def _component_result(
    inputs: dict, catalog: pd.DataFrame, active_phases: dict[str, bool],
    *, name_key: str, quantity_key: str | None, gfa: float, expected_unit: str | None,
) -> dict:
    name = inputs[name_key]
    selected = not _blank(name) and name not in (0, "0")
    quantity = inputs[quantity_key] if quantity_key else (gfa if selected else 0.0)
    if _blank(quantity) and not selected:
        quantity = 0.0
    quantity = _number(quantity, quantity_key or name_key)
    if quantity < 0:
        raise ValueError(f"{quantity_key}: component quantity must be nonnegative")

    unit = expected_unit
    factors = {phase: (0.0, 0.0) for phase in _PHASES}
    if selected and quantity and any(active_phases.values()):
        label = f"{name_key} ({name!r})"
        key = str(name).casefold()
        if key not in catalog.index:
            raise ValueError(f"{label}: component missing from catalog")
        component = catalog.loc[key]
        if isinstance(component, pd.DataFrame):
            raise ValueError(f"{label}: duplicate component name in catalog")

        unit = _unit(component[_UNIT])
        if not unit and quantity_key is None and str(name).startswith("TGA_Basis_"):
            # THG fixes the basic TES quantity and unit to GFA, while its
            # corresponding standard catalog entries have a blank FU field.
            unit = "m²bgf"
        if not unit or unit.startswith("#") or (expected_unit and unit != expected_unit):
            expected = expected_unit or "a valid functional unit"
            raise ValueError(f"{label}: expected {expected}, got {component[_UNIT]!r}")
        factors = _phase_factors(component, active_phases, label)

    result = dict(name=name, quantity=quantity, unit=unit, quantity_per_gfa=quantity / gfa)
    for phase, (fossil, biogenic) in factors.items():
        result[f"{phase}_fossil"] = fossil * result["quantity_per_gfa"]
        result[f"{phase}_biogenic"] = biogenic * result["quantity_per_gfa"]
    for kind in ("fossil", "biogenic"):
        result[kind] = sum(result[f"{phase}_{kind}"] for phase in _PHASES)
    result["total"] = result["fossil"] + result["biogenic"]
    return result


def recalculate(scenario: Scenario, *, catalog: pd.DataFrame | None = None) -> pd.DataFrame:
    """Update a simulated scenario's embodied GWP and return the component breakdown.

    Contributions are expressed in kg CO₂e/m² GFA over the assessed lifecycle.
    Quantities and operational results come from the scenario. A custom catalog
    must use the original Excel column names. The catalog defaults to the
    active schema's LCA_Komponenten table.

    For equipment with a variable functional unit (e.g. boreholes), the
    supplied quantity must already use the selected catalog unit, as in THG.
    All validation and calculation finish before the scenario is updated.
    """
    if catalog is None:
        catalog = load_data("LCA_Komponenten")
    required = {"Name", _UNIT, *(column for pair in _PHASES.values() for column in pair)}
    if not catalog.columns.is_unique:
        raise ValueError("LCA catalog has duplicate column names")
    if missing := required.difference(catalog.columns):
        raise ValueError(f"LCA catalog missing columns: {', '.join(sorted(missing))}")
    catalog = catalog.set_index(catalog["Name"].astype("string").str.casefold())

    inputs = scenario.to_var_dict()
    gfa = _number(inputs["GFA_total"], "GFA_total")
    if gfa <= 0:
        raise ValueError("GFA_total must be positive")
    active_phases = {
        phase: _flag(inputs[f"ee_sysbound_{phase}"], f"ee_sysbound_{phase}") for phase in _PHASES
    }
    # In 1.14.3_dev THG!AA55:AB55 uses the same phase flags as other TES;
    # the separate PV checkbox (THG!C77) does not enter the PV GWP formula.
    specs = [
        ("construction", key, key, f"COMP_area_{'ceilings' if key == 'ceiling' else key}",
         "stk" if key in ("columns", "garage_columns") else "m²")
        for key in _CONSTRUCTION
    ]
    specs += [
        ("TES", name, f"TES_base_{output}", None, "m²bgf")
        for name, output in _TES_BASE.items()
    ]
    specs += [
        ("TES", key, key, f"COMP_fu_{key}", unit) for key, unit in _TES_EQUIPMENT.items()
    ]

    updates = {}
    detail = []
    for group, key, output, quantity_key, unit in specs:
        output_key = f"GWP_ee_{output}"
        contribution = _component_result(
            inputs, catalog, active_phases, name_key=f"COMP_name_{key}",
            quantity_key=quantity_key, gfa=gfa, expected_unit=unit,
        )
        detail.append(dict(component=output, group=group, **contribution))
        if key != "windows":
            updates[output_key] = contribution["total"]

    for suffix, kind in (("", "total"), ("_fossil", "fossil"), ("_biogenic", "biogenic")):
        for group in ("construction", "TES"):
            updates[f"GWP_ee_total_{group}{suffix}"] = sum(
                row[kind] for row in detail if row["group"] == group
            )
        updates[f"GWP_ee_total{suffix}"] = (
            updates[f"GWP_ee_total_construction{suffix}"] + updates[f"GWP_ee_total_TES{suffix}"]
        )

    include_mobility = _flag(inputs["ee_sysbound_MIM"], "ee_sysbound_MIM")
    for output, count, factor in (
        ("GWP_ee_mob_fossile", "GWP_miv_count_fossile", "GWP_mobility_construction_fossil"),
        ("GWP_ee_mob_ev", "GWP_miv_count_ev", "GWP_mobility_construction_ev"),
    ):
        updates[output] = (
            _number(inputs[count], count) * _number(inputs[factor], factor) * 1000 / gfa
            if include_mobility else 0.0
        )
    mobility = updates["GWP_ee_mob_fossile"] + updates["GWP_ee_mob_ev"]
    updates["GWP_ee_lc_mob"] = mobility

    embodied = mobility + updates["GWP_ee_total_construction"] + updates["GWP_ee_total_TES"]
    updates["GWP_lc_EE_total"] = embodied

    oe = inputs["GWP_lc_OE_total"]
    oe_building = inputs["GWP_oe_lc_building"]
    oe_mobility = inputs["GWP_oe_lc_mob"]
    if _blank(oe_building) or _blank(oe_mobility):
        operational = _number(oe, "GWP_lc_OE_total")
    else:
        operational = (
            _number(oe_mobility, "GWP_oe_lc_mob") + _number(oe_building, "GWP_oe_lc_building")
        )
    total = operational + mobility + updates["GWP_ee_total_construction"] + updates["GWP_ee_total_TES"]
    updates["GWP_lc_total"] = total
    stored_oe = operational if _blank(oe) else _number(oe, "GWP_lc_OE_total")
    updates["test_ghg_oe_plus_ee_is_total"] = (embodied + stored_oe) - total
    pedm = inputs["declaration_achieved_pedm"]
    if total < 320 and _blank(pedm):
        # Older exports contain the inputs to the PEQ+M check but no result flag.
        pedm = (
            _flag(inputs["mobility_is_included"], "mobility_is_included")
            and _number(inputs["PEI_balance"], "PEI_balance") > 0
        )
    updates["declaration_achieved_cnped"] = total < 320 and _flag(
        pedm, "declaration_achieved_pedm"
    )

    if not all(isfinite(value) for value in updates.values()):
        raise ValueError("LCA results exceed the supported numeric range")
    breakdown = pd.DataFrame(detail).set_index("component")
    vars(scenario.v).update({current.ATTR_NAME_MAP[key]: value for key, value in updates.items()})
    return breakdown
