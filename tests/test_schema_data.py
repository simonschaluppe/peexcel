from pathlib import Path

import pandas as pd
import pytest

from pexl import schema


ROOT = Path(__file__).resolve().parents[1]


def test_versioned_schema_data_matches_excel():
    source = ROOT / "data" / "exports" / "schemas" / "schema_1.14.3_dev.xlsx"
    excel = pd.read_excel(source, sheet_name="LCA_Komponenten", keep_default_na=False)
    catalog = schema.load_data("LCA_Komponenten")
    pd.testing.assert_frame_equal(catalog, schema.load_data("LCA_Komponenten", version="1_14_3_dev"))
    assert list(catalog.columns) == list(excel.columns)
    assert list(catalog["Name"]) == list(excel["Name"])
    fossil = "GWP Fossil Errichtung[kg/FU]"
    assert pd.api.types.is_numeric_dtype(catalog[fossil])
    assert catalog[fossil].isna().sum() == (excel[fossil] == "").sum()
    assert catalog[fossil].sum() == pytest.approx(pd.to_numeric(excel[fossil]).sum())
    release = schema.load_data("LCA_Komponenten", version="1.14.2")
    assert list(release.columns) == list(catalog.columns)
    assert not release.equals(catalog)
    with pytest.raises(FileNotFoundError, match="LCA_Komponenten"):
        schema.load_data("LCA_Komponenten", version="1.13.1_dev")


def test_schema_create_copies_data_from_workbook_and_supports_older_exports(tmp_path):
    from openpyxl import load_workbook
    exports = ROOT / "data" / "exports" / "schemas"
    generated = tmp_path / "generated"
    current = schema.create(
        exports / "schema_1.14.3_dev.xlsx",
        dataset_dir=tmp_path / "1.14.3_dev",
        generated_dir=generated,
        data_sheets=["LCA_Komponenten", "construction_type", "geometry"],
    )
    for table in ("LCA_Komponenten", "construction_type", "geometry"):
        data = current.dataset_dir / "data" / f"{table}.csv"
        resource = generated / "data" / current.version / data.name
        assert data.read_bytes() == resource.read_bytes()
    without_tables = tmp_path / "legacy_export.xlsx"
    workbook = load_workbook(exports / "schema_1.13.1_dev.xlsx")
    del workbook["construction_type"]
    workbook.save(without_tables)
    workbook.close()
    old = schema.create(
        without_tables, dataset_dir=tmp_path / "1.13.1_dev", generated_dir=generated,
    )
    assert old.schema_module.is_file()
    assert not (generated / "data" / old.version).exists()
