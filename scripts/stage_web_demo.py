"""Stage the public notebooks and the local Plotly library without executing cells."""
from pathlib import Path
from shutil import copyfile

import yaml

ROOT = Path(__file__).resolve().parents[1]
WEB = ROOT / "website"
DEMO = ROOT / "notebooks/demo_usecase_web.ipynb"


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
    for source in tutorial_sources():
        target = downloads / source.name
        if not target.exists() or target.read_bytes() != source.read_bytes():
            copyfile(source, target)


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
