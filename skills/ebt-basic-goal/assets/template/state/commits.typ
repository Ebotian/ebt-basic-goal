#import "../lib/schema.typ": commit

= Commit Chain (Abstraction-Level Progression)

// Record linear, bottom-up abstraction-level commits (no WIP/fixup noise, no unsplit mega-commits).
// Required fields:
//   id, sha (7..40 hex), parent (none for root, else prior #commit ID), ts (YYYYMMDDTHHMMSSZ),
//   kind ("feat" | "fix" | "refactor" | "perf" | "test" | "ci" | "build" | "docs" | "chore"),
//   scope, subject (>= 10 chars, non-WIP),
//   abstraction (layer ID like "L0".."Lk", or "spec" | "ci" | "docs" | "release" | "cross-layer"),
//   modules / todos / reqs / cicds / probes,
//   ci-status ("pass" | "covered" | "pending" | "fail"), ci-ref (required for "pass").
