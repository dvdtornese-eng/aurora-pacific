class_name Sipario
extends CanvasLayer
## Il nero fra una scena e l'altra: copre il caricamento, così non si vede mai una scena a metà.

const SECONDI: float = 0.35

var _moto: Tween

@onready var _nero: ColorRect = $Nero


func chiudi() -> void:
	await _porta(1.0)


func apri() -> void:
	await _porta(0.0)


func _porta(alfa: float) -> void:
	if _moto != null and _moto.is_valid():
		_moto.kill()
	_nero.visible = true
	_nero.mouse_filter = Control.MOUSE_FILTER_STOP if alfa > 0.5 else Control.MOUSE_FILTER_IGNORE
	_moto = create_tween().set_ignore_time_scale(true)
	_moto.tween_property(_nero, "modulate:a", alfa, SECONDI)
	await get_tree().create_timer(SECONDI, true, false, true).timeout
	_nero.visible = alfa > 0.5
