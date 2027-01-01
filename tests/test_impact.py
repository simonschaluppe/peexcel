"""Impact analysis with a small cross-table model and no dependency on Excel."""
from contextlib import contextmanager
import json
from pathlib import Path
import sys
from types import SimpleNamespace
import zipfile

from openpyxl import Workbook
import pytest

from pexl import cli
from pexl.schema import current
from pexl.validate import impact, _impact_excel
from pexl.validate.impact import Formula, analyze_impact, format_impact


@pytest.fixture
def model(tmp_path, monkeypatch):
    monkeypatch.setattr(current, "SCHEMA_VERSION", "1_2_dev")
    dataset = tmp_path / "data/schemas/1.2_dev"
    dataset.mkdir(parents=True)
    (dataset / "IN.csv").write_text(
        "var_name;Formel;comment\n"
        "profile;PV!D20;\n"
        "idx;MATCH(PROFILE,profiles,0);\n"
        "literal;\"=\"\"profile\"\"\";\n"
        "list;profiles;\n"
        "broken;#BEZUG!D21;\n"
        "unknown;INDIREKT(A1);profile\n"
        "first;idx+last;\n"
        "last;first;\n", encoding="utf-8")
    (dataset / "SIM.csv").write_text(
        "var_name;Formula\nhourly;=input_table[@Selected]\n"
        "yield;=[@[hourly]]\nnext;=SUM(sim[@[hourly]:[yield]])\n", encoding="utf-8")
    (dataset / "OUT.csv").write_text(
        "var_name;Formel\nyield;SUMME(sim[yield])/1000\nbalance;yield*2\n", encoding="utf-8")
    return tmp_path


def test_exact_name_cycle_and_limits(model):
    r = analyze_impact("pRoFiLe", root=model)
    assert r["schema"] == "1.2_dev"
    results = r["results"][0]
    assert results["definition"] == "IN[profile]"
    assert [d["target"] for d in results["dependents"]] == ["IN[idx]", "IN[first]", "IN[last]"]
    assert results["dependents"][-1]["path"] == ["IN[profile]", "IN[idx]", "IN[first]", "IN[last]"]
    assert r["hits"] == ["Metadata IN.csv:7 (comment)"]
    problems = {u["variable"]: u["reasons"] for u in r["unresolved"]}
    assert problems["IN[broken]"] == ["broken #REF!"]
    assert problems["IN[unknown]"] == ["dynamic reference"]
    assert problems["SIM[hourly]"] == ["external column input_table[@Selected]"]
    assert "Missing excel/vba" in format_impact(r)
    assert "Missing or invalid presets" in format_impact(r)
    assert "Missing src/pexl" in format_impact(r)
    with pytest.raises(ValueError, match="not found"):
        analyze_impact("prof", root=model)


def test_escaped_headers_whole_row_and_error_literals():
    assert impact._structured("prices[@[Bezug '[€']]]", "SIM") == ("prices", ["Bezug [€]"])
    assert impact._structured("fPE[@]", "SIM") is None
    assert impact._operands('=IF(foo,bar,#N/A)') == (["foo", "bar"], [])
    assert impact._operands("❄️K'!D6") == (["'❄️K'!D6"], [])
    assert impact._operands('="#REF!"') == ([], [])
    assert impact._operands("=INDIRECT(A1)")[1] == ["dynamic reference"]
    assert impact._operands("=IFERROR(1/#REF!,0)")[1] == ["broken #REF!"]


def test_range_includes_middle_column_and_missing_reference():
    cells = {("SIM", x): Formula("", x) for x in ("a", "b", "c")}
    cells["SIM", "total"] = Formula("SUM(sim[@[a]:[c]])", "total")
    cells["OUT", "bad"] = Formula("SUM(sim[absent])", "bad")
    edges, flags = impact._graph(cells, [])
    assert edges["SIM", "b"] == {("SIM", "total")}
    assert flags["OUT", "bad"] == ["unresolved column sim[absent]"]


