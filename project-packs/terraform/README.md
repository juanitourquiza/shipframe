# Terraform Project Pack

Optional ShipFrame guidance for Terraform and OpenTofu infrastructure code. Repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `*.tf`/`*.tf.json` files, `.terraform.lock.hcl` (provider versions and hashes), `terraform { required_version, required_providers, backend }` blocks.
- CLI version from `.terraform-version`, `.opentofu-version`, `.tool-versions`, or CI; distinguish Terraform from OpenTofu (`tofu`).
- Layout: root modules per environment, reusable `modules/`, workspaces, Terragrunt (`terragrunt.hcl`), and `*.tfvars` files.

## Commands

- Check `Makefile`, Terragrunt config, CI pipelines, and docs; plans/applies often run only in CI with remote credentials.
- Safe local checks: `terraform fmt -check -recursive`, `terraform init -backend=false` then `terraform validate`; linters/scanners (TFLint, Trivy/Checkov) only if configured.
- `terraform plan` needs backend and provider credentials; never run `apply`, `destroy`, `state rm/mv`, or `import` without explicit approval.

## Review focus

- Plan diffs: resources destroyed or replaced (`-/+`), especially stateful ones (databases, buckets, DNS); `prevent_destroy`/`lifecycle` where appropriate.
- Security: public exposure (`0.0.0.0/0`, public buckets), overly broad IAM, encryption at rest/in transit, logging.
- Secrets never in `*.tf`/`*.tfvars` committed to git; mark sensitive variables/outputs; remember state contains secrets.
- Provider and module versions pinned; lockfile updated for all target platforms.
- `moved`/`import` blocks for refactors to avoid recreate; `count` vs `for_each` key stability.
- Remote state backend with locking; no local state committed.

## Release/verify

- Local proof: fmt, validate, lint/scan results, and a reviewed plan for each affected environment.
- Applied proof: apply output from the approved pipeline/run, a follow-up plan showing no drift, and smoke of affected infrastructure.
- A plan is not proof of an apply; report them separately.

## Docs

- https://developer.hashicorp.com/terraform/docs and https://developer.hashicorp.com/terraform/language
- Provider docs at the locked version on https://registry.terraform.io; OpenTofu at https://opentofu.org/docs/
- Use `live-docs` with provider versions from `.terraform.lock.hcl`.
