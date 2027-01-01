"""General Windows COM adapter for a live PEExcel workbook.

No COM dependency is imported until a session is opened. Caller-owned workbooks
are never saved or closed. Owned workbooks close without saving.

Connection ownership and table access are shared infrastructure. Scenario-table
configuration, scenario execution and live-result capture are the first concrete
operations. Batch ordering, checkpoints and exports belong to pexl.batch, not
this adapter. Future PEExcel operations can reuse this session without requiring
SCEN or introducing another Excel connection layer.
"""
from __future__ import annotations

from pathlib import Path
from datetime import datetime, timezone
from functools import cached_property
import logging
import sys
from threading import Timer
from time import monotonic, sleep
from typing import Callable, TypeVar

from pexl.model.project import Project
from pexl.model.scenario import Scenario

import pandas as pd

from ._project_tables import load_scenario_values


logger = logging.getLogger(__name__)
_T = TypeVar("_T")
_CLOSE_WARNING_SECONDS = 60
_EXIT_WAIT_MS = 15_000


class _ScenarioFailure(RuntimeError):
    """VBA explicitly returned failure; no uncertain invocation is repeated."""


class _ExcelFailure(RuntimeError):
    """COM operation failed; execution may be uncertain for non-idempotent calls."""

    def __init__(self, operation: str, hresult: int, *, uncertain: bool):
        super().__init__(f"{operation}: COM HRESULT 0x{hresult:08X}" + (" (execution uncertain)" if uncertain else ""))
        self.hresult = hresult
        self.uncertain = uncertain


