// L0a: Declarative KV schema macros for ebt-basic-goal.
// Every macro emits JSON-serializable #metadata(...) <label> for `typst eval --in`
// and renders a compact, high-SNR visual block for PDF/HTML output.
// No internal imports.

#let _norm-array(v) = {
  if v == none { () }
  else if type(v) == array { v }
  else { (v,) }
}

#let _kv-grid(pairs) = {
  set text(size: 8.5pt)
  grid(
    columns: (auto, 1fr),
    column-gutter: 8pt,
    row-gutter: 3pt,
    ..pairs.map(((k, v)) => (strong(k + ":"), v)).flatten(),
  )
}

#let _card(tag, id, title, accent: rgb("#1f4e79"), body) = block(
  width: 100%,
  breakable: true,
  stroke: (left: 2.5pt + accent, rest: 0.4pt + luma(215)),
  inset: (x: 8pt, y: 6pt),
  radius: 2pt,
  below: 6pt,
)[
  #set text(size: 8.5pt)
  #grid(
    columns: (auto, auto, 1fr),
    column-gutter: 6pt,
    align: horizon,
    box(fill: accent, inset: (x: 4pt, y: 1.5pt), radius: 1.5pt, text(fill: white, size: 7pt, weight: "bold", tag)),
    raw(id),
    if title != none and title != "" { strong(title) } else { [] },
  )
  #if body != none {
    v(3pt)
    body
  }
]

// 4-source evidence kinds are fixed and enforced per goal by lib/checks.typ.
#let goal(
  id: "",
  title: "",
  time-budget: "",
  space-budget: "",
  snr-runtime: "",
  snr-static: "",
  tradeoffs: (),
  body: none,
) = {
  let rec = (
    id: id,
    title: title,
    time_budget: time-budget,
    space_budget: space-budget,
    snr_runtime: snr-runtime,
    snr_static: snr-static,
    tradeoffs: _norm-array(tradeoffs),
  )
  [
    #metadata(rec) <goal>
    #_card("GOAL", id, title, accent: rgb("#1b4965"))[
      #_kv-grid((
        ("Time Budget", time-budget),
        ("Space Budget", space-budget),
        ("SNR (Runtime)", snr-runtime),
        ("SNR (Static)", snr-static),
        ("Required Evidence", "code, paper, probe, oss (fixed)"),
        ..if _norm-array(tradeoffs).len() > 0 { (("Trade-offs", _norm-array(tradeoffs).join(" | ")),) } else { () },
      ))
      #if body != none {
        v(3pt)
        body
      }
    ]
  ]
}

#let evidence(
  id: "",
  kind: "",
  goals: (),
  source: "",
  summary: "",
  metrics: (:),
) = {
  let gs = _norm-array(goals)
  let rec = (
    id: id,
    kind: kind,
    goals: gs,
    source: source,
    summary: summary,
    metrics: metrics,
  )
  [
    #metadata(rec) <evidence>
    #_card("EV:" + upper(kind), id, source, accent: rgb("#2d6a4f"))[
      #_kv-grid((
        ("Goals", if gs.len() > 0 { raw(gs.join(", ")) } else { "—" }),
        ("Summary", summary),
      ))
      #if metrics.len() > 0 {
        v(2pt)
        text(size: 7.8pt, fill: luma(70), raw(metrics.pairs().map(((k, v)) => k + "=" + str(v)).join("  ")))
      }
    ]
  ]
}

