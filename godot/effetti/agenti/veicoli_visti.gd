class_name VeicoliVisti
extends Node3D
## Carri e jeep degli agenti, tutti insieme: un MultiMesh per modello. Legge i mezzi a terra della partita e non decide niente.

const MODELLI: Array[StringName] = [&"sherman", &"ha_go", &"chi_ha", &"jeep"]
const POSTI: int = 24          ## per modello

var _mm: Dictionary[StringName, MultiMesh] = {}
var _niente: Transform3D = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)


func _process(_delta: float) -> void:
	var p: Partita = Sessione.partita
	if p == null:
		visible = false
		return
	visible = true
	position = -Mondo.origine              # il mondo si sposta attorno a chi gioca
	var quanti: Dictionary[StringName, int] = {}
	for m: Mezzo in p.altri:
		if not m.tipo in MODELLI:
			continue
		var mm: MultiMesh = _di(m.tipo)
		var n: int = quanti.get(m.tipo, 0)
		if mm == null or n >= POSTI:
			continue
		var base: Basis = Basis(m.assetto).scaled(Vector3.ONE * BattagliaSfondo.GRANDI_A_TERRA)
		if not m.vivo:                      # il relitto resta storto e più basso
			base = base.rotated(base.z.normalized(), 0.4).scaled(Vector3(1.0, 0.7, 1.0))
		mm.set_instance_transform(n, Transform3D(base, m.pos))
		quanti[m.tipo] = n + 1
	for tipo: StringName in _mm:
		_mm[tipo].visible_instance_count = quanti.get(tipo, 0)


func _di(tipo: StringName) -> MultiMesh:
	if _mm.has(tipo):
		return _mm[tipo]
	var mm: MultiMesh = BattagliaSfondo.multimesh(String(tipo), POSTI)
	if mm == null:
		return null
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-60000.0, -500.0, -60000.0), Vector3(120000.0, 12000.0, 120000.0))
	add_child(n)
	mm.visible_instance_count = 0
	_mm[tipo] = mm
	return mm
