---
name: notebook-experiments
description: >-
  Run Python experiments as executed, VSCode-viewable Jupyter notebooks in
  ~/Code/Notebooks, using the jup-env virtualenv. Use this whenever the work is
  exploratory rather than production: poking at data, prototyping an algorithm,
  benchmarking and plotting results, sanity-checking numbers, simulating
  something, "let's try...", "what does X look like", "plot/graph/chart this",
  "quick analysis", "scratch", "experiment", "playground" — even when notebooks
  are never mentioned. Also use when asked to open, re-run, extend, or debug an
  existing notebook, or to turn a throwaway script or a pile of collected
  numbers into something viewable. Prefer this over a loose .py script for any
  analysis the user will want to look at, re-run cell by cell, or keep. Not for
  application code, library code, tests, or CI scripts. Loading this skill
  supplies conventions and tooling for that work; it proposes an approach and
  waits for an explicit go-ahead before creating any notebook.
---

# Notebook experiments

A notebook keeps the figures, the tables and the reasoning next to the code,
and VSCode can re-run any cell against a live kernel. So an experiment ships as
an executed notebook plus a reply saying what was found.

## Do not start until asked

Loading this skill is not a cue to build. **Nothing is created under
`~/Code/Notebooks` until the user asks** — "build it", "make the notebook", "go
ahead". Until then, discuss the experiment: what to measure, what would be
informative to plot, where the result could mislead. Sketching the cells you
would write is the right thing to offer. Writing them is not.

The reason: a notebook built from a half-understood question produces cells
nobody wanted, and the sunk work makes it awkward to say so.

Still fine before a go-ahead — throwaway computation in a temp directory to
check a formula, and reading experiments that already exist. Neither writes to
`~/Code/Notebooks`.

A go-ahead in the same breath as the request — "analyse this csv and build me
a notebook" — counts. The gate is there to stop unasked-for building, not to
make the user say it twice.

After the go-ahead, run the whole workflow without further check-ins.

## Environment

- Python: `~/.venvs/jup-env/bin/python` (3.12). Has numpy, pandas, matplotlib,
  torch, mujoco, jupyter.
- `venv` is a zsh function, so `venv activate` does nothing in a
  non-interactive shell. Use the absolute path above.
- Kernel: `jup-env`, which `nbuild.py` pins into every notebook it writes. If
  it ever goes missing, re-register it:
  `~/.venvs/jup-env/bin/python -m ipykernel install --user --name jup-env --display-name "jup-env (Python 3.12)"`

## The experiment folder

One folder per experiment, self-contained, so it can be archived or deleted
whole:

```
~/Code/Notebooks/<slug>/
  CLAUDE.md      the question, the findings, how to re-run
  <slug>.py      the source — percent-format, this is what you edit
  <slug>.ipynb   executed notebook — generated, never hand-edited
  data/          every input and every cached result
  figures/       every saved figure
```

**Everything the experiment reads lives in `data/`.** Copy inputs in rather
than pointing at a path elsewhere on disk. A benchmark CSV in a build directory
will be gone next week, and then the notebook no longer re-runs. Write slow
results there too and reload them if present, so rebuilds stay fast.

Slugs are short and topical: `birthday-bound`, `sdith-timing`. Before making a
new folder, check whether a neighbouring one already asks this question — read
its `CLAUDE.md`, not just its name — and extend it if so.

## Workflow

### 1. Write the percent-format script

`# %%` markers split the file into cells. The file runs directly under
`python`, VSCode renders it with per-cell run buttons, and it converts
losslessly to `.ipynb` — so the `.py` stays the single source and nothing
drifts out of sync.

```python
# %% [markdown]
r"""
# The question in one line

Why it is being asked, and how it is being answered.
The r prefix keeps LaTeX like $\sqrt{2^n}$ intact; a plain docstring would eat
the backslash.
"""

# %%
from pathlib import Path

import matplotlib
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

matplotlib.rcParams["figure.dpi"] = 140          # crisp on a retina display
matplotlib.rcParams["figure.figsize"] = (7, 4)   # fits the VSCode column
pd.set_option("display.max_rows", 50)            # keep the .ipynb small
rng = np.random.default_rng(0)                   # seed so reruns match

DATA = Path("data")                              # cells run with cwd here
FIGS = Path("figures")
DATA.mkdir(exist_ok=True)
FIGS.mkdir(exist_ok=True)
```

Markdown cells can also be plain `# ` comment lines. Both forms convert the
same way.

### 2. Run it as a script

```bash
cd ~/Code/Notebooks/<slug> && MPLBACKEND=Agg ~/.venvs/jup-env/bin/python <slug>.py
```

This is the fast loop for getting the code to run — a second or two, with
ordinary tracebacks. `MPLBACKEND=Agg` keeps matplotlib from opening a window.

It shows almost nothing, though: a cell ending in a bare `df` renders a table
in a notebook but evaluates to nothing in a script. A clean run here means "no
exceptions", not "the numbers are right". Read the values in step 3 rather than
scattering debug prints here that you then have to remove.

