# Agent guide

Instructions for Cursor agents (and humans) working in this repo.

## When the user asks to commit

Follow **[Release workflow (checklist)](#release-workflow-checklist)** end to end:

1. Review **staged and unstaged** changes (`git status`, `git diff`, `git diff --cached`).
2. Update **`CHANGELOG.md`** (and **`README.md`** if usage or layout changed).
3. **Choose the semver bump** from the diff ([Semantic versioning](#semantic-versioning)) — do not default to PATCH.
4. Bump **`VERSION`** and the new **`CHANGELOG`** section to the same `X.Y.Z`.
5. Stage only intentional paths, commit with a clear message, then **`git tag -a vX.Y.Z`** when releasing.

If the user only wants a plain commit (no release), still run step 1, update **Unreleased** in the changelog when behavior changed, and **do not** bump `VERSION` or tag unless they ask for a release.

## Repo role

Wrapper around **[Floci](https://floci.io/floci/)**: Docker Compose (`infra/compose/`), persistent emulator data (`infra/data/`, gitignored), helper scripts (`scripts/`), and app code placeholder (`src/`).

## Version sources of truth

| File | Purpose |
|------|---------|
| [`VERSION`](VERSION) | Current release number (`X.Y.Z`) |
| [`CHANGELOG.md`](CHANGELOG.md) | Human-readable history ([Keep a Changelog](https://keepachangelog.com/)) |
| Git tag `vX.Y.Z` | Immutable pointer to the release **commit** (annotated) |

`VERSION` and the newest `CHANGELOG` section must match before tagging. `git describe --tags` should agree after the tag exists.

## Before any release work

1. **Inspect the full change set** (not only staged files):

   ```bash
   git status
   git diff              # unstaged
   git diff --cached     # staged
   git diff --cached --stat
   ```

2. **Decide scope** — everything that will ship in this release should be reflected in docs and version files. Unrelated local edits should be unstaged or split into another commit.

3. **Do not commit or tag** unless the user explicitly asks. Prepare files and suggest the commit message; the user (or an explicit request) cuts the commit and tag.

## Release workflow (checklist)

Use this when cutting a versioned release—not for every small commit unless the user wants a release.

### 1. Review changes

- [ ] `git status` — know untracked, staged, and unstaged paths
- [ ] `git diff` and `git diff --cached` — summarize **what** changed and **why**
- [ ] Exclude secrets — only `infra/compose/.env.example` is committed; local `.env` stays gitignored

### 2. Update `CHANGELOG.md`

- [ ] Add bullets under **Unreleased** while work is in progress, **or** open a new section when cutting the release
- [ ] On release: move **Unreleased** content into `## X.Y.Z — YYYY-MM-DD` (newest first, keep `---` between versions)
- [ ] Group by theme (Documentation, Scripts, Docker Compose, Repository, …)
- [ ] Leave **Unreleased** as `_Nothing yet._` or empty placeholder

### 3. Update `README.md` (when user-facing behavior changes)

Update **only if** the release changes how someone uses the repo:

- [ ] Layout tree (`VERSION`, `CHANGELOG.md`, `AGENTS.md`, new paths)
- [ ] Quick start, Compose services, env vars, scripts, networking
- [ ] **Releases** section — keep it short; point here for the full process

Skip README edits for internal-only or changelog-only releases.

### 4. Bump `VERSION`

- [ ] Classify the release using **[Semantic versioning](#semantic-versioning)** (write the bump and one-line reason in the commit body).
- [ ] Set `VERSION` to the same `X.Y.Z` as the new `CHANGELOG` section.

## Semantic versioning

`VERSION` and tags must follow [SemVer 2.0.0](https://semver.org/spec/v2.0.0.html). **Pick the bump from what shipped in this release**, not habit.

### Decision order

Answer these **in order**; use the **first** level that applies:

1. **MAJOR** `X+1.0.0` — Would an existing user with a working setup **break** after pull without deliberate changes?
2. **MINOR** `X.Y+1.0` — New **optional** capability, env vars, services, or layout they can ignore?
3. **PATCH** `X.Y.Z+1` — Fixes, docs, CI, polish, or internal-only changes with **no** new knobs?

If multiple apply, use the **highest** bump (e.g. breaking + feature → MAJOR).

### What counts as breaking (MAJOR)

Examples for **this** repo:

- Removing or renaming required env vars (e.g. dropping `FLOCI_PORT` from `.env.example`)
- Changing default bind address away from `127.0.0.1` without migration note
- Removing `aws-cli` profile, splitting compose paths users rely on, or renaming `infra/compose/` entrypoints
- **Stopping tracking `.env` / requiring new mandatory vars** with no defaults in Compose
- Requiring a new Docker socket mount where none was needed before

### What counts as MINOR

- New **optional** env vars with defaults (`FLOCI_IMAGE`, log limits, new profile)
- New compose services, networks, or `environments/*` presets
- New `scripts/*` helpers; new GitHub workflow that does not change runtime
- New documented capabilities (health checks, hardening flags) users can adopt optionally

### What counts as PATCH

- README / AGENTS / CONTRIBUTING / CHANGELOG-only
- Bug fixes (wrong volume path, CI `config` fix, missing keys in `.env.example`)
- Typos, formatting, commit-message or agent-docs policy
- **Author/contact** or GitHub URL text (no compose behavior change)

### Repo release map (reference)

| Version | Bump | Why |
|---------|------|-----|
| 0.2.0 | MINOR | Compose split, `.env` → `.env.example` (workflow change; pre-1.0) |
| 0.2.1 | PATCH | LICENSE, CI templates — repo hygiene |
| 0.2.2 | PATCH | README author/URL only |
| 0.2.3 | PATCH | Cursor rule + GitHub conventions (docs) |
| 0.3.0 | MINOR | New env knobs, image vars, OS preset files, logging |

Pre-1.0 (`0.Y.Z`): MINOR can include user-visible workflow changes; still reserve MAJOR for true breakages.

### Before you bump

```text
Current VERSION: (cat VERSION)
Shipped in this commit: (from git diff --cached)
Chosen bump: PATCH | MINOR | MAJOR because: <one sentence>
New VERSION: X.Y.Z
```

Include **`SemVer: PATCH because …`** (or MINOR/MAJOR) as the **first line of the commit body** on release commits.

### 5. Commit (user or explicit request)

- [ ] Stage intentional files only (`git add` paths, not blind `git add .` if junk is present)
- [ ] One commit per release is typical: version + changelog + readme
- [ ] Write the message using **[Commit messages](#commit-messages)** below — not a vague one-liner

### 6. Tag after the release commit

```bash
git tag -a vX.Y.Z -m "X.Y.Z"
# git push origin main --tags   # when using a remote
```

- [ ] Verify: `cat VERSION` and `git describe --tags` → `vX.Y.Z`

## Commit messages

Every commit needs a **specific** subject and, for releases or non-trivial changes, a **body** that explains what changed and why. Details belong in the message, not only in `CHANGELOG.md`.

### Rules

- **Imperative mood** in the subject: “Add …”, “Fix …”, “Harden …” (not “Added” or “Adds”).
- **Subject ≤ 72 characters**; no period at the end.
- **Say what and why**, not “update files” or “misc changes”.
- **Release commits** must use subject `Release vX.Y.Z` and a body with 2–5 bullets tied to the actual diff.
- **Non-release commits** use a normal subject; body optional for tiny fixes, required when touching compose, env, or CI.

### Release commit template

```text
Release vX.Y.Z

SemVer: PATCH|MINOR|MAJOR because <one sentence tied to the diff>.

- <concrete change 1, e.g. what service/file and effect>
- <concrete change 2>
- <docs: README/CHANGELOG if applicable>
```

### Good vs weak (this repo)

| Weak | Better |
|------|--------|
| `Release v0.3.0` + one generic line | `Release v0.3.0` + bullets: configurable `FLOCI_IMAGE`/`AWS_CLI_IMAGE`, json-file log caps, `environments/{ubuntu,macos}.env` |
| `Document author and GitHub remote in README` | Same subject, body: README author line, `jayantrohila57/floci` clone URL, HTTPS push note |
| `Add initial project structure…` (everything in one sentence) | Split themes in the body: compose split, `.env.example`, health script, `.gitignore` for `infra/data` |

### Examples

**Release (compose feature):**

```text
Release v0.3.0

- Parameterize Floci and aws-cli images via FLOCI_IMAGE and AWS_CLI_IMAGE
- Add Docker log rotation and QUARKUS_LOG_LEVEL for the floci service
- Ship ubuntu.env and macos.env presets; extend README env table
```

**Non-release (docs only):**

```text
docs(agents): define commit message format and examples

Clarify release body bullets so commits stand alone without reading CHANGELOG first.
```

### Before committing

Read `git diff --cached` and ensure **each bullet in the message maps to something in the diff**. If it does not, rewrite the message.

## Day-to-day changes (no release)

1. Make code/config changes.
2. If behavior changes, add a short note under **Unreleased** in `CHANGELOG.md`.
3. Update `README.md` when usage or layout changes.
4. **Do not** bump `VERSION` or tag until the user runs the release workflow above.

## Scripts and Compose conventions

- Compose from repo root: `docker compose -f infra/compose/compose.yaml --env-file infra/compose/.env …`
- Helpers: `./scripts/run <name>` (see `scripts/*.sh`)
- Prefer minimal diffs; match existing style in `compose.yaml` and shell scripts.

## Git safety

- Never change `git config`, force-push `main`, or skip hooks unless the user explicitly requests it.
- Do not commit `.env` secrets or `infra/data/**` emulator state.

## GitHub (this repo)

- Use **jayantrohila57** for `origin`, `gh`, and any URLs documented here.
- Prefer `https://github.com/jayantrohila57/<repo>.git` for push (matches `gh` for that account).
- Do not record other GitHub accounts in this repo’s docs, config, or commits.