"""Structural and publication checks for the website teaching workflow."""
import sys
from pathlib import Path
from xml.etree import ElementTree as ET

import nbformat
import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
from component_teaching import categories, cellar_svg
from website_assets import build, prepare_assessment, NOTEBOOKS
from pexl.model.scenario import Scenario
from pexl.spatial import render_svg, section_layout_from_scenario


def test_teaching_style_preserves_geometry_and_input():
    from copy import deepcopy
    s = Scenario("Teaching")
    s.v.NFA_total = s.v.NFA_residential = 600
    s.v.building_count, s.v.storey_count_avg = 1, 2
    section = section_layout_from_scenario(s)
    before = deepcopy(section)
    source = ET.fromstring(render_svg(section))
    result = ET.fromstring(render_svg(section, style="teaching"))
    assert section == before
    original = {n.get("id"): n for n in source.iter() if n.get("id")}
    for node in result:
        if node.get("data-kind"):
            assert node.get("id") in original
            for key in ("x", "y", "width", "height", "d", "transform"):
                assert node.get(key) == original[node.get("id")].get(key)
    with pytest.raises(ValueError, match="annotations"):
        render_svg(section, style="teaching", annotations=True)


def test_cellar_boundary_and_category_identity():
    names = dict(categories())
    assert len(names) == 20
    root = ET.fromstring(cellar_svg())
    nodes = {n.get("id"): n for n in root.iter() if n.get("id")}
    assert nodes["slab:A:f0"].get("data-category") == "COMP_name_basement_ceiling"
    assert nodes["slab:A:f1"].get("data-category") == "COMP_name_ceiling"
    assert nodes["slab:A:f-1"].get("data-category") == "COMP_name_basement_floor_unheated"
    assert nodes["A:f-1:left"].get("data-category") == "COMP_name_wall_ec_unheated"
    assert {n.get("data-category") for n in root.iter() if n.get("data-category")} <= names.keys()
    boundary = nodes["boundary"]
    bottom = float(boundary.get("y")) + float(boundary.get("height"))
    assert bottom <= float(nodes["A:f-1:s0"].get("y")) + 0.001
    assert bottom > float(nodes["slab:A:f0"].get("y"))


def test_build_publishes_only_clean_notebook_copies(tmp_path):
    before = {name: (ROOT / "notebooks" / f"{name}.ipynb").read_bytes() for name in NOTEBOOKS}
    build(tmp_path)
    for name in NOTEBOOKS:
        assert (ROOT / "notebooks" / f"{name}.ipynb").read_bytes() == before[name]
        copy = nbformat.read(tmp_path / "downloads" / f"{name}.ipynb", as_version=4)
        assert all(not c.outputs and c.execution_count is None for c in copy.cells if c.cell_type == "code")
    assert not (tmp_path / "assets/primary_energy_balance.html").exists()
    assert (tmp_path / "assets/components/index.html").exists()
    assert (tmp_path / "assets/assessment-explained/index.html").is_file()
    assert (tmp_path / "illustrations/branding/logo.png").read_bytes() == (ROOT / "website/illustrations/branding/logo.png").read_bytes()
    explained = nbformat.read(tmp_path / "downloads/howto_assessment_explained.ipynb", as_version=4)
    assert all(not c.outputs and c.execution_count is None for c in explained.cells if c.cell_type == "code")
    for source in (ROOT / "website/illustrations").rglob("*"):
        if source.is_file():
            assert (tmp_path / "illustrations" / source.relative_to(ROOT / "website/illustrations")).read_bytes() == source.read_bytes()
    assert not (tmp_path / "media").exists()



def test_assessment_compatibility_helper_returns_direct_tutorial(tmp_path):
    source = ROOT / "website/tutorial_bewertung.ipynb"
    before = source.read_bytes()
    assert prepare_assessment(tmp_path) == source
    page = nbformat.read(source, as_version=4)
    assert source.read_bytes() == before
    assert page.cells[0].cell_type == "raw"
    assert "enabled: false" in page.cells[0].source
    assert any(c.get("outputs") for c in page.cells if c.cell_type == "code")
    assert (tmp_path / "downloads" / source.name).read_bytes() == before
    assert not (tmp_path / "assessment.ipynb").exists()


def test_explorer_uses_explicit_project_export(tmp_path):
    import shutil
    from assessment_explained import build as build_explorer
    source = tmp_path / "Eigenes Projekt.xlsx"
    shutil.copyfile(ROOT / "data/exports/typologies/building_sector/annual-00001.xlsx", source)
    page = build_explorer(tmp_path / "explorer.html", source=source)
    html = page.read_text(encoding="utf-8")
    assert "Eigenes Projekt.xlsx" in html
    assert "EFH_1G|vor1919|WP_Sole|PV30|noFlex" in html
    import json
    import re
    payload = json.loads(re.search(r'id="assessment-data">(.*?)</script>', html, re.S).group(1))
    assert payload['defaults'] == [0, 1, 2]

def test_canonical_illustrations_copy_and_in_place_build(tmp_path):
    from website_assets import _copy_illustrations

    source = ROOT / "website/illustrations"
    before = {p.relative_to(source): p.read_bytes() for p in source.rglob("*") if p.is_file()}
    _copy_illustrations(ROOT / "website")
    _copy_illustrations(tmp_path)
    assert not (tmp_path / "media").exists()
    for relative, content in before.items():
        assert (source / relative).read_bytes() == content
        assert (tmp_path / "illustrations" / relative).read_bytes() == content
