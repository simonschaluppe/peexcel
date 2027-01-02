"""Stage the web tutorial and the local chart library for the building comparison."""
from pathlib import Path
from shutil import copyfile

from plotly.offline import get_plotlyjs

ROOT = Path(__file__).resolve().parents[1]
source = ROOT / "notebooks/demo_usecase_web.ipynb"
for directory in (ROOT / "website", ROOT / "website/downloads"):
    directory.mkdir(exist_ok=True)
    target = directory / source.name
    if not target.exists() or target.read_bytes() != source.read_bytes():
        copyfile(source, target)


# Use the same Plotly release as the Python reports, including its licence header.
plotly_js = ROOT / "website/assets/plotly.min.js"
plotly_js.parent.mkdir(parents=True, exist_ok=True)
bundle = get_plotlyjs().encode("utf-8")
if not plotly_js.exists() or plotly_js.read_bytes() != bundle:
    plotly_js.write_bytes(bundle)
