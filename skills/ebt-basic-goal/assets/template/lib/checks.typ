// L0c: Pure Typst >= 0.15 static & dynamic validation engine + dashboard renderers.
// Zero external dependencies. Invoked inside ONE #context block in main.typ.

#import "graph.typ": dedup-arr, kahn-check, parent-dir, path-depth
#import "rvtm.typ": owner-module, latest-probe-for, latest-probe-for-any, derive-vcrm, derive-rvtm, derive-coupling-metrics

#let RFC2119 = (
  "MUST", "MUST NOT", "SHALL", "SHALL NOT",
  "SHOULD", "SHOULD NOT", "MAY",
  "REQUIRED", "RECOMMENDED", "OPTIONAL",
)
#let MANDATORY-RFC = ("MUST", "MUST NOT", "SHALL", "SHALL NOT", "REQUIRED")
#let IADT = ("I", "A", "D", "T")
#let EVIDENCE-KINDS = ("code", "paper", "probe", "oss")
#let PRIOR-KEYS = ("parallel", "probabilistic", "rolling", "continuous")
#let PRIOR-MODES = ("adopted", "deviated")
#let TODO-STATUSES = ("pending", "active", "blocked", "verified", "dropped")
#let PROBE-STATUSES = ("pass", "fail", "skip")
#let DELTA-KINDS = ("amend", "scope", "tradeoff", "prune")
#let UTC-RE = regex("^[0-9]{8}T[0-9]{6}Z$")

#let _check-unique-ids(kind, items, errors) = {
  let seen = (:)
  for it in items {
    let id = it.id
    if id == "" {
      errors.push(kind + ": empty id")
    } else if id in seen {
      errors.push(kind + ": duplicate id '" + id + "'")
    } else {
      seen.insert(id, true)
    }
  }
  (errors, seen)
}

