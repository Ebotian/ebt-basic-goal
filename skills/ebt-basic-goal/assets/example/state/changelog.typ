#import "../lib/schema.typ": delta

= Rolling Revision Log

#delta(
  id: "DLT-001",
  ts: "20261222T073015Z",
  targets: ("REQ-ALGO-001", "ALGO-KLL-01"),
  kind: "tradeoff",
  reason: "Pinned per-shard budget to 64 KiB after baseline sort probe exceeded latency target.",
  evidence: ("EV-PROBE-01", "PRB-001"),
)
