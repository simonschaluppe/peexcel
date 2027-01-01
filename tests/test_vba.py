"""VBA snapshots can be tested without Excel, an actual XLSB or access to a VBProject."""
from pathlib import Path
import sys
from types import SimpleNamespace
import zipfile

import pytest

from pexl import cli
from pexl.io import vba
from pexl.io.excel_com import PEExcelAdapter


RIBBON = '<customUI onLoad="Init"><button id="b" tag="demo" onAction="Click"/></customUI>'


@pytest.fixture
def model(tmp_path, monkeypatch):
    book = tmp_path / "excel/development/ka_PEQ_Nachweistool_DEV.xlsb"
    book.parent.mkdir(parents=True)
    with zipfile.ZipFile(book, "w") as archive:
        archive.writestr("customUI/customUI14.xml", RIBBON)
    modules = {
        "Sheet1": (100, "Gebäude", ""),
        "Code": (1, "", 'Sub Init()\nEnd Sub\nSub Click()\nxml = "onAction=\'Dynamic\'"\nEnd Sub\n'),
        "d_Deploy": (1, "", 'Private Const DEPLOY_PASSWORD As String = "fixture-only"\n'
                     'Sub Run()\nws.Protect Password:=DEPLOY_PASSWORD\nEnd Sub\n'),
    }

    def read_copy(copy):
        assert copy != book and not copy.samefile(book)
        assert copy.read_bytes() == book.read_bytes()
        return modules, [("Sheet1", "Button 1", "MissingAction")]

    monkeypatch.setattr(vba, "_read_copy", read_copy)
    return book, tmp_path / "excel/vba", modules


def test_vba_export_index_and_refresh(model):
    book, output, modules = model
    original = book.read_bytes()
    index = vba.export_vba(book, output_dir=output)
    content = index.read_text("utf8")
    assert "Gebäude" in content and not (output / "Sheet1.vba").exists()
    assert "b | demo | onAction | Click | [Code:3](Code.vba#L3)" in content
    assert "Dynamic → **offen**" in content and "MissingAction → **offen**" in content
    assert "d_Deploy.vba#L2" in content
    assert "[REDACTED]" in (output / "d_Deploy.vba").read_text("utf8")
    assert all(b"fixture-only" not in p.read_bytes() for p in output.iterdir())
    before = {p.name: p.read_bytes() for p in output.iterdir()}
    vba.export_vba(book, output_dir=output)
    assert before == {p.name: p.read_bytes() for p in output.iterdir()}
    assert original == book.read_bytes()
    assert vba.check_vba(book, output_dir=output)
    with zipfile.ZipFile(book, "a") as archive:
        archive.writestr("xl/change.bin", "new")
    assert not vba.check_vba(book, output_dir=output)
    del modules["Code"]
    vba.export_vba(book, output_dir=output)
    assert not (output / "Code.vba").exists()
    assert vba.check_vba(book, output_dir=output)


@pytest.mark.parametrize("filename", ["Code.vba", "customUI14.xml", "index.md", "notes.txt"])
def test_preserve_manual_changes(model, filename):
    book, output, _ = model
    vba.export_vba(book, output_dir=output)
    (output / filename).write_text("local edit", encoding="utf8")
    assert not vba.check_vba(book, output_dir=output)
    with pytest.raises(ValueError):
        vba.export_vba(book, output_dir=output)
    assert (output / filename).read_text("utf8") == "local edit"


@pytest.mark.parametrize("name, text", [
    ("Code", 'Const Password = "do-not-print"'),
    ("Code", "' person@example.com do-not-print"),
    ("d_Deploy", 'Private Const DEPLOY_PASSWORD As String = "x" & "do-not-print"'),
    ("d_Deploy", 'Private Const OTHER_TOKEN As String = "do-not-print"'),
    ("../escape", "do-not-print"),
    ("NUL", "do-not-print"),
])
def test_review_failure_keeps_previous_tree(model, name, text):
    book, output, modules = model
    vba.export_vba(book, output_dir=output)
    modules[name] = (1, "", text)
    with pytest.raises(ValueError) as err:
        vba.export_vba(book, output_dir=output)
    assert "do-not-print" not in str(err.value)
    assert vba.check_vba(book, output_dir=output)


