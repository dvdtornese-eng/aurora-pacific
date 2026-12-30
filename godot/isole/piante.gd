class_name PianteIsole
extends Node3D
## La vegetazione di Midway, presa da `modelli/piante.glb`: casuarine (l'albero, stretto e scuro), scaevola (il cespuglio),
## ciuffi d'erba secca, poche palme e blocchi di corallo morto. Un MultiMesh per specie, cella e livello di dettaglio; i
## posti sono cotti da `cuoci/cuoci_midway.py`, le distanze le decide il profilo. Coordinate vere.

enum { CASUARINA, CESPUGLIO, ERBA, PALMA, ROCCIA }
## altezza massima ammessa dell'erba, in metri (la controlla la prova)
const ERBA_MASSIMA := 0.9
## quante celle di fila stanno in un nodo solo, per le specie che si spengono pianta per pianta (lo fa lo shader con
## `sfuma`): l'erba e i sassi sono pochi per cella e riempivano la scena di nodi quasi vuoti
const CELLE_UNITE: Dictionary[int, int] = {ERBA: 2, ROCCIA: 4}
## i cespugli si vedono fino a questa parte del raggio delle piante; oltre li disegna il terreno
const FINE_CESPUGLI := 0.16
## allargamento e altezza del modello per specie, sopra la scala cotta
const FORMA: Array[Vector2] = [Vector2(0.58, 1.12), Vector2(1.45, 0.95), Vector2(1.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.35)]
## colore delle foglie (sRGB), quanto conta rispetto alla foto, centro della chioma per le normali, vento
const ASPETTO: Array[Array] = [
	[Color("#56623f"), 0.9, 6.0, 1.0], [Color("#6a7a4c"), 0.85, 0.6, 0.35], [Color("#a8976a"), 0.92, 0.3, 0.8],
	[Color("#55682f"), 0.6, 8.0, 1.0], [Color("#9b927f"), 0.55, 1.0, 0.0]]

## le piante che da lontano sono una fotografia su due triangoli (cuoci/foto_albero.gd)
const LONTANE: Array[Array] = [["albero-lontano", "res://isole/texture/casuarina_lontana.png"], ["palma-lontana", "res://isole/texture/palma_lontana.png"]]
## la parte di ogni fotografia che ha qualcosa dentro, di lato e da sopra (x0, y0, x1, y1 in parti della foto, y dall'alto): il
## cartoncino si disegna solo lì. Se si rifanno le foto, prova_costo_piante ricalcola il contorno vero
const RITAGLI: Dictionary[String, Array] = {
	"albero_lontano": [Vector4(0.07, 0.095, 0.975, 1.0), Vector4(0.065, 0.025, 0.97, 0.895)],
	"palma_lontana": [Vector4(0.285, 0.195, 0.965, 1.0), Vector4(0.27, 0.135, 0.97, 0.87)],
	"casuarina_lontana": [Vector4(0.0, 0.03, 0.99, 1.0), Vector4(0.0, 0.005, 1.0, 0.95)],
}

var _cella: float = 128.0
var _gruppi: Array[Dictionary] = []       ## specie, cella (x, z), numero, righe del MultiMesh
var _maglie: Dictionary[String, Mesh] = {}
var _foto: Dictionary[String, Texture2D] = {}


func _ready() -> void:
	var radice: Node = (load("res://isole/modelli/piante.glb") as PackedScene).instantiate()
	for f: Node in radice.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (f as MeshInstance3D).mesh
		_maglie[String(f.name)] = m
		_foto[String(f.name)] = (m.surface_get_material(0) as BaseMaterial3D).albedo_texture
	radice.free()
	for l: Array in LONTANE:
		_maglie[l[0]] = cartoncino_lontano()
		_foto[l[0]] = load(l[1])
	_maglie["ciuffo"] = cartoncini(3, 1.1)
	_foto["ciuffo"] = load("res://isole/texture/ciuffo.png")


