#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILL_DIR="$ROOT_DIR/skills/ebt-basic-goal"
TEMPLATE_DIR="$SKILL_DIR/assets/template"
EXAMPLE_DIR="$SKILL_DIR/assets/example"

PASS_COUNT=0
FAIL_COUNT=0
WORK_BASE=""

cleanup() {
  if [[ -n "$WORK_BASE" && -d "$WORK_BASE" ]]; then
    rm -rf "$WORK_BASE"
  fi
}
trap cleanup EXIT

pass_msg() {
  PASS_COUNT=$((PASS_COUNT + 1))
  printf '  [PASS] %s\n' "$1"
}

fail_msg() {
  FAIL_COUNT=$((FAIL_COUNT + 1))
  printf '  [FAIL] %s\n' "$1" >&2
}

check_git_hygiene() {
  local range="${1:-HEAD}"
  local merges=""
  local count=0
  local bad=0
  local subj=""

  printf '==> Checking git commit-chain hygiene (range: %s)\n' "$range"
  merges="$(git -C "$ROOT_DIR" rev-list --merges "$range" || true)"
  if [[ -n "$merges" ]]; then
    fail_msg "merge commits found in linear commit-chain range $range"
    printf '%s\n' "$merges" >&2
    return 1
  fi
  pass_msg "zero merge commits in range $range (linear history)"

  while IFS= read -r subj; do
    [[ -z "$subj" ]] && continue
    count=$((count + 1))
    if [[ ! "$subj" =~ ^(feat|fix|refactor|perf|test|ci|build|docs|chore)(\([a-z0-9._/-]+\))?!?:[[:space:]].{10,}$ ]]; then
      printf '    invalid Conventional Commit subject: %s\n' "$subj" >&2
      bad=$((bad + 1))
    fi
    if [[ "$subj" =~ ^[[:space:]]*(wip|WIP|fixup!|squash!|tmp|TMP|temp|TEMP)([[:space:]:]|$) ]]; then
      printf '    forbidden WIP/fixup/temp subject: %s\n' "$subj" >&2
      bad=$((bad + 1))
    fi
  done < <(git -C "$ROOT_DIR" log --format='%s' "$range")

  if [[ "$count" -eq 0 ]]; then
    fail_msg "no commits found in range $range"
    return 1
  fi
  if [[ "$bad" -gt 0 ]]; then
    fail_msg "$bad commit(s) failed commit-chain subject hygiene"
    return 1
  fi
  pass_msg "all $count commit subject(s) follow Conventional Commits (>=10 chars, non-WIP)"
}

if [[ "${1:-}" == "--check-git" ]]; then
  check_git_hygiene "${2:-HEAD}"
  exit 0
fi

TMP_ROOT="${TMPDIR:-$ROOT_DIR/.cache}"
mkdir -p "$TMP_ROOT"
WORK_BASE="$(mktemp -d "$TMP_ROOT/ebt-verify.XXXXXX")"

run_gate() {
  local dir="$1"
  local phase="$2"
  local strict="$3"
  local expr='let r = query(<check-report>).first().value; if not r.ok { panic((r.errors + r.warnings).join("\n")) }; r'
  (
    cd "$dir"
    typst eval --in main.typ --input "phase=$phase" --input "strict=$strict" "$expr" --pretty
  )
}

assemble_example() {
  local dest="$1"
  rm -rf "$dest"
  mkdir -p "$dest"
  cp -R "$TEMPLATE_DIR/." "$dest/"
  cp -R "$EXAMPLE_DIR/spec/." "$dest/spec/"
  cp -R "$EXAMPLE_DIR/state/." "$dest/state/"
}

expect_gate_fail_with() {
  local name="$1"
  local dir="$2"
  local phase="$3"
  local strict="$4"
  local expected="$5"
  local out=""
  if out="$(run_gate "$dir" "$phase" "$strict" 2>&1)"; then
    fail_msg "$name: gate unexpectedly passed"
    return 1
  fi
  if [[ "$out" == *"$expected"* ]]; then
    pass_msg "$name"
  else
    fail_msg "$name: missing expected diagnostic '$expected'"
    printf '%s\n' "$out" >&2
    return 1
  fi
}

# --- Test 1: Blank template must fail closed ---
printf '==> Test 1: Template fail-closed check\n'
expect_gate_fail_with \
  "template fails closed on missing #goal/#module/#req/#cicd" \
  "$TEMPLATE_DIR" "pre" "false" "must define at least one #cicd"

