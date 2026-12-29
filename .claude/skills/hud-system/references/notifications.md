# Notification Stack

Reference for `skills/hud-system/SKILL.md` — VBoxContainer-based notification stack with auto-dismiss, GDScript.

> ← Back to [SKILL.md](../SKILL.md)

---
## 5. Notification System

Toast-style notifications appear for a short time then auto-dismiss. A `VBoxContainer` holds all visible toasts; a max-visible cap holds extra messages in a queue until a visible toast is dismissed.

### GDScript

```gdscript
## notification_stack.gd — attach to a VBoxContainer anchored to top-right corner
class_name NotificationStack
extends VBoxContainer

@export var notification_scene: PackedScene
@export var max_visible: int = 5
@export var auto_dismiss_time: float = 3.0

var _queue: Array[String] = []
var _active: Array[Control] = []

func _ready() -> void:
    # Connect to an EventBus signal, or call push() directly from code.
    EventBus.notification_requested.connect(push)

## Enqueue a new notification message.
func push(message: String) -> void:
    _queue.append(message)
    _flush_queue()

func _flush_queue() -> void:
    while _queue.size() > 0 and _active.size() < max_visible:
        _show_next()

func _show_next() -> void:
    var message: String = _queue.pop_front()
    var toast: Control = notification_scene.instantiate()

    # Expect the toast scene's Label at MarginContainer/MessageLabel (see the tree below)
    toast.get_node("MarginContainer/MessageLabel").text = message
    toast.modulate.a = 0.0
    add_child(toast)
    _active.append(toast)

    # Fade in
    var tween: Tween = create_tween()
    tween.tween_property(toast, "modulate:a", 1.0, 0.2)

    # Auto-dismiss timer
    var timer: Timer = Timer.new()
    timer.wait_time = auto_dismiss_time
    timer.one_shot  = true
    toast.add_child(timer)
    timer.timeout.connect(_dismiss.bind(toast))
    timer.start()

func _dismiss(toast: Control) -> void:
    _active.erase(toast)

    var tween: Tween = toast.create_tween()
    tween.tween_property(toast, "modulate:a", 0.0, 0.2)
    tween.finished.connect(func() -> void:
        toast.queue_free()
        _flush_queue()  # Show next queued message if any
    )
```

**Toast scene structure:**

```
ToastNotification (PanelContainer)
└── MarginContainer
    └── MessageLabel (Label)
```

**EventBus signal needed:**

```gdscript
# autoloads/event_bus.gd
signal notification_requested(message: String)
```

---