## legge i posti cotti: per ogni gruppo [specie, cella x, cella z, quante] e, per pianta, x, y, z, scala, caso
func leggi(via: String, cella: float) -> void:
	_cella = cella
	_gruppi.clear()
	var dati: PackedByteArray = GrigliaQuote.apri_gz(via)
	var o: int = 0
	while o < dati.size():
		var specie: int = dati.decode_s32(o)
		var cx: int = dati.decode_s32(o + 4)
		var cz: int = dati.decode_s32(o + 8)
		var quante: int = dati.decode_s32(o + 12)
		var posti: PackedFloat32Array = dati.slice(o + 16, o + 16 + quante * 20).to_float32_array()
		o += 16 + quante * 20
		var righe := PackedFloat32Array()
		righe.resize(quante * 16)
		var mezzo_x: float = (cx + 0.5) * _cella
		var mezzo_z: float = (cz + 0.5) * _cella
		var forma: Vector2 = FORMA[specie]
		for i: int in quante:
			var k: float = posti[i * 5 + 3]
			var caso: float = posti[i * 5 + 4]
			var a: float = caso * TAU
			var c: float = cos(a) * k * forma.x
			var s: float = sin(a) * k * forma.x
			var chiaro: float = 0.82 + 0.36 * fposmod(caso * 7.31, 1.0)
			var caldo: float = 0.12 * (fposmod(caso * 13.7, 1.0) - 0.5)
			var b: int = i * 16
			righe[b] = c
			righe[b + 2] = s
			righe[b + 3] = posti[i * 5] - mezzo_x
			righe[b + 5] = k * forma.y
			righe[b + 7] = posti[i * 5 + 1]
			righe[b + 8] = -s
			righe[b + 10] = c
			righe[b + 11] = posti[i * 5 + 2] - mezzo_z
			righe[b + 12] = chiaro * (1.0 + caldo)
			righe[b + 13] = chiaro
			righe[b + 14] = chiaro * (1.0 - caldo)
			righe[b + 15] = 1.0
		_gruppi.append({"specie": specie, "cx": cx, "cz": cz, "n": quante, "righe": righe})


## posizione vera, scala e specie di ogni pianta (per la prova)
func ogni_pianta(chiamata: Callable) -> void:
	for g: Dictionary in _gruppi:
		var r: PackedFloat32Array = g["righe"]
		for i: int in int(g["n"]):
			var p := Vector3(r[i * 16 + 3] + (int(g["cx"]) + 0.5) * _cella, r[i * 16 + 7], r[i * 16 + 11] + (int(g["cz"]) + 0.5) * _cella)
			chiamata.call(int(g["specie"]), p, r[i * 16 + 5])


## quanto è alta la forma di una specie, in metri, alla scala 1
func altezza_modello(specie: int) -> float:
	var nome: String = ["albero", "cesp", "ciuffo", "palma", "roccia-media"][specie]
	var a: AABB = _maglie[nome].get_aabb()
	return a.position.y + a.size.y


