class_name Scarichi
extends RefCounted
## Il bagliore caldo alla bocca dei collettori, di giorno e di notte (Davide, 1/1: «bagliori degli scarichi»). Un nodo figlio della
## vista, fatto una volta: sta fermo sull'aereo e lo disegna scarichi.gdshader. Dal gioco arrivano solo i cambi di regime
## (al minimo, in crociera, a tutta) e il motore fermo. Le fiammelle azzurre della notte restano quelle di LuciNotte.

const SHADER: Shader = preload("res://effetti/scarichi/scarichi.gdshader")
const NOME: StringName = &"Scarichi"
const VISTA_M: float = 450.0        ## oltre non si vede: sotto il pixel

static var _maglie: Dictionary[String, ArrayMesh] = {}
static var _materiale: ShaderMaterial


## il nodo di `v`, fatto alla prima chiamata; null per chi non ha un modello coi collettori
static func metti(v: VistaMezzo) -> MeshInstance3D:
	if v.has_meta(NOME):
		return v.get_meta(NOME)
	if not v is VistaAereo or v.scheda == null or v.sagoma or v.get_child_count() == 0 or (v.scheda.punti.get(&"scarichi", []) as Array).is_empty():
		return null
	var n := MeshInstance3D.new()
	n.name = NOME
	n.mesh = _maglia(v.scheda)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.visibility_range_end = VISTA_M
	n.visible = false
	v.add_child(n)
	v.set_meta(NOME, n)
	return n


## `si`: falso dove il bagliore non si disegna (sul telefono, gli aerei degli altri)
static func aggiorna(v: VistaMezzo, si: bool) -> void:
	var a: Aereo = v.mezzo as Aereo
	if a == null:
		return
	var n: MeshInstance3D = metti(v) if si or v.has_meta(NOME) else null
	if n == null:
		return
	# tre gradini: spento, in crociera, a tutta (TURBO)
	var regime: float = 0.0 if not si or not a.vivo or a.giri < 0.2 else (1.0 if a.giri > EffettiAerei.PIENA_POTENZA else 0.45)
	var fermo: int = (a.danni as Danni).motore_fermo if a.danni is Danni else 0
	if fermo != 0 and (v.scheda.punti.get(&"eliche", []) as Array).size() < 2:
		regime = 0.0
	var stato := Vector2(regime, fermo)
	if n.get_meta(&"stato", Vector2.INF) == stato:
		return
	n.set_meta(&"stato", stato)
	n.visible = regime > 0.0
	n.set_instance_shader_parameter(&"stato", stato)


## un quadro per bocca: il vertice è la bocca, UV l'angolo del quadro. Uno per tipo, buono per tutti
static func _maglia(s: SchedaMezzo) -> ArrayMesh:
	if _maglie.has(s.id):
		return _maglie[s.id]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i: int in (s.punti[&"scarichi"] as Array).size():
		var b: int = v.size()
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			v.append(s.punto(&"scarichi", i))
			uv.append(c)
		idx.append_array(PackedInt32Array([b, b + 1, b + 2, b + 2, b + 1, b + 3]))
	var dati: Array = []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = v
	dati[Mesh.ARRAY_TEX_UV] = uv
	dati[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	m.custom_aabb = m.get_aabb().grow(1.5)
	if _materiale == null:
		_materiale = ShaderMaterial.new()
		_materiale.shader = SHADER
		_materiale.render_priority = 1
	# sulla superficie, non sopra il nodo: la cabina (Abitacolo) così non lo tocca
	m.surface_set_material(0, _materiale)
	_maglie[s.id] = m
	return m
