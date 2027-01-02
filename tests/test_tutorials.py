"""Check direct Quarto tutorial sources and their publication contract."""
from pathlib import Path
import ast
import re
import sys

import nbformat
import pytest
import yaml

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
from stage_web_demo import DEMO, stage_downloads, tutorial_sources
from render_english_site import CONTRIBUTOR_GUIDES, INTERNAL_DOWNLOADS, _write_tutorial_redirects

SOURCES = list(tutorial_sources())
INTERNAL = {"tutorial_schema.ipynb", "tutorial_website.ipynb"}
EXTERNAL = {"tutorial_batch", "tutorial_baubook"}


def frontmatter(notebook):
    return yaml.safe_load(notebook.cells[0].source.strip().removeprefix("---").removesuffix("---"))


@pytest.mark.parametrize("source", SOURCES, ids=lambda p: p.stem)
def test_tutorial_is_standalone_and_does_not_execute_in_quarto(source):
    notebook = nbformat.read(source, as_version=4)
    nbformat.validate(notebook)
    metadata = frontmatter(notebook)
    assert metadata["lang"] == "de"
    assert metadata["format"]["html"]["code-fold"] is False
    assert metadata["title"] and metadata["description"]
    assert metadata["execute"]["enabled"] is False
    prose = "\n".join(c.source for c in notebook.cells if c.cell_type == "markdown")
    assert "Voraussetzungen" in prose
    if source != DEMO:
        assert "## Weiterarbeiten" in prose
    assert f"downloads/{source.name}" in prose
    for cell in notebook.cells:
        if cell.cell_type == "code":
            ast.parse(cell.source)
            assert not re.search(r"[A-Z]:\\Users\\", cell.source)
            assert all(o.output_type != "error" for o in cell.outputs)
            for output in cell.outputs:
                data = output.get("data", {})
                if "application/vnd.plotly.v1+json" in data:
                    assert "text/html" in data, "Static Quarto rendering needs an HTML representation"
    if source.stem in EXTERNAL:
        assert all(not c.get("outputs") for c in notebook.cells)
    else:
        assert all(c.execution_count is not None for c in notebook.cells if c.cell_type == "code")
    if source.stem in {"tutorial_wien", "tutorial_bewertung", "tutorial_excel", "tutorial_grafikexport",
                       "tutorial_netzlast", "tutorial_sankey", "tutorial_stromprofile"}:
        assert any("Plotly.newPlot" in o.get("data", {}).get("text/html", "")
                   for c in notebook.cells for o in c.get("outputs", []))


def test_navigation_and_overview_cover_each_tutorial_once():
    web = ROOT / "website"
    config = yaml.safe_load((web / "_quarto.yml").read_text(encoding="utf-8"))
    render = config["project"]["render"]
    assert "tutorial_*.ipynb" in render and DEMO.name in render
    assert "!downloads/**" in render and "assessment.ipynb" not in render
    assert all(f"!{name}" in render and (web / name).is_file() for name in INTERNAL)
    assert all(f"!downloads/{name}" in config["project"]["resources"] for name in INTERNAL_DOWNLOADS)
    names = [p.name for p in SOURCES]
    assert len(set(names)) == len(names)
    assert set(names) == ({p.name for p in web.glob("tutorial_*.ipynb")} - INTERNAL) | {DEMO.name}
    assert all(f"!{name}" not in render for name in names)

    english = yaml.safe_load((web / "en/_quarto.yml").read_text(encoding="utf-8"))
    sidebar = next(s for s in english["website"]["sidebar"] if s["id"] == "python")
    entries = [item for section in sidebar["contents"]
               for item in section.get("contents", [section]) if item["href"].endswith(".html")]
    assert [item["href"] for item in entries] == [f"../{p.stem}.html" for p in SOURCES]
    assert all("(DE)" in item["text"] for item in entries)
    for lang in ("", "en"):
        overview = (web / lang / "python.qmd").read_text(encoding="utf-8")
        assert "<iframe" not in overview
        directory = overview.split("{#tutorials}")[1]
        links = re.findall(r"\[([^\]]+)\]\((?:\.\./)?((?:tutorial_\w+|demo_usecase_web)\.(?:html|ipynb))\)", directory)
        assert [href for _, href in links] == [
            f"{p.stem}.html" if lang else p.name for p in SOURCES
        ]
        if lang:
            assert all("(DE)" in label for label, _ in links)
        assert not any(Path(name).stem in overview for name in INTERNAL)


