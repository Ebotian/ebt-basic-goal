#import "../lib/schema.typ": cicd

= CI/CD Delivery Pipeline

#cicd(
  id: "CICD-001",
  goals: ("GOAL-001",),
  provider: "github-actions",
  configs: (".github/workflows/ci.yml",),
  triggers: ("push", "pull_request", "tag"),
  ci-steps: (
    "cargo fmt --check && cargo clippy --all-targets -- -D warnings",
    "cargo kani --harness rng::splitmix64_bijection_and_zero_alloc",
    "cargo kani --harness aggregator::merge_invariants_and_rank_bound",
    "cargo kani --harness codec::varint_crc32c_bijection",
    "./target/release/kll-codec verify-wire --file fixtures/shard-64k.bin",
    "cargo bench --bench sketch_update",
    "typst eval --in main.typ --input phase=post '{ let r = query(<check-report>).first().value; if not r.ok { panic((r.errors + r.warnings).join(\"\\n\")) }; r }'",
  ),
  cd-mode: "release",
  cd-steps: (
    "cargo build --release --locked",
    "sha256sum target/release/kll-codec > dist/SHA256SUMS",
    "typst compile main.typ --input phase=post dist/report.pdf",
    "gh release upload $TAG target/release/kll-codec dist/report.pdf dist/SHA256SUMS",
  ),
  rollback: "Revert commit via git revert or re-promote prior signed release tag and checksum manifest.",
  probe: "actionlint .github/workflows/ci.yml && gh run watch --exit-status",
  probe-rev: 1,
)
