# Commit Chain & Mandatory CI/CD Discipline

In `ebt-basic-goal`, code changes are never delivered as an unverified monolithic dump or noisy `wip`/`fixup` history. Delivery requires **both** a linear, bisectably verified **abstraction-level commit chain** (`state/commits.typ`) AND a real, live-verified **CI/CD pipeline** (`spec/50-delivery.typ`).

## 1. Abstraction-Level Commit Chain (`state/commits.typ`)

### Right-Sized Abstraction Boundaries

| Pattern | Granularity | Verdict | How `lib/checks.typ` Enforces It |
| :--- | :--- | :--- | :--- |
| **Monolithic Mega-Commit** | Collapses all layers (`L0` + `L1` + `L2`) or mixes `spec`/`ci`/code into one diff | **Forbidden** | Rejects `cross-layer` commits spanning all used layers unless `kind == "refactor"` with prior split commits; forbids mixing modules into `spec`/`ci`/`docs`/`release`. |
| **Noisy WIP / Micro-Commit** | `wip`, `fixup!`, `squash!`, `tmp`, or `> 3` tiny commits on one `#todo` | **Forbidden / Warned** | Rejects subjects `< 10` chars or matching `WIP-SUBJECT-RE` / banned noise words; warns when one `#todo` spans `> 3` commits without a `#delta`. |
| **Abstraction-Aligned Commit** | One cohesive concern at one layer (`L0`, `L1`, `L2`, ...) or meta-plane (`spec`, `ci`, `docs`, `release`) | **Required** | Validates `abstraction`, `modules` layer alignment, Conventional Commit `kind`/`scope`, and passing `#probe-run` bisectability. |

### Linear Bottom-Up Topological Ordering

1. **Linear chain**: Every `#commit` except the single root (`parent: none`) points to its immediate predecessor via `parent: "CMT-..."` with non-decreasing UTC timestamps (`ts`). Forks (`>= 2` children of one parent) and cycles are hard errors — rebase into a clean linear chain before closure.
2. **Module & TODO DAG alignment**: Commits MUST progress bottom-up along the Module DAG (`L0` foundation -> `L1` kernels -> `L2` boundary adapters -> ...) and TODO DAG. Committing module `M` before its dependency `D` (or TODO `T` before its dependency `T_dep`) fails the topological order check.
3. **Meta-abstraction planes**:
   - `"spec"`: edits to specification/contracts (zero production `modules`).
   - `"ci"`: CI/CD workflow and verification harness commits (zero production `modules`; MUST cite `#cicd` IDs and passing `#probe-run`s).
   - `"docs"` / `"release"`: documentation or release tagging/packaging (zero production `modules`).
   - `"cross-layer"`: justified escape hatch requiring `>= 2` module layers, substantive `rationale` (`>= 12` chars), and passing `#probe-run`s; never permitted to swallow the entire repository's layers in one `feat` commit.

### Per-Commit Bisectability & `ci-status` Semantics

- **Bisectability**: Every layer commit (`L0..Lk`), `"cross-layer"` commit, and `"ci"` commit MUST cite at least one passing `#probe-run` (`status: "pass"`) in `probes:` proving that commit builds and passes checks in isolation.
- **`ci-status` values**:
  - `"pass"`: CI/verification ran directly on this commit (requires non-empty `ci-ref`, e.g., CI run URL/ID or local verification log pointer). **Mandatory on the commit chain tip at `phase=post`.**
  - `"covered"`: an ancestor commit verified locally at commit time (`probes:`) and covered by a subsequent passing CI run on the branch/PR tip.
  - `"pending"` / `"fail"`: allowed only in-flight during `phase=sync`; **hard error at `phase=post`**.
- **Closure coverage**: At `phase=post`, every `verified` `#todo`, every mandatory/obligated `#req`, and every `#cicd` MUST be covered by at least one `#commit` in the chain.

### Git-vs-Spec Drift Check (Agent Responsibility)

Keep `state/commits.typ` synchronized with real `git` history using native git & security checks before committing or closing:

```bash
# Inspect linear graph, commit subjects, and touched files per layer
git log --graph --oneline --stat -n 10

# Verify zero leaked secrets before every git commit
gitleaks protect --staged
```

## 2. Mandatory CI/CD Pipeline (`spec/50-delivery.typ`)

Every `#goal` MUST be linked to at least one `#cicd` specification (`cicd.goals`) before closure (`phase=pre` fails closed without `#cicd`).

### Required CI Stages (`ci-steps`)
1. **Static lint & formatting**: language linters, workflow linter (`actionlint`), shell linter (`shellcheck`), secret scan (`gitleaks`).
2. **Tiered verification**: run the project's declared `fv` proof harnesses, `live` real-environment binary/service runs, and `regression`/`point` suites.
3. **Typst spec gate**: run `typst eval --in main.typ --input phase=post ...` (or `--input phase=sync` on intermediate branches) and verify commit-chain hygiene.

### Required CD Stages (`cd-mode` & `cd-steps`)
- **`cd-mode`**: explicitly declare one of `"artifact"` | `"package"` | `"release"` | `"deploy"`.
- **`cd-steps`**: deterministic artifact/package build, integrity checksums (`SHA256SUMS` / provenance), phase-matched `report.pdf` archive (`typst compile main.typ --input phase=post`), and publish/deploy step.
- **`rollback`**: substantive (`>= 12` chars, non-placeholder) rollback or re-promotion procedure.

### Anti-Write-Only-YAML Rule
Writing `.github/workflows/*.yml` without validating and executing it is **forbidden**:
- `#cicd.configs` must list relative workflow/pipeline file paths.
- `#cicd.probe` declares the real workflow lint + live run command (e.g., `actionlint .github/workflows/ci.yml && gh run watch --exit-status`).
- Any `#probe-run` targeting a `#cicd` ID **MUST** use `tier: "live"` and provide a non-empty `artifact` pointing to the real CI run URL, run ID, or captured log. At `phase=post`, every `#cicd` MUST have a matching passing `"live"` `#probe-run`.
