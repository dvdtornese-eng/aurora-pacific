---
name: ccgs-test-flakiness
description: "Finds intermittently failing tests from repeated runs or CI logs, explains the likely cause and the fix; use when a check passes and fails on the same code."
---

# Test Flakiness Detection

> Project rules win: CLAUDE.md, .claude/REGOLE-AGENTI.md and the fixed agents come first; do not stop to ask for confirmations already given.

A flaky test is one that sometimes passes and sometimes fails without any code
change. Flaky tests are worse than no tests in some ways — they train the team
to ignore red CI runs, masking genuine failures. This skill identifies them,
explains likely causes, and recommends how to fix each one.

**Output:** `docs/godot/rapporti/flakiness-[date].md`

**Never skip, disable, quarantine or loosen a test to get a green run** (REGOLE-AGENTI rule 7). A flaky test is fixed
at its root; a wrong check is corrected and reported.

---

## 1. Locate Test Result Data

- A log path, if given.
- GitHub Actions: `gh run list`, `gh run view <id> --log` (read only: never cancel or rerun other people's runs).
- Local repeated runs of the project's own checks (`prova.mjs`, `strumenti/prova-*.mjs`, one browser test at a time).
- Godot: GUT / gdUnit4 JUnit XML (`reports/`, `test-results/`).

No result history → **`NOT ASSESSED — NO DATA`**: run the suite at least 3 times on the same commit and keep the logs.

---

## 2. Parse Test Results

- **JUnit XML:** `<testcase name=` for names, `<failure` / `<error` for failures, `classname` + `name` as identifier.
- **Plain logs:** pass/fail lines next to test names (read the script to learn its wording; also the exit code).

Build a table: `test_id → [run1_result, run2_result, run3_result, ...]`, noting each run's commit and machine.

---

## 3. Identify Flaky Tests

A test is **flaky** if it appears in the result history with both PASS and
FAIL outcomes across runs with no code changes between them.

Flakiness thresholds:
- **High flakiness**: Fails in >25% of runs — fix immediately
- **Moderate flakiness**: Fails in 5–25% of runs — investigate and fix soon
- **Low/suspected flakiness**: Fails in 1–5% of runs — monitor; may be
  genuinely rare failure

**With fewer than 3 runs, every finding is *suspected*, whatever its fail rate.**
One failure in two runs reads as 50%, but it is one data point: label it suspected and say that more run data is needed.
The tiers above apply from 3 runs up.

For each flaky test, classify the likely cause:

### Cause classification

| Cause | Symptoms | Fix direction |
|-------|----------|---------------|
| **Timing / async** | Fails after awaiting signals or timers; pass rate correlates with system load | Add explicit await/synchronisation; avoid time-based delays |
| **Order dependency** | Fails when run after specific other tests; passes in isolation | Add proper setup/teardown; ensure test isolation |
| **Random seed** | Fails intermittently with no pattern; involves RNG | Pass explicit seed; don't use `randf()` / `Math.random()` in tests |
| **Resource leak** | Fails more often later in a test run | Fix cleanup in teardown; check orphan nodes (Godot) or unclosed browser pages / servers |
| **External state** | Fails when a file, scene, or global exists from a prior test | Isolate test from file system; use in-memory mocks |
| **Floating point** | Fails on comparisons like `== 0.5` | Use epsilon comparison (`is_equal_approx`, a tolerance) |
| **Scene/page load race** | Fails when scenes are not yet ready | Await one frame after instantiation; use `await get_tree().process_frame` |

Use Grep to check the test file for timing calls, random numbers, global state access,
or equality comparisons on floats to narrow down the cause.

---

## 4. Recommend Action

- **High:** fix now; state the cause and the specific fix.
- **Moderate:** name the likely cause and suggested fix; fix soon.
- **Low/suspected:** collect more runs before acting; list as "suspected".

---

## 5. Report

```
## Flakiness Detection Results

**Runs analysed**: [N]
**Tests tracked**: [N]

### Flaky Tests Found

| Test | System | Fail Rate | Confidence | Likely Cause | Recommendation |
|------|--------|-----------|------------|--------------|----------------|
| [test_name] | [system] | [N]% | confirmed | Timing | Fix async now |
| [test_name] | [system] | [N]% | confirmed | Float comparison | Fix: use epsilon compare |
| [test_name] | [system] | [N]% | suspected (fewer than 3 runs) | Order dependency | Collect more runs before acting |

### Clean Tests (no flakiness detected)

[N] tests ran across [N] runs with consistent results — no flakiness detected.

### Data Limitations

[Note if fewer than 5 runs were available — fewer runs = less statistical confidence]
```

---

Save it to `docs/godot/rapporti/flakiness-[date].md` (create the folder if missing). Verdict: **COMPLETE** — flakiness
report written (or `NOT ASSESSED — NO DATA`).

- **Never delete test files.**
- A fixed flaky test leaves its automatic check green, not removed.
