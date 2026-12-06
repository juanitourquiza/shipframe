# FastAPI Project Pack

Optional ShipFrame guidance for FastAPI services. Combine with the Python pack; repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `fastapi` in `pyproject.toml`/`requirements*.txt`/lockfile; `FastAPI()` instances, `APIRouter` modules, and the app factory.
- Resolve `fastapi`, `pydantic` (v1 vs v2 APIs differ), `starlette`, and the ASGI server (`uvicorn`, `hypercorn`, `gunicorn` workers) from the lockfile.
- Note the ORM/migration tool (SQLAlchemy + Alembic, SQLModel, Tortoise) and background workers (Celery, ARQ, RQ).

## Commands

- Find the repo's commands in `pyproject.toml` (tool sections, scripts), `Makefile`, `noxfile.py`/`tox.ini`, CI workflows, or the README.
- Run them through the repo's environment manager (uv, Poetry, Pipenv, Hatch, plain venv); don't assume `pytest`, `ruff`, or `mypy` are present.
- Migration checks (e.g. `alembic upgrade head` against a disposable DB, `alembic check`) only when the repo uses them and a safe database is available.

## Review focus

- Request/response models: `response_model` filters outputs; avoid leaking internal fields or ORM objects.
- Auth via dependencies (`Depends`/`Security`) on every protected route; check router-level dependencies and OAuth2 scopes.
- Blocking I/O inside `async def` endpoints stalls the event loop; use `def` endpoints or async clients.
- Lifespan handlers (`lifespan=`) for startup/shutdown resources; deprecated `on_event` usage.
- CORS (`allow_origins=["*"]` with credentials), trusted hosts, exception handlers that hide stack traces.
- OpenAPI schema changes are public API changes; check status codes and field optionality.

## Release/verify

- Local proof: lint/type checks, tests (`TestClient`/`httpx.AsyncClient`), and migrations applied to a disposable DB.
- Deployed proof: health/readiness endpoint, changed routes under the real ASGI server and proxy, and `/openapi.json` if exposed.
- `TestClient` coverage is not evidence of provider, network, or worker behavior in the deployed environment.

## Docs

- https://fastapi.tiangolo.com and release notes at https://fastapi.tiangolo.com/release-notes/
- https://docs.pydantic.dev (match the locked major) and https://www.starlette.io
- Use `live-docs` with the locked `fastapi`/`pydantic` versions.
