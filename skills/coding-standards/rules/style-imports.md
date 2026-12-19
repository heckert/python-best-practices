---
title: Import Modules, Not Names
impact: HIGH
impactDescription: Every name shows where it comes from; no collisions, no hidden dependencies
tags: [style, imports, namespaces, readability, ruff]
---

# Import Modules, Not Names [HIGH]

## Description
Import modules and reach their contents through the module name: `import package.module as module`, then `module.some_function()` or `module.SomeClass()`. Do not use `from package.module import name`. A qualified name tells the reader where an object comes from at every use site, two modules can export the same name without colliding, and a test can patch `module.name` in one place for all callers.

Order imports in three groups separated by a blank line: standard library, third party, this repository. Sort alphabetically within each group.

## Bad Example
```python
from .models import Invoice, Customer
from sqlalchemy.orm import Session
import pandas as pd
from pathlib import Path
from invoicing.services.pricing import apply_discount
from datetime import datetime
import httpx


def load_invoices(path: Path, session: Session) -> list[Invoice]:
    frame = pd.read_csv(path)  # Where do Invoice and apply_discount come from?
    ...
```

## Good Example
```python
from __future__ import annotations

import datetime
import pathlib
from collections.abc import Sequence
from typing import Any

import httpx
import pandas as pd
import sqlalchemy.orm as orm

import invoicing.core.models as models
import invoicing.services.pricing as pricing


def load_invoices(path: pathlib.Path, session: orm.Session) -> Sequence[models.Invoice]:
    frame = pd.read_csv(path)
    rows: list[dict[str, Any]] = frame.to_dict("records")
    return [pricing.apply_discount(models.Invoice(**row)) for row in rows]
```

## Notes
- Allowed `from` imports, and only these: `from __future__ import ...`, `from typing import ...`, `from typing_extensions import ...` and `from collections.abc import ...`.
- Alias a submodule to its last path component: `import invoicing.core.models as models`. Import a top-level module plainly: `import json`.
- Keep the short name a library documents for itself: `np` (numpy), `npt` (numpy.typing), `pd` (pandas), `plt` (matplotlib.pyplot), `sa` (sqlalchemy), `pa` (pandera). Do not invent new abbreviations.
- When the last component would clash with another module or a common variable name, use a descriptive alias: `import sqlalchemy.ext.asyncio as sa_asyncio`, `import sqlalchemy.exc as sa_exc`, `import pandera.typing as pa_typing`, `import invoicing.api.schemas as api_schemas`.
- No relative imports. Inside a package, write the full path: `import invoicing.core.models as models`, not `from . import models`.
- No wildcard imports and no imports inside functions, except to break an import cycle that cannot be removed.
- ruff's `I` rules decide the exact order: run `ruff check --fix` instead of sorting by hand. `TID252` with `ban-relative-imports = "all"` rejects relative imports. ruff has no rule that rejects every `from` import, so that part depends on following this rule.
- In an existing codebase that uses `from` imports throughout, follow the codebase.

## References
- [Google Python Style Guide - Imports](https://google.github.io/styleguide/pyguide.html#22-imports)
- [Google Python Style Guide - Imports formatting](https://google.github.io/styleguide/pyguide.html#313-imports-formatting)
- [ruff - isort rules (I)](https://docs.astral.sh/ruff/rules/#isort-i)
