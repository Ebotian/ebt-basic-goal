#import "../lib/schema.typ": evidence

= Evidence Index (4-Source Intake)

#evidence(
  id: "EV-CODE-01",
  kind: "code",
  source: "repo:src/metrics/histogram.rs:1-148",
  summary: "Current path retains unbounded Vec<f64> and sorts on every scrape (O(n log n) time, O(n) space).",
  metrics: (alloc_mb_per_min: 142, scrape_p99_ms: 38.4),
)

#evidence(
  id: "EV-PAPER-01",
  kind: "paper",
  source: "Karnin-Lang-Liberty (FOCS 2016) KLL Sketch + DDSketch (VLDB 2019)",
  summary: "KLL achieves optimal space O((1/eps) * sqrt(log(1/delta))) with mergeable associative monoid.",
  metrics: (rel_err_bound: 0.01, delta: 0.0001),
)

#evidence(
  id: "EV-PROBE-01",
  kind: "probe",
  source: "bench:baseline_sort_1m",
  summary: "Local micro-probe confirmed exact sort violates p99 <= 500 ns budget at N=1e6.",
  metrics: (update_p99_ns: 940, mem_bytes: 8000000),
)

#evidence(
  id: "EV-OSS-01",
  kind: "oss",
  source: "oss:apache/datasketches-rust vs. t-digest",
  summary: "DDSketch/KLL give worst-case guarantees and clean monoid merge; t-digest lacks strict tail bounds.",
  metrics: (kll_merge_us: 11.2, sketch_kib: 42),
)
