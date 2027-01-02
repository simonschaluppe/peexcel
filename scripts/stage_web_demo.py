"""Stage the public notebooks and the local Plotly library without executing cells."""
from pathlib import Path
from shutil import copyfile

import nbformat
import yaml

ROOT = Path(__file__).resolve().parents[1]
WEB = ROOT / "website"
DEMO = ROOT / "notebooks/demo_usecase_web.ipynb"


# Previous download names. An alias always follows its public, executable
# tutorial. Distinct supplements keep their own source in notebooks/.
TUTORIAL_ALIASES = {
    "howto_assess": "tutorial_bewertung",
    "howto_analyze_electricity_balance": "tutorial_stromprofile",
    "howto_analyze_gridload": "tutorial_netzlast",
    "howto_create_project_from_different_timeseries_files": "tutorial_zeitreihen",
    "howto_excel_updated": "tutorial_excel",
}
SUPPLEMENTS = ("howto_excel", "howto_publication", "howto_batch_simulate")


def tutorial_sources():
    """The German Python sidebar determines which notebook sources are public."""
    config = yaml.safe_load((WEB / "_quarto.yml").read_text(encoding="utf-8"))
    sidebar = next(s for s in config["website"]["sidebar"] if s["id"] == "python")

    def links(entries):
        for item in entries:
            if isinstance(item, str):
                yield item
            else:
                yield item.get("href", "")
                yield from links(item.get("contents", []))

    for name in links(sidebar["contents"]):
        if name.endswith(".ipynb"):
            yield DEMO if name == DEMO.name else WEB / name


def stage_downloads(output):
    downloads = Path(output) / "downloads"
    downloads.mkdir(parents=True, exist_ok=True)
    sources = {p.stem: p for p in tutorial_sources()}
    for source in sources.values():
        target = downloads / source.name
        if not target.exists() or target.read_bytes() != source.read_bytes():
            copyfile(source, target)

    # Compatibility downloads historically shipped without saved outputs.
    legacy = {name: sources[key] for name, key in TUTORIAL_ALIASES.items()}
    for name in SUPPLEMENTS:
        legacy[name] = ROOT / "notebooks" / f"{name}.ipynb"
    for name, source in legacy.items():
        notebook = nbformat.read(source, as_version=4)
        for cell in notebook.cells:
            if cell.cell_type == "code":
                cell.outputs, cell.execution_count = [], None
        target = downloads / f"{name}.ipynb"
        content = (nbformat.writes(notebook) + "\n").encode("utf-8")
        if not target.exists() or target.read_bytes() != content:
            target.write_bytes(content)


def main():
    from plotly.offline import get_plotlyjs

    stage_downloads(WEB)
    target = WEB / DEMO.name
    if not target.exists() or target.read_bytes() != DEMO.read_bytes():
        copyfile(DEMO, target)

    # Use the same Plotly release as the Python reports, including its licence header.
    plotly_js = WEB / "assets/plotly.min.js"
    plotly_js.parent.mkdir(parents=True, exist_ok=True)
    bundle = get_plotlyjs().encode("utf-8")
    if not plotly_js.exists() or plotly_js.read_bytes() != bundle:
        plotly_js.write_bytes(bundle)


if __name__ == "__main__":
    main()
