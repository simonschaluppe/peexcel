"""Stage the single, executed web tutorial for Quarto and its download."""
from pathlib import Path
from shutil import copyfile

ROOT = Path(__file__).resolve().parents[1]
source = ROOT / "notebooks/demo_usecase_web.ipynb"
for directory in (ROOT / "website", ROOT / "website/downloads"):
    directory.mkdir(exist_ok=True)
    target = directory / source.name
    if not target.exists() or target.read_bytes() != source.read_bytes():
        copyfile(source, target)