# --- Test 2: Worked example (pre, sync strict, JSON extraction, post fail-closed, PDF render) ---
printf '==> Test 2: Worked example pre + sync(strict) + JSON + PDF\n'
EX_DIR="$WORK_BASE/example"
assemble_example "$EX_DIR"

if run_gate "$EX_DIR" "pre" "false" >/dev/null; then
  pass_msg "example phase=pre passes"
else
  fail_msg "example phase=pre failed"
fi

if run_gate "$EX_DIR" "sync" "true" >"$WORK_BASE/example-check.json"; then
  pass_msg "example phase=sync strict=true passes"
else
  fail_msg "example phase=sync strict=true failed"
fi

(
  cd "$EX_DIR"
  typst eval --in main.typ 'query(<vcrm>).first().value' --pretty >"$WORK_BASE/vcrm.json"
  typst eval --in main.typ 'query(<rvtm>).first().value' --pretty >"$WORK_BASE/rvtm.json"
  typst eval --in main.typ 'query(<metrics>).first().value' --pretty >"$WORK_BASE/metrics.json"
  typst eval --in main.typ 'query(<delivery>).first().value' --pretty >"$WORK_BASE/delivery.json"
  typst compile main.typ --input phase=sync --input strict=true "$WORK_BASE/example-sync.pdf"
)
if [[ -s "$WORK_BASE/vcrm.json" && -s "$WORK_BASE/rvtm.json" && -s "$WORK_BASE/metrics.json" && -s "$WORK_BASE/delivery.json" && -s "$WORK_BASE/example-sync.pdf" ]]; then
  pass_msg "derived JSON matrices (<vcrm>,<rvtm>,<metrics>,<delivery>) and sync PDF rendered"
else
  fail_msg "missing derived JSON or empty sync PDF"
fi

expect_gate_fail_with \
  "example phase=post fails closed before completion" \
  "$EX_DIR" "post" "false" "post violation"

# --- Test 3: Completed project passes phase=post strict=true + PDF render ---
printf '==> Test 3: Completed project phase=post strict=true + PDF\n'
POST_DIR="$WORK_BASE/post-complete"
assemble_example "$POST_DIR"

cat >"$POST_DIR/state/todo.typ" <<'EOF'
#import "../lib/schema.typ": todo

= Execution Task DAG

#todo(
  id: "TODO-001",
  title: "Implement zero-alloc splitmix64 PRNG kernel",
  reqs: ("REQ-RNG-001",),
  modules: ("mod.rng",),
  deps: (),
  status: "verified",
)

#todo(
  id: "TODO-002",
  title: "Implement KLL compaction sketch & continuous CDF query",
  reqs: ("REQ-ALGO-001",),
  modules: ("mod.sketch",),
  deps: ("TODO-001",),
  status: "verified",
)

#todo(
  id: "TODO-003",
  title: "Implement parallel tree-reduction shard aggregator",
  reqs: ("REQ-ALGO-002",),
  modules: ("mod.aggregator",),
  deps: ("TODO-002",),
  status: "verified",
)

#todo(
  id: "TODO-004",
  title: "Implement streaming canonical varint wire codec",
  reqs: ("REQ-IO-001",),
  modules: ("mod.codec",),
  deps: ("TODO-002",),
  status: "verified",
)
EOF

cat >>"$POST_DIR/state/probes.typ" <<'EOF'

#probe-run(
  id: "PRB-002",
  ts: "20261222T080000Z",
  seq: 0,
  targets: ("TODO-002", "REQ-ALGO-001"),
  tier: "live",
  cmd: "cargo bench --bench sketch_update",
  probe-rev: 1,
  status: "pass",
  artifact: "ci:example-run/prb-002-bench.log",
)

#probe-run(
  id: "PRB-003",
  ts: "20261222T080500Z",
  seq: 0,
  targets: ("TODO-003", "REQ-ALGO-002"),
  tier: "fv",
  cmd: "cargo kani --harness aggregator::merge_invariants_and_rank_bound",
  probe-rev: 1,
  status: "pass",
  artifact: "ci:example-run/prb-003-kani.log",
)

#probe-run(
  id: "PRB-004",
  ts: "20261222T081000Z",
  seq: 0,
  targets: ("TODO-004", "REQ-IO-001"),
  tier: "fv",
  cmd: "cargo kani --harness codec::varint_crc32c_bijection",
  probe-rev: 1,
  status: "pass",
  artifact: "ci:example-run/prb-004-kani.log",
)

