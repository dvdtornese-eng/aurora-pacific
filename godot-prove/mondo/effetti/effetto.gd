class_name Effetto
extends Node3D
## Un effetto del serbatoio: nodi fatti una volta, poi solo acceso, spostato e spento. L'immagine dipende solo dall'età.

var tipo: StringName
var ricetta: Dictionary
var nascita: float = 0.0
var attivo: bool = false
var particelle: int = 0
var luce: OmniLight3D = null
## il tempo degli effetti grandi scorre più piano (scala^0.25)
var passo: float = 1.0
var _strati: Array[MeshInstance3D] = []


func costruisci(p_tipo: StringName, p_ricetta: Dictionary) -> void:
	tipo = p_tipo
	ricetta = p_ricetta
	for s: Dictionary in ricetta["strati"]:
		var m := MeshInstance3D.new()
		m.mesh = s["maglia"]
		m.material_override = s["mat"]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.sorting_offset = s["ordine"]
		m.sorting_use_aabb_center = false
		m.position = s.get("posto", Vector3.ZERO) + Vector3.UP * float(s.get("alza", 0.0))
		add_child(m)
		_strati.append(m)
		particelle += int(s["n"])
	visible = false


func avvia(pos: Vector3, verso: Vector3, scala: float, t: float, suolo: float) -> void:
	var spinta := Vector3.ZERO
	var base := Basis.IDENTITY
	var v: Vector3 = verso.normalized()
	if tipo == &"tracciante" or tipo == &"vampa":
		# il nodo guarda verso il tiro (-Z)
		base = Basis.looking_at(v, Vector3.UP if absf(v.y) < 0.99 else Vector3.BACK)
	else:
		var piano := Vector3(v.x, 0.0, v.z)
		if piano.length() > 0.05:
			base = Basis.looking_at(piano.normalized(), Vector3.UP)
		if ricetta.has("spinta") and not v.is_equal_approx(Vector3.UP):
			spinta = v * float(ricetta["spinta"]) * sqrt(scala)
	transform = Transform3D(base.scaled(Vector3.ONE * scala), pos)
	passo = pow(maxf(scala, 0.1), -0.25)
	nascita = t - float(ricetta.get("preavviso", 0.0))
	for m: MeshInstance3D in _strati:
		m.set_instance_shader_parameter(&"spinta", spinta)
		m.set_instance_shader_parameter(&"suolo", suolo)
	attivo = true
	visible = true


## restituisce l'età (secondi di effetto) e scrive gli shader
func aggiorna(t: float) -> float:
	var eta: float = (t - nascita) * passo
	for m: MeshInstance3D in _strati:
		m.set_instance_shader_parameter(&"eta", eta)
	return eta


func finito(eta: float) -> bool:
	return eta > float(ricetta["vita"])


func ferma() -> void:
	attivo = false
	visible = false
