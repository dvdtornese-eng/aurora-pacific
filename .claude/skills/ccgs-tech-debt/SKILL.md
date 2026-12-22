---
name: ccgs-tech-debt
description: "Scans, records and prioritizes technical debt in a register; use after a large change or when deciding what structural cleanup to do next."
---

# Tech Debt

> Project rules win: CLAUDE.md, .claude/REGOLE-AGENTI.md and the fixed agents come first; do not stop to ask for confirmations already given.

The register is `docs/godot/rapporti/tech-debt-register.md`. It holds conscious structural debt, not defects: a defect
is fixed now with an automatic check (REGOLE-AGENTI rule 6).

## Phase 1: Choose Mode

- `scan` (default) — Scan the codebase for tech debt indicators
- `add` — Add a new entry
- `prioritize` — Re-prioritize the existing register
- `report` — Summarize current debt status

---

## Phase 2A: Scan Mode

Search the **code root** (`app-sorgenti/aurora-squadron/pacifico/src/`, `app-sorgenti/aurora-squadron/pacifico/strumenti/`, and the folder holding `project.godot` if present) for:

- `TODO` comments (count and categorize)
- `FIXME` comments (these are bugs disguised as debt)
- `HACK` comments (workarounds that need proper solutions)
- `@deprecated` markers (also the Italian `DA VERIFICARE`)
- Duplicated code blocks (similar patterns in multiple files)
- Files over 500 lines (potential god objects)
- Functions over 50 lines (potential complexity)

Categorize each finding:

- **Architecture Debt**: Wrong abstractions, missing patterns, coupling issues
- **Code Quality Debt**: Duplication, complexity, naming, missing types
- **Test Debt**: Missing tests, flaky tests, untested edge cases
- **Documentation Debt**: Missing docs, outdated docs, undocumented APIs
- **Dependency Debt**: Outdated packages, deprecated APIs, version conflicts
- **Performance Debt**: Known slow paths, unoptimized queries, memory issues

**Before presenting anything, establish that there was something to scan.**
Count the source files the scan actually covered. If
that count is **zero** — the code root is absent, or holds no source files — report:

> **NOT ASSESSED — no source files to scan.** The code root contains no code, so
> "no debt indicators found" would be a statement about an empty search, not
> about the codebase. Run this once implementation is under way.

and stop. Do not write to the register and do not emit a COMPLETE verdict.

The distinction is the whole point of the scan: **zero findings over 400 files
is a clean codebase; zero findings over zero files is no information at all.**
Rendering both as "COMPLETE — scan findings written to register" reads as the
first. State the denominator whenever findings are reported,
including when it is large and the count is genuinely zero.

Update the register, never overwriting it (create it if missing). **Match before appending:** a finding with the same file
and kind of debt as an existing `Open` entry updates that entry. An `Open` entry whose pattern is no longer in its file
becomes `Resolved [date]`. Verdict: **COMPLETE** — scan findings written to register.

---

## Phase 2B: Add Mode

From the request take description, files, **category** (Architecture, Code Quality, Test, Documentation, Dependency,
Performance), **effort** (`S` under 1 day, `M` 1–3 days, `L` 3–7 days, `XL` over 1 week) and **impact** if never fixed
(`Low` / `Med` / `High` / `Critical`). Unknown values are `—`, not guessed. Match before appending, as above.
Verdict: **COMPLETE** — entry added to register.

---

## Phase 2C: Prioritize Mode

Read the debt register at `docs/godot/rapporti/tech-debt-register.md`. If it does not exist:
Verdict: **NOT ASSESSED** — no register at `docs/godot/rapporti/tech-debt-register.md`; run
scan mode first. Stop.

Score each item from its own columns: `impact ÷ effort`, with Impact `Low` 1,
`Med` 2, `High` 3, `Critical` 4 and Effort `S` 1, `M` 2, `L` 3, `XL` 4, rounded to
one decimal and written to Priority. Higher scores first; ties go to the older
`Added` date. An item whose Impact or Effort is `—` gets no score: list it after
the scored items as "not scored — [column] not judged" rather than guessing one.

Re-sort the register by priority score and recommend which to do next.

Write the updated register. Verdict: **COMPLETE** — register re-prioritized and saved.

---

## Phase 2D: Report Mode

Read the debt register. If it does not exist: Verdict: **NOT ASSESSED** — no
register to report on; run scan mode first. Stop.

Generate summary statistics:

- Open items by category, and total estimated fix effort for them
- Items added and items resolved in the last 14 days, from each entry's
  `Added` date and its `Resolved [date]` status
- Trending direction (growing / stable / shrinking) — added vs resolved in that window

Flag any items that have been in the register for more than 6 weeks.

Output the report to the user. This mode is read-only — no files are written. Verdict: **COMPLETE** — debt report generated.

---

## Register Format

```markdown
## Technical Debt Register
Last updated: [Date]
Total items: [N] | Estimated total effort: [T-shirt sizes summed]

| ID | Category | Description | Files | Effort | Impact | Priority | Status | Added |
|----|----------|-------------|-------|--------|--------|----------|--------|-------|
| TD-001 | [Cat] | [Description] | [files] | [S/M/L/XL] | [Low/Med/High/Critical] | [Score] | [Open / Resolved YYYY-MM-DD / Accepted — reason] | [YYYY-MM-DD] |
```

- **ID** — `TD-` and three digits, one above the highest in the register; never reused.
- **Description** — what the debt is and WHY it was accepted (deadline, prototype, missing info).
- **Files** — affected paths, comma-separated; `—` when none single.
- **Priority** — the score prioritize writes; `—` until it runs.
- Items older than 6 weeks without action are either fixed or accepted with a documented reason.
