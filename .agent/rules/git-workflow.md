# Git Workflow & Commit Rules (Mandatory)

These Git standards apply to all future tasks, branches, commits, and pushes in this repository.

---

## 1. Branching Strategy (GitHub Flow)

- **`main` is always kept stable and runnable.** Never commit directly to `main` unless the user explicitly requests it.
- Always create a new short-lived branch from the appropriate base branch for each feature, fix, refactor, art asset batch, or chore.
- Merge completed branches into `main` via Pull Requests after verification.

---

## 2. Branch Naming Convention

- **Format:** `<type>/<short-kebab-case-description>`
- Strictly **lowercase** and **hyphen-separated**.
- **NO numeric prefixes** (e.g., do NOT use `01-`, `02-`, `feat/01-...`, or `setup/02-...`).
- **Allowed types:**
  - `feat` — new gameplay feature or system
  - `fix` — bug fix
  - `refactor` — code/scene restructuring without behavior change
  - `chore` — tooling, configuration, dependencies, or repository maintenance
  - `docs` — documentation updates (GDD, guides, specs)
  - `perf` — performance optimization
  - `test` — automated tests or test harnesses
  - `art` — pixel-art sprites, tilesets, animations, and visual assets

**Valid examples:**
- `feat/crafting-table-grid`
- `fix/tree-chopping-angle`
- `art/ancient-forest-tileset`
- `chore/git-workflow-rules`

---

## 3. Commit Message Convention (Conventional Commits)

- **Format:** `<type>(<scope>): <imperative English description>`
- **Rules:**
  - Use lowercase for `<type>`, `<scope>`, and the start of `<description>`.
  - Use **imperative mood** (`add`, `fix`, `update`, `remove`, `refactor` — NOT `added`, `fixed`, `updating`).
  - No trailing period (`.`).
  - Keep the header line **72 characters or fewer**.
- **Standard game scopes:**
  - `core`, `player`, `inventory`, `crafting`, `combat`, `enemy`, `boss`, `world`, `ui`, `assets`, `docs`, `git`

**Valid examples:**
- `feat(inventory): add 8-slot hotbar and tab-toggled panel`
- `fix(player): block chopping while inventory is open`
- `chore(git): add reusable git branching and conventional commit rules`

---

## 4. Safety & Execution Constraints

1. **Inspect before staging:** Always run `git status` and `git branch` before staging or committing. Warn and stop if unexpected or unrelated modified files exist in the working tree.
2. **Explicit staging only:** NEVER run `git add .` or `git add -A` blindly. Stage only the specific files belonging to the current task.
3. **Never stage Godot cache files:** Ensure `.godot/` and local cache artifacts are never staged (while keeping Godot 4 `.import` files tracked).
4. **No destructive history operations:** NEVER run `git push --force`, `git push --force-with-lease`, `git reset --hard`, or delete remote branches without explicit user confirmation.
5. **Fail transparently on push:** If `git push` fails due to authentication, network, or missing remote configuration, stop immediately and report the exact error output.