#probe-run(
  id: "PRB-005",
  ts: "20261222T081500Z",
  seq: 0,
  targets: ("TODO-004", "REQ-IO-001"),
  tier: "live",
  cmd: "./target/release/kll-codec verify-wire --file fixtures/shard-64k.bin",
  probe-rev: 1,
  status: "pass",
  artifact: "ci:example-run/prb-005-live-wire.log",
)

#probe-run(
  id: "PRB-006",
  ts: "20261222T082000Z",
  seq: 0,
  targets: ("CICD-001",),
  tier: "live",
  cmd: "actionlint .github/workflows/ci.yml && gh run watch --exit-status",
  probe-rev: 1,
  status: "pass",
  artifact: "https://github.com/example/kll/actions/runs/1001",
)
EOF

cat >"$POST_DIR/state/commits.typ" <<'EOF'
#import "../lib/schema.typ": commit

= Commit Chain (Abstraction-Level Progression)

#commit(
  id: "CMT-001",
  sha: "a1b2c3d",
  parent: none,
  ts: "20261222T073010Z",
  kind: "feat",
  scope: "core/rng",
  subject: "implement zero-alloc splitmix64 PRNG kernel with Kani proof",
  abstraction: "L0",
  modules: ("mod.rng",),
  todos: ("TODO-001",),
  reqs: ("REQ-RNG-001",),
  probes: ("PRB-001",),
  ci-status: "covered",
)

#commit(
  id: "CMT-002",
  sha: "b2c3d4e",
  parent: "CMT-001",
  ts: "20261222T080100Z",
  kind: "feat",
  scope: "algo/sketch",
  subject: "implement windowed KLL quantile sketch and live latency probe",
  abstraction: "L1",
  modules: ("mod.sketch",),
  todos: ("TODO-002",),
  reqs: ("REQ-ALGO-001",),
  probes: ("PRB-002",),
  ci-status: "covered",
)

#commit(
  id: "CMT-003",
  sha: "c3d4e5f",
  parent: "CMT-002",
  ts: "20261222T081600Z",
  kind: "feat",
  scope: "io/boundary",
  subject: "implement shard tree aggregator and binary varint wire codec",
  abstraction: "L2",
  modules: ("mod.aggregator", "mod.codec"),
  todos: ("TODO-003", "TODO-004"),
  reqs: ("REQ-ALGO-002", "REQ-IO-001"),
  probes: ("PRB-003", "PRB-004", "PRB-005"),
  ci-status: "covered",
)

#commit(
  id: "CMT-004",
  sha: "d4e5f6a",
  parent: "CMT-003",
  ts: "20261222T082100Z",
  kind: "ci",
  scope: "pipeline",
  subject: "add GitHub Actions verification and release workflow",
  abstraction: "ci",
  cicds: ("CICD-001",),
  probes: ("PRB-006",),
  ci-status: "pass",
  ci-ref: "https://github.com/example/kll/actions/runs/1001",
)
EOF

if run_gate "$POST_DIR" "post" "true" >"$WORK_BASE/post-check.json"; then
  pass_msg "completed project phase=post strict=true passes"
else
  fail_msg "completed project phase=post strict=true failed"
fi

(
  cd "$POST_DIR"
  typst compile main.typ --input phase=post --input strict=true "$WORK_BASE/post-report.pdf"
)
if [[ -s "$WORK_BASE/post-report.pdf" ]]; then
  pass_msg "completed project phase=post report.pdf compiled non-empty"
else
  fail_msg "completed project phase=post report.pdf missing or empty"
fi

if [[ -n "${OUT_DIR:-}" ]]; then
  mkdir -p "$OUT_DIR"
  cp "$WORK_BASE/post-report.pdf" "$OUT_DIR/report.pdf"
  cp "$WORK_BASE/post-check.json" "$OUT_DIR/check-report.json"
  cp "$WORK_BASE/delivery.json" "$OUT_DIR/delivery.json"
fi

# --- Test 4: Negative invariant suite ---
printf '==> Test 4: Negative invariant suite\n'

prep_neg() {
  local name="$1"
  local d="$WORK_BASE/neg-$name"
  rm -rf "$d"
  cp -R "$POST_DIR" "$d"
  printf '%s' "$d"
}