def test_source_changed_during_extraction(model, monkeypatch):
    book, output, modules = model

    def change_source(copy):
        book.write_bytes(b"edited")
        return modules, []

    monkeypatch.setattr(vba, "_read_copy", change_source)
    with pytest.raises(RuntimeError, match="changed"):
        vba.export_vba(book, output_dir=output)
    assert not output.exists()


def test_xlm_rejected_before_excel(model, monkeypatch):
    book, output, _ = model
    with zipfile.ZipFile(book, "a") as archive:
        archive.writestr("xl/macrosheets/sheet1.bin", b"")
    monkeypatch.setattr(vba, "_read_copy", lambda _: pytest.fail("Excel started"))
    with pytest.raises(ValueError, match="XLM"):
        vba.export_vba(book, output_dir=output)
    assert not output.exists()


def test_cli_checks_offline_and_reports_drift(model, monkeypatch):
    book, output, _ = model
    monkeypatch.chdir(book.parents[2])
    monkeypatch.setattr(sys, "argv", ["pexl", "export-vba", "--dev"])
    cli.main()
    monkeypatch.setattr(vba, "_read_copy", lambda _: pytest.fail("Excel started"))
    monkeypatch.setattr(sys, "argv", [*sys.argv, "--check"])
    cli.main()
    (output / "Code.vba").unlink()
    with pytest.raises(SystemExit) as exc:
        cli.main()
    assert exc.value.code == 1
    assert not (output / "Code.vba").exists()


@pytest.mark.parametrize("failure", ["protected", "denied", "open", None])
def test_private_excel_session_closed_without_saving(model, monkeypatch, failure):
    book, _, _ = model
    calls = []
    components = SimpleNamespace(Count=1, Item=lambda _: SimpleNamespace(
        Name="Sheet1", Type=100, CodeModule=SimpleNamespace(
            CountOfLines=2, Lines=lambda start, size: "Sub Run()\r\nEnd Sub")))

    class Workbook(SimpleNamespace):
        @property
        def VBProject(self):
            if failure == "denied":
                raise PermissionError("VBA access disabled")
            return SimpleNamespace(Protection=failure == "protected", VBComponents=components)

    shape = SimpleNamespace(Name="Button", OnAction="'DEV_KI.xlsb'!Run")
    excel_book = Workbook(
        FullName=str(book), ReadOnly=True, Close=lambda **kw: calls.append(kw),
        Worksheets=[SimpleNamespace(CodeName="Sheet1", Name="IN", Shapes=[shape])],
    )

    def open_copy(path, **kw):
        assert Path(path) == book
        assert not app.EnableEvents and not app.DisplayAlerts and app.AutomationSecurity == 3
        assert kw["ReadOnly"] and not kw["AddToMru"] and kw["UpdateLinks"] == 0
        if failure == "open":
            error = RuntimeError("open failed")
            error.hresult = 0x80004005
            raise error
        return excel_book

    app = SimpleNamespace(Visible=False, Version="16", Quit=lambda: calls.append("quit"),
                          Workbooks=SimpleNamespace(Count=0, Open=open_copy))
    win32 = SimpleNamespace(DispatchEx=lambda _: app,
                            GetActiveObject=lambda _: pytest.fail("Accessed running Excel"))
    monkeypatch.setitem(sys.modules, "win32com", SimpleNamespace(client=win32))
    monkeypatch.setitem(sys.modules, "win32com.client", win32)
    monkeypatch.setitem(sys.modules, "pythoncom", SimpleNamespace(
        CoInitialize=lambda: None, CoUninitialize=lambda: calls.append("uninit"), com_error=Exception))
    monkeypatch.setattr(PEExcelAdapter, "_track_process", lambda self: None)
    if failure == "open":
        with pytest.raises(RuntimeError, match="open inspection copy"):
            with PEExcelAdapter(book, read_only=True):
                pytest.fail("Workbook unexpectedly opened")
        assert calls == ["quit", "uninit"]
        return
    if failure:
        with pytest.raises(RuntimeError, match="VBA project unavailable"):
            with PEExcelAdapter(book, read_only=True) as adapter:
                adapter.read_vba()
    else:
        with PEExcelAdapter(book, read_only=True) as adapter:
            assert adapter.read_vba() == (
                {"Sheet1": (100, "IN", "Sub Run()\nEnd Sub\n")}, [("Sheet1", "Button", "Run")])
    assert calls == [{"SaveChanges": False}, "quit", "uninit"]
