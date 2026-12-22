class_name Rottami
extends Node3D
## I frantumi di un aereo (o della sovrastruttura di una nave) che esplode: pezzi VERI del modello, tagliati prima da
## strumenti/frantuma.gd e tutti nella stessa maglia. Dove va ogni pezzo lo calcola lo shader dal tempo del mondo
## (moto.gdshaderinc); il processore scrive una riga alla nascita e basta. Tutte le esplosioni dello stesso tipo sono
## UNA chiamata di disegno. Per attaccare fumo e fiamme c'è `posizione_pezzo`, con le stesse formule dello shader.

const MAGLIE := "res://effetti/rottami/maglie/%s%s.res"
## per tipo: quanto forte volano i pezzi, centro da cui scappano (riferimento dell'aereo), per quanti secondi si vedono
const TIPI: Dictionary[StringName, Dictionary] = {
	&"f4u": {"spinta": 1.0, "centro": Vector3(0.0, 0.5, -1.0), "vita": 10.0},
	&"zero": {"spinta": 1.0, "centro": Vector3(0.0, 0.2, -1.2), "vita": 10.0},
	&"fletcher": {"spinta": 1.25, "centro": Vector3(0.0, 0.0, 0.0), "vita": 8.0},
}

## esplosioni dello stesso tipo insieme; la più vecchia lascia il posto
var posti: int = 8
var leggera: bool = false

var _gruppi: Dictionary[StringName, Dictionary] = {}
var _esplosioni: Dictionary[int, Dictionary] = {}
var _prossimo: int = 1


func imposta_profilo(p: ProfiloGrafico) -> void:
	var vuole: bool = p.renderer == &"mobile"
	posti = 4 if vuole else 8
	if vuole != leggera:
		leggera = vuole
		svuota()
		for g: Dictionary in _gruppi.values():
			(g["nodo"] as Node).queue_free()
		_gruppi.clear()


## Fa esplodere un aereo. `trasformazione`: posizione e assetto nel mondo (metri, prua verso -Z, senza scala);
## `vel`: velocità dell'aereo (m/s); `seme`: stesso seme = stessi pezzi nello stesso modo. Restituisce il numero
## dell'esplosione, che serve a `posizione_pezzo`.
func esplodi(tipo: StringName, trasformazione: Transform3D, vel: Vector3, seme: int) -> int:
	if not TIPI.has(tipo):
		push_warning("Rottami: tipo sconosciuto " + tipo)
		return 0
	var g: Dictionary = _gruppo(tipo)
	var mm: MultiMesh = g["mm"]
	var chi: Array = g["chi"]
	var ora: float = Mondo.tempo
	var posto: int = 0
	for i: int in chi.size():
		# un posto libero o scaduto, altrimenti il più vecchio
		if chi[i] == 0 or not _esplosioni.has(chi[i]) or ora - float(_esplosioni[chi[i]]["t0"]) > float(TIPI[tipo]["vita"]):
			posto = i
			break
		if float(_esplosioni[chi[i]]["t0"]) < float(_esplosioni[chi[posto]]["t0"]):
			posto = i
	_esplosioni.erase(chi[posto])
	var id: int = _prossimo
	_prossimo += 1
	chi[posto] = id
	var s: int = absi(seme) % 2000
	_esplosioni[id] = {"tipo": tipo, "t0": ora, "trasf": trasformazione, "vel": vel, "seme": s, "posto": posto}
	mm.set_instance_transform(posto, trasformazione)
	mm.set_instance_custom_data(posto, Color(vel.x, vel.y, vel.z, ora))
	mm.set_instance_color(posto, Color(float(s), float(TIPI[tipo]["spinta"]), 0.0, 0.0))
	mm.visible_instance_count = maxi(mm.visible_instance_count, posto + 1)
	_aggiorna_scatola(g)
	(g["nodo"] as MultiMeshInstance3D).visible = true
	set_process(true)
	return id


func svuota() -> void:
	_esplosioni.clear()
	for g: Dictionary in _gruppi.values():
		(g["chi"] as Array).fill(0)
		(g["mm"] as MultiMesh).visible_instance_count = 0
		(g["nodo"] as MultiMeshInstance3D).visible = false


func quanti_pezzi(tipo: StringName) -> int:
	return (_gruppo(tipo)["perni"] as PackedVector3Array).size()


## Dove sta nel mondo il centro di un pezzo dell'esplosione `id` al tempo del mondo `tempo` (Mondo.tempo).
## Vector3.INF se l'esplosione non c'è più.
func posizione_pezzo(id: int, pezzo: int, tempo: float) -> Vector3:
	if not _esplosioni.has(id):
		return Vector3.INF
	var e: Dictionary = _esplosioni[id]
	var g: Dictionary = _gruppo(e["tipo"])
	var perni: PackedVector3Array = g["perni"]
	var raggi: PackedFloat32Array = g["raggi"]
	if pezzo < 0 or pezzo >= perni.size():
		return Vector3.INF
	var tr: Transform3D = e["trasf"]
	var partenza: Vector3 = tr * perni[pezzo]
	var t: float = maxf(tempo - float(e["t0"]), 0.0)
	var fuori: Vector3 = tr.basis * (perni[pezzo] - (TIPI[e["tipo"]]["centro"] as Vector3))
	return partenza + moto_pezzo(seme_pezzo(e["seme"], pezzo), fuori, raggi[pezzo], e["vel"], TIPI[e["tipo"]]["spinta"], t)