def test_quarto_staging_keeps_public_notebooks_and_redirects(tmp_path):
    originals = {p: p.read_bytes() for p in SOURCES}
    stage_downloads(tmp_path)
    _write_tutorial_redirects(tmp_path)
    copies = tmp_path / "downloads"
    assert {p.name for p in copies.iterdir()} == {p.name for p in SOURCES}
    for path, before in originals.items():
        assert before == path.read_bytes() == (copies / path.name).read_bytes()
    for legacy, name in CONTRIBUTOR_GUIDES.items():
        assert name in INTERNAL
        assert f"master/website/{name}" in (tmp_path / legacy).read_text(encoding="utf-8")


def test_example_files_referenced_by_tutorials_exist():
    for source in SOURCES:
        for cell in nbformat.read(source, as_version=4).cells:
            if cell.cell_type == "code":
                for path in re.findall(r'"(?:\.\./)?((?:data/exports|website/beispiele)/[^"{}\n]+\.xlsx)"', cell.source):
                    assert (ROOT / path).is_file(), (source.name, path)


def test_tutorial_downloads_keep_outputs_and_build_does_not_rewrite_sources(tmp_path):
    sys.path.insert(0, str(ROOT / "scripts"))
    from website_assets import build
    originals = {p: p.read_bytes() for p in (ROOT / "notebooks").glob("howto_*.ipynb")}
    tutorials = {p: p.read_bytes() for p in SOURCES}
    build(tmp_path)
    for source, content in {**originals, **tutorials}.items():
        assert source.read_bytes() == content
    for source, content in tutorials.items():
        assert (tmp_path / "downloads" / source.name).read_bytes() == content
    assert not any((tmp_path / "downloads" / name).exists() for name in INTERNAL_DOWNLOADS)
    assert not list(tmp_path.glob("*.ipynb")), "No generated notebook pages"
    legacy = (tmp_path / "tutorials/howto_excel.html").read_text(encoding="utf-8")
    assert "tutorial_excel.html" in legacy


def test_tutorial_links_have_source_targets():
    for source in SOURCES:
        notebook = nbformat.read(source, as_version=4)
        for cell in notebook.cells:
            if cell.cell_type != "markdown":
                continue
            for target in re.findall(r"\]\(([^)#]+)(?:#[^)]*)?\)", cell.source):
                if target.startswith(("https://", "http://", "downloads/")):
                    continue
                assert (ROOT / "website" / target).is_file(), (source.name, target)


def test_baubook_tutorial_handles_keyed_reference_values_without_network(monkeypatch, tmp_path):
    from pexl.io import baubook
    import pandas as pd

    class Session:
        closed = False

        def close(self):
            self.closed = True

    session = Session()
    monkeypatch.setattr(baubook, "load_credentials", lambda path: ("test", "not-a-key"))
    monkeypatch.setattr(baubook, "create_baubook_session", lambda *args: session)
    monkeypatch.setattr(baubook, "get_products", lambda *args, **kwargs: {
        "items": [{"id": "p1", "name": "Beispiel"}]
    })
    monkeypatch.setattr(baubook, "get_categories", lambda *args: {
        "c1": {"Titel": {"de": "Beispielkategorie"}}
    })

    def references(current, reference_type):
        assert current is session and reference_type == "ZG"
        return {"items": {"r1": {"Wert": 1}, "r2": {"Wert": 2}}}

    monkeypatch.setattr(baubook, "get_reference_values", references)
    notebook = nbformat.read(ROOT / "website/tutorial_baubook.ipynb", as_version=4)
    namespace = {}
    for cell in notebook.cells:
        if cell.cell_type == "code":
            exec(compile(cell.source, "tutorial_baubook.ipynb", "exec"), namespace)
            namespace["OUTPUT"] = tmp_path
    assert namespace["referenzen"]["reference_id"].tolist() == ["r1", "r2"]
    assert len(pd.read_excel(tmp_path / "tutorial_baubook_referenzwerte.xlsx")) == 2
    assert session.closed


