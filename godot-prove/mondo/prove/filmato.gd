class_name Filmato
extends Node
## Un breve filmato della scena di prova: cinque inquadrature in movimento, tutte rese dal motore. Si registra con
##   strumenti/scatta.sh --profilo=high --res 1920x1080 --passo 30 --uscita /tmp/filmato.avi
## Posizioni, ore e tempi sono scritti qui sotto; la camera segue un corsaro del gioco (F4U) o una nave. Solo una prova della
## grafica: il volo è una curva disegnata, non il modello di volo.

const F4U := "res://modelli/f4u.glb"
const DISCO := "res://prove/disco_elica.gdshader"

var prova: Node
var _camera: Camera3D
var _aerei: Array[Node3D] = []


func gira(p: Node, camera: Camera3D) -> void:
	prova = p
	_camera = camera
	for i: int in 3:
		_aerei.append(_corsaro())
	await _stacco(6.15, 0.35, 0.1, 40.0)
	await _scena(6.0, _alba)
	await _stacco(9.6, 0.1, 0.0, 80.0)
	await _scena(7.0, _laguna)
	await _stacco(15.3, 0.7, 0.0, 120.0)
	await _scena(6.0, _nuvole)
	await _stacco(17.75, 0.45, 0.0, 160.0)
	prova.call(&"_posa_oggetto", {"modello": "portaerei", "pos": [600, 0, 300], "rot": [0, 62, 0], "galleggia": true, "lungo": 249.0, "largo": 29.0, "nodi": 28.0})
	prova.call(&"_posa_oggetto", {"modello": "fletcher", "pos": [250, 0, 20], "rot": [0, 62, 0], "galleggia": true, "lungo": 114.7, "largo": 12.0, "nodi": 28.0})
	await _scena(6.0, _flotta)


## cambia ora e tempo e lascia qualche fotogramma per assestare luce e ombre (la camera è già al posto della scena dopo)
func _stacco(ora: float, livello: float, foschia: float, tempo: float) -> void:
	Mondo.tempo = tempo
	Mondo.imposta(ora, livello, foschia)
	await get_tree().process_frame


func _scena(durata: float, regia: Callable) -> void:
	var t: float = 0.0
	while t < durata:
		regia.call(t, t / durata)
		await get_tree().process_frame
		t += get_process_delta_time()


func _alba(t: float, k: float) -> void:
	var avanti := Vector3(0.93, 0.0, -0.36).normalized()
	var base := Vector3(-3200, 34, -1600) + avanti * 105.0 * t
	_formazione(base, avanti, 6.0 * sin(t * 0.9), 16.0 - 8.0 * k)
	_guarda(base - avanti * (30.0 - 6.0 * k) + Vector3(-9.0 + 5.0 * k, 5.5, 6.0), base + avanti * 260.0 + Vector3(0, 26, 0), 52.0)


func _laguna(t: float, k: float) -> void:
	var a: float = lerpf(-2.72, -2.06, k)
	var centro := Vector3(2350, 0, -2850)
	var r: float = 2250.0
	var qui := centro + Vector3(cos(a) * r, 95.0 - 25.0 * sin(k * PI), -sin(a) * r)
	var dopo := centro + Vector3(cos(a + 0.03) * r, qui.y - 2.0 * cos(k * PI), -sin(a + 0.03) * r)
	var avanti := (dopo - qui).normalized()
	_formazione(qui, avanti, 24.0, 22.0)
	var fuori := (qui - centro) * Vector3(1, 0, 1)
	_guarda(qui + fuori.normalized() * 22.0 - avanti * lerpf(20.0, 4.0, k) + Vector3.UP * 7.0, qui + avanti * lerpf(26.0, 6.0, k) - fuori.normalized() * 30.0, 56.0)


func _nuvole(t: float, k: float) -> void:
	var avanti := Vector3(0.78, 0.05 * cos(k * 3.0), -0.62).normalized()
	var base := Vector3(-2560, 1640, 1560) + avanti * 120.0 * t
	_formazione(base, avanti, -14.0 + 34.0 * k, 26.0)
	var lato := avanti.cross(Vector3.UP).normalized()
	_guarda(base - avanti * 24.0 + lato * lerpf(-13.0, 9.0, k) + Vector3.UP * 5.0, base + avanti * 90.0, 58.0)


func _flotta(t: float, k: float) -> void:
	for a: Node3D in _aerei:
		a.visible = false
	var da := Vector3(980, 46, 640).lerp(Vector3(860, 30, 520), smoothstep(0.0, 1.0, k))
	_guarda(da, Vector3(480, 18, 210).lerp(Vector3(430, 14, 200), k), 50.0)


func _formazione(base: Vector3, avanti: Vector3, rollio: float, largo: float) -> void:
	var lato := avanti.cross(Vector3.UP).normalized()
	var posti: Array[Vector3] = [base, base - avanti * 20.0 + lato * largo - Vector3.UP * 2.0, base - avanti * 44.0 - lato * largo * 1.5 + Vector3.UP * 3.0]
	for i: int in _aerei.size():
		var a: Node3D = _aerei[i]
		a.visible = i < 2 or largo > 20.0
		a.global_position = posti[i] + Vector3(0, 0.5 * sin(Mondo.tempo * 1.3 + i * 2.0), 0)
		a.look_at(a.global_position + avanti, Vector3.UP)
		a.rotate_object_local(Vector3.BACK, -deg_to_rad(rollio + 2.0 * sin(Mondo.tempo * 0.8 + i)))


func _guarda(da: Vector3, verso: Vector3, campo: float) -> void:
	_camera.fov = campo
	_camera.look_at_from_position(da, verso, Vector3.UP)


func _corsaro() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.add_child((load(F4U) as PackedScene).instantiate())
	# l'elica in moto è un disco sfocato (effetto, non un modello): 4 m, sul muso
	var d := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(4.05, 4.05)
	d.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load(DISCO) as Shader
	d.material_override = m
	d.position = Vector3(0, 0, -4.72)
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(d)
	return n
