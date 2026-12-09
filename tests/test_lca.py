import json
from pathlib import Path

import pandas as pd
import pytest

from pexl import lca, presets, schema
from pexl.model.scenario import Scenario


# Saved IN/OUT scenario columns from ka_PEQ_Nachweistool_DEV.xlsb at 99ca2da.
EXCEL_CASES = json.loads(
    (Path(__file__).parent / "fixtures" / "lca_1_14_3_dev.json").read_text(encoding="utf-8")
)


def _scenario(name):
    scenario = Scenario(name)
    vars(scenario.v).update(EXCEL_CASES[name]["inputs"])
    return scenario


@pytest.mark.parametrize("name", list(EXCEL_CASES))
def test_matches_saved_excel_scenario(name):
    scenario = _scenario(name)
    before = vars(scenario.v).copy()
    detail = lca.recalculate(scenario)
    expected = EXCEL_CASES[name]["results"]

    for key, value in expected.items():
        if isinstance(value, bool):
            assert getattr(scenario.v, key) is value
        else:
            assert getattr(scenario.v, key) == pytest.approx(value, abs=1e-10)
    assert detail.loc["wall", "total"] == pytest.approx(expected["GWP_ee_wall"])
    assert detail.loc["TES_base_HCDHW", "quantity_per_gfa"] == 1
    assert all(vars(scenario.v)[key] == value for key, value in before.items() if key not in expected)


def test_preset_leaves_blank_cells_and_quantities_intact():
    scenario = _scenario("Aspern PVCheck | m-F3")
    old_glazing = scenario.v.COMP_name_windowglazing
    old_area = scenario.v.COMP_area_wall
    presets.apply(scenario, "construction_type", "Bestand")
    assert scenario.v.COMP_name_wall == "AWBest_verputzt_reinigenstreicheninklGerüst"
    assert scenario.v.preset_recorded_construction_type == "Bestand"
    assert scenario.v.COMP_name_windowglazing == old_glazing
    assert scenario.v.COMP_area_wall == old_area


def test_equipment_and_phases_follow_thg_and_mim_boundaries():
    scenario = _scenario("Aspern PVCheck | m-F3")
    scenario.v.COMP_name_PV = "PV Anlage (Module inkl. WR)"
    scenario.v.COMP_fu_PV = scenario.v.GFA_total / 10
    scenario.v.ee_sysbound_PV = False
    scenario.v.ee_sysbound_MIM = False
    detail = lca.recalculate(scenario)
    assert detail.loc["PV", "A1A3_fossil"] == 0
    assert scenario.v.GWP_ee_PV == 0
    assert scenario.v.GWP_ee_lc_mob == 0
    scenario.v.ee_sysbound_B4 = True
    scenario.v.ee_sysbound_C1C4 = True
    detail = lca.recalculate(scenario)
    assert detail.loc["PV", "B4_fossil"] == pytest.approx(23.17)
    assert detail.loc["PV", "C1C4_biogenic"] == 0
    assert scenario.v.GWP_ee_PV == pytest.approx(23.17)
    assert scenario.v.GWP_lc_OE_total == EXCEL_CASES[scenario.column_name]["inputs"]["GWP_lc_OE_total"]


@pytest.mark.parametrize("problem", ["missing", "duplicate", "incompatible", "missing factor", "bad factor"])
def test_invalid_catalog_leaves_scenario_untouched(problem):
    scenario = _scenario("Aspern PVCheck | m-F3")
    before = vars(scenario.v).copy()
    catalog = schema.load_data("LCA_Komponenten", version="1.14.3_dev")
    selected = catalog["Name"] == scenario.v.COMP_name_wall
    factor = "GWP Fossil Errichtung[kg/FU]"
    if problem == "missing":
        catalog = catalog.loc[~selected]
    elif problem == "duplicate":
        catalog = pd.concat([catalog, catalog.loc[selected]])
    elif problem == "incompatible":
        catalog.loc[selected, "Funct. Unit [FU]"] = "kWh"
    elif problem == "missing factor":
        catalog.loc[selected, factor] = None
    else:
        catalog[factor] = catalog[factor].astype(object)
        catalog.loc[selected, factor] = "#VALUE!"
    with pytest.raises(ValueError, match="COMP_name_wall"):
        lca.recalculate(scenario, catalog=catalog)
    assert vars(scenario.v) == before


def test_unused_selection_and_zero_quantity_are_allowed():
    scenario = _scenario("Aspern PVCheck | m-F3")
    scenario.v.COMP_name_wall = None
    scenario.v.COMP_name_roof_flat = "unknown component"
    scenario.v.COMP_area_roof_flat = 0
    detail = lca.recalculate(scenario)
    assert detail.loc["wall", "total"] == detail.loc["roof_flat", "total"] == 0



def test_custom_phase_recalculates_lifecycle_result_and_declaration():
    scenario = _scenario("Aspern PVCheck | m-F3")
    scenario.v.declaration_achieved_pedm = None
    scenario.v.mobility_is_included = True
    scenario.v.PEI_balance = 1
    scenario.v.ee_sysbound_C1C4 = True
    catalog = schema.load_data("LCA_Komponenten")
    selected = catalog["Name"] == scenario.v.COMP_name_wall
    catalog.loc[selected, "GWP Fossil End-of_use [kg/FU]"] = 5
    catalog.loc[selected, "GWP Biogenic End-of_use [kg/FU]"] = 0
    detail = lca.recalculate(scenario, catalog=catalog)
    assert detail.loc["wall", "C1C4_fossil"] == pytest.approx(
        5 * scenario.v.COMP_area_wall / scenario.v.GFA_total
    )
    assert scenario.v.GWP_lc_total == pytest.approx(scenario.v.GWP_lc_EE_total + scenario.v.GWP_lc_OE_total)
    assert scenario.v.test_ghg_oe_plus_ee_is_total == pytest.approx(0)
    assert scenario.v.declaration_achieved_cnped is True