def test_separate_tables_and_cross_table_paths(model):
    rows = analyze_impact("yield", root=model)["results"]
    assert {item["definition"] for item in rows} == {"SIM[yield]", "OUT[yield]"}
    sim = next(r for r in rows if r["definition"] == "SIM[yield]")
    by_name = {d["target"]: d["path"] for d in sim["dependents"]}
    assert by_name["OUT[balance]"] == ["SIM[yield]", "OUT[yield]", "OUT[balance]"]
    assert by_name["SIM[next]"] == ["SIM[yield]", "SIM[next]"]


def test_read_only_bridge(model, monkeypatch):
    source = model / "excel/development/ka_PEQ_Nachweistool_DEV.xlsb"
    source.parent.mkdir(parents=True)
    with zipfile.ZipFile(source, "w") as archive:
        archive.writestr("xl/workbook.bin", b"fixture")
    before = source.read_bytes()
    opened = []

    @contextmanager
    def adapter(path, *, read_only):
        assert read_only and not path.samefile(source) and path.read_bytes() == before
        opened.append(path)
        yield type("Adapter", (), {"book": "copy"})

    def read(book, starts, formulas, warnings):
        assert book == "copy" and set(impact._external_columns(formulas)) == {("input_table", "Selected")}
        return {**formulas, ("input_table", "Selected"): Formula("=INDEX(A1:C1,idx)", "Source!D1")}, []

    monkeypatch.setattr(_impact_excel, "PEExcelAdapter", adapter)
    monkeypatch.setattr(_impact_excel, "_read", read)
    r = analyze_impact("profile", root=model, dev=True)
    assert len(opened) == 1 and not opened[0].exists() and source.read_bytes() == before
    paths = {d["target"]: d["path"] for d in r["results"][0]["dependents"]}
    assert paths["OUT[balance]"] == ["IN[profile]", "IN[idx]", "input_table[Selected]",
                                     "SIM[hourly]", "SIM[yield]", "OUT[yield]", "OUT[balance]"]


def test_dev_table_reader_distinguishes_formula_cell_and_dropdown():
    def cell(sheet, address, formula="", dropdown=False):
        return SimpleNamespace(Parent=SimpleNamespace(Name=sheet), Address=address,
                               Formula=formula, HasFormula=bool(formula),
                               Validation=SimpleNamespace(Type=3 if dropdown else 0))

    def annual(name, col, key, value):
        ids = SimpleNamespace(Value2=((key,),), Cells=lambda i, j: cell(name, "A2"))
        data = SimpleNamespace(Formula=((value,),), Row=2, Cells=lambda i, j: cell(name, "B2", value))
        return SimpleNamespace(Name=name, ListColumns=lambda c: SimpleNamespace(
            DataBodyRange={"var_name": ids, col: data}[c]))

    def hourly(name, formula):
        body = cell(name, "A2:A3")
        body.Cells = lambda i, j: cell(name, "A2", formula)
        body.Rows = SimpleNamespace(Count=2)
        body.FormulaR1C1 = ((formula,), (formula,))
        return SimpleNamespace(Name=name, ListColumns=lambda c: SimpleNamespace(DataBodyRange=body))

    sim = hourly("sim", "=helper[@rate]")
    sim.HeaderRowRange = SimpleNamespace(Value2=(("result",),))
    sim.DataBodyRange = SimpleNamespace(Rows=lambda i: SimpleNamespace(Formula=(("=helper[@rate]",),)))
    tables = [annual("IN", "STAGE", "profile", "=PV!D20"), annual("OUT", "Live", "annual", "=SUM(sim[result])"),
              sim, hourly("helper", "=profiles[@selected]"), hourly("profiles", "=profile")]

    class Sheets(list):
        def __call__(self, sheet):
            return SimpleNamespace(Range=lambda addr: cell(sheet, addr, dropdown=True))

    book = SimpleNamespace(Worksheets=Sheets([SimpleNamespace(ListObjects=tables)]),
                           Names=SimpleNamespace(Item=lambda k: SimpleNamespace(
                               RefersToRange=cell("IN", "B2", "=PV!D20"))))
    warnings = []
    starts = [("IN", "profile")]
    expected = {("IN", "profile"), ("OUT", "annual"), ("SIM", "result")}
    live, proof = _impact_excel._read(book, starts, expected, warnings)
    assert "IN!B2 -> PV!D20 (cell reference)" in proof
    assert any("List at PV!D20" in s for s in warnings)
    assert len([s for s in proof if "patterns=1" in s]) == 3
    edges, _ = impact._graph(live, [])
    assert impact._paths(edges, starts)["OUT", "annual"] == [
        ("IN", "profile"), ("profiles", "selected"), ("helper", "rate"),
        ("SIM", "result"), ("OUT", "annual")]
    with pytest.raises(ValueError, match="mismatch"):
        _impact_excel._read(book, starts, set(), [])


