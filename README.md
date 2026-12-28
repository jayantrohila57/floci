# floci

Docker Compose stack for local **[Floci](https://floci.io/floci/)** — AWS API emulation on `127.0.0.1:4566`, persistent state under `infra/data`, optional `aws-cli` on the `cloud` network.

All emulated services use one endpoint. Dummy credentials are enough — no AWS account required.

**Docs:** [Quick start](https://floci.io/floci/getting-started/quick-start/) · [Docker Compose](https://floci.io/floci/configuration/docker-compose/) · [AWS CLI & SDK](https://floci.io/floci/getting-started/aws-setup/) · [Installation](https://floci.io/floci/getting-started/installation/) · [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md)

**License:** [MIT](LICENSE) · **Author:** [Jayant Rohila](https://github.com/jayantrohila57) (`jrohila55@gmail.com`)

## Prerequisites

- Docker 23.0+ (image layers use zstd)
- Docker Compose v2

## Layout

```
floci/
├── .cursor/rules/   # agent notes (GitHub: jayantrohila57)
├── .github/         # CI (Compose config check), issue/PR templates
├── AGENTS.md        # release workflow for agents & maintainers
├── CONTRIBUTING.md
├── LICENSE
├── VERSION          # current repo version (see Releases)
├── CHANGELOG.md
├── infra/
│   ├── compose/     # compose.yaml, .env.example, environments/, networks/, services/
│   ├── data/        # persistent emulator state (gitignored)
│   └── backups/     # tar backups from scripts/backup.sh (gitignored)
├── scripts/         # deploy/stop/backup/restore + `run`; `lib/` shared helpers
└── src/             # your application code
```

This repo wires Floci with:

- **Localhost-only** port binding (`127.0.0.1:${FLOCI_PORT}`)
- **Persistent storage** via `FLOCI_STORAGE_MODE=persistent` and a bind mount to `infra/data`
- **`cloud` network** (bridge) — `floci` and `aws-cli` share it; attach other Compose services here to reach `http://floci:4566`
- **`aws-cli` service** (Compose profile `tools`) on `cloud`, with `depends_on` **healthy** so CLI runs only after Floci passes its image healthcheck
- **Hardened `floci` container** — CPU/RAM limits, `unless-stopped` restart, dropped capabilities, read-only root with `tmpfs` for temp dirs (see `.env`)

## Quick start

From the repository root:

```bash
cp infra/compose/.env.example infra/compose/.env
# Ubuntu (validated): cp infra/compose/environments/ubuntu.env infra/compose/.env
# macOS template:      cp infra/compose/environments/macos.env infra/compose/.env
docker compose -f infra/compose/compose.yaml --env-file infra/compose/.env up -d
# or: ./scripts/run deploy
```

Check status and health:

```bash
docker compose -f infra/compose/compose.yaml --env-file infra/compose/.env ps
# or
./scripts/run health
```

`aws-cli` (profile `tools`) starts only after `floci` reports healthy (`service_healthy`).

## Script runner

Helper scripts live in `scripts/`. Use `scripts/run` from the repo root so you do not need to remember paths:

```bash
chmod +x scripts/run
chmod +x scripts/*.sh   # once after clone if execute bits are missing
./scripts/run health
```

`run` lists available scripts when called with no arguments or an unknown name. You can also invoke a script directly:

```bash
./scripts/health.sh
```

If you skip `chmod`, call through the shell instead (runner still works):

```bash
bash scripts/run health
bash scripts/health.sh
```

| Script | What it does |
|--------|----------------|
| `deploy` | Validates Compose (`config`), runs `up -d --wait`, prints `ps`. Uses an operation lock under `infra/backups/.operation-lock`. |
| `stop` | Gracefully stops all compose services (`stop -t 30`) with the same lock. |
| `status` | `docker compose ps -a` for the stack. |
| `health` | Floci container status, health, and restart count (`docker inspect`). |
| `backup` | Stops `floci`, archives `infra/data` to `infra/backups/<timestamp>/` with `checksum.sha256`, restarts `floci`. Locked; uses `scripts/lib/backup.sh`. |
| `restore` | Verify `checksum.sha256`, stage tarball, confirm interactively, pre-restore safety backup, swap `infra/data`, recreate `floci`. On failure, automatic rollback to pre-restore snapshot with explicit errors if rollback fails. Requires `sudo` for data moves. |

Add new scripts as `scripts/<name>.sh` with a `#!/usr/bin/env bash` shebang; they are picked up by `./scripts/run <name>` automatically.

## AWS CLI on the host

Export these (or add them to your shell profile). Values match `infra/compose/.env`:

```bash
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_DEFAULT_REGION=ap-south-1
export AWS_ENDPOINT_URL=http://127.0.0.1:4566
```

Optional dedicated profile:

```ini
# ~/.aws/credentials
[floci]
aws_access_key_id = test
aws_secret_access_key = test
```

```ini
# ~/.aws/config
[profile floci]
region = ap-south-1
output = json
```

```bash
aws s3 ls --profile floci --endpoint-url http://127.0.0.1:4566
```

## AWS CLI inside Compose

Credentials and endpoint are set in `.env` for the `aws-cli` service (`AWS_ENDPOINT_URL=http://floci:4566`). The service is on the `cloud` network and waits for a healthy `floci` before the container runs:

```bash
docker compose -f infra/compose/compose.yaml --env-file infra/compose/.env \
  --profile tools run --rm aws-cli s3 ls
```

## SDKs (boto3, AWS SDKs, Terraform, etc.)

Point clients at the same endpoint and region as the CLI:

| Setting | Value (defaults in this repo) |
|--------|--------------------------------|
| Endpoint | `http://127.0.0.1:4566` |
| Region | `ap-south-1` |
| Access key / secret | any non-empty strings (e.g. `test` / `test`) |

For **containers on the `cloud` network**, use `http://floci:4566` instead of localhost:

```yaml
services:
  myapp:
    networks:
      - cloud
    environment:
      AWS_ENDPOINT_URL: http://floci:4566

networks:
  cloud:
    external: true
    name: floci_cloud   # default project prefix + network name; confirm with `docker network ls`
```

If queue URLs or callbacks must use the service name, set `FLOCI_HOSTNAME=floci` on the Floci service (see [multi-container networking](https://floci.io/floci/configuration/docker-compose/#multi-container-networking)).

## Smoke tests

After Floci is up:

```bash
aws s3 mb s3://my-bucket --endpoint-url $AWS_ENDPOINT_URL
echo "hello floci" | aws s3 cp - s3://my-bucket/hello.txt --endpoint-url $AWS_ENDPOINT_URL
aws s3 ls s3://my-bucket --endpoint-url $AWS_ENDPOINT_URL

aws sqs create-queue --queue-name orders --endpoint-url $AWS_ENDPOINT_URL
aws sqs send-message \
  --queue-url "$AWS_ENDPOINT_URL/000000000000/orders" \
  --message-body '{"event":"order.placed"}' \
  --endpoint-url $AWS_ENDPOINT_URL

aws dynamodb create-table \
  --table-name Users \
  --attribute-definitions AttributeName=id,AttributeType=S \
  --key-schema AttributeName=id,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --endpoint-url $AWS_ENDPOINT_URL
```

## Compose services

| Service | Role |
|---------|------|
| `floci` | Image from `FLOCI_IMAGE`; network `cloud`; localhost port; persistent `../data` mount; CPU/RAM/restart from env; read-only root + `tmpfs` (`/tmp`, `/var/tmp`); capabilities dropped except minimal set. Image healthcheck drives `service_healthy`. |
| `aws-cli` | Profile `tools`; image from `AWS_CLI_IMAGE` on `cloud`; `depends_on` floci with `condition: service_healthy`. |
| `cloud` | Bridge network shared by stack services. |

## Environment variables

Copy [`infra/compose/.env.example`](infra/compose/.env.example) to `infra/compose/.env` (gitignored). Variables:

| Variable | Default (this repo) | Purpose |
|----------|---------------------|---------|
| `FLOCI_PORT` | `4566` | Host port |
| `FLOCI_INNER_PORT` | `4566` | Container port |
| `FLOCI_STORAGE_MODE` | `persistent` | Keep state on disk between restarts |
| `FLOCI_STORAGE_PERSISTENT_PATH` | `/app/data` | Path inside the container (mounted from `infra/data`) |
| `FLOCI_CPU_LIMIT` | `2.0` | CPU quota for the `floci` service |
| `FLOCI_MEMORY_LIMIT` | `512m` | Memory cap for the `floci` service |
| `FLOCI_RESTART_POLICY` | `unless-stopped` | Docker restart policy for `floci` |
| `FLOCI_LOG_MAX_SIZE` / `FLOCI_LOG_MAX_FILES` | `10m` / `3` | Docker log rotation for `floci` |
| `FLOCI_LOG_LEVEL` | `INFO` | Quarkus log level (`QUARKUS_LOG_LEVEL` in container) |
| `FLOCI_IMAGE` | `floci/floci@sha256:…` in templates | Immutable digest in `.env.example` and `environments/*`; override in local `.env` if needed |
| `AWS_CLI_IMAGE` | `amazon/aws-cli@sha256:…` in templates | Same pinning policy as `FLOCI_IMAGE` |
| `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` | `test` | For the `aws-cli` service |
| `AWS_DEFAULT_REGION` | `ap-south-1` | Region for CLI in Compose |
| `AWS_ENDPOINT_URL` | `http://floci:4566` | Endpoint for `aws-cli` on the Docker network |
| `AWS_PAGER` | `""` | Disable pager in non-interactive runs |

## Operations

Prefer **`./scripts/run`** for lifecycle and DR (shared lock prevents overlapping backup/restore/deploy):

```bash
./scripts/run deploy    # up --wait
./scripts/run status
./scripts/run health
./scripts/run backup
./scripts/run restore infra/backups/<timestamp-dir>
./scripts/run stop      # compose stop (containers kept)
```

Lower-level Compose:

```bash
# Logs
docker compose -f infra/compose/compose.yaml --env-file infra/compose/.env logs -f floci

# Remove containers (`cloud` network recreated on next up)
docker compose -f infra/compose/compose.yaml --env-file infra/compose/.env down

# Reset emulator state without restore (destructive; leaves infra/data/.gitkeep)
rm -rf infra/data/*
```

## Image pinning

Committed templates (`.env.example`, `environments/ubuntu.env`, `environments/macos.env`) pin **immutable digests** for `FLOCI_IMAGE` and `AWS_CLI_IMAGE`. Local `infra/compose/.env` is gitignored — copy a template and keep digests unless you intentionally move to a newer image.

Update digests when upgrading images: pull or inspect the target image, then set `repo@sha256:…` in `.env` and re-run `./scripts/run deploy`.

## Validation status

| Area | Status | Notes |
|------|--------|--------|
| Fresh install | **Passed (Ubuntu)** | Clone → env copy → `./scripts/run deploy` → smoke AWS calls |
| Persistence | **Passed (Ubuntu)** | Stop/start and container recreate; emulator state remains under `infra/data` |
| Backup | **Passed (Ubuntu)** | `./scripts/run backup` produces `data.tar.gz` + `checksum.sha256` |
| Restore | **Passed (Ubuntu)** | Restore from backup; post-restore smoke tests succeed |
| Resource identity after recovery | **Passed (Ubuntu)** | S3 buckets, queues, and other emulated resources match pre-backup identifiers after restore |
| macOS runtime | **Pending** | `macos.env` uses the same digests; full deploy/backup/restore not yet re-validated on macOS |

## Backup and disaster recovery

**Scope:** On-machine recovery of `infra/data` only (see [limitations](#limitations)).

| Mechanism | Behavior |
|-----------|----------|
| **Checksum** | `sha256sum` / `shasum -a 256` on every backup archive before restore |
| **Safety backup** | `restore` calls `create_backup` before replacing data |
| **Rollback** | If restore fails while `recovery_required` is set, `restore.sh` stops `floci`, swaps back the pre-restore `rollback/data` tree, recreates the container, and prints *Manual recovery required* if rollback itself fails (including `rollback` path) |
| **Identity** | Restoration replaces the persistence tree in place; emulated AWS resource IDs/URLs tied to that state are preserved when recovery succeeds |
| **Operation lock** | `deploy`, `stop`, `backup`, and `restore` use `infra/backups/.operation-lock` (PID file) so only one mutating script runs at a time |
| **Stale lock** | If lock exists but the PID is dead, scripts report *Possible stale lock* — inspect and remove `infra/backups/.operation-lock` manually before retrying |

## Limitations

- **Local-only backups** — archives live under `infra/backups/` on the host; no remote or off-site replication in this repo.
- **RPO / RTO** — recovery point and time objectives are **not measured**; depend on when you last ran `./scripts/run backup` and how long restore + `up --wait` take on your machine.
- **macOS** — digest-pinned `macos.env` is provided; **runtime validation on macOS is pending** (Ubuntu is the reference platform today).
- **Restore privileges** — `restore` uses `sudo` to move `infra/data`; not suitable for unattended runs without prior `sudo` authorization.
- **Interactive restore** — confirmation prompt (`[y/N]`); cancel is safe and leaves state unchanged.

## Notes

- `infra/compose/.env` is gitignored — use `.env.example` as the template.
- `infra/data/**` and `infra/backups/**` are gitignored; backups are created by `./scripts/run backup`.
- Floci is bound to loopback only — not exposed on all interfaces.
- For ElastiCache, RDS, Lambda against real sidecar containers, or ECR push/pull workflows, see the [upstream Docker Compose guide](https://floci.io/floci/configuration/docker-compose/) (extra ports, Docker socket, networks).

## GitHub

**Live repo:** https://github.com/jayantrohila57/floci

Clone, then push (HTTPS — matches `gh` for **jayantrohila57**):

```bash
git clone https://github.com/jayantrohila57/floci.git
cd floci
cp infra/compose/.env.example infra/compose/.env
```

```bash
git push origin main --tags
```

Suggested repo **topics:** `floci`, `localstack-alternative`, `aws`, `docker-compose`, `local-development`.

CI runs [`docker compose … config`](.github/workflows/compose.yml) on push/PR to `main`.

## Releases

**Current version:** [`VERSION`](VERSION) · **History:** [`CHANGELOG.md`](CHANGELOG.md) · **Full process:** [`AGENTS.md`](AGENTS.md#release-workflow-checklist)

| What | Where |
|------|--------|
| Version number | [`VERSION`](VERSION) |
| What changed | [`CHANGELOG.md`](CHANGELOG.md) |
| Release marker | Annotated git tag `vX.Y.Z` on the release commit |
| Step-by-step (review staged/unstaged → changelog → readme → version → commit → tag) | [`AGENTS.md`](AGENTS.md) |

Quick check after a release:

```bash
cat VERSION
git describe --tags --always
```

## About Floci

[Floci](https://floci.io/floci/) emulates a broad set of AWS services (S3, SQS, DynamoDB, Lambda, IAM, API Gateway, and many more) behind one HTTP endpoint. It is aimed at local development and CI without cloud cost or vendor lock-in.

## Project completion

**MVP: 100% (5/5)** · **Overall: 83% (5/6)** — milestone-based estimate, 2026-12-28.

The validation matrix documents five passed Ubuntu checkpoints: fresh installation, persistence, backup, restore, and resource identity after recovery. macOS runtime validation remains pending. See [validation status](#validation-status); off-site replication and measured RPO/RTO remain explicitly outside this baseline.

Milestones are equally weighted; this is an evidence-based scope snapshot, not a time estimate or certification of untested functionality.
