---
name: ccgs-perf-profile
description: "Profiles game performance against the committed budgets and ranks bottlenecks and fixes; use when frames, draw calls, memory or load size are a concern."
---

# Performance Profile

> Project rules win: CLAUDE.md, .claude/REGOLE-AGENTI.md and the fixed agents come first; do not stop to ask for confirmations already given.

## Insufficient input — check this before producing any report

**If the inputs this skill needs do not exist, the answer is "could not run" —
not a filled-in report.** Check first, and stop if the check fails.

1. List the inputs this skill reads (data files, prior reports, profiler output,
   test results, registries, source code).
2. For each, record `FOUND` or `ABSENT` — not "assumed present".
3. If any input required for a section is ABSENT, that section is
   **`NOT ASSESSED — NO DATA`**. Do not estimate it, do not infer it from an
   adjacent artifact, and do not leave a mandated cell to be filled by whoever
   reads the template next.
4. If **every** required input is ABSENT, stop and report
   **`NOT ASSESSED — NO DATA`** as the whole verdict, naming what was missing and
   how to produce it.

**A verdict of `NOT ASSESSED` is a success.** It is the correct, useful answer to
"what does the data say?" when there is no data. The failure mode this prevents is
specific: a report whose verdict enum has no "could not run" state produces
**false clean passes** — an asset audit returning COMPLIANT on a project with no
assets and no standards, or a performance profile reporting ">99% headroom against
a 16.67ms budget" with zero profiler data and no budget ever set.

**Absence of evidence is never evidence of absence.** A scan that finds no
matches because there are no files to scan has not verified anything. Say which of
the two happened — a reader cannot tell from a green result.

---

## Phase 1: Determine Scope

System name → focus on that system. `full` (default) → all systems.

---

## Phase 2: Load Performance Budgets

Read the committed budgets from `app-sorgenti/aurora-squadron/pacifico/REGOLE-GRAFICA.md` §1 (phone `?q=media` / tablet-PC `?q=alta`): triangles per
frame, draw calls, live particles, overdraw, animated pilots, flash lights, JS logic per frame, download size, GPU
memory against `strumenti/misure-base.json`. Budgets are a ceiling: never raise one to make a change pass. They were
set for the web build; for the Godot port say so when applying them.

**A metric with no committed budget is `NOT ASSESSED`, not a pass.** Do not measure against an assumed `16.67ms`: an
unset budget is not a budget that was met.

**Measure:** web → `strumenti/misura-scene.mjs` (command in REGOLE-GRAFICA §1); Godot → `Performance.get_monitor()` or
Debugger → Monitors, in a real window (headless draws nothing). SwiftShader counts (triangles, calls, particles,
memory) are valid, **its times are not**; real times need the Mac or iPhone, else `[DA VERIFICARE]`.

---

## Phase 3: Analyze Codebase

**CPU Profiling Targets:**
- `_process()` / `Update()` / `Tick()` functions — list all and estimate cost
- Nested loops over large collections
- String operations in hot paths
- Allocation patterns in per-frame code
- Unoptimized search/sort over game entities
- Expensive physics queries (raycasts, overlaps) every frame

**Memory Profiling Targets:**
- Large data structures and their growth patterns
- Texture/asset memory footprint estimates
- Object pool vs instantiate/destroy patterns
- Leaked references (objects that should be freed but aren't)
- Cache sizes and eviction policies

**Rendering Targets (if applicable):**
- Draw call estimates
- Overdraw from overlapping transparent objects
- Shader complexity
- Unoptimized particle systems
- Missing LODs or occlusion culling

**I/O Targets:**
- Save/load performance
- Asset loading patterns (sync vs async)
- Network message frequency and size

---

## Phase 4: Generate Profiling Report

Write the report to `docs/godot/rapporti/perf-[scope]-[date].md` (create the folder if missing). Keep any
`NOT ASSESSED` section in the file: a profile whose gaps are edited out reads later as a complete measurement.


```markdown
## Performance Profile: [System or Full]
Generated: [Date]

### Performance Budgets
| Metric | Budget | Current (measured or estimated — say which) | Status |
|--------|--------|-------------------|--------|
| Frame time | [target] | [estimate] | [OK/WARNING/OVER/NOT ASSESSED] |
| Memory | [target] | [estimate] | [OK/WARNING/OVER/NOT ASSESSED] |
| Load time | [target] | [estimate] | [OK/WARNING/OVER/NOT ASSESSED] |
| Draw calls | [target] | [estimate] | [OK/WARNING/OVER/NOT ASSESSED] |
| Triangles / particles | [target] | [estimate] | [OK/WARNING/OVER/NOT ASSESSED] |

### Hotspots Identified
| # | Location | Issue | Estimated Impact | Fix Effort |
|---|----------|-------|------------------|------------|

### Optimization Recommendations (Priority Order)
1. **[Title]** — [Description]
   - Location: [file:line]
   - Expected gain: [estimate]
   - Risk: [Low/Med/High]
   - Approach: [How to implement]

### Quick Wins (< 1 hour each)
- [Simple optimization 1]

### Requires Investigation
- [Area that needs actual runtime profiling to confirm impact]
```

Output the report with a summary: top 3 hotspots, estimated headroom against
each budget that is set — for a metric with none, `no budget set — headroom not
assessed` — and recommended next action.

---

## Verdict

**COMPLETE** — performance profile generated and saved. The only other outcome is the `NOT ASSESSED — NO DATA` path above.

### Rules
- Never optimize without measuring first — gut feelings about performance are unreliable
- Recommendations must include estimated impact — "make it faster" is not actionable
- Profile on target hardware, not just development machines
- Static analysis (this skill) identifies candidates; runtime profiling confirms
