---
name: ccgs-asset-audit
description: "Audits game assets against size budgets, formats, naming, credits, orphans and missing files; use before a release or after adding models, textures or audio."
---

# Asset Audit

> Project rules win: CLAUDE.md, .claude/REGOLE-AGENTI.md and the fixed agents come first; do not stop to ask for confirmations already given.

Measure with `stat`, `file`, `od`, `wc`, `du`. **If you cannot take a measurement, the cell is `NOT ASSESSED`, never an
estimate.** A size budget table filled from guesses looks like evidence.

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

## Phase 1: Read Standards

Size budgets and format rules come from `app-sorgenti/aurora-squadron/pacifico/REGOLE-GRAFICA.md` (§1, per-frame and download budgets; grep the
headings, do not read it whole), `app-sorgenti/aurora-squadron/pacifico/CLAUDE.md` and `app-sorgenti/aurora-squadron/pacifico/DECISIONI-DAVIDE.md`. If none states a budget for an
asset type, its Size rows are `NOT ASSESSED — no size budget set`.

---

## Phase 2: Scan Asset Directories

Web game: `app-sorgenti/aurora-squadron/pacifico/src/modelli/`, `app-sorgenti/aurora-squadron/pacifico/src/audio/`, `app-sorgenti/aurora-squadron/pacifico/src/musica/`, `app-sorgenti/aurora-squadron/pacifico/src/font/`, `app-sorgenti/aurora-squadron/pacifico/public/`. Godot port:
the asset folders under the directory holding `project.godot` (none found → say so). `[category]` argument narrows the scan.

The files matched are `Total assets scanned`. If there are none, the checks on scanned files — Naming, Size, Format,
Orphaned — are `NOT ASSESSED — no assets under <asset root>`; the missing-asset search still runs.

---

## Phase 3: Run Compliance Checks

**Naming conventions:** check names only against a rule the project states (never propose renaming files code already
loads without one); otherwise Naming is `NOT ASSESSED — no naming rule`. Default for new Godot assets, if adopted:
lowercase with underscores, `[category]_[name]_[variant]_[size].[ext]`.

**File standards:**
- Textures: Power-of-two dimensions, correct format (PNG for UI, compressed for 3D), within size budget
- Audio: Correct sample rate, format (OGG for SFX, OGG/MP3 for music), within duration limits.
  `file` reports an audio file's format and sample rate but not its length, and no
  tool above does; a duration budget is therefore
  `NOT ASSESSED — duration not measurable here`, naming the files it covers.
- Data: Valid JSON/YAML, schema-compliant

**Orphaned assets:** Search the code root for references to each asset file. Flag any with no references.

**Credits:** every resource must be listed in `CREDITS.md` (root or game folder); unlisted ones are Format violations
of kind "not credited". Fonts and libraries stay local (no CDN).

**Missing assets:** Search the code root for asset references and verify the files exist.

Both searches need code: if the code root holds no source files, Orphaned and
Missing are `NOT ASSESSED — no code to search`. In Godot also search scenes and resources
(`.tscn`, `.tres`, `uid://`): an asset no code names may still be in use. Paths built at run time are not orphans.

---

## Phase 4: Output Audit Report

```markdown
# Asset Audit Report -- [Category] -- [Date]

## Summary
- **Total assets scanned**: [N]
- **Naming violations**: [N]
- **Size violations**: [N]
- **Format violations**: [N]
- **Orphaned assets**: [N]
- **Missing assets**: [N]
- **Sections not assessed**: [none | each section and why]

## Naming Violations
| File | Expected Pattern | Issue |
|------|-----------------|-------|

## Size Violations
| File | Budget | Actual | Overage |
|------|--------|--------|---------|

## Format Violations
| File | Expected Format | Actual Format |
|------|----------------|---------------|

## Orphaned Assets (no code references found)
| File | Last Modified | Size | Recommendation |
|------|-------------|------|---------------|

## Missing Assets (referenced but not found)
| Reference Location | Expected Path |
|-------------------|---------------|

## Recommendations
[Prioritized list of fixes, one per violation, each naming the change — the
target resolution or compression for a size violation, the corrected name for a
naming violation, the target format for a format violation]

## Verdict: [NOT ASSESSED / COMPLIANT / WARNINGS / NON-COMPLIANT]
```

Choose the verdict by the findings, first match wins:
- **NON-COMPLIANT** — any size violation, or any asset that code references but that does not exist
- **WARNINGS** — only naming, format or orphaned-asset findings
- **NOT ASSESSED** — the audit did not cover its scope: no data at all (the path
  above), zero assets scanned, or any section `NOT ASSESSED` — name which. It
  ranks below the two finding verdicts, because a measured violation is more
  actionable than a gap, and above COMPLIANT
- **COMPLIANT** — at least one asset scanned, every section assessed, no findings

This skill changes no asset. Save the report to `docs/godot/rapporti/asset-audit-[date].md` (create the folder if missing).

---

## Phase 5: Next Steps

- Fix naming and format violations; delete orphaned assets only after manual review.
- Model checks already in the build (`controlla-modelli.mjs`, `controlla-origine-modelli.mjs`) win over this audit.
