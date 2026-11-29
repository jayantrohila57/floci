# Agent guide

Instructions for Cursor agents (and humans) working in this repo.

## When the user asks to commit

Follow **[Release workflow (checklist)](#release-workflow-checklist)** end to end:

1. Review **staged and unstaged** changes (`git status`, `git diff`, `git diff --cached`).
2. Update **`CHANGELOG.md`** (and **`README.md`** if usage or layout changed).
3. Bump **`VERSION`** when cutting a release; align with the new changelog section.
4. Stage only intentional paths, commit with a clear message, then **`git tag -a vX.Y.Z`** when releasing.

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

Follow [Semantic Versioning](https://semver.org/):

| Bump | When |
|------|------|
| **PATCH** `X.Y.Z+1` | Fixes, docs, scripts, compose tweaks without new capabilities |
| **MINOR** `X.Y+1.0` | New scripts, compose services, env knobs, or clear new features |
| **MAJOR** `X+1.0.0` | Breaking changes (port binding, paths, removed services, required env renames) |

- [ ] Set `VERSION` to the same `X.Y.Z` as the new `CHANGELOG` section

### 5. Commit (user or explicit request)

- [ ] Stage intentional files only (`git add` paths, not blind `git add .` if junk is present)
- [ ] One commit per release is typical: version + changelog + readme
- [ ] Suggested message format:

  ```text
  Release vX.Y.Z

  <one line summary; details in CHANGELOG.md>
  ```

### 6. Tag after the release commit

```bash
git tag -a vX.Y.Z -m "X.Y.Z"
# git push origin main --tags   # when using a remote
```

- [ ] Verify: `cat VERSION` and `git describe --tags` → `vX.Y.Z`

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