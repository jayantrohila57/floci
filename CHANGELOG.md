# Changelog

Notable project changes, newest first.

[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) · [Semantic Versioning](https://semver.org/spec/v2.0.0.html) · [How to release](AGENTS.md#release-workflow-checklist)

---

## Unreleased

_Nothing yet._

---

## 0.5.2 — 2026-11-29

Document Ubuntu validation and tighten restore rollback handling.

### Changed

- **`restore.sh`** — use `scripts/lib/compose.sh`; explicit `|| exit 1` in rollback; print recovery dir on rollback failure; progress messages
- **README** — immutable digests, validation matrix, DR table (lock, stale lock, rollback), limitations (local backups, RPO/RTO, macOS pending)
- **CHANGELOG** — validation notes under 0.5.1 retained; 0.5.2 documents this release

---

## 0.5.1 — 2026-11-29

Pin container images by digest in committed env templates.

### Changed

- **`.env.example`**, **`environments/ubuntu.env`**, **`environments/macos.env`** — `FLOCI_IMAGE` and `AWS_CLI_IMAGE` use immutable `@sha256` digests (no `:latest` in committed templates)
- **README** — env table and compose services describe image vars and pinning

### Validated (Ubuntu)

- Fresh installation and persistence across stop/start
- Backup and restore with post-recovery resource identity preserved
- Automatic rollback on failed restore with explicit rollback-failure messaging

---

## 0.5.0 — 2026-11-29

Automate deploy, stop, status, backup, and disaster recovery via scripts.

### Added

- **`scripts/deploy.sh`**, **`stop.sh`**, **`status.sh`**, **`restore.sh`**
- **`scripts/lib/`** — `compose.sh`, `lock.sh`, `backup.sh` (shared Compose argv, mutex, tarball + checksum)

### Changed

- **`backup.sh`** — operation lock, shared `create_backup`, improved EXIT cleanup
- **`health.sh`** — container status, health, and restart count
- **`.gitignore`** — `infra/restore-staging*`
- **README** — script table and operations workflow

---

## 0.4.0 — 2026-11-29

Backup helper for persistent emulator state.

### Added

- **`scripts/backup.sh`** — stop `floci`, tarball `infra/data` into `infra/backups/<timestamp>/`, SHA-256 checksum, restart `floci` on exit
- **`infra/backups/.gitkeep`** — local backup output (contents gitignored)

### Changed

- **`.gitignore`** — ignore `infra/backups/*`, keep `.gitkeep`
- **README** — layout, `backup` in script table, operations note

---

## 0.3.1 — 2026-11-29

Document how to write commits and pick SemVer bumps in this repo.

### Changed

- **AGENTS.md** — commit message rules, release body template, semver decision order, version history map
- **CONTRIBUTING.md** — pointers to commit and semver sections
- **`.cursor/rules/personal-github.mdc`** — release commit and semver reminders for agents

---

## 0.3.0 — 2026-11-29

Configurable images, logging, and OS env presets.

### Added

- **`infra/compose/environments/`** — `ubuntu.env` and `macos.env` starter copies

### Changed

- **`floci` service** — `FLOCI_IMAGE`, `QUARKUS_LOG_LEVEL`, json-file log rotation options
- **`aws-cli` service** — `AWS_CLI_IMAGE` from env
- **`.env.example`** — log, image variables (defaults `:latest`)

### Documentation

- **README** — env table and `environments/` layout

---

## 0.2.3 — 2026-11-29

Personal GitHub account conventions for this repo.

### Added

- **`.cursor/rules/personal-github.mdc`** — use `jayantrohila57` for remotes and `gh`

### Changed

- **AGENTS.md** — GitHub section for this repo
- **README** — live repo clone/push (HTTPS); layout notes

---

## 0.2.2 — 2026-11-29

### Documentation

- **README** — author contact; GitHub remote URL for `jayantrohila57/floci`.

---

## 0.2.1 — 2026-11-29

GitHub-ready metadata, CI, and contributor docs.

### Added

- **LICENSE** (MIT), **CONTRIBUTING.md**
- **`.github/`** — Compose `config` workflow; issue and PR templates
- **README** — GitHub publish steps, license and contributing links

### Changed

- **`.gitignore`** — `infra/data/*` with `.gitkeep` exception; editor/OS files

---

## 0.2.0 — 2026-11-29

Split Compose into include files; track `.env.example` instead of `.env`.

### Docker Compose

| Area | Change |
|------|--------|
| Layout | Root `compose.yaml` uses `include` for `networks/cloud.yaml`, `services/floci.yaml`, `services/aws-cli.yaml` |
| Behavior | Unchanged stack (Floci + optional `aws-cli` on `cloud`) |

### Repository

- **`.env.example`** — committed template for local `infra/compose/.env`
- **`.gitignore`** — ignore `.env` / `.env.*` (keep `!.env.example`); keep ignoring `infra/data/`
- **`infra/compose/.env`** — removed from git (copy from example after clone)

### Documentation

- **README** — layout, quick start (`cp .env.example .env`), env setup notes

---

## 0.1.2 — 2026-11-29

Harden the `floci` service container (resource limits, restart, least-privilege caps, read-only root).

### Docker Compose

| Area | Change |
|------|--------|
| Resources | `cpus`, `mem_limit`, `restart` from `.env` |
| Security | `no-new-privileges`, `cap_drop: ALL`, minimal `cap_add` |
| Filesystem | `read_only: true`; `tmpfs` for `/tmp` and `/var/tmp` |

### Environment (`.env`)

- `FLOCI_CPU_LIMIT` (default `2.0`)
- `FLOCI_MEMORY_LIMIT` (default `512m`)
- `FLOCI_RESTART_POLICY` (default `unless-stopped`)

### Documentation

- **README** — resource and security env vars; updated `floci` service description.

---

## 0.1.1 — 2026-11-29

Release metadata and version tracking.

### Repository

- **`VERSION`** — current repo version (matches latest git tag).
- **`CHANGELOG.md`** — readable release history.
- **`AGENTS.md`** — agent/maintainer release checklist (staged + unstaged review → changelog → readme → `VERSION` → commit → tag).
- **README** — [Releases](README.md#releases) links to `AGENTS.md`.

---

## 0.1.0 — 2026-11-29

First usable local dev stack: docs, scripts, persistent Floci data, and a shared Docker network.

### Documentation

- **README** — quick start, `scripts/run`, host vs Compose AWS CLI, SDK notes, smoke tests, ops.

### Scripts

- **`scripts/run`** — run helpers by name (`./scripts/run health`).
- **`scripts/health.sh`** — show Floci’s Docker healthcheck (same signal Compose uses for `service_healthy`).

### Repository

- **`.gitignore`** — ignore emulator state under `infra/data/`.
- **Placeholders** — `infra/data/.gitkeep`, `src/.gitkeep`.

### Docker Compose

| Area | Change |
|------|--------|
| Storage | `FLOCI_STORAGE_MODE=persistent`; mount `infra/data` → `/app/data` |
| Network | Bridge network `cloud` for `floci` and `aws-cli` |
| Startup order | `aws-cli` waits for healthy `floci` (`depends_on` + `condition: service_healthy`) |

### Environment (`.env`)

- `FLOCI_STORAGE_MODE=persistent`
- `FLOCI_STORAGE_PERSISTENT_PATH=/app/data`

---

## 0.0.1 — 2026-11-29

Minimal Compose scaffold to run Floci locally.

### Docker Compose

- **`floci`** — image `floci/floci:latest`, bound to `127.0.0.1` on `${FLOCI_PORT}`.
- **`aws-cli`** — optional; profile `tools`, talks to `http://floci:4566` on the Compose network.

### Environment (`.env`)

| Variable | Role |
|----------|------|
| `FLOCI_PORT` / `FLOCI_INNER_PORT` | Host and container port (default `4566`) |
| `AWS_*` | Dummy credentials; endpoint `http://floci:4566` for the tools profile |

### Repository

- `infra/data/.gitkeep`, `src/.gitkeep` so empty dirs exist in git.