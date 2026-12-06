# Rust Technology Pack

Optional ShipFrame guidance for Rust applications and libraries. Repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `Cargo.toml` (edition, `rust-version` MSRV, `[workspace]`, features) and `Cargo.lock` for exact dependency versions.
- Toolchain from `rust-toolchain.toml`/`rust-toolchain`; CI matrices for supported targets and features.
- Frameworks/runtimes: `tokio`, `async-std`, `axum`, `actix-web`, `rocket`, `sqlx`, `diesel`, `serde`.

## Commands

- Look for `Makefile`, `justfile`, `cargo-make` (`Makefile.toml`), `xtask`, and CI workflows first.
- Common baselines when the repo defines nothing else: `cargo fmt --check`, `cargo clippy --all-targets`, `cargo test`, `cargo build --release`; add `--workspace`/`--all-features` only when CI does.

## Review focus

- `unsafe` blocks: documented invariants (`// SAFETY:`), minimal scope, sound FFI boundaries.
- `unwrap`/`expect`/panics in library or request paths; error types propagate with context.
- Async: no blocking calls in async tasks (use `spawn_blocking`), cancellation safety, `Send` bounds.
- Feature flags: additive features, no default-feature breakage, combinations tested.
- Integer overflow, slice indexing, and untrusted-input parsing (deserialization limits).
- Library semver: public API changes (`cargo-semver-checks` if available); MSRV respected.
- Dependency advisories (`cargo audit`/`cargo deny` if configured).

## Release/verify

- Local proof: fmt, clippy (no new warnings), tests across configured features/targets, release build.
- Deployed proof: binary/image version, service health, and changed behavior in the target environment; for crates, `cargo publish --dry-run` before a real publish.
- Report local and deployed/published evidence separately.

## Docs

- https://doc.rust-lang.org/std/ and https://doc.rust-lang.org/cargo/
- https://docs.rs for crate docs at the locked version (e.g. `https://docs.rs/<crate>/<version>`)
- Use `live-docs` for version-sensitive crate APIs.