### 3. Build and read the results

```bash
~/.venvs/jup-env/bin/python ~/.claude/skills/notebook-experiments/scripts/nbuild.py <slug>.py --show
```

Writes `<slug>.ipynb`, runs every cell with the working directory set to the
experiment folder, and prints a line per code cell keyed to the line in the
`.py` that produced it:

```
[birthday-bound.py:39] ok  0.21s
    |    bits    m at P=0.5     ratio
    | 0    32  7.716324e+04  1.177418
[birthday-bound.py:70] ok  1.84s  [figure]
[birthday-bound.py:131] FAILED  ValueError: shapes (4,) and (5,) not aligned
```

`--show` prints each cell's text output, which is how findings get read back —
use it on any run whose numbers will be reported. Failures name the line to
edit; fix the `.py` and rebuild. It exits non-zero if any cell raised, and
writes the notebook either way so the failure is visible in the editor.

`--timeout N` raises the 300s per-cell limit.

### 4. Write CLAUDE.md, then open it

```bash
code ~/Code/Notebooks/<slug>/<slug>.ipynb
```

`code` exits 0 whether or not a window surfaced, so give the path in the reply
too — along with the conclusion. The notebook is the evidence; the reply is the
finding.

## CLAUDE.md

Every experiment folder gets one. It is what a later session reads first, so it
carries the conclusions, not just a description of the files. Keep it short,
plain text rather than LaTeX, and rewrite the findings whenever results change.

```markdown
# <slug>

<The question, in a sentence or two.>

## Findings

- <the headline number and what it means>
- <the caveat or the surprise>

## Method

<What is computed, what is simulated, the parameters and seeds that matter.>

## Files

- `<slug>.py` — source, percent-format; edit this, not the notebook
- `<slug>.ipynb` — executed output
- `data/` — inputs and cached results
- `figures/` — saved figures

## Re-run

    cd ~/Code/Notebooks/<slug>
    ~/.venvs/jup-env/bin/python ~/.claude/skills/notebook-experiments/scripts/nbuild.py <slug>.py --show

## Open questions

- <what this did not settle>
```

## Writing cells that read well

- **Keep the code plain.** No try/except, no argparse, no helper layer until
  the same block appears a third time. These cells get edited by hand, and a
  constant at the top of a cell is easier to change than an argument threaded
  through a function. Straight-line code a human reads top to bottom beats code
  that survives inputs nobody will give it.

  The tempting shape to avoid: collecting results into a dict of tuples, then
  comprehending over it into a table, then reaching back in from a later cell
  with `results["some label"][0]`. Adding a case means reverse-engineering the
  tuple convention, and renaming a label silently breaks the other cell. Three
  near-identical blocks are longer and better — they can be edited in place
  without holding the scheme in your head.
- **Let objects render; print scalars.** A bare `df` at the end of a cell gives
  VSCode's sortable table, where `print(df)` gives monospace text. But a scalar
  finding — a fitted constant, a ratio, a p-value — has no rich rendering, and
  a `print(f"a = {a:.3g} ns")` is both the right thing in the notebook and the
  only way that number reaches `--show`. Print findings, not debug traces.
- **End plotting cells with a semicolon.** The inline backend displays figures
  automatically, so `ax.set_ylabel("t (ms)");` renders exactly one. A bare
  `fig` renders it twice, and an unsuffixed setter leaves a stray
  `Text(0, 0.5, 't (ms)')` above the plot. `plt.show()` is unnecessary.
- **One idea per cell.** Re-running a single cell after changing a constant is
  the main way these get used, which only works if cells are small and later
  ones depend on earlier state.
- **Narrate with markdown cells.** A sentence on what is being tried and why is
  what makes the notebook worth keeping a week later.
- **Save figures worth keeping** with `fig.savefig(FIGS / "name.png")` as well
  as displaying them. The report flags cells emitting more than ~4000
  characters — trim those, since output is stored in the file.
- **Charts that are the deliverable** — something to present or hand over —
  deserve the `dataviz` skill's palette and layout rules. For ordinary
  exploratory plots, matplotlib defaults are fine and faster.

## When the user has edited the notebook

VSCode edits land in the `.ipynb`, so the `.py` goes stale. Pull them back
first:

```bash
~/.venvs/jup-env/bin/python ~/.claude/skills/notebook-experiments/scripts/nbuild.py --extract <slug>.ipynb
```

That rewrites `<slug>.py` from the notebook's cells. Then edit the `.py` and
rebuild. If a notebook has no `.py` beside it, extract first. Rebuilding
discards whatever the user last ran in the editor, so when their notebook looks
freshly worked on, say what will be regenerated before overwriting it.

## Missing packages

jup-env is shared across every experiment, so ask before adding to it:

```bash
uv pip install --python ~/.venvs/jup-env/bin/python <pkg>   # == venv add jup-env <pkg>
```

If the need is marginal, prefer what is there — matplotlib and pandas cover
most of what seaborn or plotly would be reached for.
