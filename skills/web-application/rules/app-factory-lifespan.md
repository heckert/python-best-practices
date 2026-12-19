---
title: Build the App in a Factory and Manage Resources in lifespan
impact: HIGH
impactDescription: No import-time side effects; resources replaceable in tests
tags: [app-structure, fastapi, lifespan, app-factory, resources]
---

# Build the App in a Factory and Manage Resources in lifespan [HIGH]

## Description
Module-level `engine = create_async_engine(...)`, `client = httpx.AsyncClient()`, and `app = FastAPI()` with `@app.on_event("startup")` mean that importing a module reads the environment and opens resources, every test shares one global app, and clients are never closed. `on_event` is deprecated. Build the app in `create_app(settings)` and acquire long-lived resources in a `lifespan` context manager that releases them after `yield`. Only the ASGI entrypoint calls the factory.

The `create_app` below is the complete factory; other rules show only the part they discuss.

## Bad Example
```python
# app/main.py
# reads the environment and builds a pool at import time
engine = sa_asyncio.create_async_engine(os.environ["DATABASE_URL"])
http_client = httpx.AsyncClient()  # never closed

app = fastapi.FastAPI()


@app.on_event("startup")  # deprecated
async def startup() -> None:
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
```

## Good Example
```python
# app/main.py
import contextlib
from collections.abc import AsyncIterator

import fastapi
import fastapi.middleware.cors as cors
import httpx
import sqlalchemy.ext.asyncio as sa_asyncio

import app.config as config
import app.errors as errors
import app.observability as observability
import app.routers.auth as auth
import app.routers.invoices as invoices
import app.routers.users as users


def create_app(settings: config.Settings) -> fastapi.FastAPI:
    @contextlib.asynccontextmanager
    async def lifespan(app: fastapi.FastAPI) -> AsyncIterator[None]:
        engine = sa_asyncio.create_async_engine(
            settings.database_url.get_secret_value(), pool_pre_ping=True
        )
        payments_api_key = settings.payments_api_key.get_secret_value()
        try:
            async with httpx.AsyncClient(
                base_url=settings.payments_base_url,
                timeout=httpx.Timeout(10.0, connect=3.0),
                limits=httpx.Limits(max_connections=50),
                headers={"Authorization": f"Bearer {payments_api_key}"},
            ) as payments_client:
                app.state.sessionmaker = sa_asyncio.async_sessionmaker(
                    engine, expire_on_commit=False
                )
                app.state.payments_client = payments_client
                yield
        finally:
            await engine.dispose()

    app = fastapi.FastAPI(lifespan=lifespan)
    app.state.settings = settings
    app.add_middleware(
        cors.CORSMiddleware,
        allow_origins=settings.cors_origins,
        allow_credentials=True,
        allow_methods=["GET", "POST", "PATCH", "DELETE"],
        allow_headers=["Authorization", "Content-Type"],
    )
    observability.add_request_id_middleware(app)
    errors.add_exception_handlers(app)
    app.include_router(auth.router)
    app.include_router(users.router)
    app.include_router(invoices.router)
    return app
```

```python
# app/asgi.py: entrypoint for `fastapi run app/asgi.py` or `uvicorn app.asgi:app`
import app.config as config
import app.main as main

app = main.create_app(config.Settings())
```

## Notes
- Read lifespan resources through dependencies (`get_session`, `get_payments_client`) rather than touching `app.state` in routes, so tests can override them (see `test-dependency-overrides`).
- With many resources, `contextlib.AsyncExitStack` keeps the lifespan flat.
- The lifespan runs once per worker process; with `--workers 4` each process has its own engine and pool.
- Keep `Base.metadata.create_all` out of startup (see `db-migrations-alembic`).
- Starlette can also take resources from a dict yielded by the lifespan (`yield {"sessionmaker": ...}`, read through `request.state`); choose one style per project.
- Put routers in feature modules (`app/routers/invoices.py`) with `APIRouter(prefix=..., tags=[...])`; the factory only includes them.

## References
- [FastAPI - Lifespan Events](https://fastapi.tiangolo.com/advanced/events/)
- [FastAPI - Bigger Applications - Multiple Files](https://fastapi.tiangolo.com/tutorial/bigger-applications/)
- [Starlette - Lifespan](https://www.starlette.io/lifespan/)
