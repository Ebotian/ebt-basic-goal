#import "../lib/schema.typ": evidence

= Evidence Index (4-Source Intake)

#evidence(
  id: "EV-CODE-01",
  kind: "code",
  goals: ("GOAL-001",),
  source: "repo:src/metrics/histogram.rs:1-148",
  summary: "Current path retains unbounded Vec<f64> and sorts on every scrape (O(n log n) time, O(n) space).",
  metrics: (alloc_mb_per_min: 142, scrape_p99_ms: 38.4),
)

#evidence(
  id: "EV-PAPER-01",
  kind: "paper",
  goals: ("GOAL-001",),
  source: "Karnin-Lang-Liberty (FOCS 2016, arXiv:1603.05346) Theorem 4 & Sec. 4.1",
  summary: "Mergeable KLL achieves optimal O((1/eps) * log log(1/delta)) space for single-quantile additive rank error (with union-bound adjustments for all quantiles in Sec. 4.1). Unlike DDSketch (VLDB 2019, arXiv:1908.10693), which bounds relative value error, KLL bounds additive rank error.",
  metrics: (rank_err_bound: 0.01, delta: 0.0001),
)

#evidence(
  id: "EV-PROBE-01",
  kind: "probe",
  goals: ("GOAL-001",),
  source: "bench:baseline_sort_1m",
  summary: "Synthetic reference baseline illustrating exact sort exceeding p99 <= 500 ns budget at N=1e6.",
  metrics: (update_p99_ns: 940, mem_bytes: 8000000),
)

#evidence(
  id: "EV-OSS-01",
  kind: "oss",
  goals: ("GOAL-001",),
  source: "oss:apache/datasketches-rust vs. t-digest",
  summary: "KLL provides worst-case additive rank guarantees and associative merge; DDSketch targets relative value error; t-digest lacks strict tail bounds.",
  metrics: (kll_merge_us: 11.2, sketch_kib: 42),
)