func _process(_delta: float) -> void:
	# si spengono i gruppi senza esplosioni in corso (il tempo può anche tornare indietro: replay)
	var accesi: bool = false
	for tipo: StringName in _gruppi:
		var vivo: bool = false
		for id: int in _gruppi[tipo]["chi"]:
			if _esplosioni.has(id):
				var t: float = Mondo.tempo - float(_esplosioni[id]["t0"])
				vivo = vivo or (t >= 0.0 and t <= float(TIPI[tipo]["vita"]))
		(_gruppi[tipo]["nodo"] as MultiMeshInstance3D).visible = vivo
		accesi = accesi or vivo


func _aggiorna_scatola(g: Dictionary) -> void:
	var scatola := AABB()
	var primo: bool = true
	for id: int in g["chi"]:
		if _esplosioni.has(id):
			var tr: Transform3D = _esplosioni[id]["trasf"]
			var v: Vector3 = _esplosioni[id]["vel"]
			# fin dove può arrivare un pezzo: la velocità dell'aereo frenata, la spinta, la caduta
			var r: float = 180.0 + v.length() * 3.6
			var a := AABB(tr.origin - Vector3.ONE * r, Vector3.ONE * r * 2.0)
			scatola = a if primo else scatola.merge(a)
			primo = false
	(g["nodo"] as MultiMeshInstance3D).custom_aabb = scatola


func _gruppo(tipo: StringName) -> Dictionary:
	if _gruppi.has(tipo):
		return _gruppi[tipo]
	var maglia := load(MAGLIE % [tipo, "_leggero" if leggera else ""]) as ArrayMesh
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = maglia
	mm.instance_count = posti
	mm.visible_instance_count = 0
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = mm
	nodo.material_override = _materiale(tipo)
	nodo.visible = false
	add_child(nodo)
	var chi: Array = []
	chi.resize(posti)
	chi.fill(0)
	_gruppi[tipo] = {"nodo": nodo, "mm": mm, "chi": chi, "perni": maglia.get_meta("perni"), "raggi": maglia.get_meta("raggi")}
	return _gruppi[tipo]


func _materiale(tipo: StringName) -> ShaderMaterial:
	var scena: Node = (load("res://modelli/%s.glb" % tipo) as PackedScene).instantiate()
	var mi := scena.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var m := ShaderMaterial.new()
	m.shader = load("res://effetti/rottami/rottami.gdshader")
	DanniAereo.copia_materiale(mi.get_active_material(0) as BaseMaterial3D, m)
	m.set_shader_parameter(&"rumore", DanniAereo.rumore_3d())
	m.set_shader_parameter(&"centro", TIPI[tipo]["centro"])
	m.set_shader_parameter(&"vita", TIPI[tipo]["vita"])
	scena.free()
	return m


# ---------------------------------------------------------------- le formule, uguali a moto.gdshaderinc

static func seme_pezzo(seme: int, pezzo: int) -> int:
	return seme * 97 + pezzo


static func moto_caso(seme: int, k: int) -> float:
	var x: int = (seme * 0x9e3779b9 + k) & 0xffffffff
	x ^= x >> 16
	x = (x * 0x7feb352d) & 0xffffffff
	x ^= x >> 15
	x = (x * 0x846ca68b) & 0xffffffff
	x ^= x >> 16
	return float(x >> 8) / 16777216.0


static func moto_spostamento(v0: Vector3, k: float, t: float) -> Vector3:
	var limite: Vector3 = Vector3(0.0, -9.81, 0.0) / k
	return limite * t + (v0 - limite) * ((1.0 - exp(-k * t)) / k)


static func moto_pezzo(seme: int, fuori: Vector3, raggio: float, vel: Vector3, spinta: float, t: float) -> Vector3:
	var caso := Vector3(moto_caso(seme, 1), moto_caso(seme, 2), moto_caso(seme, 3)) - Vector3.ONE * 0.5
	var dir: Vector3 = (fuori / maxf(fuori.length(), 0.001) + caso * 0.9 + Vector3(0.0, 0.25, 0.0)).normalized()
	var svelto: float = lerpf(5.0, 19.0, moto_caso(seme, 4)) * (1.3 - clampf(raggio / 3.0, 0.0, 0.8)) * spinta
	var k: float = 0.28 + 0.45 * moto_caso(seme, 5)
	var d: Vector3 = moto_spostamento(vel + dir * svelto, k, t)
	var lato: Vector3 = (Vector3(-dir.z, 0.0, dir.x) + Vector3(0.001, 0.0, 0.0)).normalized()
	var ampio: float = 0.7 * clampf(raggio - 0.6, 0.0, 1.5) * spinta
	var fase: float = 6.2831853 * moto_caso(seme, 6)
	d += lato * (ampio * (sin(t * (2.0 + 2.5 * moto_caso(seme, 7)) + fase) - sin(fase)) * (1.0 - exp(-t)))
	return d
