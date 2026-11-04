#!/usr/bin/env python3
"""Turn a percent-format .py into an executed notebook, and back again.

One file is both a script you can run with python and the source of the
notebook, so there is never a second copy to keep in sync.

  nbuild.py experiment.py               build and execute -> experiment.ipynb
  nbuild.py experiment.py --show        also print what each cell output
  nbuild.py --extract experiment.ipynb  notebook -> experiment.py

Cells run with the working directory set to the script's folder, so
"data/x.csv" and "figures/y.png" resolve inside the experiment.
"""

import argparse
import os
import re
from datetime import datetime
from pathlib import Path

import nbformat
from nbclient import NotebookClient

KERNEL = "jup-env"
MAX_SHOW = 1200    # per-cell cap on printed output
BIG_OUTPUT = 4000  # warn above this; output is stored in the .ipynb


def split_cells(text):
    """Return [(kind, source, line_number), ...] from `# %%` markers."""
    cells, buf, kind, start = [], [], "code", 1

    def flush():
        if "".join(buf).strip():
            cells.append((kind, "\n".join(buf).strip("\n"), start))

    for lineno, line in enumerate(text.splitlines(), 1):
        if line.startswith(("# %%", "#%%")):
            flush()
            buf = []
            kind = "markdown" if "[markdown]" in line else "code"
            start = lineno + 1
        else:
            buf.append(line)
    flush()
    return cells


def to_markdown(src):
    """Unwrap a markdown cell written as a docstring or as `# ` comments."""
    s = src.strip()
    if s.startswith(('r"""', '"""')):
        return s.split('"""')[1].strip("\n")
    return "\n".join(re.sub(r"^# ?", "", l) for l in src.splitlines()).strip("\n")


def build(cells):
    """Make a notebook pinned to the jup-env kernel."""
    nb = nbformat.v4.new_notebook()
    for kind, src, _ in cells:
        if kind == "markdown":
            nb.cells.append(nbformat.v4.new_markdown_cell(to_markdown(src)))
        else:
            nb.cells.append(nbformat.v4.new_code_cell(src))
    nb.metadata["kernelspec"] = {
        "name": KERNEL, "language": "python", "display_name": "jup-env (Python 3.12)",
    }
    nb.metadata["language_info"] = {"name": "python", "file_extension": ".py"}
    return nb


def cell_text(cell):
    """Everything the cell printed or returned, as plain text.

    Figures are skipped: their text/plain is just "<Figure size 640x480 ...>",
    which is noise next to the [figure] mark the report already prints.
    """
    parts = []
    for o in cell.outputs:
        if o.output_type == "stream":
            parts.append(o.text)
        elif "image/png" not in o.get("data", {}):
            parts.append(o.get("data", {}).get("text/plain", ""))
    return "".join(parts)


def seconds(cell):
    t = cell.metadata.get("execution", {})
    start, end = t.get("iopub.status.busy"), t.get("iopub.status.idle")
    if not start:
        return ""
    elapsed = datetime.fromisoformat(end) - datetime.fromisoformat(start)
    return f"  {elapsed.total_seconds():.2f}s"


def report(nb, cells, name, show):
    """One line per code cell, keyed to its line in the .py. Returns failure count."""
    failures = 0
    for cell, (kind, _, lineno) in zip(nb.cells, cells):
        if kind != "code":
            continue

        errors = [o for o in cell.outputs if o.output_type == "error"]
        if errors:
            failures += 1
            err = errors[0]
            print(f"[{name}:{lineno}] FAILED  {err.ename}: {err.evalue}")
            for line in err.traceback[-4:]:
                print("    " + re.sub(r"\x1b\[[0-9;]*m", "", line).rstrip())
            continue

        text = cell_text(cell)
        marks = []
        if any("image/png" in o.get("data", {}) for o in cell.outputs):
            marks.append("figure")
        if len(text) > BIG_OUTPUT:
            marks.append(f"{len(text)} chars — trim, this is stored in the .ipynb")
        print(f"[{name}:{lineno}] ok{seconds(cell)}" + (f"  [{', '.join(marks)}]" if marks else ""))

        if show and text.strip():
            for line in text.rstrip()[:MAX_SHOW].splitlines():
                print("    | " + line)
    return failures


def extract(nb_path):
    """Write a percent-format .py back out from a notebook."""
    nb = nbformat.read(nb_path, as_version=4)
    chunks = []
    for cell in nb.cells:
        if cell.cell_type == "markdown":
            chunks.append("# %% [markdown]\n" + "\n".join("# " + l for l in cell.source.splitlines()))
        elif cell.source.strip():
            chunks.append("# %%\n" + cell.source.rstrip())
    out = nb_path.with_suffix(".py")
    out.write_text("\n\n".join(chunks) + "\n")
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("source")
    ap.add_argument("--show", action="store_true", help="print each cell's text output")
    ap.add_argument("--extract", action="store_true", help="notebook -> percent-format .py")
    ap.add_argument("--timeout", type=int, default=300, help="per-cell timeout in seconds")
    args = ap.parse_args()

    src = Path(args.source).expanduser().resolve()
    if args.extract:
        print("extracted ->", extract(src))
        return 0

    cells = split_cells(src.read_text())
    nb = build(cells)

    # An Agg backend left over from a scratch run would kill inline figures.
    os.environ.pop("MPLBACKEND", None)
    NotebookClient(nb, timeout=args.timeout, kernel_name=KERNEL,
                   allow_errors=True, record_timing=True,
                   resources={"metadata": {"path": str(src.parent)}}).execute()

    failures = report(nb, cells, src.name, args.show)
    out = src.with_suffix(".ipynb")
    nbformat.write(nb, out)
    print("wrote", out)
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
