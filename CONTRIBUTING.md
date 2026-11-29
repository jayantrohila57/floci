# Contributing

Thanks for improving this Floci dev stack.

## Before you open a PR

1. Clone the repo and copy env: `cp infra/compose/.env.example infra/compose/.env`
2. Validate Compose:  
   `docker compose -f infra/compose/compose.yaml --env-file infra/compose/.env config`
3. Keep changes focused; match existing style in `compose.yaml`, shell scripts, and docs.

## Pull requests

- Describe what changed and how you tested it (e.g. `docker compose up`, `aws` smoke tests).
- Update **README.md** if usage, layout, or env vars change.
- Add a short note under **Unreleased** in **CHANGELOG.md** (releases are cut separately).

## Releases and commits

Maintainers and agents follow **[AGENTS.md](AGENTS.md)** for version bumps, changelog sections, tags, and commits.

**Commit messages:** imperative subject, concrete body (especially for releases). See **[Commit messages](AGENTS.md#commit-messages)** in `AGENTS.md` — avoid vague lines like “update config”.

**Version bumps:** PATCH vs MINOR vs MAJOR must match the work shipped ([Semantic versioning](AGENTS.md#semantic-versioning)). Do not bump PATCH for new env vars or services; use MINOR. Use MAJOR when pull breaks an existing setup without migration.

## Security

Do not commit real AWS credentials. Local `infra/compose/.env` is gitignored; only **`.env.example`** belongs in git.