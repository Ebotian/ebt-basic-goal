#import "../lib/schema.typ": evidence

= Evidence Index (4-Source Intake)

// Link every #evidence record to one or more goals via goals: ("GOAL-001",).
// Each #goal MUST have all 4 fixed kinds: "code", "paper", "probe", "oss".
// Example:
// #evidence(
//   id: "EV-CODE-01",
//   kind: "code",
//   goals: ("GOAL-001",),
//   source: "repo:path/to/file:line",
//   summary: "Compressed factual finding.",
//   metrics: (key: 0),
// )