def test_source_locations_and_missing_callback(model):
    code = model / "src/pexl"
    code.mkdir(parents=True)
    (code / "reader.py").write_text("profiles = 0\nkey = 'profile'\n")
    folder = model / "excel/vba"
    folder.mkdir(parents=True)
    (folder / "test.vba").write_text('Public Sub Demo()\nkey = "profile"\nEnd Sub\n')
    (folder / "customUI14.xml").write_text('<button id="pv" tag="profile" onAction="Gone"/>')
    presets = model / "data/exports/schemas"
    presets.mkdir(parents=True)
    wb = Workbook()
    wb.active.append(["var_name", "PRESETS>", "Test"])
    wb.active.append(["profile", "", "a"])
    wb.save(presets / "schema_1.2_dev.xlsx")
    r = analyze_impact("profile", root=model)
    assert "Preset schema_1.2_dev.xlsx Sheet!A2" in r["hits"]
    assert "Python src/pexl/reader.py:2" in r["hits"]
    assert "VBA test.vba:2 Demo" in r["hits"]
    assert "Missing VBA callback Gone for pv" in r["warnings"]
    assert "stale" in format_impact(r)


def test_missing_sources_and_rejected_macro_sheets(model, monkeypatch):
    (model / "data/schemas/1.2_dev/SIM.csv").unlink()
    report = analyze_impact("idx", root=model)
    assert "Missing SIM.csv" in format_impact(report)
    with pytest.raises(FileNotFoundError):
        analyze_impact("idx", root=model, dev=True)
    book = model / "excel/development/ka_PEQ_Nachweistool_DEV.xlsb"
    book.parent.mkdir(parents=True)
    with zipfile.ZipFile(book, "w") as archive:
        archive.writestr("xl/macrosheets/sheet1.bin", b"")
    monkeypatch.setattr(_impact_excel, "PEExcelAdapter", lambda *a, **k: pytest.fail("Excel started"))
    with pytest.raises(ValueError, match="XLM"):
        analyze_impact("idx", root=model, dev=True)


def test_cli(model, monkeypatch, capsys):
    monkeypatch.chdir(model)
    monkeypatch.setattr(sys, "argv", ["pexl", "impact", "profile", "--json"])
    cli.main()
    assert json.loads(capsys.readouterr().out)["results"][0]["definition"] == "IN[profile]"
    monkeypatch.setattr(sys, "argv", ["pexl", "impact", "missing"])
    with pytest.raises(SystemExit) as exc:
        cli.main()
    assert exc.value.code == 1
    assert "not found" in capsys.readouterr().err


def test_pv_profile_pilot():
    root = Path(__file__).resolve().parents[1]
    report = analyze_impact("PV_profile_name", root=root)
    direct = [d["target"] for d in report["results"][0]["dependents"] if len(d["path"]) == 2]
    assert "IN[PV_id]" in direct
    text = format_impact(report)
    for name in ("dynPVProfiles", "GetMenu_PVProfiles", "OnRibbonPresetChoice", "IN[var_name]",
                 "a_Export.vba", "a_Import.vba", "i08_PV.vba", "reporting/audit.py"):
        assert name in text
