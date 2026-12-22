---
name: ccgs-playtest-report
description: "Turns playtest notes or player feedback into a structured report with routed findings, or gives a blank template; use after someone has played the game."
---

# Playtest Report

> Project rules win: CLAUDE.md, .claude/REGOLE-AGENTI.md and the fixed agents come first; do not stop to ask for confirmations already given.

## Phase 1: Choose Mode

- `new` → output a blank template (Phase 2A). Nothing to route or save.
- `analyze [path]` → read raw notes (or messages from the player) and fill in the template with structured findings.
- Notes given without a mode → analyze; nothing given → new.

No notes to analyze → **`NOT ASSESSED — NO DATA`**: never invent observations. Fields the notes do not cover stay
`NOT ASSESSED`. The repository is public: no names, emails or other personal data — identify testers by device or ID.

---

## Phase 2A: New Template Mode

Generate this template and output it to the user:

```markdown
# Playtest Report

## Session Info
- **Date**: [Date]
- **Build**: [Version/Commit]
- **Duration**: [Time played]
- **Tester**: [Name/ID]
- **Platform**: [iPhone portrait/landscape / iPad / Mac]
- **Input Method**: [Touch / Mouse+keyboard / Gamepad]
- **Session Type**: [First time / Returning / Targeted test]

## Test Focus
[What specific features or flows were being tested]

## First Impressions (First 5 minutes)
- **Understood the goal?** [Yes/No/Partially]
- **Understood the controls?** [Yes/No/Partially]
- **Emotional response**: [Engaged/Confused/Bored/Frustrated/Excited]
- **Notes**: [Observations]

## Gameplay Flow
### What worked well
- [Observation 1]

### Pain points
- [Issue 1 -- Severity: High/Medium/Low]

### Confusion points
- [Where the player was confused and why]

### Moments of delight
- [What surprised or pleased the player]

## Bugs Encountered
| # | Description | Severity | Reproducible |
|---|-------------|----------|-------------|

## Feature-Specific Feedback
### [Feature 1]
- **Understood purpose?** [Yes/No]
- **Found engaging?** [Yes/No]
- **Suggestions**: [Tester suggestions]

## Quantitative Data (if available)
- **Deaths**: [Count and locations]
- **Time per area**: [Breakdown]
- **Items used**: [What and when]
- **Features discovered vs missed**: [List]

## Overall Assessment
- **Would play again?** [Yes/No/Maybe]
- **Difficulty**: [Too Easy / Just Right / Too Hard]
- **Pacing**: [Too Slow / Good / Too Fast]
- **Session length preference**: [Shorter / Good / Longer]

## Top 3 Priorities from this session
1. [Most important finding]
2. [Second priority]
3. [Third priority]
```

In `new` mode, stop here with: Verdict: **COMPLETE** — blank template output; nothing saved.

---

## Phase 2B: Analyze Mode

Read the raw notes at the provided path. Cross-reference with `app-sorgenti/aurora-squadron/pacifico/DECISIONI-DAVIDE.md` and `docs/godot/`, reading only the sections you need (grep the headings). Fill in the template above with structured findings. Flag any playtest observations that conflict with design intent.

An observation that describes a defect — a crash, a framerate drop, a softlock,
something that plainly breaks rather than plays badly — goes in the **Bugs
Encountered** table, not under Gameplay Flow → Pain points, and is routed as a
bug in Phase 3. Pain points are for how the game feels to play.

---

## Phase 3: Action Routing

Categorize all findings into four buckets:

- **Design changes needed** — fun issues, player confusion, broken mechanics, observations that conflict with the intended experience
- **Balance adjustments** — numbers feel wrong, difficulty too spiked or too flat
- **Bug reports** — clear implementation defects that are reproducible
- **Polish items** — not blocking progress, but friction or feel issues for later

Present the categorized list, then route:

- **Design changes:** check the decision in `DECISIONI-DAVIDE.md` before changing anything.
- **Balance adjustments:** run the `ccgs-balance-check` skill before tuning values.
- **Bugs:** hand to the agent that owns the file; every fixed defect leaves an automatic check (REGOLE-AGENTI rule 6).
- **Polish items:** list them in the report.

---

## Phase 4: Save Report

Save to `docs/godot/rapporti/playtest-[date]-[testerID].md` (create the folder if missing).

Verdict: **COMPLETE** — playtest report generated. Act on the highest-priority finding category first.
