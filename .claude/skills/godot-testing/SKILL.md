---
name: godot-testing
description: "Use when writing tests for Godot projects — TDD workflow with GUT and gdUnit4, GDScript"
---

# Godot Testing

This skill covers test-driven development (TDD) for Godot 4.3+ projects using GUT (Godot Unit Testing) and gdUnit4. It includes framework selection, full RED-GREEN-REFACTOR examples, test structure and common testing patterns. To run the tests and judge the result use **godot-unit-tests**.

> **Related skills:** **godot-unit-tests** to run the tests, **godot-headless-harness** for checks without a framework.

## Framework Selection

| Feature            | GUT                        | gdUnit4                        |
|--------------------|----------------------------|--------------------------------|
| Editor integration | Built-in GUT panel         | Built-in inspector + panel     |
| Mocking            | `double()` / `stub()`      | `mock()` / `spy()`             |
| Scene testing      | `add_child_autofree()`     | `auto_free()` + scene runner   |
| CLI                | `gut_cmdln.gd`             | `bin/GdUnitCmdTool.gd`         |

**Rule of thumb:** use what is already under `addons/`; for a new GDScript project GUT is enough. Pick the release made for Godot 4.8 `[DA VERIFICARE]`.

---

## TDD Workflow: RED-GREEN-REFACTOR

The standard Test-Driven Development cycle: write a failing test (RED), write minimal code to pass (GREEN), then refactor without breaking the test. Each step has its own discipline — don't skip RED (you'll write tests that pass trivially), and don't skip REFACTOR (technical debt compounds).

> See [references/tdd-workflow.md](references/tdd-workflow.md) for a worked GDScript example walking through all three steps on a HealthComponent.

---

## Test Directory Structure

```
res://
├── .gutconfig.json                       # GUT default config file (optional)
├── src/
│   └── components/
│       └── health_component.gd
└── tests/
    ├── unit/
    │   ├── test_health_component.gd      # GUT: test_ prefix (default -gprefix)
    └── integration/
        └── test_player_scene.gd
```

### Naming conventions

| Framework | GDScript file                        | Test method     |
|-----------|--------------------------------------|-----------------|
| GUT       | `test_*.gd`                          | `func test_*()` |
| gdUnit4   | any name (`*_test.gd` when generated) | `func test_*()` |

---

## Running Tests

Use the **godot-unit-tests** skill: it runs GUT or gdUnit4 headless and reads the real verdict (both can exit 0 without testing anything).

---

## Testing Patterns

Four common patterns: **scenes with nodes** (instantiate via `add_child` in `before_each`, free in `after_each`), **signal testing** (assert that emitting works and connect-then-emit fires), **mocking/doubling** (GUT `double()`, gdUnit4 `mock()`), **async** (await yields, signals, frames in tests).

> See [references/testing-patterns.md](references/testing-patterns.md) for full code on each pattern.

---

## Common Assertions

### GUT assertions

| Assertion                                    | Description                        |
|----------------------------------------------|------------------------------------|
| `assert_eq(actual, expected)`                | Equality                           |
| `assert_ne(actual, expected)`                | Not equal                          |
| `assert_true(value)`                         | Is truthy                          |
| `assert_false(value)`                        | Is falsy                           |
| `assert_null(value)`                         | Is null                            |
| `assert_not_null(value)`                     | Is not null                        |
| `assert_gt(actual, expected)`                | Greater than                       |
| `assert_lt(actual, expected)`                | Less than                          |
| `assert_gte(actual, expected)`               | Greater than or equal              |
| `assert_lte(actual, expected)`               | Less than or equal                 |
| `assert_has(collection, item)`               | Collection contains item           |
| `assert_does_not_have(collection, item)`     | Collection does not contain item   |
| `assert_string_contains(str, sub)`           | String contains substring          |
| `assert_almost_eq(actual, expected, margin)` | Float equality within margin       |
| `assert_signal_emitted(obj, signal_name)`    | Signal was emitted                 |
| `assert_signal_not_emitted(obj, signal_name)`| Signal was not emitted             |

### gdUnit4 assertions

`assert_that(v).is_equal(x)`, `.is_not_equal`, `.is_true`, `.is_false`, `.is_null`, `.is_not_null`, `.is_greater`, `.is_less`, `.is_between(a, b)`, `.is_equal_approx(x, margin)`, `.contains(...)`; signals: `await assert_signal(monitor).is_emitted("name")`. Full list in [gdunit4-reference.md](gdunit4-reference.md).

---

## What NOT to Test

Avoid testing things that add noise without catching real bugs:

- **Godot engine internals** — do not assert that `Node.add_child()` works or that `@export` variables show up in the editor
- **Private implementation details** — test behavior through the public API; if a refactor breaks a test that covers only private state, the test is wrong
- **Visual/rendering output** — pixel-level rendering results are brittle; test the data driving the visuals instead
- **Timing-sensitive floats without margins** — use `assert_almost_eq` for physics values
- **One-liners that wrap a built-in** — a property getter that just returns a field needs no test
- **Every possible invalid input** — test the documented contract, not every imaginable misuse

---

## Checklist

- [ ] Each test file matches the naming convention for the chosen framework (GUT `test_*.gd`; gdUnit4 `*_test.gd`)
- [ ] Tests extend the correct base class (`GutTest` / `GdUnitTestSuite`)
- [ ] Nodes added to the scene tree use `add_child_autofree` or `auto_free` — never manual `queue_free()`
- [ ] Signals are watched before the action that triggers them
- [ ] Mocks/doubles are used for external dependencies, not for the unit under test
- [ ] Each test covers exactly one behavior (one logical assertion per test)
- [ ] Flaky async tests use explicit timeouts, not arbitrary sleep durations
- [ ] Tests pass before merging (RED is only acceptable while actively implementing)

References: [gut-reference.md](gut-reference.md), [gdunit4-reference.md](gdunit4-reference.md), [references/testing-patterns.md](references/testing-patterns.md), [references/tdd-workflow.md](references/tdd-workflow.md).