#let algo(
  id: "",
  name: "",
  domain: "",
  complexity: (:),
  error-bound: none,
  priors: (:),
  evidence: (),
  body: none,
) = {
  let ev = _norm-array(evidence)
  // Normalize prior entries so optional fields remain JSON-serializable.
  let norm-priors = (:)
  for (k, v) in priors.pairs() {
    norm-priors.insert(k, (
      mode: v.at("mode", default: ""),
      spec: v.at("spec", default: ""),
      basis: v.at("basis", default: ""),
      evidence: _norm-array(v.at("evidence", default: ())),
      justification: v.at("justification", default: ""),
    ))
  }
  let rec = (
    id: id,
    name: name,
    domain: domain,
    complexity: complexity,
    error_bound: error-bound,
    priors: norm-priors,
    evidence: ev,
  )
  let prior-rows = norm-priors.pairs().map(((k, v)) => {
    let just-cell = if v.mode == "deviated" {
      let prefix = (
        if v.basis != "" { "[" + v.basis + "]" } else { "" },
        if v.evidence.len() > 0 { "(" + v.evidence.join(", ") + ")" } else { "" },
      ).filter(x => x != "").join(" ")
      if prefix != "" { [#raw(prefix) — #v.justification] } else { v.justification }
    } else {
      v.justification
    }
    (
      raw(k),
      text(
        weight: "bold",
        fill: if v.mode == "adopted" { rgb("#2d6a4f") } else { rgb("#9c4221") },
        upper(if v.mode != "" { v.mode } else { "missing" }),
      ),
      v.spec,
      just-cell,
    )
  })
  [
    #metadata(rec) <algo>
    #_card("ALGO", id, name + " (" + domain + ")", accent: rgb("#3c096c"))[
      #_kv-grid((
        ("Complexity", if complexity.len() > 0 { raw(complexity.pairs().map(((k, v)) => k + "=" + str(v)).join("  ")) } else { "—" }),
        ("Error Bound", if error-bound != none { raw(str(error-bound)) } else { "exact / none" }),
        ("Evidence", if ev.len() > 0 { raw(ev.join(", ")) } else { "—" }),
      ))
      #if prior-rows.len() > 0 {
        v(3pt)
        table(
          columns: (auto, auto, 1.2fr, 1.6fr),
          stroke: 0.4pt + luma(210),
          inset: 4pt,
          fill: (x, y) => if y == 0 { luma(242) } else { none },
          table.header([*Prior*], [*Mode*], [*Spec*], [*Basis / Evidence / Justification*]),
          ..prior-rows.flatten(),
        )
      }
      #if body != none {
        v(3pt)
        body
      }
    ]
  ]
}

#let layer(
  id: "",
  rank: 0,
  name: "",
  dir: "",
  responsibility: "",
) = {
  let rec = (
    id: id,
    rank: rank,
    name: name,
    dir: dir,
    responsibility: responsibility,
  )
  [
    #metadata(rec) <layer>
    #_card("L" + str(rank), id, name + " — " + dir, accent: rgb("#4a5568"))[
      #responsibility
    ]
  ]
}

#let module(
  id: "",
  layer: "",
  path: "",
  deps: (),
  fns: (),
  responsibility: "",
) = {
  let d = _norm-array(deps)
  let fn-list = _norm-array(fns).map(f => (
    name: f.at("name", default: ""),
    deps: _norm-array(f.at("deps", default: ())),
  ))
  let rec = (
    id: id,
    layer: layer,
    path: path,
    deps: d,
    fns: fn-list,
    responsibility: responsibility,
  )
  [
    #metadata(rec) <module>
    #_card("MOD", id, path + " [" + layer + "]", accent: rgb("#2c5282"))[
      #_kv-grid((
        ("Responsibility", responsibility),
        ("Deps", if d.len() > 0 { raw(d.join(", ")) } else { text(fill: luma(110), "(none)") }),
        ("Functions", if fn-list.len() > 0 {
          fn-list.map(f => raw(f.name + "(" + f.deps.join(", ") + ")")).join("; ")
        } else { text(fill: luma(110), "(none)") }),
      ))
    ]
  ]
}

#let req(
  id: "",
  goal: "",
  rfc: "MUST",
  statement: "",
  owners: (),
  algo: none,
  evidence: (),
  verify-method: ("T",),
  verify-level: "unit",
  probe: "",
  probe-rev: 1,
  metrics: (:),
) = {
  let vm = _norm-array(verify-method)
  let own = _norm-array(owners)
  let ev = _norm-array(evidence)
  let rec = (
    id: id,
    goal: goal,
    rfc: rfc,
    statement: statement,
    owners: own,
    algo: algo,
    evidence: ev,
    verify_method: vm,
    verify_level: verify-level,
    probe: probe,
    probe_rev: probe-rev,
    metrics: metrics,
  )
  let rfc-color = if rfc in ("MUST", "MUST NOT", "SHALL", "SHALL NOT", "REQUIRED") {
    rgb("#9b2226")
  } else if rfc in ("SHOULD", "SHOULD NOT", "RECOMMENDED") {
    rgb("#b7791f")
  } else {
    rgb("#4a5568")
  }
  [
    #metadata(rec) <req>
    #_card(rfc, id, "Goal: " + goal, accent: rfc-color)[
      #statement
      #v(2pt)
      #_kv-grid((
        ("Owners", if own.len() > 0 { raw(own.join(", ")) } else { "—" }),
        ("Algo", if algo != none { raw(algo) } else { "—" }),
        ("Evidence", if ev.len() > 0 { raw(ev.join(", ")) } else { "—" }),
        ("Verify", raw("IADT=" + vm.join(",") + "  level=" + verify-level + "  rev=" + str(probe-rev))),
        ("Probe", if probe != "" { raw(probe) } else { "—" }),
      ))
    ]
  ]
}

