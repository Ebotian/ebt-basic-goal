#import "../lib/schema.typ": commit

= Commit Chain (Abstraction-Level Progression)

// Illustrative worked reference entry matching the verified L0 TODO-001 / PRB-001 fixture.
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
  ci-status: "pass",
  ci-ref: "ci:example-run/cmt-001",
)