#let evaluate-all(
  phase: "pre",
  strict: false,
  goals: (),
  evidences: (),
  algos: (),
  layers: (),
  modules: (),
  reqs: (),
  todos: (),
  probes: (),
  deltas: (),
) = {
  let errors = ()
  let warnings = ()

  // 1. Phase validation
  if phase not in ("pre", "sync", "post") {
    errors.push("invalid phase '" + str(phase) + "' (expected pre|sync|post)")
  }

  // 2. ID uniqueness across every entity table
  let (e1, goal-map) = _check-unique-ids("goal", goals, errors); errors = e1
  let (e2, ev-map) = _check-unique-ids("evidence", evidences, errors); errors = e2
  let (e3, algo-map) = _check-unique-ids("algo", algos, errors); errors = e3
  let (e4, layer-map) = _check-unique-ids("layer", layers, errors); errors = e4
  let (e5, mod-map) = _check-unique-ids("module", modules, errors); errors = e5
  let (e6, req-map) = _check-unique-ids("req", reqs, errors); errors = e6
  let (e7, todo-map) = _check-unique-ids("todo", todos, errors); errors = e7
  let (e8, probe-map) = _check-unique-ids("probe-run", probes, errors); errors = e8
  let (e9, delta-map) = _check-unique-ids("delta", deltas, errors); errors = e9

  let all-known-ids = (:)
  for m in (goal-map, ev-map, algo-map, layer-map, mod-map, req-map, todo-map, probe-map, delta-map) {
    for k in m.keys() {
      all-known-ids.insert(k, true)
    }
  }

  // Lookup dicts for fast validation
  let layer-by-id = (:)
  for l in layers {
    layer-by-id.insert(l.id, l)
  }
  let mod-by-id = (:)
  let mod-fns-map = (:)
  for m in modules {
    mod-by-id.insert(m.id, m)
    let fset = (:)
    for f in m.fns {
      fset.insert(f.name, true)
    }
    mod-fns-map.insert(m.id, fset)
  }
  let req-by-id = (:)
  for r in reqs {
    req-by-id.insert(r.id, r)
  }
  let todo-by-id = (:)
  for t in todos {
    todo-by-id.insert(t.id, t)
  }

  // 3. Enums & ISO 8601 basic UTC timestamps
  for ev in evidences {
    if ev.kind not in EVIDENCE-KINDS {
      errors.push("evidence '" + ev.id + "': invalid kind '" + ev.kind + "'")
    }
  }
  for r in reqs {
    if r.rfc not in RFC2119 {
      errors.push("req '" + r.id + "': invalid RFC2119 keyword '" + r.rfc + "'")
    }
    if r.verify_method.len() == 0 {
      errors.push("req '" + r.id + "': empty verify_method (must use I/A/D/T)")
    }
    for vm in r.verify_method {
      if vm not in IADT {
        errors.push("req '" + r.id + "': invalid verify_method '" + str(vm) + "' (expected I|A|D|T)")
      }
    }
  }
  for t in todos {
    if t.status not in TODO-STATUSES {
      errors.push("todo '" + t.id + "': invalid status '" + t.status + "'")
    }
  }
  for p in probes {
    if p.status not in PROBE-STATUSES {
      errors.push("probe-run '" + p.id + "': invalid status '" + p.status + "'")
    }
    if p.ts.match(UTC-RE) == none {
      errors.push("probe-run '" + p.id + "': ts '" + p.ts + "' must match ISO 8601 basic UTC YYYYMMDDTHHMMSSZ")
    }
  }
  for d in deltas {
    if d.kind not in DELTA-KINDS {
      errors.push("delta '" + d.id + "': invalid kind '" + d.kind + "'")
    }
    if d.ts.match(UTC-RE) == none {
      errors.push("delta '" + d.id + "': ts '" + d.ts + "' must match ISO 8601 basic UTC YYYYMMDDTHHMMSSZ")
    }
  }

  // 4. Evidence 4-source completeness per goal
  let present-ev-kinds = (:)
  for ev in evidences {
    present-ev-kinds.insert(ev.kind, true)
  }
  for g in goals {
    for k in g.evidence_kinds {
      if k not in EVIDENCE-KINDS {
        errors.push("goal '" + g.id + "': unknown required evidence kind '" + str(k) + "'")
      } else if k not in present-ev-kinds {
        errors.push("goal '" + g.id + "': missing required evidence kind '" + k + "'")
      }
    }
  }

  // 5. Algorithm 4-prior completeness & deviation justification
  for a in algos {
    if a.evidence.len() == 0 {
      errors.push("algo '" + a.id + "': must cite at least one evidence ID")
    }
    for eid in a.evidence {
      if eid not in ev-map {
        errors.push("algo '" + a.id + "': unknown evidence '" + eid + "'")
      }
    }
    for pk in PRIOR-KEYS {
      if pk not in a.priors {
        errors.push("algo '" + a.id + "': missing prior '" + pk + "'")
      } else {
        let pv = a.priors.at(pk)
        let mode = pv.at("mode", default: "")
        let just = pv.at("justification", default: "").trim()
        if mode not in PRIOR-MODES {
          errors.push("algo '" + a.id + "' prior '" + pk + "': invalid mode '" + mode + "' (expected adopted|deviated)")
        } else if mode == "deviated" and just == "" {
          errors.push("algo '" + a.id + "' prior '" + pk + "': deviated mode requires non-empty justification")
        }
      }
    }
  }

  // 6. Referential integrity across modules, functions, reqs, todos, probes, deltas
  let mod-edges = ()
  let fn-nodes = ()
  let fn-edges = ()

  for m in modules {
    if m.layer not in layer-by-id {
      errors.push("module '" + m.id + "': unknown layer '" + m.layer + "'")
    }
    let dep-set = (:)
    for d in m.deps {
      dep-set.insert(d, true)
      if d not in mod-by-id {
        errors.push("module '" + m.id + "': unknown dependency module '" + d + "'")
      } else {
        mod-edges.push((m.id, d))
      }
    }

    let local-fns = mod-fns-map.at(m.id)
    for f in m.fns {
      let full-fn = m.id + "::" + f.name
      fn-nodes.push(full-fn)
      for fd in f.deps {
        if fd.contains("::") {
          let parts = fd.split("::")
          let tmod = parts.at(0)
          let tfn = parts.slice(1).join("::")
          if tmod not in mod-by-id {
            errors.push("fn '" + full-fn + "': unknown target module '" + tmod + "' in dep '" + fd + "'")
          } else {
            if tmod != m.id and tmod not in dep-set {
              errors.push("fn '" + full-fn + "': cross-module dep '" + fd + "' missing from module.deps of '" + m.id + "'")
            }
            if tfn not in mod-fns-map.at(tmod) {
              errors.push("fn '" + full-fn + "': unknown target function '" + fd + "'")
            } else {
              fn-edges.push((full-fn, fd))
            }
          }
        } else {
          if fd not in local-fns {
            errors.push("fn '" + full-fn + "': unknown local function dep '" + fd + "'")
          } else {
            fn-edges.push((full-fn, m.id + "::" + fd))
          }
        }
      }
    }
  }

  for r in reqs {
    if r.goal not in goal-map {
      errors.push("req '" + r.id + "': unknown goal '" + r.goal + "'")
    }
    if r.algo != none and r.algo not in algo-map {
      errors.push("req '" + r.id + "': unknown algo '" + r.algo + "'")
    }
    for eid in r.evidence {
      if eid not in ev-map {
        errors.push("req '" + r.id + "': unknown evidence '" + eid + "'")
      }
    }
    for o in r.owners {
      if o.contains("::") {
        let parts = o.split("::")
        let om = parts.at(0)
        let ofn = parts.slice(1).join("::")
        if om not in mod-by-id {
          errors.push("req '" + r.id + "': unknown owner module '" + om + "'")
        } else if ofn not in mod-fns-map.at(om) {
          errors.push("req '" + r.id + "': unknown owner function '" + o + "'")
        }
      } else if o not in mod-by-id {
        errors.push("req '" + r.id + "': unknown owner module '" + o + "'")
      }
    }
  }

  let todo-edges = ()
  for t in todos {
    for rid in t.reqs {
      if rid not in req-map {
        errors.push("todo '" + t.id + "': unknown req '" + rid + "'")
      }
    }
    for mid in t.modules {
      if mid not in mod-map {
        errors.push("todo '" + t.id + "': unknown module '" + mid + "'")
      }
    }
    for dep in t.deps {
      if dep not in todo-map {
        errors.push("todo '" + t.id + "': unknown dependency todo '" + dep + "'")
      } else {
        todo-edges.push((t.id, dep))
      }
    }
  }

  for p in probes {
    if p.targets.len() == 0 {
      errors.push("probe-run '" + p.id + "': targets must not be empty")
    }
    for tid in p.targets {
      if tid not in req-map and tid not in todo-map {
        errors.push("probe-run '" + p.id + "': target '" + tid + "' is neither a req nor a todo")
      }
    }
  }

  for d in deltas {
    for eid in d.evidence {
      if eid not in ev-map and eid not in probe-map {
        errors.push("delta '" + d.id + "': unknown evidence/probe '" + eid + "'")
      }
    }
    for tid in d.targets {
      if tid not in all-known-ids {
        errors.push("delta '" + d.id + "': unknown target '" + tid + "'")
      }
    }
  }

  // 7. Dual DAG + Layer monotonicity + Anti-flat checks
  let mod-dag = kahn-check(modules.map(m => m.id), mod-edges)
  if not mod-dag.acyclic {
    errors.push("module DAG cycle detected involving: " + mod-dag.cycle_nodes.join(", "))
  }

  let fn-dag = kahn-check(fn-nodes, fn-edges)
  if not fn-dag.acyclic {
    errors.push("function call DAG cycle detected involving: " + fn-dag.cycle_nodes.join(", "))
  }

  for m in modules {
    if m.layer in layer-by-id {
      let src-rank = layer-by-id.at(m.layer).rank
      if src-rank == 0 and m.deps.len() > 0 {
        errors.push("layer violation: L0 module '" + m.id + "' must have zero efferent deps (has: " + m.deps.join(", ") + ")")
      }
      for d in m.deps {
        if d in mod-by-id and mod-by-id.at(d).layer in layer-by-id {
          let dst-rank = layer-by-id.at(mod-by-id.at(d).layer).rank
          if src-rank < dst-rank {
            errors.push("upward layer violation: '" + m.id + "' (L" + str(src-rank) + ") depends on '" + d + "' (L" + str(dst-rank) + ")")
          } else if src-rank == dst-rank and src-rank > 0 {
            warnings.push("same-layer coupling: '" + m.id + "' and '" + d + "' both sit in L" + str(src-rank))
          }
        }
      }
    }
  }

  let used-layers = dedup-arr(modules.map(m => m.layer).filter(lid => lid in layer-by-id))
  if modules.len() >= 3 and used-layers.len() < 2 {
    errors.push("anti-flat violation: " + str(modules.len()) + " modules collapsed into " + str(used-layers.len()) + " layer(s)")
  }
  let dir-counts = (:)
  let dir-depths = (:)
  for m in modules {
    let dir = parent-dir(m.path)
    dir-counts.insert(dir, dir-counts.at(dir, default: 0) + 1)
    dir-depths.insert(dir, path-depth(m.path))
  }
  for (dir, cnt) in dir-counts.pairs() {
    let depth = dir-depths.at(dir)
    if depth <= 1 and cnt >= 4 {
      errors.push("anti-flat violation: flat directory '" + dir + "' contains " + str(cnt) + " modules at depth " + str(depth))
    } else if cnt > 6 {
      warnings.push("directory width warning: '" + dir + "' directly contains " + str(cnt) + " modules (> 6)")
    }
  }

  // 8. TODO DAG & mandatory RFC 2119 coverage
  let todo-dag = kahn-check(todos.map(t => t.id), todo-edges)
  if not todo-dag.acyclic {
    errors.push("todo DAG cycle detected involving: " + todo-dag.cycle_nodes.join(", "))
  }

  let vcrm = derive-vcrm(reqs)
  let rvtm = derive-rvtm(reqs, todos, probes)
  let metrics = derive-coupling-metrics(modules, reqs)

  for row in rvtm {
    let r = req-by-id.at(row.req_id)
    if r.rfc in MANDATORY-RFC {
      if r.owners.len() == 0 {
        errors.push("mandatory req '" + r.id + "' (" + r.rfc + "): missing owner module/fn")
      }
      if r.evidence.len() == 0 {
        errors.push("mandatory req '" + r.id + "' (" + r.rfc + "): missing evidence")
      }
      if r.probe.trim() == "" {
        errors.push("mandatory req '" + r.id + "' (" + r.rfc + "): missing probe command")
      }
      let active-todos = row.todo_statuses.filter(s => s != "dropped")
      if active-todos.len() == 0 {
        errors.push("mandatory req '" + r.id + "' (" + r.rfc + "): no non-dropped todo covers it")
      }
    }
    // 9. RVTM / VCRM cohesion & scatter diagnostics
    if row.scatter > 2 {
      warnings.push("high requirement scatter: req '" + row.req_id + "' spans " + str(row.scatter) + " modules (" + row.owner_modules.join(", ") + ")")
    }
  }

  for mm in metrics.modules {
    if mm.ce > 4 {
      warnings.push("high efferent coupling: module '" + mm.id + "' has Ce=" + str(mm.ce) + " (> 4)")
    }
    if (mm.intra_edges + mm.inter_edges) > 0 and mm.cohesion < 0.3 {
      warnings.push("low intra-module cohesion: module '" + mm.id + "' cohesion=" + str(mm.cohesion) + " (< 0.3)")
    }
  }

  // 10. Dynamic state checks (phase == sync | post)
  if phase in ("sync", "post") {
    for t in todos {
      if t.status == "verified" {
        for dep in t.deps {
          if dep in todo-by-id and todo-by-id.at(dep).status != "verified" {
            errors.push("sync violation: verified todo '" + t.id + "' has unverified dep '" + dep + "' (" + todo-by-id.at(dep).status + ")")
          }
        }
        let tp = latest-probe-for(t.id, probes)
        let reqs-ok = t.reqs.len() > 0 and t.reqs.all(rid => {
          let rp = latest-probe-for-any((t.id, rid), probes)
          rp != none and rp.status == "pass"
        })
        let direct-ok = tp != none and tp.status == "pass"
        if not (direct-ok and (t.reqs.len() == 0 or reqs-ok)) {
          let detail = if tp != none and tp.status != "pass" {
            "latest probe '" + tp.id + "' (" + tp.ts + ") status is '" + tp.status + "'"
          } else {
            "missing passing latest probe-run covering todo and its reqs"
          }
          errors.push("sync violation: verified todo '" + t.id + "' failed probe gate: " + detail)
        }
      }
    }
  }

  // 11. Post delivery closure checks (phase == post)
  if phase == "post" {
    for t in todos {
      if t.status == "blocked" {
        errors.push("post violation: todo '" + t.id + "' is still blocked")
      }
    }
    for row in rvtm {
      let r = req-by-id.at(row.req_id)
      if r.rfc in MANDATORY-RFC {
        if row.latest_status != "pass" {
          errors.push("post violation: mandatory req '" + r.id + "' latest probe status is '" + row.latest_status + "'")
        }
        for tid in row.todo_ids {
          let ts = todo-by-id.at(tid).status
          if ts != "dropped" and ts != "verified" {
            errors.push("post violation: mandatory req '" + r.id + "' has unverified todo '" + tid + "' (" + ts + ")")
          }
        }
      }
    }
  }

  let ok = errors.len() == 0 and (not strict or warnings.len() == 0)
  let verified-count = todos.filter(t => t.status == "verified").len()
  let mandatory-pass = rvtm.filter(row => req-by-id.at(row.req_id).rfc in MANDATORY-RFC and row.latest_status == "pass").len()
  let mandatory-total = reqs.filter(r => r.rfc in MANDATORY-RFC).len()

  (
    report: (
      phase: phase,
      strict: strict,
      ok: ok,
      error_count: errors.len(),
      warning_count: warnings.len(),
      errors: errors,
      warnings: warnings,
      summary: (
        goals: goals.len(),
        evidences: evidences.len(),
        algos: algos.len(),
        layers: layers.len(),
        modules: modules.len(),
        fns: metrics.summary.fn_count,
        reqs: reqs.len(),
        mandatory_reqs: mandatory-total,
        mandatory_pass: mandatory-pass,
        todos: todos.len(),
        todos_verified: verified-count,
        probes: probes.len(),
        deltas: deltas.len(),
        module_dag_acyclic: mod-dag.acyclic,
        fn_dag_acyclic: fn-dag.acyclic,
        todo_dag_acyclic: todo-dag.acyclic,
        avg_scatter: metrics.summary.avg_scatter,
        avg_cohesion: metrics.summary.avg_cohesion,
      ),
    ),
    vcrm: vcrm,
    rvtm: rvtm,
    metrics: metrics,
  )
}

