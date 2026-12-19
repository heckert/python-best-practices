---
title: Use SQLAlchemy 2.0 Typed Models and select()
impact: CRITICAL
impactDescription: Type-checked models and queries that work on AsyncSession
tags: [database, sqlalchemy, orm, typing, mapped]
---

# Use SQLAlchemy 2.0 Typed Models and select() [CRITICAL]

## Description
Generated code often follows 1.x tutorials: `declarative_base()`, untyped `Column(...)`, and `session.query(...)`. The `Query` API is legacy, absent from `AsyncSession`, and invisible to type checkers. Declare models with `DeclarativeBase`, `Mapped[...]`, and `mapped_column()`, build statements with `select()`, and run them with `session.scalars()`, `session.scalar()`, `session.execute()`, or `session.get()`.

The models below are the ones every example in this skill uses.

## Bad Example
```python
import sqlalchemy as sa
import sqlalchemy.orm as orm

Base = orm.declarative_base()


class User(Base):
    __tablename__ = "users"

    id = sa.Column(sa.Integer, primary_key=True)
    # nullable by default; the type checker sees no types
    email = sa.Column(sa.String, unique=True)
    is_active = sa.Column(sa.Boolean)


def active_users(session: orm.Session) -> list[User]:
    return session.query(User).filter(User.is_active == True).all()  # legacy
```

## Good Example
```python
# app/models.py
import datetime

import sqlalchemy as sa
import sqlalchemy.ext.asyncio as sa_asyncio
import sqlalchemy.orm as orm


class Base(orm.DeclarativeBase):
    type_annotation_map = {datetime.datetime: sa.DateTime(timezone=True)}
    metadata = sa.MetaData(naming_convention=NAMING_CONVENTION)  # db-migrations-alembic


class User(Base):
    __tablename__ = "users"

    id: orm.Mapped[int] = orm.mapped_column(primary_key=True)
    # NOT NULL from str
    email: orm.Mapped[str] = orm.mapped_column(sa.String(320), unique=True)
    password_hash: orm.Mapped[str]
    # NULL from | None
    display_name: orm.Mapped[str | None] = orm.mapped_column(sa.String(100))
    is_active: orm.Mapped[bool] = orm.mapped_column(default=True)
    reset_token_hash: orm.Mapped[str | None]
    reset_token_expires_at: orm.Mapped[datetime.datetime | None]
    created_at: orm.Mapped[datetime.datetime] = orm.mapped_column(
        server_default=sa.func.now()
    )
    last_login_at: orm.Mapped[datetime.datetime | None]


class Invoice(Base):
    __tablename__ = "invoices"

    id: orm.Mapped[int] = orm.mapped_column(primary_key=True)
    owner_id: orm.Mapped[int] = orm.mapped_column(sa.ForeignKey("users.id"), index=True)
    total_cents: orm.Mapped[int]
    paid_at: orm.Mapped[datetime.datetime | None]
    created_at: orm.Mapped[datetime.datetime] = orm.mapped_column(
        server_default=sa.func.now()
    )
    owner: orm.Mapped[User] = orm.relationship(lazy="raise")  # see db-eager-loading
    lines: orm.Mapped[list["InvoiceLine"]] = orm.relationship(
        lazy="raise", cascade="all, delete-orphan"
    )


class InvoiceLine(Base):
    __tablename__ = "invoice_lines"

    id: orm.Mapped[int] = orm.mapped_column(primary_key=True)
    invoice_id: orm.Mapped[int] = orm.mapped_column(
        sa.ForeignKey("invoices.id"), index=True
    )
    description: orm.Mapped[str] = orm.mapped_column(sa.String(200))
    amount_cents: orm.Mapped[int]


async def active_users(session: sa_asyncio.AsyncSession, limit: int) -> list[User]:
    stmt = sa.select(User).where(User.is_active).order_by(User.id).limit(limit)
    return list(await session.scalars(stmt))


async def find_by_email(session: sa_asyncio.AsyncSession, email: str) -> User | None:
    return await session.scalar(sa.select(User).where(User.email == email))
```

## Notes
- `Mapped[...]` is the single source of truth for type and nullability: `Mapped[str]` is `NOT NULL`, `Mapped[str | None]` allows `NULL`. A bare annotation without `mapped_column()` is enough for a plain column.
- `type_annotation_map` makes every `datetime` column timezone-aware without repeating `DateTime(timezone=True)`.
- Use `session.get(User, user_id)` for primary key lookups; it checks the identity map before querying.
- `session.scalars()` returns ORM objects, `session.execute()` returns rows for multi-column selects such as `select(User.id, User.email)`, and `.scalar_one()` asserts exactly one row.
- Run bulk changes as statements: `await session.execute(update(User).where(...).values(is_active=False))`.
- `Mapped[]` annotations type-check without the SQLAlchemy mypy plugin, which was deprecated in 2.0 and removed in 2.1.

## References
- [SQLAlchemy - ORM Quick Start](https://docs.sqlalchemy.org/en/20/orm/quickstart.html)
- [SQLAlchemy - Migrating to 2.0](https://docs.sqlalchemy.org/en/20/changelog/migration_20.html)
- [SQLAlchemy - ORM Querying Guide](https://docs.sqlalchemy.org/en/20/orm/queryguide/index.html)