def test_python_gallery_pages_and_study_controls():
    web = ROOT / "website"
    for language in ("", "en"):
        folder = web / language
        config = yaml.safe_load((folder / "_quarto.yml").read_text(encoding="utf-8"))
        sidebar = next(s for s in config["website"]["sidebar"] if s["id"] == "python")
        links = [item["href"] for item in sidebar["contents"] if "href" in item]
        assert links == ["python.qmd", "python.html#setup", "python-datenmodell.qmd",
                         "python-parameterstudien.qmd", "python.html#tutorials"]
        overview = (folder / "python.qmd").read_text(encoding="utf-8")
        for anchor in ("setup", "tutorials", "beispiele"):
            assert f"{{#{anchor}}}" in overview
        for slug, include in (("datenmodell", "_python-vergleich.qmd"),
                              ("parameterstudien", "_python-auswahl.qmd")):
            page = (folder / f"python-{slug}.qmd").read_text(encoding="utf-8")
            assert include in page and (web / include).is_file()
            if slug == "parameterstudien":
                assert "GWB_5G-180.csv" in page and "python-studie.js" in page


def test_study_download_preserves_the_full_scen_rows():
    import pandas as pd

    original = ROOT / "data/exports/typologies/building_sector/scenarios_5400_SCEN.csv"
    published = ROOT / "website/beispiele/GWB_5G-180.csv"
    options = dict(sep=";", encoding="utf-8-sig", dtype=str, keep_default_na=False)
    all_rows = pd.read_csv(original, **options)
    plan = pd.read_csv(published, **options)
    periods = ("1945-59", "1960-79", "1980-89")
    names = all_rows["Scenario Name"]
    expected = all_rows[names.str.startswith(tuple(f"GWB_5G|{age}|" for age in periods))]
    pd.testing.assert_frame_equal(plan, expected.reset_index(drop=True))
    keys = plan["Scenario Name"].str.split("|", regex=False, expand=True)
    assert len(keys) == len(keys.drop_duplicates()) == 180
    assert keys.nunique().tolist() == [1, 3, 10, 3, 2]
    # The browser filters complete source lines by their first field.
    assert plan.columns[0] == "Scenario Name"
    lines = published.read_text(encoding="utf-8-sig").splitlines()
    assert [row.split(";", 1)[0] for row in lines[1:]] == plan["Scenario Name"].tolist()
    pilot = plan[plan["Scenario Name"].str.startswith("GWB_5G|1960-79|WP_Luft|PV70|")]
    assert len(pilot) == 2
    inputs = pilot.drop(columns=["Scenario Name", "Kommentar"])
    assert list(inputs.iloc[0].compare(inputs.iloc[1]).index) == ["Presets_flexibility_system_table"]


def test_vienna_gallery_counts_exported_fields_not_parameters():
    from pexl import Project

    project = Project.from_excel(ROOT / "website/beispiele/Wien-5G-1.14.2.xlsx")
    frame = project.inn.to_frame().drop(columns="project_scenario_name")
    assert len(frame) == 7

    def differences(a, b):
        return set(frame.loc[f"Wien 5G | {a}"].compare(frame.loc[f"Wien 5G | {b}"]).index)

    assert differences("HW", "F") == {"FLEX_PV_is_used"}
    assert len(differences("HW", "S")) == 8
    assert differences("OW50", "S") == {"PV_simplified_name", "PV_id"}
