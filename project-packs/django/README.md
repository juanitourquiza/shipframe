# Django Project Pack

Optional ShipFrame guidance for Django projects (including Django REST Framework). Combine with the Python pack; repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `manage.py`, a settings module (`settings.py` or `settings/` package), `urls.py`, `wsgi.py`/`asgi.py`.
- `django` (and `djangorestframework`, `celery`, `channels`) in `pyproject.toml`/`requirements*.txt`; exact versions from the lockfile.
- Settings selection via `DJANGO_SETTINGS_MODULE`; database engine, cache, and storage backends.

## Commands

- Look in `Makefile`, `pyproject.toml`, `tox.ini`/`noxfile.py`, `pytest.ini` (pytest-django), and CI workflows.
- Tests via the repo's runner (`python manage.py test` or `pytest`) inside the repo's environment manager.
- Useful non-destructive checks when applicable: `manage.py check --deploy`, `manage.py makemigrations --check --dry-run`, `manage.py migrate --plan`.

## Review focus

- ORM: raw SQL/`extra()` use parameters; N+1 avoided with `select_related`/`prefetch_related`.
- Migrations: reversible, safe on large tables, data migrations separated; no edited applied migrations.
- Views/APIs enforce permissions (`permission_classes`, `LoginRequiredMixin`, object-level checks); querysets scoped to the user.
- Templates: autoescape intact, `mark_safe`/`|safe` only on trusted content; CSRF protection not disabled.
- Settings: `DEBUG=False`, `ALLOWED_HOSTS`, `SECRET_KEY` from env, secure cookie/HSTS settings in production.
- DRF serializers: explicit `fields`, read-only sensitive fields, throttling on auth endpoints.
- Celery tasks idempotent; signals don't hide side effects.

## Release/verify

- Local proof: tests, linters/type checks, `check --deploy`, and no missing migrations.
- Deployed proof: migrations applied, `collectstatic` done, workers restarted, health and affected URLs respond in the target environment.
- Report local and deployed evidence separately.

## Docs

- https://docs.djangoproject.com/en/stable/ (switch to the locked version, e.g. `/en/5.2/`)
- Deployment checklist: https://docs.djangoproject.com/en/stable/howto/deployment/checklist/
- https://www.django-rest-framework.org when DRF is used; use `live-docs` with the locked versions.