#let todo(
  id: "",
  title: "",
  reqs: (),
  modules: (),
  deps: (),
  status: "pending",
) = {
  let rs = _norm-array(reqs)
  let ms = _norm-array(modules)
  let ds = _norm-array(deps)
  let rec = (
    id: id,
    title: title,
    reqs: rs,
    modules: ms,
    deps: ds,
    status: status,
  )
  let scol = if status == "verified" { rgb("#2d6a4f") }
    else if status == "active" { rgb("#2b6cb0") }
    else if status == "blocked" { rgb("#9b2226") }
    else if status == "dropped" { luma(130) }
    else { rgb("#718096") }
  [
    #metadata(rec) <todo>
    #_card("TODO:" + upper(status), id, title, accent: scol)[
      #_kv-grid((
        ("Reqs", if rs.len() > 0 { raw(rs.join(", ")) } else { "—" }),
        ("Modules", if ms.len() > 0 { raw(ms.join(", ")) } else { "—" }),
        ("Deps", if ds.len() > 0 { raw(ds.join(", ")) } else { "(root)" }),
      ))
    ]
  ]
}

// Safe-by-default: status defaults to "" (fails validation unless explicitly pass|fail|skip).
#let probe-run(
  id: "",
  ts: "",
  seq: 0,
  targets: (),
  cmd: "",
  probe-rev: 1,
  status: "",
  artifact: "",
  metrics: (:),
  note: "",
) = {
  let tg = _norm-array(targets)
  let rec = (
    id: id,
    ts: ts,
    seq: seq,
    targets: tg,
    cmd: cmd,
    probe_rev: probe-rev,
    status: status,
    artifact: artifact,
    metrics: metrics,
    note: note,
  )
  let pcol = if status == "pass" { rgb("#2d6a4f") }
    else if status == "fail" { rgb("#9b2226") }
    else { rgb("#718096") }
  [
    #metadata(rec) <probe-run>
    #_card("PROBE:" + upper(if status != "" { status } else { "missing" }), id, ts + "#" + str(seq) + " (rev " + str(probe-rev) + ")", accent: pcol)[
      #_kv-grid((
        ("Targets", if tg.len() > 0 { raw(tg.join(", ")) } else { "—" }),
        ("Cmd", if cmd != "" { raw(cmd) } else { "—" }),
        ..if artifact != "" { (("Artifact", raw(artifact)),) } else { () },
        ..if metrics.len() > 0 { (("Metrics", raw(metrics.pairs().map(((k, v)) => k + "=" + str(v)).join("  "))),) } else { () },
        ..if note != "" { (("Note", note),) } else { () },
      ))
    ]
  ]
}

#let delta(
  id: "",
  ts: "",
  targets: (),
  kind: "amend",
  reason: "",
  evidence: (),
) = {
  let tg = _norm-array(targets)
  let ev = _norm-array(evidence)
  let rec = (
    id: id,
    ts: ts,
    targets: tg,
    kind: kind,
    reason: reason,
    evidence: ev,
  )
  [
    #metadata(rec) <delta>
    #_card("DELTA:" + upper(kind), id, ts, accent: rgb("#744210"))[
      #_kv-grid((
        ("Targets", if tg.len() > 0 { raw(tg.join(", ")) } else { "—" }),
        ("Reason", reason),
        ("Evidence", if ev.len() > 0 { raw(ev.join(", ")) } else { "—" }),
      ))
    ]
  ]
}