// --- Compact visual dashboard & matrix renderers ---

#let render-dashboard(report, metrics) = {
  let badge-col = if report.ok { rgb("#2d6a4f") } else { rgb("#9b2226") }
  let badge-txt = if report.ok { "PASS" } else { "FAIL" }
  let s = report.summary
  block(
    width: 100%,
    stroke: 1pt + badge-col,
    inset: 8pt,
    radius: 3pt,
    fill: badge-col.lighten(93%),
  )[
    #set text(size: 8.5pt)
    #grid(
      columns: (auto, 1fr, auto),
      column-gutter: 8pt,
      align: horizon,
      box(fill: badge-col, inset: (x: 6pt, y: 2pt), radius: 2pt, text(fill: white, weight: "bold", badge-txt)),
      strong("Gate Phase: " + upper(report.phase) + if report.strict { " (STRICT)" } else { "" }),
      raw("errors=" + str(report.error_count) + "  warnings=" + str(report.warning_count)),
    )
    #v(4pt)
    #table(
      columns: (1fr, 1fr, 1fr, 1fr),
      stroke: 0.4pt + luma(200),
      inset: 4pt,
      fill: white,
      [*Modules / Fns*], [*DAGs (Mod/Fn/Todo)*], [*Mandatory Pass*], [*Cohesion / Scatter*],
      raw(str(s.modules) + " / " + str(s.fns)),
      raw(
        (if s.module_dag_acyclic { "OK" } else { "CYCLE" }) + " / "
        + (if s.fn_dag_acyclic { "OK" } else { "CYCLE" }) + " / "
        + (if s.todo_dag_acyclic { "OK" } else { "CYCLE" })
      ),
      raw(str(s.mandatory_pass) + " / " + str(s.mandatory_reqs) + "  (TODOs " + str(s.todos_verified) + "/" + str(s.todos) + ")"),
      raw("coh=" + str(s.avg_cohesion) + "  scat=" + str(s.avg_scatter)),
    )
    #if report.errors.len() > 0 {
      v(4pt)
      text(fill: rgb("#9b2226"), weight: "bold", "Errors:")
      for err in report.errors {
        [\u{2022} #err ]
        linebreak()
      }
    }
    #if report.warnings.len() > 0 {
      v(4pt)
      text(fill: rgb("#9c4221"), weight: "bold", "Warnings:")
      for w in report.warnings {
        [\u{2022} #w ]
        linebreak()
      }
    }
  ]
}