# 4.1 Missing #cicd
N1="$(prep_neg "no-cicd")"
cat >"$N1/spec/50-delivery.typ" <<'EOF'
#import "../lib/schema.typ": cicd
= CI/CD Delivery Pipeline
EOF
expect_gate_fail_with "4.1 missing #cicd fails closed" "$N1" "pre" "false" "must define at least one #cicd"

# 4.2 #cicd probed with tier: "point"
N2="$(prep_neg "cicd-point")"
cat >>"$N2/state/probes.typ" <<'EOF'
#probe-run(
  id: "PRB-BAD-CICD",
  ts: "20261222T082500Z",
  seq: 0,
  targets: ("CICD-001",),
  tier: "point",
  cmd: "actionlint .github/workflows/ci.yml",
  probe-rev: 1,
  status: "pass",
  artifact: "local.log",
)
EOF
expect_gate_fail_with "4.2 #cicd probed with point tier fails" "$N2" "sync" "false" "requires tier 'live'"

# 4.3 #cicd missing live probe at phase=post
N3="$(prep_neg "cicd-no-live")"
sed -i 's/targets: ("CICD-001",),/targets: ("TODO-004",),/' "$N3/state/probes.typ"
expect_gate_fail_with "4.3 #cicd missing live probe fails at post" "$N3" "post" "false" "lacks a matching passing 'live' probe-run"

# 4.4 Commit chain fork
N4="$(prep_neg "commit-fork")"
cat >>"$N4/state/commits.typ" <<'EOF'
#commit(
  id: "CMT-FORK",
  sha: "e5f6a7b",
  parent: "CMT-001",
  ts: "20261222T082500Z",
  kind: "docs",
  scope: "readme",
  subject: "document forked branch commit failure case",
  abstraction: "docs",
  ci-status: "covered",
)
EOF
expect_gate_fail_with "4.4 commit chain fork detected" "$N4" "sync" "false" "commit chain forks"

# 4.5 Commit chain cycle
N5="$(prep_neg "commit-cycle")"
sed -i 's/parent: none,/parent: "CMT-002",/' "$N5/state/commits.typ"
expect_gate_fail_with "4.5 commit chain cycle detected" "$N5" "sync" "false" "commit chain cycle detected"

# 4.6 Commit layer mismatch (L0 with mod.sketch)
N6="$(prep_neg "layer-mismatch")"
sed -i 's/modules: ("mod.rng",)/modules: ("mod.rng", "mod.sketch")/' "$N6/state/commits.typ"
expect_gate_fail_with "4.6 commit layer mismatch rejected" "$N6" "sync" "false" "cannot mix module"

# 4.7 Mega-commit collapsing all layers in single feat
N7="$(prep_neg "mega-commit")"
cat >"$N7/state/commits.typ" <<'EOF'
#import "../lib/schema.typ": commit
= Commit Chain
#commit(
  id: "CMT-MEGA",
  sha: "1122334",
  parent: none,
  ts: "20261222T082100Z",
  kind: "feat",
  scope: "all",
  subject: "implement entire multi-layer codebase in one giant commit",
  abstraction: "cross-layer",
  modules: ("mod.rng", "mod.sketch", "mod.aggregator", "mod.codec"),
  todos: ("TODO-001", "TODO-002", "TODO-003", "TODO-004"),
  reqs: ("REQ-RNG-001", "REQ-ALGO-001", "REQ-ALGO-002", "REQ-IO-001"),
  cicds: ("CICD-001",),
  probes: ("PRB-001", "PRB-002", "PRB-003", "PRB-004", "PRB-005", "PRB-006"),
  ci-status: "pass",
  ci-ref: "ci:mega/1",
  rationale: "Attempting to collapse all three layers together.",
)
EOF
expect_gate_fail_with "4.7 monolithic mega-commit rejected" "$N7" "sync" "false" "mega-commit violation"