func imposta_profilo(p: ProfiloGrafico) -> void:
	for f: Node in get_children():
		f.queue_free()
	var r: float = p.piante_raggio
	var telefono: bool = p.leggero()
	var sassi: float = 0.35 if telefono else 0.7
	# per specie: [maglia, da, a, sfuma (0 = no), parte delle piante, ombre]
	var livelli: Array[Array] = [
		[["albero", 0.0, r * 0.07, 0.0, 1.0, true], ["albero-media", r * 0.07, r * 0.22, 0.0, 1.0, not telefono],
				["albero-lontano", r * 0.22, r * 3.0, 0.0, 1.0, false]],
		[["cesp", 0.0, r * 0.035, 0.0, 1.0, true], ["cesp-media", r * 0.035, r * FINE_CESPUGLI, r * FINE_CESPUGLI, 1.0, false]],
		[["ciuffo", 0.0, p.erba_raggio, p.erba_raggio, 1.0, false]],
		[["palma", 0.0, r * 0.08, 0.0, 1.0, true], ["palma-media", r * 0.08, r * 0.2, 0.0, 1.0, false],
				["palma-lontana", r * 0.2, r * 1.6, 0.0, 1.0, false]],
		[["roccia-media", 0.0, r * sassi, r * sassi, 1.0, false]],
	]
	# il cespuglio da vicino si accende entro 31 m dal centro di una cella larga 128: in volo non lo vede nessuno, e a Wake erano
	# 764 nodi e 4 MB di posti in più. Sul telefono e nel browser c'è solo quello medio, da zero
	if telefono:
		livelli[CESPUGLIO] = [["cesp-media", 0.0, r * FINE_CESPUGLI, r * FINE_CESPUGLI, 1.0, false]]
	for specie: int in livelli.size():
		for l: Array in livelli[specie]:
			var fino: float = l[2]
			if fino <= 0.0:
				continue
			var materiale: ShaderMaterial = _materiale(specie, l[0], l[3])
			if l[0] in ["albero-lontano", "palma-lontana"]:
				_tutte_insieme(specie, l[0], materiale, l[1], fino)
				continue
			var densita: float = (1.0 if specie == ROCCIA or specie == CASUARINA else p.piante_densita) * float(l[4])
			var unite: int = CELLE_UNITE.get(specie, 1)
			if unite > 1:
				for g: Dictionary in _unisci(specie, unite, densita):
					_gruppo(g, g["n"], _maglie[l[0]], materiale, l[1], fino + _cella * unite * 0.75, l[5])
				continue
			for g: Dictionary in _gruppi:
				if int(g["specie"]) != specie:
					continue
				var n: int = maxi(1, int(int(g["n"]) * densita))
				# il nodo si spegne a distanza misurata dal centro della cella: con lo sfumare si allarga di mezza cella
				var margine: float = _cella * 0.75 if float(l[3]) > 0.0 else 0.0
				_gruppo(g, n, _maglie[l[0]], materiale, l[1], fino + margine, l[5])


## le celle di una specie messe insieme a quadrati di `lato` celle: di ognuna restano solo le piante volute dalla densità
func _unisci(specie: int, lato: int, densita: float) -> Array[Dictionary]:
	var insieme: Dictionary[Vector2i, Dictionary] = {}
	for g: Dictionary in _gruppi:
		if int(g["specie"]) != specie:
			continue
		var cella := Vector2i(g["cx"], g["cz"])
		var quadrato := Vector2i(floori(cella.x / float(lato)), floori(cella.y / float(lato)))
		# il centro del quadrato, in celle (con la mezza cella di `_gruppo`)
		var centro: Vector2 = Vector2(quadrato * lato) + Vector2.ONE * (lato - 1) * 0.5
		var sposta: Vector2 = (Vector2(cella) - centro) * _cella
		if not insieme.has(quadrato):
			insieme[quadrato] = {"cx": centro.x, "cz": centro.y, "lato": lato, "n": 0, "righe": PackedFloat32Array()}
		var n: int = maxi(1, int(int(g["n"]) * densita))
		var righe: PackedFloat32Array = (g["righe"] as PackedFloat32Array).slice(0, n * 16)
		for i: int in n:
			righe[i * 16 + 3] += sposta.x
			righe[i * 16 + 11] += sposta.y
		var tutte: PackedFloat32Array = insieme[quadrato]["righe"]
		tutte.append_array(righe)
		insieme[quadrato]["righe"] = tutte
		insieme[quadrato]["n"] = int(insieme[quadrato]["n"]) + n
	return insieme.values()


