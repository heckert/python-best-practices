# python-best-practices

This is my adapted version of [ludo-technologies/python-best-practices](https://github.com/ludo-technologies/python-best-practices), which I use as my personal Claude Code skills for Python work. The skills give AI coding agents structured guidelines for writing high-quality, performant, and maintainable Python code.

## Differences from upstream

- **My own `tooling` skill.** The upstream `skills/tooling/` directory (seven rule files) is replaced by a single `SKILL.md` for my toolchain: uv, ruff, ty and pytest.
- **Only my toolchain.** Upstream also recommends a different type checker and a code analysis tool. Those recommendations are removed: the tooling page in `coding-standards` is gone, rules that named a specific type checker where they meant any now say "the type checker", and the note recommending a type checker plugin for Pydantic is dropped. Two mentions remain on purpose: the table in the `tooling` skill that detects what an existing project uses, and a historical note about a deprecated SQLAlchemy plugin.
- **`data-science` and `web-application` load from their description.** The `paths` restriction is removed from their frontmatter, so they are no longer limited to notebooks or to router, API and migration directories. `coding-standards` and `testing` keep theirs.
- **Two rules of my own.** `coding-standards` adds `style-imports`, which requires `import package.module as module` in place of `from` imports and three sorted import groups, and `design-module-per-topic`, which organises modules by topic instead of one class per module. The examples in all skills are rewritten to follow the import rule.
- **No Quick Reference sections.** The code summaries in each upstream `SKILL.md` are removed: they repeated the rule files and were loaded every time the skill triggered.
- **`install.sh`.** Replaces the upstream `add-skills` install.

The other rules are unchanged apart from the import style of their examples.

## Installation

```bash
git clone https://github.com/heckert/python-best-practices.git
cd python-best-practices
./install.sh
```

The script copies every directory under `skills/` to `~/.claude/skills/`. A skill it would overwrite is moved to a timestamped backup first (`~/.claude/skills-backup/<skill>.<timestamp>`), and skills that already match are left alone, so it is safe to run again.

## Skills

### coding-standards

Python coding standards and best practices. 28 rules across 8 categories.

| Category | Impact | Rules |
|----------|--------|-------|
| **Error Handling** | CRITICAL | never swallow exceptions |
| **Performance Optimization** | CRITICAL | list comprehension, generator expression, dict.get(), set lookup, str.join() |
| **Async Processing** | HIGH | asyncio.gather, create_task, async context manager, semaphore |
| **Design Principles** | HIGH | DRY/YAGNI/KISS, single responsibility, dependency injection, no global singleton, OCP, LSP, ISP, pure functions, early return, one module per topic |
| **Documentation** | HIGH | Google style docstrings, type hints for public APIs |
| **Code Style** | HIGH | import modules not names, three sorted import groups |
| **Data Validation** | HIGH | Pydantic for boundary data validation |
| **Object-Oriented Programming** | MEDIUM | composition over inheritance, dataclass, Protocol, property |

### tooling

Python project tooling with uv, ruff, ty and pytest. A single `SKILL.md` with no separate rule files.

| Area | Tool | Covers |
|------|------|--------|
| **Existing projects** | whatever the repository uses | detect the tooling already in place and use it instead of these defaults |
| **Environments and dependencies** | uv | `uv add`, `uv sync`, `uv run`, lockfile, inline script dependencies |
| **Configuration** | pyproject.toml | one baseline for all four tools |
| **Linting and formatting** | ruff | rule selection, targeted suppression |
| **Type checking** | ty | fixing rather than silencing, per-file overrides |
| **Testing** | pytest | running tests, strict markers and config, coverage |

### testing

Python test-writing best practices with pytest. 12 rules across 4 categories.

| Category | Impact | Rules |
|----------|--------|-------|
| **Mocking** | CRITICAL | mock boundaries only, autospec, monkeypatch |
| **Test Structure** | HIGH | Arrange-Act-Assert, behavior-based naming, one behavior per test, no logic in tests |
| **Fixtures** | HIGH | narrowest scope, conftest placement, factory fixtures |
| **Parametrization** | MEDIUM | parametrize, readable ids |

### data-science

NumPy and pandas best practices for data science and ML code. 13 rules across 8 categories.

| Category | Impact | Rules |
|----------|--------|-------|
| **Vectorization** | CRITICAL | no Python loops / iterrows / row-wise apply, build arrays and frames once |
| **Indexing & Mutation** | CRITICAL | .loc not chained indexing, no inplace=True |
| **Data Types** | HIGH | explicit dtypes at load, category dtype, explicit NumPy dtypes |
| **Schema Validation** | HIGH | pandera for DataFrame boundaries |
| **Reproducibility** | HIGH | np.random.default_rng, no global seed |
| **Transformation Style** | MEDIUM | method chaining with assign/pipe, named aggregation |
| **Typing** | MEDIUM | numpy.typing.NDArray, pandas-stubs |
| **Testing** | MEDIUM | assert_allclose, assert_frame_equal |

### web-application

FastAPI web application best practices with SQLAlchemy 2.0, Alembic, and pydantic-settings. 22 rules across 8 categories.

| Category | Impact | Rules |
|----------|--------|-------|
| **Security** | CRITICAL | Argon2 password hashing, secrets and compare_digest, JWT validation, object-level authorization, explicit CORS origins |
| **Database** | CRITICAL | bound parameters, session per request, one commit per use case, eager loading with lazy="raise", Alembic migrations, SQLAlchemy 2.0 style |
| **Async I/O** | CRITICAL | no blocking calls in async def, shared httpx.AsyncClient with timeouts |
| **API Design** | HIGH | separate Create/Update/Read models, exception handlers for domain errors, bounded keyset pagination |
| **Configuration** | HIGH | pydantic-settings with SecretStr, fail at startup |
| **App Structure** | HIGH | app factory with lifespan, thin routes with Annotated dependencies |
| **Observability** | MEDIUM | request ID logging |
| **Testing** | MEDIUM | dependency_overrides with ASGITransport, real database with per-test rollback |

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines on adding new rules. Changes that are not specific to my setup belong in the [upstream repository](https://github.com/ludo-technologies/python-best-practices).

## License

MIT
