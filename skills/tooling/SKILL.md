---
name: tooling
description: Python project tooling with uv, ruff, ty and pytest. Use when setting up a Python project, adding or removing dependencies, running or configuring linting, formatting, type checking or tests, or editing pyproject.toml.
---

# Python Tooling

How to set up and run the toolchain around Python code: uv for environments
and dependencies, ruff for linting and formatting, ty for type checking,
pytest for tests.

## 1. Use what the project already has

Before running or configuring anything, find out what the repository uses.
Existing tooling always wins over the defaults in this skill.

| Signal in the repository | Means |
|--------------------------|-------|
| `uv.lock` | uv project: use `uv add`, `uv sync`, `uv run` |
| `poetry.lock`, `[tool.poetry]` | Poetry: use `poetry add`, `poetry run` |
| `requirements*.txt` only | pip with a virtual environment |
| `[tool.mypy]`, `mypy.ini`, `pyrightconfig.json` | that type checker, not ty |
| `[tool.black]`, `.flake8`, `[tool.isort]` | those tools, not ruff |
| `Makefile`, `justfile`, `noxfile.py`, `tox.ini` | the project's own commands |
| `.pre-commit-config.yaml`, `.github/workflows/` | what counts as passing |

- Run the project's own check commands (README, Makefile, CI workflow) rather
  than inventing new ones.
- Never migrate a project from one tool to another unless asked.
- If a tool is not set up, say so. Do not add it silently.

The rest of this skill applies to new projects, or to a missing tool that the
user agreed to add.

## 2. uv: environments and dependencies

```bash
uv init myproject            # application
uv init --lib myproject      # library with src/ layout and build backend
uv add httpx                 # runtime dependency
uv add --dev pytest ruff ty  # development dependency ([dependency-groups].dev)
uv remove httpx
uv sync                      # make .venv match uv.lock (dev group included)
uv run pytest                # run inside the project environment
uv lock --upgrade-package httpx
uv python pin 3.13           # writes .python-version
```

- Change dependencies with `uv add` / `uv remove`, not by editing the lists in
  `pyproject.toml` by hand and not with `pip install` or `uv pip install`.
  Those bypass the lockfile.
- Run everything through `uv run`. Do not activate the virtual environment or
  call a bare `python` / `pytest`.
- Commit `uv.lock`. In CI use `uv sync --locked` so a stale lockfile fails.
- For a one-off tool that the project does not depend on: `uvx <tool>`.
- For a standalone script, declare dependencies inline (PEP 723) instead of
  creating a project:

```bash
uv add --script report.py pandas
uv run report.py
```

## 3. Baseline pyproject.toml

```toml
[project]
name = "myproject"
version = "0.1.0"
requires-python = ">=3.12"
dependencies = []

[dependency-groups]
dev = ["pytest", "pytest-cov", "ruff", "ty"]

[tool.ruff.lint]
select = ["E", "W", "F", "I", "UP", "B", "SIM", "C4", "PTH", "BLE", "TID252", "RUF"]
ignore = ["E501"]  # the formatter owns line length

[tool.ruff.lint.flake8-tidy-imports]
ban-relative-imports = "all"

[tool.ty.src]
include = ["src", "tests"]

[tool.ty.terminal]
error-on-warning = true

[tool.pytest.ini_options]
testpaths = ["tests"]
addopts = ["-ra", "--strict-markers", "--strict-config"]
xfail_strict = true
```

Keep tool configuration in `pyproject.toml`, not in separate files. Leave
ruff's `line-length` and `target-version` unset: the default is 88 and the
Python version is inferred from `requires-python`.

## 4. ruff: lint and format

```bash
uv run ruff check --fix   # lint and apply safe fixes
uv run ruff format        # format (run after --fix)
```

What the selected rule groups catch:

| Group | Catches |
|-------|---------|
| `E`, `W`, `F` | syntax and style errors, unused imports and variables |
| `I` | unsorted imports |
| `UP` | outdated syntax for the target Python version |
| `B` | likely bugs (mutable default arguments, `except` misuse) |
| `SIM`, `C4` | needlessly complex conditions and comprehensions |
| `PTH` | `os.path` / `open()` where `pathlib` is clearer |
| `BLE` | blind `except Exception` |
| `TID252` | relative imports (`from . import x`) |
| `RUF` | ruff's own correctness checks |

- Fix the finding. Suppress only when the code is right and the rule is
  wrong for this line: `# noqa: PTH123` with the specific code, plus a short
  reason. Never a bare `# noqa`.
- Do not turn a rule off globally to silence one finding. Use
  `[tool.ruff.lint.per-file-ignores]` for a whole category of files.
- Do not use `--unsafe-fixes` without asking.
- Do not select `ALL`: new ruff releases would add rules unannounced.

## 5. ty: type checking

```bash
uv run ty check
```

- Fix the type error. Do not silence it with `Any`, `cast()` or a broader
  annotation unless that is what the code really means.
- Suppress a single line only as a last resort and always with the rule name:
  `# ty: ignore[unsupported-operator]`. Never a bare `# type: ignore`.
- For a third-party library without type information, add its stub package
  (for example `pandas-stubs`) rather than ignoring the import.
- Relax rules for a group of files with an override, not globally:

```toml
[[tool.ty.overrides]]
include = ["tests/**"]

[tool.ty.overrides.rules]
missing-attribute = "warn"
```

## 6. pytest: running tests

```bash
uv run pytest                      # whole suite
uv run pytest tests/test_core.py   # one file
uv run pytest -k "name" -x         # filter, stop at first failure
uv run pytest --lf                 # only the tests that failed last time
uv run pytest --cov=src --cov-report=term-missing
```

- `--strict-markers` and `--strict-config` turn typos in markers and config
  into errors. Register custom markers under `markers` in the config.
- `xfail_strict = true` makes an unexpectedly passing xfail test fail, so
  stale xfails get removed.
- Coverage shows untested lines. It is not a target to hit by writing
  assertion-free tests.

How to write the tests themselves is covered by the `testing` skill.

## 7. Before saying the work is done

Run, in this order, and report the real output:

```bash
uv run ruff check --fix
uv run ruff format
uv run ty check
uv run pytest
```

In CI the same checks run without modifying files:

```bash
uv sync --locked
uv run ruff check
uv run ruff format --check
uv run ty check
uv run pytest
```
