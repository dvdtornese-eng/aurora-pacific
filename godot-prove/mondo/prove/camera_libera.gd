extends Camera3D
## Camera libera per guardare la scena a mano: WASD, Q/E giù/su, Maiusc veloce, tasto destro per girare,
## frecce su/giù cambiano l'ora, destra/sinistra il tempo atmosferico.

var _giro: Vector2 = Vector2.ZERO


func _ready() -> void:
	near = 0.5
	far = 60000.0
	position = Vector3(0, 120, 0)


func _input(e: InputEvent) -> void:
	var m := e as InputEventMouseMotion
	if m and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_giro -= m.relative * 0.003
		_giro.y = clampf(_giro.y, -1.5, 1.5)
		rotation = Vector3(_giro.y, _giro.x, 0)


func _process(delta: float) -> void:
	var v := Vector3.ZERO
	v.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	v.z = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	v.y = float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
	position += basis * v * delta * (900.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 120.0)
	var ora: float = float(Input.is_physical_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_DOWN))
	var liv: float = float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT))
	if ora != 0.0 or liv != 0.0:
		Mondo.imposta(clampf(Mondo.ora + ora * delta, 4.5, 21.0), clampf(Mondo.livello + liv * delta, 0.0, 3.0))
