#import "../lib/schema.typ": cicd

= CI/CD Delivery Pipeline

// Define at least one #cicd specification covering every #goal (CI + CD are mandatory).
// Required fields:
//   id, goals, provider, configs (relative paths), triggers,
//   ci-steps (lint, fv/live/regression/point, typst gates),
//   cd-mode ("artifact" | "package" | "release" | "deploy"),
//   cd-steps, rollback (>= 12 chars, non-placeholder),
//   probe (live CI/CD verification command), probe-rev (>= 1).