# 4.8 Layer-inverted commit order (L1 committed before L0 dependency)
N8="$(prep_neg "topo-invert")"
cat >"$N8/state/commits.typ" <<'EOF'
#import "../lib/schema.typ": commit
= Commit Chain
#commit(
  id: "CMT-INV-1",
  sha: "2233445",
  parent: none,
  ts: "20261222T080000Z",
  kind: "feat",
  scope: "algo/sketch",
  subject: "commit L1 sketch before its L0 rng dependency exists",
  abstraction: "L1",
  modules: ("mod.sketch",),
  todos: ("TODO-002",),
  reqs: ("REQ-ALGO-001",),
  probes: ("PRB-002",),
  ci-status: "covered",
)
#commit(
  id: "CMT-INV-2",
  sha: "3344556",
  parent: "CMT-INV-1",
  ts: "20261222T080500Z",
  kind: "feat",
  scope: "core/rng",
  subject: "commit L0 rng after L1 sketch already depended on it",
  abstraction: "L0",
  modules: ("mod.rng",),
  todos: ("TODO-001",),
  reqs: ("REQ-RNG-001",),
  probes: ("PRB-001",),
  ci-status: "pass",
  ci-ref: "ci:inv/2",
)
EOF
expect_gate_fail_with "4.8 layer-inverted commit order rejected" "$N8" "sync" "false" "commit-chain topological violation"

# 4.9 WIP/noise commit subject rejected
N9="$(prep_neg "wip-subject")"
sed -i 's/implement zero-alloc splitmix64 PRNG kernel with Kani proof/wip: partial work/' "$N9/state/commits.typ"
expect_gate_fail_with "4.9 WIP commit subject rejected" "$N9" "sync" "false" "no WIP/fixup/noise subjects"

# 4.10 Commit chain tip with ci-status "covered" fails at phase=post
N10="$(prep_neg "tip-covered")"
sed -i 's/ci-status: "pass"/ci-status: "covered"/' "$N10/state/commits.typ"
expect_gate_fail_with "4.10 chain tip ci-status=covered fails at post" "$N10" "post" "false" "commit chain tip"

# 4.11 Verified TODO missing commit coverage fails at phase=post
N11="$(prep_neg "missing-todo-cov")"
sed -i 's/"TODO-003", "TODO-004"/"TODO-003"/' "$N11/state/commits.typ"
expect_gate_fail_with "4.11 uncovered verified TODO fails at post" "$N11" "post" "false" "not covered by any #commit"

# 4.12 binary: true without live fails
N12="$(prep_neg "binary-no-live")"
sed -i 's/verify-tier: ("fv", "live"),/verify-tier: "fv",/' "$N12/spec/40-requirements.typ"
expect_gate_fail_with "4.12 binary: true without live rejected" "$N12" "pre" "false" "binary: true"

# 4.13 formula: true without fv fails
N13="$(prep_neg "formula-no-fv")"
sed -i 's/verify-tier: "fv",/verify-tier: "live",/' "$N13/spec/40-requirements.typ"
expect_gate_fail_with "4.13 formula: true without fv rejected" "$N13" "pre" "false" "formula: true"

# 4.14 Module DAG cycle SCC isolation (cycle excludes downstream acyclic tail mod.aggregator)
N14="$(prep_neg "scc-isolation")"
sed -i 's/deps: (),/deps: ("mod.sketch",),/' "$N14/spec/30-topology.typ"
if out14="$(run_gate "$N14" "pre" "false" 2>&1)"; then
  fail_msg "4.14 SCC cycle isolation: gate unexpectedly passed"
elif [[ "$out14" == *"module DAG cycle detected involving:"* && "$out14" == *"mod.rng"* && "$out14" == *"mod.sketch"* && "$out14" != *"module DAG cycle detected involving: "*"mod.aggregator"* ]]; then
  pass_msg "4.14 module DAG cycle SCC isolates exact cycle members"
else
  fail_msg "4.14 SCC cycle isolation mismatch"
  printf '%s\n' "$out14" >&2
fi

# --- Test 5: Skill static hygiene ---
printf '==> Test 5: Skill static hygiene\n'
if grep -q '^name: ebt-basic-goal$' "$SKILL_DIR/SKILL.md"; then
  pass_msg "SKILL.md frontmatter declares name: ebt-basic-goal"
else
  fail_msg "SKILL.md missing name: ebt-basic-goal frontmatter"
fi

script_hits="$(find "$SKILL_DIR" -type f \( -name '*.sh' -o -name '*.py' -o -name '*.js' -o -name '*.ts' \))"
if [[ -z "$script_hits" ]]; then
  pass_msg "skills/ebt-basic-goal contains zero non-Typst/Markdown runtime scripts"
else
  fail_msg "unexpected runtime scripts inside $SKILL_DIR: $script_hits"
fi

printf '\nSummary: %d passed, %d failed\n' "$PASS_COUNT" "$FAIL_COUNT"
if [[ "$FAIL_COUNT" -ne 0 ]]; then
  exit 1
fi