class PEExcelAdapter:
    """One PEExcel session; resolve each table only when an operation needs it.

    This internal IO boundary keeps COM objects out of workflow APIs. It can
    capture the current model without configuring or executing a batch.
    """
    def __init__(self, workbook: str | Path, *, reuse_existing: bool = True,
                 read_only: bool = False) -> None:
        """Create a lazy session for a saved workbook.

        ``reuse_existing=True`` preserves attachment to a caller-owned workbook.
        False requires an owned session and rejects an already-open/read-only
        workbook. Neither mode saves the workbook or changes macro security.
        Read-only inspection always starts an isolated Excel instance with
        macros and events disabled, regardless of reuse_existing.
        """
        self.path = Path(workbook).resolve()
        self.read_only = read_only
        self.reuse_existing = reuse_existing and not read_only
        self.pid: int | None = None
        self.version: str | None = None
        self._process_handle = None
        self._reconnections = 0
        self._uncertain = False
        self.app = self.book = None
        self.own_app = self.own_book = False
        self._restore = None
        self._initialized = False
        self._controls = {"Simulieren?"}

    def _call(self, operation: str, action: Callable[[], _T], *, safe: bool = True) -> _T:
        """Retry only known transient rejection of explicitly idempotent work.

        This bounds retries, not the duration of a synchronous COM call. No
        implicit reconnection occurs during a read: live results must never be
        replaced by values from a reopened workbook.
        """
        for attempt in range(4):
            try:
                return action()
            except BaseException as exc:
                code = getattr(exc, "hresult", None)
                if code is None:
                    if not safe:
                        self._uncertain = True
                    raise
                code &= 0xFFFFFFFF
                if safe and code in {0x80010001, 0x8001010A, 0x800AC472} and attempt < 3:
                    logger.warning("Excel COM rejected %s; retry %d/3", operation, attempt + 1)
                    sleep(0.25 * 2 ** attempt)
                    continue
                self._uncertain |= not safe
                raise _ExcelFailure(operation, code, uncertain=not safe) from exc
        raise AssertionError("unreachable")

    def __enter__(self) -> PEExcelAdapter:
        """Connect on this thread without requiring any model-specific table."""
        try:
            import pythoncom
            import win32com.client as win32
        except ImportError as exc:
            raise RuntimeError("Live PEExcel access requires Windows, Excel and pywin32 (included in peexcel[batch])") from exc
        logger.info("Connecting to Excel...")
        pythoncom.CoInitialize()
        self._initialized = True
        try:
            app = None
            try:
                if not self.read_only:
                    app = win32.GetActiveObject("Excel.Application")
            except pythoncom.com_error as exc:
                # MK_E_UNAVAILABLE means no running object; other errors must not
                # trigger a second instance while the first is inaccessible.
                if (getattr(exc, "hresult", 0) & 0xFFFFFFFF) != 0x800401E3:
                    raise
            if app is not None:
                self.book = self._call("find open workbook", lambda: next(
                    (b for b in app.Workbooks if Path(b.FullName).resolve() == self.path), None))
            if self.book is not None:
                if not self.reuse_existing:
                    self.book = None
                    raise ValueError("Batch workbook is already open; save and close it before running")
                self.app = app
                logger.info("Reusing open workbook %s; caller-owned Excel will remain open", self.path)
            else:
                self.app = self._call("create Excel instance", lambda: win32.DispatchEx("Excel.Application"), safe=False)
                self.own_app = True
                self._track_process()
                logger.info("Opening workbook %s...", self.path)
                if self.read_only:
                    if self.app.Visible or self.app.Workbooks.Count:
                        raise RuntimeError("Expected an empty private Excel instance")
                    self.app.EnableEvents = False
                    self.app.DisplayAlerts = False
                    self.app.AutomationSecurity = 3  # msoAutomationSecurityForceDisable
                    if self.app.EnableEvents or self.app.AutomationSecurity != 3:
                        raise RuntimeError("Cannot disable macros and events")
                    self.book = self._call("open inspection copy", lambda: self.app.Workbooks.Open(
                        str(self.path), UpdateLinks=0, ReadOnly=True,
                        IgnoreReadOnlyRecommended=True, AddToMru=False), safe=False)
                else:
                    self.book = self._call("open workbook", lambda: self.app.Workbooks.Open(
                        str(self.path), UpdateLinks=0, ReadOnly=False), safe=False)
                self.own_book = True
                if self.read_only:
                    if not self.book.ReadOnly or Path(self.book.FullName).resolve() != self.path:
                        raise RuntimeError("Excel did not open the expected read-only copy")
                elif self.book.ReadOnly:
                    raise ValueError("Workbook opened read-only; another Excel instance may own it")
            try:
                self.version = str(self._call("read Excel version", lambda: self.app.Version))
            except Exception as exc:
                logger.warning("Excel version unavailable: %s", exc)
            logger.info("Excel connected (PID %s)", self.pid if self.pid else "unavailable / attached")
            return self
        except BaseException:
            self.__exit__(*sys.exc_info())
            raise

    def read_vba(self) -> tuple[dict[str, tuple[int, str, str]], list[tuple[str, str, str]]]:
        """Return visible code and worksheet actions without exposing any COM objects."""
        if not self.read_only or not self.own_book:
            raise RuntimeError("VBA extraction requires an isolated read-only session")
        try:
            project = self.book.VBProject
            if project is None or project.Protection:
                raise RuntimeError("Protected project")
            components = project.VBComponents
            count = components.Count
        except Exception as exc:
            raise RuntimeError("VBA project unavailable. Check project protection and Excel VBA access.") from exc
        sheets = {}
        actions = []
        for sheet in self.book.Worksheets:
            code_name = sheet.CodeName
            sheets[code_name] = sheet.Name
            for shape in sheet.Shapes:
                action = shape.OnAction
                if action:
                    actions.append((code_name, shape.Name, action.rsplit("!", 1)[-1]))
        modules = {}
        for i in range(1, count + 1):
            component = components.Item(i)
            name = component.Name
            module = component.CodeModule
            size = module.CountOfLines
            source = module.Lines(1, size) if size else ""
            source = source.replace("\r\n", "\n").replace("\r", "\n")
            if size and source.count("\n") == size - 1:
                source += "\n"
            if source.count("\n") != size or name in modules:
                raise ValueError(f"Inconsistent VBA component: {name}")
            modules[name] = (component.Type, sheets.get(name, ""), source)
        if not modules or not sheets.keys() <= modules.keys():
            raise ValueError("Incomplete VBA project")
        return modules, sorted(actions)

    def _track_process(self) -> None:
        # A process handle guards against PID reuse during reconnection checks.
        try:
            import win32api
            import win32process
            _, self.pid = win32process.GetWindowThreadProcessId(self.app.Hwnd)
            self._process_handle = win32api.OpenProcess(0x00100000, False, self.pid)
        except Exception as exc:
            logger.warning("Cannot track owned Excel process; automatic reconnection disabled: %s", exc)

    def _recover(self, failure: Exception) -> bool:
        """Continue only with proven idle state or a confirmed dead owned process.

        The failed macro is never replayed. The caller must reapply configuration
        and reload the base before a subsequent independent operation.
        """
        if isinstance(failure, _ScenarioFailure) or (
            isinstance(failure, _ExcelFailure) and not failure.uncertain
            and failure.hresult in {0x80010001, 0x8001010A, 0x800AC472}
        ):
            try:
                return self._call("check Excel readiness", lambda: self.app.Ready) is True
            except Exception as exc:
                logger.error("Excel health check failed: %s", exc)
                return False
        if not self.own_app or self._process_handle is None or self._reconnections >= 1:
            return False
        import win32event
        if win32event.WaitForSingleObject(self._process_handle, 0) != win32event.WAIT_OBJECT_0:
            # Even a responding Excel cannot prove that an uncertain macro ended.
            return False
        logger.warning("Owned Excel PID %s exited; reconnecting once...", self.pid)
        self._reconnections += 1
        self.book = self.app = None
        self._restore = None
        self.__exit__(None, None, None)
        self.own_app = self.own_book = False
        self._uncertain = False
        try:
            self.__enter__()
            return True
        except Exception as exc:
            logger.error("Excel reconnection failed: %s", exc)
            return False

    @cached_property
    def scen(self):
        return self._call("resolve SCEN", lambda: self.book.Worksheets("SCEN").ListObjects("Scenarios"))

    @cached_property
    def inputs(self):
        return self._call("resolve IN", lambda: self._table("IN"))

    @cached_property
    def outputs(self):
        return self._call("resolve OUT", lambda: self._table("OUT"))

    def _table(self, name):
        for sheet in self.book.Worksheets:
            for table in sheet.ListObjects:
                if table.Name.casefold() == name.casefold():
                    return table
        raise ValueError(f"Workbook has no structured table {name!r}")

    @staticmethod
    def _frame(table):
        headers = list(table.HeaderRowRange.Value[0])
        if any(not isinstance(h, str) or not h.strip() for h in headers) or len(set(headers)) != len(headers):
            raise ValueError(f"Invalid or duplicate headers in {table.Name}")
        values = table.DataBodyRange.Value if table.DataBodyRange is not None else []
        # Excel dates are wall-clock values. COM's timezone wrapper can break
        # pandas conversion/CSV export; remove it before pandas infers a dtype.
        rows = [tuple(value.replace(tzinfo=None) if isinstance(value, datetime) else value
                      for value in row) for row in values]
        return pd.DataFrame(rows, columns=headers)

    def read_scenarios(self) -> pd.DataFrame:
        """Read the workbook's scenario definitions as an ordinary DataFrame."""
        return self._call("read SCEN", lambda: self._frame(self.scen))

    def _validate_scenarios(self, definitions: pd.DataFrame, *, timeseries: bool = False) -> None:
        """Validate references against live tables, without writing to Excel."""
        def validate():
            headers = {str(h).strip().casefold() for h in self.inputs.HeaderRowRange.Value[0]}
            missing = {v for v in definitions["Base Scenario"] if v.strip().casefold() not in headers}
            if missing:
                raise ValueError(f"Unknown Base Scenario columns in IN: {sorted(missing)}")
            custom_options = None
            for column in definitions:
                values = {str(v).strip() for v in definitions[column] if pd.notna(v) and str(v).strip()}
                if not values:
                    continue
                if column.startswith("Presets_"):
                    # RunScenariosAutomated resolves dropdown_name values to
                    # columns RIGHT of PRESETS>, not the column IDs themselves.
                    frame = self._frame(self._table(column))
                    if "PRESETS>" not in frame or "var_name" not in frame:
                        raise ValueError(f"{column} needs PRESETS> and var_name")
                    dropdown = frame.loc[frame["var_name"].eq("dropdown_name")]
                    if dropdown.empty:
                        raise ValueError(f"{column} has no dropdown_name row")
                    offset = frame.columns.get_loc("PRESETS>") + 1
                    options = {str(v).strip().casefold() for v in dropdown.iloc[0, offset:] if pd.notna(v)}
                    missing = {v for v in values if v.casefold() not in options}
                    if missing:
                        raise ValueError(f"Unknown preset dropdown names in {column}: {sorted(missing)}")
                elif column.startswith("Custom "):
                    if custom_options is None:
                        custom = self._frame(self._table("presets"))
                        if "Preset Name" not in custom:
                            raise ValueError("presets table needs Preset Name")
                        custom_options = {str(v).strip() for v in custom["Preset Name"] if pd.notna(v)}
                    missing = values - custom_options  # VBA uses vbBinaryCompare.
                    if missing:
                        raise ValueError(f"Unknown custom presets in {column}: {sorted(missing)}")
            # Existing strict loader detects incompatible result schemas before
            # an expensive run; validation never starts a macro.
            for table, value in ((self.inputs, "STAGE"), (self.outputs, "Live")):
                load_scenario_values(Scenario("validation"), self._live_frame(table, value), value, unknown="raise")
            if timeseries:
                self._frame(self._table("SIM"))
        self._call("validate workbook", validate)

    def configure_scenarios(self, definitions: pd.DataFrame, *, replace: bool = False) -> None:
        """Save formulas, then optionally write one external definition to row 1."""
        logger.debug("Configuring SCEN (%d rows)...", len(definitions))
        started = monotonic()
        self._call("configure SCEN", lambda: self._configure_scenarios(definitions, replace=replace), safe=False)
        logger.info("SCEN configuration finished (%.1fs)", monotonic() - started)

    def _configure_scenarios(self, definitions, *, replace):
        if self.scen.ShowTotals:
            raise ValueError("Scenarios must not have a totals row")
        headers = self.scen.HeaderRowRange.Value[0]
        self._controls = set(headers) & {
            "Simulieren?", "Skip base reload?", "SAVE as Scenario in Inputs?",
            "Export as single project file incl. Timeseries?",
        }
        if replace and (len(definitions) != 1 or self.scen.ListRows.Count == 0):
            raise ValueError("External configuration requires one definition and an existing first SCEN row")
        original = self.scen.ListRows(1).Range if replace else self.scen.DataBodyRange
        if self._restore is None:
            self._restore = (self.scen.ListRows.Count,
                             original.Formula if original is not None else None,
                             replace)
        initialize = not hasattr(self, "_control_formulas")
        if initialize:
            self._control_formulas = {
                name: self.scen.ListColumns(name).DataBodyRange.Formula
                for name in self._controls
            }
        if replace:
            # One Excel write, in workbook column order, including empty omitted fields.
            values = definitions.iloc[0].reindex(headers).astype(object)
            for column in self._controls - {"Simulieren?", "Skip base reload?"}:
                values[column] = False
            row = []
            for value in values:
                if pd.isna(value):
                    value = None
                elif isinstance(value, datetime):
                    # Excel dates are wall-clock values. COM converts dates through
                    # UTC; use a native datetime and preserve the displayed time.
                    if isinstance(value, pd.Timestamp):
                        value = value.to_pydatetime()
                    value = value.replace(tzinfo=timezone.utc)
                row.append(value)
            original.Value2 = (tuple(row),)
        if initialize or not replace:
            for column in self._controls - {"Simulieren?", "Skip base reload?"}:
                self.scen.ListColumns(column).DataBodyRange.Value = False

    def run_scenario(self, row: int, reload_base: bool) -> None:
        """Select one SCEN row and execute the existing VBA scenario operation."""
        started = monotonic()
        def select():
            self.scen.ListColumns("Simulieren?").DataBodyRange.Value = tuple(
                (i == row,) for i in range(self.scen.ListRows.Count))
            if "Skip base reload?" in self._controls:
                self.scen.ListColumns("Skip base reload?").DataBodyRange.Value = not reload_base
        self._call("select scenario", select)
        macro = self._call("resolve macro", lambda: "'" + self.book.Name.replace("'", "''") + "'!RunScenariosAutomated")
        logger.info("SCEN selection finished (%.1fs)", monotonic() - started)
        logger.debug("Starting VBA simulation (row %d, reload_base=%s)...", row + 1, reload_base)
        started = monotonic()
        try:
            success = self._call("RunScenariosAutomated", lambda: self.app.Run(macro, bool(reload_base)), safe=False)
        except _ExcelFailure as exc:
            info = getattr(exc.__cause__, "excepinfo", None)
            # The existing VBA contract raises this exact error AFTER CleanExit.
            # Other automation errors do not establish whether simulation ended.
            if (exc.hresult == 0x80020009 and info and len(info) == 6
                    and info[1] == "RunScenariosAutomated"
                    and isinstance(info[5], int) and info[5] & 0xFFFFFFFF == 0x800408FB):
                self._uncertain = False
                raise _ScenarioFailure(str(info[2])) from exc
            raise
        if success is not True and success != -1:
            raise _ScenarioFailure("RunScenariosAutomated returned failure")
        logger.info("VBA simulation finished (%.1fs)", monotonic() - started)

    def capture_scenario(self, project: Project, name: str, *, timeseries: bool = False) -> Scenario:
        """Capture current live values into Project, independently of SCEN execution."""
        frames = self._call("capture live IN/OUT", lambda: [
            (self._live_frame(self.inputs, "STAGE"), "STAGE"),
            (self._live_frame(self.outputs, "Live"), "Live")])
        scenario = project.get_or_create_scenario(name)
        for frame, column in frames:
            load_scenario_values(scenario, frame, column, unknown="raise")
        if timeseries:
            data = self._call("capture SIM", lambda: self._frame(self._table("SIM")))
            if data.empty:
                raise ValueError("SIM has no time series rows")
            scenario.set_timeseries(data)
        return scenario

    @staticmethod
    def _live_frame(table, value_column):
        # Read two complete columns, not thousands of saved scenario columns.
        headers = table.HeaderRowRange.Value[0]
        if "var_name" not in headers or value_column not in headers or table.DataBodyRange is None:
            raise ValueError(f"Missing or empty var_name/{value_column} result columns")
        data = {}
        for name in ("var_name", value_column):
            values = table.ListColumns(name).DataBodyRange.Value
            cells = [row[0] for row in values] if isinstance(values, tuple) else [values]
            data[name] = [value.replace(tzinfo=None) if isinstance(value, datetime) else value
                          for value in cells]
        frame = pd.DataFrame(data)
        if frame.empty:
            raise ValueError(f"Empty {value_column} result column")
        return frame

    def _prepare_close(self) -> None:
        # #419: closing after a calculation can take minutes. Switch only at
        # teardown because the switch itself can mark the workbook dirty.
        if not self.book.ReadOnly:
            self.book.ForceFullCalculation = True

    def _wait_for_exit(self) -> None:
        import win32event
        if win32event.WaitForSingleObject(self._process_handle, _EXIT_WAIT_MS) != win32event.WAIT_OBJECT_0:
            raise TimeoutError(f"Excel PID {self.pid} still running after Quit and COM release")

    def __exit__(self, exc_type, exc, tb) -> None:
        """Restore configuration and close only owned resources, preserving errors."""
        errors = []
        logger.info("Cleaning up Excel...")

        def attempt(label, action):
            try:
                self._call(label, action)
            except BaseException as error:
                errors.append(error)
                logger.error("%s failed (owned PID %s): %s", label, self.pid, error)

        def restore():
            if self._restore is not None:
                _, formulas, replaced = self._restore
                if replaced:
                    self.scen.ListRows(1).Range.Formula = formulas
                if hasattr(self, "_control_formulas"):
                    for name, values in self._control_formulas.items():
                        self.scen.ListColumns(name).DataBodyRange.Formula = values

        # An uncertain macro may still be running: never mutate its state or
        # call Close/Quit and risk another synchronous block. Report the PID.
        # A read-only session never executes macros. Quit its private instance
        # even after a COM error while opening the inspection copy.
        quitting = False
        warning = None
        if self._uncertain and self.app is not None and not self.read_only:
            logger.warning("Excel execution state uncertain; inspect PID %s manually; workbook not restored/closed", self.pid)
        else:
            attempt("restore SCEN", restore)
            quitting = self.own_app and self.app is not None
            if quitting:
                started = monotonic()
                # The timer only logs. COM stays on its owning thread.
                warning = Timer(_CLOSE_WARNING_SECONDS, logger.warning,
                                args=("Excel shutdown still pending after %ds (owned PID %s)",
                                      _CLOSE_WARNING_SECONDS, self.pid))
                warning.daemon = True
                attempt("start Excel shutdown warning", warning.start)
            if self.own_book and self.book is not None:
                if quitting and not self.read_only:
                    attempt("prepare owned workbook for close", self._prepare_close)
                logger.info("Closing owned workbook without saving (PID %s)", self.pid)
                attempt("close owned workbook", lambda: self.book.Close(SaveChanges=False))
            if quitting:
                logger.info("Quitting owned Excel (PID %s)", self.pid)
                attempt("quit owned Excel", lambda: self.app.Quit())
        for name in ("scen", "inputs", "outputs", "_control_formulas"):
            self.__dict__.pop(name, None)
        self._restore = None
        self.book = self.app = None
        if self._initialized:
            import pythoncom
            attempt("uninitialize COM", pythoncom.CoUninitialize)
            self._initialized = False
        if self._process_handle is not None:
            if quitting:
                attempt("confirm owned Excel exit", self._wait_for_exit)
            attempt("release process handle", self._process_handle.Close)
            self._process_handle = None
        if warning is not None:
            warning.cancel()
            logger.info("Excel shutdown took %.1fs (owned PID %s)", monotonic() - started, self.pid)
        if errors:
            if exc_type is None:
                raise errors[0]
        elif not self._uncertain:
            logger.info("Excel cleanup completed")
