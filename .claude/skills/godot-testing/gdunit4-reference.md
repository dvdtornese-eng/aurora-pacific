# gdUnit4 Quick Reference

gdUnit4 is a testing framework for Godot 4.x. All examples target Godot 4.3+.

---

## Installation

**Option A — AssetLib (editor)**

1. Open the Godot editor, go to **AssetLib**
2. Search for "gdUnit4"
3. Download and install — this creates `addons/gdUnit4/`
4. Enable in **Project > Project Settings > Plugins** (**Project Settings > Addons > Plugins** on 4.8)

**Option B — git submodule**

```bash
git submodule add https://github.com/MikeSchulze/gdUnit4.git addons/gdUnit4
```

Then enable the plugin in **Project > Project Settings > Plugins** (**Project Settings > Addons > Plugins** on 4.8).

---

## File Conventions


| Convention   | Rule                                                                  |
|--------------|-----------------------------------------------------------------------|
| File name    | Any; suites are found by `extends GdUnitTestSuite` (generated: `*_test.gd`) |
| Class        | `extends GdUnitTestSuite`                                             |
| Test method  | Must start with `func test_`                                          |

```gdscript
# tests/unit/test_health_component.gd
extends GdUnitTestSuite

func test_example() -> void:
    assert_that(1 + 1).is_equal(2)
```


---

## Lifecycle


```
before()
  for each test:
    before_test()
      test_*()
    after_test()
after()
```

```gdscript
extends GdUnitTestSuite

func before() -> void:
    # Runs once before ALL tests in this file
    pass

func after() -> void:
    # Runs once after ALL tests in this file
    pass

func before_test() -> void:
    # Runs before EACH test — set up fresh state here
    pass

func after_test() -> void:
    # Runs after EACH test — manual cleanup if needed
    pass
```


---

## Memory Management

### GDScript — `auto_free()`

Registers any `Object` for automatic freeing after the test. Does NOT add it to the scene tree.

```gdscript
func before_test() -> void:
    _health = auto_free(HealthComponent.new())
    add_child(_health)  # add manually if needed in the tree
```

## Assertions API — GDScript

All assertions start with `assert_that(value)` and chain fluently.

### Values

```gdscript
assert_that(value).is_equal(expected)
assert_that(value).is_not_equal(expected)
assert_that(value).is_null()
assert_that(value).is_not_null()
assert_that(value).is_true()
assert_that(value).is_false()
assert_that(value).is_same(other)          # reference equality
assert_that(value).is_not_same(other)
```

### Numbers

```gdscript
assert_that(n).is_greater(x)
assert_that(n).is_greater_equal(x)
assert_that(n).is_less(x)
assert_that(n).is_less_equal(x)
assert_that(n).is_between(low, high)        # inclusive
assert_that(n).is_equal_approx(expected, margin)
assert_that(n).is_negative()
assert_that(n).is_zero()
```

### Strings

```gdscript
assert_that(str).is_equal(expected)
assert_that(str).contains("substring")
assert_that(str).not_contains("substring")
assert_that(str).starts_with("prefix")
assert_that(str).ends_with("suffix")
assert_that(str).is_empty()
assert_that(str).is_not_empty()
assert_that(str).has_length(n)
```

### Arrays

```gdscript
assert_that(arr).is_equal([1, 2, 3])
assert_that(arr).contains([2, 3])           # subset check
assert_that(arr).not_contains([4])
assert_that(arr).contains_exactly([1, 2, 3]) # same elements, same order
assert_that(arr).contains_exactly_in_any_order([3, 1, 2])
assert_that(arr).is_empty()
assert_that(arr).is_not_empty()
assert_that(arr).has_size(n)
```

### Signals

```gdscript
func test_signal() -> void:
    var monitor := monitor_signals(_health)
    _health.take_damage(10)

    # is_emitted() waits for the signal (default timeout 2000 ms), so await it.
    await assert_signal(monitor).is_emitted("health_changed")
    await assert_signal(monitor).is_emitted("health_changed", [100, 90])  # with these args
    await assert_signal(monitor).wait_until(500).is_not_emitted("died")
```

---

## Mocking API — GDScript

```gdscript
# Create a mock (all methods stubbed to return null/defaults)
var mock_health = mock(HealthComponent)

# Stub a return value
do_return(75).on(mock_health).get_health()
do_return(false).on(mock_health).is_dead()

# Stub a property getter
# (use a method wrapper or spy pattern for property stubs)

# Verify a method was called
_player.health = mock_health
_player.receive_hit(10)

verify(mock_health).take_damage(10)
verify(mock_health, 1).take_damage(10)           # called exactly once
verify_no_interactions(mock_health)              # use before any calls

# Spy — wraps a real object, keeps real behavior, but tracks calls
var spy_health = spy(HealthComponent.new())
add_child(auto_free(spy_health))
spy_health.take_damage(10)

assert_that(spy_health.current_health).is_equal(90)  # real method ran
verify(spy_health).take_damage(10)               # call was tracked
```

---

## CLI Commands

The plugin ships `addons/gdUnit4/runtest.sh` / `runtest.cmd` (set `GODOT_BIN` first), which run `res://addons/gdUnit4/bin/GdUnitCmdTool.gd`.

```bash
export GODOT_BIN=/path/to/godot
./addons/gdUnit4/runtest.sh -a res://tests
```

gdUnit4 refuses to run under `--headless` (exit code 103) unless you pass `--ignoreHeadlessMode`; tests that send input events do not work headless.

### Common CLI flags

| Flag                          | Description                                          |
|-------------------------------|------------------------------------------------------|
| `-a, --add <path>`            | Test directory or suite to run                       |
| `-i, --ignore <suite[:test]>` | Skip a suite or a single test                        |
| `-c, --continue`              | Keep running after the first failure                 |
| `-rd, --report-directory <path>` | Output directory for HTML/XML reports             |
| `-rc, --report-count <n>`     | Number of reports to keep                            |
| `--ignoreHeadlessMode`        | Allow a `--headless` run                             |

### Minimal headless invocation

Never add `-d`: with a test file that does not parse, the run can hang at a `debug>` prompt. Prefer the **godot-unit-tests** skill.

```bash
godot --headless --path . \
  -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  -a res://tests \
  -rd ./reports \
  --ignoreHeadlessMode
```

### Exit codes

| Code | Meaning                          |
|------|----------------------------------|
| 0    | All tests passed                 |
| 100  | One or more tests failed or errored |
| 101  | Passed with warnings             |
| 103  | Headless mode refused            |
| 104  | Godot version not supported by the installed gdUnit4 |
