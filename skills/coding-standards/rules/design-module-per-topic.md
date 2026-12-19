---
title: One Module per Topic
impact: MEDIUM
impactDescription: Modules that read well when qualified and stay small enough to navigate
tags: [design, modules, structure, naming, cohesion]
---

# One Module per Topic [MEDIUM]

## Description
A module holds one cohesive topic: the classes and functions that change together. Name it after the topic, so that the qualified name required by `style-imports` reads without repetition (`models.Invoice`, `pricing.apply_discount`). One class per module is not a goal: it produces names that stutter, many tiny files, and import cycles between classes that belong together. A module that covers several topics is the opposite failure.

## Bad Example
```python
# invoicing/invoice.py, invoicing/invoice_line.py, invoicing/invoice_status.py:
# one class each
import invoicing.invoice as invoice
import invoicing.invoice_line as invoice_line
import invoicing.invoice_status as invoice_status

draft = invoice.Invoice(
    status=invoice_status.InvoiceStatus.DRAFT,
    lines=[invoice_line.InvoiceLine(description="Setup", amount_cents=5000)],
)
```

```python
# invoicing/utils.py: unrelated topics in one module
def apply_discount(invoice: Invoice, percent: int) -> Invoice: ...
def send_reminder_email(invoice: Invoice) -> None: ...
def parse_iso_date(value: str) -> datetime.date: ...
```

## Good Example
```python
# invoicing/models.py holds Invoice, InvoiceLine and InvoiceStatus
import invoicing.models as models

draft = models.Invoice(
    status=models.InvoiceStatus.DRAFT,
    lines=[models.InvoiceLine(description="Setup", amount_cents=5000)],
)
```

```python
# invoicing/pricing.py
def apply_discount(invoice: models.Invoice, percent: int) -> models.Invoice: ...


# invoicing/reminders.py
def send_reminder_email(invoice: models.Invoice) -> None: ...
```

## Notes
- Split a module when it starts to cover a second topic, not at a line count. Past roughly 500 lines, check whether it is still one topic.
- Give a class its own module only when it is large or stands alone.
- Name modules `lower_with_under` after the topic. Avoid `utils`, `helpers`, `common` and `misc`: they describe no topic and attract unrelated code.
- When a module outgrows one file, turn it into a package with the same name so that existing imports keep working.
- No linter checks this.

## References
- [Google Python Style Guide - Naming](https://google.github.io/styleguide/pyguide.html#316-naming)