func _gruppo(g: Dictionary, n: int, maglia: Mesh, materiale: ShaderMaterial, da: float, a: float, ombre: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = maglia
	mm.instance_count = g["n"]
	mm.buffer = g["righe"]
	mm.visible_instance_count = n
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = materiale
	i.position = Vector3((float(g["cx"]) + 0.5) * _cella, 0.0, (float(g["cz"]) + 0.5) * _cella)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.visibility_range_begin = da
	i.visibility_range_end = a
	# il centro è quello della cella: da lì il motore misura la distanza, e lo shader degli alberi lontani fa lo stesso conto
	var mezzo := Vector3(_cella * float(g.get("lato", 1)) * 0.5 + 8.0, 40.0, _cella * float(g.get("lato", 1)) * 0.5 + 8.0)
	i.custom_aabb = AABB(-mezzo, mezzo * 2.0)
	add_child(i)


## gli alberi lontani di tutta l'isola in un ordine solo alla scheda (erano uno per cella: 150 ordini per duemila triangoli, e
## nel browser gli ordini costano più dei triangoli). Le celle vicine, che hanno l'albero vero, le salta lo shader
func _tutte_insieme(specie: int, maglia: String, materiale: ShaderMaterial, da: float, a: float) -> void:
	var righe := PackedFloat32Array()
	for g: Dictionary in _gruppi:
		if int(g["specie"]) != specie:
			continue
		var r: PackedFloat32Array = (g["righe"] as PackedFloat32Array).duplicate()
		for i: int in int(g["n"]):
			r[i * 16 + 3] += (int(g["cx"]) + 0.5) * _cella
			r[i * 16 + 11] += (int(g["cz"]) + 0.5) * _cella
		righe.append_array(r)
	if righe.is_empty():
		return
	materiale.set_shader_parameter(&"cella", _cella)
	materiale.set_shader_parameter(&"celle_da", da)
	materiale.set_shader_parameter(&"celle_a", a)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _maglie[maglia]
	mm.instance_count = righe.size() / 16
	mm.buffer = righe
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = materiale
	i.visibility_range_end = a + mm.get_aabb().size.length() * 0.5
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)


func _materiale(specie: int, maglia: String, sfuma: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://isole/pianta.gdshader")
	var a: Array = ASPETTO[specie]
	var lontano: bool = maglia in ["albero-lontano", "palma-lontana"]
	m.set_shader_parameter(&"foto", _foto[maglia])
	m.set_shader_parameter(&"tinta", a[0])
	m.set_shader_parameter(&"quanto_tinta", a[1])
	m.set_shader_parameter(&"centro", a[2])
	m.set_shader_parameter(&"vento_forza", 0.0 if lontano else a[3])
	m.set_shader_parameter(&"piena", specie == ROCCIA)
	m.set_shader_parameter(&"cartoncino", lontano)
	m.set_shader_parameter(&"casuarina", specie == CASUARINA)
	m.set_shader_parameter(&"ciuffo", specie == ERBA)
	m.set_shader_parameter(&"sfuma", sfuma)
	if lontano:
		ritaglia(m, _foto[maglia])
	return m


## al materiale di una pianta lontana dice quale parte della sua fotografia disegnare (serve anche a VegetazioneAlta)
static func ritaglia(m: ShaderMaterial, foto: Texture2D) -> void:
	var quali: Array = RITAGLI[foto.resource_path.get_file().get_basename()]
	m.set_shader_parameter(&"ritaglio_lato", quali[0])
	m.set_shader_parameter(&"ritaglio_sopra", quali[1])


## un ciuffo d'erba o di canna: cartoncini piatti incrociati, alti 1 m alla scala 1 (serve anche a VegetazioneAlta)
static func cartoncini(quanti: int, mezzo: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for k: int in quanti:
		var a: float = k * PI / quanti
		var lato := Vector3(cos(a), 0.0, sin(a)) * mezzo
		var primo: int = v.size()
		v.append_array([-lato, lato, lato + Vector3(0.0, 1.0, 0.0), -lato + Vector3(0.0, 1.0, 0.0)])
		for i: int in 4:
			nn.append(Vector3.UP)
		uv.append_array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
		idx.append_array([primo, primo + 1, primo + 2, primo, primo + 2, primo + 3])
	var dati: Array = []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = v
	dati[Mesh.ARRAY_NORMAL] = nn
	dati[Mesh.ARRAY_TEX_UV] = uv
	dati[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return am


## la pianta lontana: un cartoncino solo, che lo shader gira verso la camera, con la fotografia di quella vera di lato o dall'alto
## (cuoci/foto_albero.gd). Serve anche a VegetazioneAlta
static func cartoncino_lontano() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	q.custom_aabb = AABB(Vector3(-7.0, 0.0, -7.0), Vector3(14.0, 13.0, 14.0))
	return q
