---
name: ccgs-soak-test
description: "Writes a protocol for long play sessions to catch memory leaks, slowdown and fatigue, and judges the results; use before a release or after a leak fix."
---

# Soak Test

> Project rules win: CLAUDE.md, .claude/REGOLE-AGENTI.md and the fixed agents come first; do not stop to ask for confirmations already given.

A soak test (also called an endurance test) is an extended play session run
with specific observation goals. Unlike a smoke check (broad critical path,
~10 min) or a single-feature playtest (~30 min), a soak test runs for **30
minutes to several hours** to surface:

- **Memory leaks** — gradual heap growth that only appears after scene transitions
- **Performance drift** — frame time degradation that worsens over time
- **State accumulation bugs** — issues that only appear after N repetitions
  of a mechanic (inventory full, score overflow, AI state corruption)
- **Fun fatigue** — mechanics that feel good in a first session but grow
  repetitive over extended play
- **Content exhaustion** — the point where players run out of novel content

**This skill generates the observation protocol and analysis harness — the
human does the actual playing.**

**Output:** `docs/godot/rapporti/soak-test-[date]-[duration].md`

**When to run:** before a release, after fixing a memory or stability issue (regression soak), or when extended play
has not been tracked.

---

## 1. Choose Duration and Focus

**Duration** (default: `1h`):
- `30m` — short soak; suitable for testing a single mechanic or scene
- `1h` — standard soak; covers most common leak categories
- `2h` — extended soak; recommended for first full soak
- `4h` — deep soak; required for games with long session design (RPGs, sims)

**Focus** (default: `all`):
- `memory` — focus on heap size, object count, leak patterns
- `stability` — focus on crash/freeze/hang detection
- `balance` — focus on fun fatigue, content exhaustion, difficulty perception
- `all` — all of the above

---

## 2. Load Context

- Memory ceiling and budgets: `app-sorgenti/aurora-squadron/pacifico/REGOLE-GRAFICA.md` §1 (memory is relative to `strumenti/misure-base.json`).
- Target FPS / frame budget: "not set" unless a project document states it.
- Core loop and known issues: `app-sorgenti/aurora-squadron/pacifico/CLAUDE.md`, the latest playtest report in `docs/godot/rapporti/`.

---

## 3. Define Observation Checkpoints

Based on duration, generate timed checkpoints:

**30m soak**: T+0, T+10, T+20, T+30
**1h soak**: T+0, T+15, T+30, T+45, T+60
**2h soak**: T+0, T+20, T+40, T+60, T+80, T+100, T+120
**4h soak**: T+0, T+30, T+60, T+90, T+120, T+180, T+240

At each checkpoint, the observer records the observation items defined in
section 4.

---

## 4. Observation Items

### Memory / Stability (if focus = memory or all)

> **Record the unit the tool shows; never convert, and never assume one.** A soak test looks for **growth**, so every
> threshold is a ratio or delta against this session's own T+0 baseline. Tool and counter names below are pointers the
> tester confirms at T+0, not verified paths. If no memory tool can be found, nothing was measured: NOT ASSESSED.

**Godot 4:** Debugger → Monitors; track `Memory → Static`, `Object → Objects` and Orphan Nodes (editor/debug builds).
- Alert: memory growth > 20% from T+0 after the first 15 minutes
- **Orphan Nodes** should return to its T+0 value after a scene unload; a floor that keeps rising is a leak

**Web game:** browser memory and performance tools (Safari Web Inspector on iPhone/iPad/Mac); same 20% rule.

### Stability observation items (if focus = stability or all)

At each checkpoint, note:
- [ ] No crash, hang, or freeze occurred since last checkpoint
- [ ] Frame rate still within target budget ([target FPS] fps)
- [ ] Audio still playing correctly (no desync or silence)
- [ ] All HUD elements still rendering correctly
- [ ] Input responding as expected (no input loss or lag spike)

### Balance / fatigue observation items (if focus = balance or all)

Collect subjective observations at each checkpoint:
- [ ] Core mechanic still feels rewarding (Y/N)
- [ ] Perceived difficulty level: [too easy / appropriate / too hard]
- [ ] Any "I've seen this before" moments since last checkpoint? (novel content exhaustion)
- [ ] Any moment of frustration since last checkpoint? Note cause.
- [ ] Any moment of peak engagement since last checkpoint? Note cause.

---

## 5. Protocol Document

```markdown
# Soak Test Protocol
> **Date / Duration / Focus / Engine / Device / Build (commit)**:

## Pre-Session Setup
- [ ] Fresh launch; other apps closed; monitoring tool open (name the one actually used; none → NOT ASSESSED)
- [ ] Prior known issues to watch for: [from the last playtest report]

## Baseline (T+0)
Memory (with unit) · Object Count · FPS (first 30 s) · engine-specific metric

## Checkpoint Log (repeat per checkpoint)
### T+[N] minutes
| Metric | Value | Δ from Baseline | Alert? |
|--------|-------|-----------------|--------|
| Memory / Heap | | | |
| Object Count | | | |
| FPS | | | |
| Crashes / Hangs | | | |
Stability checks · Balance / Fatigue answers · Free observations

## Post-Session Analysis
Memory trend (Δ/hr extrapolated) · **Leak detected?** Y/N · time to out-of-memory
Total crashes, hangs, worst FPS, degradation (stable / mild / severe)
Fun curve, content exhaustion point, difficulty arc
| ID | Severity | Checkpoint | Description |
|----|----------|------------|-------------|
| SOAK-001 | S[1-4] | T+[N] | [description] |

## Verdict: PASS / PASS WITH CONCERNS / NOT ASSESSED / FAIL
```

**PASS**: No leaks detected, stability maintained, fun factor consistent
**PASS WITH CONCERNS**: Minor drift or fatigue noted; addressable in Polish
**NOT ASSESSED**: The soak did not run to a length that could show what it looks
for — say how far it got and which checkpoints were never reached
**FAIL**: Memory leak confirmed, stability breach, or severe fun fatigue

> **A short soak cannot return PASS.** Everything this protocol exists to detect
> — slow leaks, fatigue, late-appearing edge cases — is by definition invisible
> early, so a session that ended before the checkpoints it was built around has
> not shown stability; it has shown nothing yet. Record `NOT ASSESSED — reached
> T+[N] of [duration]; checkpoints [list] not reached`. Ranks **above both pass
> values** and **below FAIL**: a crash observed at T+20 is a real finding no
> matter how short the run, and must not be demoted behind the run's length.
> The same applies when the build crashed for reasons unrelated to the soak, when
> no memory instrumentation was available (nothing was measured, so "no leaks
> detected" means "no leaks could have been detected"), or when the protocol was
> written but never executed — a protocol document is not a result.

---

## 6. Write Output

Save the protocol to `docs/godot/rapporti/soak-test-[date]-[duration].md` (create the folder if missing), then summarize
how to run it.

- A protocol is not a result: a human observer plays and records. Do not claim a soak was run by writing it.
- Match duration to the game's session length; the first soak uses `all` focus.