#let render-vcrm(vcrm) = {
  set text(size: 7.8pt)
  let mark(b) = if b { strong("X") } else { text(fill: luma(190), ".") }
  table(
    columns: (auto, auto, 18pt, 18pt, 18pt, 18pt, auto, 1fr),
    stroke: 0.4pt + luma(205),
    inset: 4pt,
    align: (left, left, center, center, center, center, left, left),
    fill: (x, y) => if y == 0 { luma(238) } else if calc.even(y) { luma(249) } else { none },
    table.header([*Req*], [*RFC*], [*I*], [*A*], [*D*], [*T*], [*Level*], [*Probe*]),
    ..vcrm.map(r => (
      raw(r.req_id),
      r.rfc,
      mark(r.I), mark(r.A), mark(r.D), mark(r.T),
      r.verify_level,
      raw(r.probe),
    )).flatten(),
  )
}

#let render-rvtm(rvtm) = {
  set text(size: 7.5pt)
  table(
    columns: (auto, auto, 1fr, auto, auto, auto),
    stroke: 0.4pt + luma(205),
    inset: 4pt,
    fill: (x, y) => if y == 0 { luma(238) } else if calc.even(y) { luma(249) } else { none },
    table.header([*Req*], [*RFC*], [*Owners*], [*Scatter*], [*TODOs*], [*Latest Probe*]),
    ..rvtm.map(r => (
      raw(r.req_id),
      r.rfc,
      raw(r.owners.join(", ")),
      raw(str(r.scatter)),
      raw(if r.todo_ids.len() > 0 { r.todo_ids.zip(r.todo_statuses).map(((i, s)) => i + ":" + s).join(", ") } else { "—" }),
      text(
        fill: if r.latest_status == "pass" { rgb("#2d6a4f") } else if r.latest_status == "fail" { rgb("#9b2226") } else { luma(110) },
        raw(r.latest_status + if r.latest_probe_id != none { " (" + r.latest_probe_id + ")" } else { "" }),
      ),
    )).flatten(),
  )
}

#let render-coupling(metrics) = {
  set text(size: 7.8pt)
  table(
    columns: (auto, auto, 1fr, auto, auto, auto, auto, auto),
    stroke: 0.4pt + luma(205),
    inset: 4pt,
    align: (left, center, left, right, right, right, right, right),
    fill: (x, y) => if y == 0 { luma(238) } else if calc.even(y) { luma(249) } else { none },
    table.header([*Module*], [*Layer*], [*Path*], [*Ca*], [*Ce*], [*I*], [*Reqs*], [*Cohesion*]),
    ..metrics.modules.map(m => (
      raw(m.id),
      raw(m.layer),
      raw(m.path),
      raw(str(m.ca)),
      raw(str(m.ce)),
      raw(str(m.instability)),
      raw(str(m.req_count)),
      raw(str(m.cohesion)),
    )).flatten(),
  )
}
