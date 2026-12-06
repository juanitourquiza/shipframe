# Python Technology Pack

Optional framework-agnostic ShipFrame guidance for Python applications and libraries. Add FastAPI or Django packs for framework checks; repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- Packaging/manifests: `pyproject.toml`, `setup.py`/`setup.cfg`, `requirements*.txt`, `Pipfile`.
- Locks and managers: `uv.lock` (uv), `poetry.lock` (Poetry), `Pipfile.lock` (Pipenv), `pdm.lock`, pinned `requirements.txt`; distinguish declared ranges from locked versions.
- Python version from `requires-python`, `.python-version`, `tox.ini`/CI matrices, and Docker images.

## Commands

- Look in `pyproject.toml` tool sections, `Makefile`, `noxfile.py`, `tox.ini`, `.pre-commit-config.yaml`, and CI workflows.
- Run tools through the repo's manager (`uv run`, `poetry run`, activated venv); don't assume pytest, ruff, black, mypy, or pyright exist.

## Review focus

- Unsafe deserialization (`pickle`, `yaml.load` without `SafeLoader`), `eval`/`exec`, and `subprocess` with `shell=True`.
- SQL via parameterized queries/ORM; path traversal in file handling.
- Mutable default arguments, broad `except Exception`/bare `except`, and resources closed via context managers.
- Async code: no blocking calls in coroutines, tasks awaited or tracked, cancellation handled.
- Type hints consistent with the configured checker; public API compatibility for libraries.
- Dependency additions pinned in the lock; advisories checked (`pip-audit` or equivalent if available).

## Release/verify

- Local proof: formatter/linter, type checker, and tests pass; package builds (`python -m build`/manager build) for libraries.
- Deployed proof: service starts on the target interpreter, migrations/background workers are healthy, affected endpoints or jobs run.
- Report local and deployed evidence separately.

## Docs

- https://docs.python.org/3/ (switch to the target minor version) and https://packaging.python.org
- https://pypi.org for package metadata and per-version docs links
- Use `live-docs` for APIs matching the resolved package version.
