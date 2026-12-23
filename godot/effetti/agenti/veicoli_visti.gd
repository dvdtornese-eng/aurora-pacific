class_name VeicoliVisti
extends Node3D
## Carri, jeep e mezzi da sbarco degli agenti, tutti insieme: un MultiMesh per modello e uno per le scie sull'acqua. Legge i mezzi della
## partita e non decide niente.

const POSTI: int = 24          ## per modello
const SCIA := Vector2(13.0, 110.0)          ## m, larga e lunga
const IN_CORSA: float = 2.0    ## m/s: sotto non lascia scia

var _mm: Dictionary[StringName, MultiMesh] = {}
var _scie: MultiMesh
var _niente: Transform3D = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)


func _process(_delta: float) -> void:
	var p: Partita = Sessione.partita
	if p == null:
		visible = false
		return
	visible = true
	position = -Mondo.origine              # il mondo si sposta attorno a chi gioca
	var quanti: Dictionary[StringName, int] = {}
	var scie: int = 0
	for m: Mezzo in p.altri:
		if not m.tipo in TipiAgenti.LEGGERI:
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
		if m.tipo == TipiAgenti.DA_SBARCO and m.vivo and m.vel.length() > IN_CORSA and scie < POSTI:
			_scia(scie, m)
			scie += 1
	for tipo: StringName in _mm:
		_mm[tipo].visible_instance_count = quanti.get(tipo, 0)
	if _scie != null:
		_scie.visible_instance_count = scie


func _scia(i: int, m: Mezzo) -> void:
	if _scie == null:
		_scie = MultiMesh.new()
		_scie.transform_format = MultiMesh.TRANSFORM_3D
		_scie.use_custom_data = true
		_scie.mesh = BattagliaSfondo._quadro_scia(BattagliaSfondo.SCIA)
		_scie.instance_count = POSTI
		for n: int in POSTI:
			_scie.set_instance_custom_data(n, Color(n * 7.31, 0.0, 0.0, 0.0))
		_nodo(_scie)
	var via: Vector3 = Vector3(m.vel.x, 0.0, m.vel.z).normalized()
	var base: Basis = Basis(Vector3(-via.z, 0.0, via.x), Vector3.UP, -via) * Basis.from_scale(Vector3(SCIA.x, 1.0, SCIA.y))
	_scie.set_instance_transform(i, Transform3D(base, Vector3(m.pos.x, 0.8, m.pos.z) + via * 6.0))


func _di(tipo: StringName) -> MultiMesh:
	if _mm.has(tipo):
		return _mm[tipo]
	var mm: MultiMesh = BattagliaSfondo.multimesh(String(tipo), POSTI)
	if mm == null:
		return null
	_nodo(mm)
	_mm[tipo] = mm
	return mm


func _nodo(mm: MultiMesh) -> void:
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-60000.0, -500.0, -60000.0), Vector3(120000.0, 12000.0, 120000.0))
	add_child(n)
	mm.visible_instance_count = 0
