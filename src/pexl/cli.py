# src/pexl/cli.py
from __future__ import annotations

import argparse
from pathlib import Path


def _resolve_schema_dir(value: str) -> Path:
    """Resolve a version name or explicit schema dataset directory."""
    path = Path(value)
    return Path("data/schemas") / path if path.parent == Path(".") else path


def _resolve_schema_file(value: str) -> Path:
    """Resolve a version name or explicit schema workbook path."""
    path = Path(value)

    if path.suffix.lower() in {".xlsx", ".xlsm", ".xlsb"}:
        candidate = Path("data/exports") / path
        return candidate if path.parent == Path(".") and candidate.exists() else path

    return Path("data/exports") / f"schema_{value}.xlsx"


def _version_from_source(path: Path) -> str:
    """Derive the schema version from a directory or workbook name."""
    name = path.name if path.is_dir() else path.stem
    return name.removeprefix("schema_")


def main() -> None:
    """Run PEExcel commands from the repository root."""
    parser = argparse.ArgumentParser(prog="pexl")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_dashboard = sub.add_parser(
        "dashboard",
        help="Launch the PEExcel Streamlit dashboard.",
    )

    p_vba = sub.add_parser("export-vba", help="Export or check the searchable DEV VBA snapshot.")
    p_vba.add_argument("--dev", action="store_true", required=True, help="Use the saved DEV workbook.")
    p_vba.add_argument("--check", action="store_true", help="Check workbook and snapshot without Excel.")
    p_vba.add_argument("--output-dir", type=Path, default=Path("excel/vba"))

    p_impact = sub.add_parser("impact", help="Trace a variable through the active schema and repository.")
    p_impact.add_argument("variable", help="Exact var_name, case-insensitive.")
    p_impact.add_argument("--dev", action="store_true", help="Inspect a read-only copy of DEV in Excel.")
    p_impact.add_argument("--json", action="store_true", help="Print all paths and source locations as JSON.")

    p_create = sub.add_parser(
        "create-schema",
        help="Generate and validate schema bindings.",
    )
    source = p_create.add_mutually_exclusive_group(required=True)
    source.add_argument(
        "-d", "--dir",
        help="Schema dataset directory or version name.",
    )
    source.add_argument(
        "-f", "--file",
        help="Schema workbook or version name.",
    )
    p_create.add_argument("--dataset-dir", type=Path)
    p_create.add_argument("--generated-dir", type=Path)
    p_create.add_argument("--version")
    p_create.add_argument(
        "--replace",
        action="store_true",
        help="Replace existing exported dataset files.",
    )

    p_diff = sub.add_parser(
        "schema-diff",
        help="Compare two schema datasets.",
    )
    p_diff.add_argument("old")
    p_diff.add_argument("new")
    p_diff.add_argument("--md", type=Path)
    p_diff.add_argument("--print", action="store_true")
    p_diff.add_argument(
        "--format",
        choices=["table", "items"],
        default="items",
    )

    args = parser.parse_args()

    if args.cmd == "impact":
        import json
        import sys

        try:
            from pexl.validate.impact import analyze_impact, format_impact

            report = analyze_impact(args.variable, dev=args.dev)
        except (ImportError, OSError, RuntimeError, ValueError) as exc:
            parser.exit(1, f"Impact analysis failed: {exc}\n")
        # Sheet names can contain emoji on Windows, even with redirected stdout.
        if hasattr(sys.stdout, "reconfigure"):
            sys.stdout.reconfigure(encoding="utf-8")
        print(json.dumps(report, ensure_ascii=False, indent=2) if args.json else format_impact(report))
        return

    if args.cmd == "export-vba":
        from pexl.io.vba import check_vba, export_vba

        source = Path("excel/development/ka_PEQ_Nachweistool_DEV.xlsb")
        if args.check:
            if not check_vba(source, output_dir=args.output_dir):
                parser.exit(1, "VBA snapshot absent, modified or stale. Check the source and Git diff.\n")
            print(f"VBA snapshot current: {args.output_dir}")
        else:
            try:
                index = export_vba(source, output_dir=args.output_dir)
            except (OSError, RuntimeError, ValueError) as exc:
                parser.exit(1, f"VBA export failed: {exc}\n")
            print(f"VBA index: {index}")
        return

    if args.cmd == "dashboard":
        import subprocess
        import sys

        app_path = (
            Path(__file__).resolve().parents[2]
            / "apps"
            / "dashboard"
            / "main.py"
        )

        if not app_path.exists():
            raise FileNotFoundError(
                f"Dashboard app not found: {app_path}"
            )

        subprocess.run(
            [
                sys.executable,
                "-m",
                "streamlit",
                "run",
                str(app_path),
            ],
            check=True,
        )
        return

    elif args.cmd == "create-schema":
        from pexl.schema import create

        if args.dir:
            source_path = _resolve_schema_dir(args.dir)
            version = args.version or _version_from_source(source_path)

            result = create(
                source_path,
                generated_dir=args.generated_dir,
                version=version,
            )
        else:
            source_path = _resolve_schema_file(args.file)
            version = args.version or _version_from_source(source_path)
            dataset_dir = (
                args.dataset_dir
                or Path("data/schemas") / version
            )

            result = create(
                source_path,
                dataset_dir=dataset_dir,
                generated_dir=args.generated_dir,
                version=version,
                replace_files=args.replace,
            )

        print(f"Schema created: {result.version}")
        print(f"  dataset    : {result.dataset_dir}")
        print(f"  schema     : {result.schema_module}")
        print(f"  timeseries : {result.timeseries_module}")
        print(f"  reports    : {result.report_module}")
        return

    if args.cmd == "schema-diff":
        from pexl.validate.schema import diff_schema_dirs, schema_diff_to_markdown

        report = diff_schema_dirs(
            _resolve_schema_dir(args.old),
            _resolve_schema_dir(args.new),
        )
        md = schema_diff_to_markdown(
            report,
            value_format=args.format,
        )

        if args.md:
            args.md.write_text(md, encoding="utf-8")

        if args.print or not args.md:
            print(md)


if __name__ == "__main__":
    main()
