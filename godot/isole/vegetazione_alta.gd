class_name VegetazioneAlta
extends Node3D
## La vegetazione vera di un'isola alta, solo attorno alla camera e solo nelle aree fitte: canna da zucchero (cartoncini
## alti 2-3 m), alberi delle gole, kiawe della boscaglia, palme di riva e piantagioni di cocco in file, alberi di paese. Che cosa cresce dove è cotto
## (`piante_<area>.bin`: un numero per punto); i posti esatti nascono cella per cella con un seme fisso, quindi sono
## sempre gli stessi. I modelli sono quelli di `modelli/piante.glb`. Coordinate vere.

enum Cosa { NIENTE, CANNA, FORESTA, BOSCAGLIA, PALME, PAESE, PALMETO, KUNAI }
const CELLA := 128.0
## per profilo: raggio della canna, raggio degli alberi, e, dal centro della cella, fin dove si vede la pianta intera (0 = mai) e fin
## dove quella media; oltre c'è la sua fotografia su due triangoli. Nel browser i palmeti di Guadalcanal erano 1,9 milioni di triangoli
const SCELTE: Dictionary[StringName, Array] = {
	&"ultra": [650.0, 1400.0, 200.0, 510.0], &"high": [450.0, 1000.0, 170.0, 390.0], &"medium": [350.0, 800.0, 150.0, 320.0],
	&"low": [170.0, 450.0, 0.0, 120.0], &"mobile": [230.0, 600.0, 75.0, 130.0],
	&"web": [200.0, 600.0, 75.0, 130.0],
}
## i toni rispetto alla foto: la canna un poco più chiara, come il campo verde sotto; il kunai (erba alta) giallo come il suo prato
const TONI: Dictionary[StringName, Color] = {&"canna": Color(1.22, 1.34, 0.92), &"kunai": Color(1.9, 1.95, 1.7)}
## il kunai è basso: dall'alto i cartoncini sembrano bastoncini, quindi si fermano prima della canna
const KUNAI_VICINO := 0.5
const ALTRI_TONI := Color(1.0, 1.0, 0.95)
## sul telefono e nel browser una cella con più piante di così (la giungla di Munda, i cocchi di Tarawa) ha solo il modello medio, e
## solo da vicino: in un bosco così fitto la pianta intera non si distingue, e da sola valeva mezzo milione di triangoli
const CELLA_FITTA := 250
## altezza massima ammessa della canna (la controlla la prova)
const CANNA_MASSIMA := 3.2
## quante celle al più si fanno in un fotogramma, dopo il primo giro
const PER_FOTOGRAMMA := 4

## la tinta delle chiome di questa mappa rispetto a Oahu (giungla più verde, foreste secche…); si dà prima di aggiungere le aree
var tono_foresta := Color.WHITE

var _aree: Array[Dictionary] = []        ## rettangolo, passo, lati, codici
var _quota: Callable
var _scelta: Array = SCELTE[&"high"]
var _celle: Dictionary[Vector2i, Node3D] = {}
var _da_fare: Array[Vector2i] = []
var _leggero: bool = false
var _ultima := Vector3(1e9, 0, 0)
var _primo_giro: bool = true
var _maglie: Dictionary[StringName, Mesh] = {}
var _materiali: Dictionary[StringName, ShaderMaterial] = {}


func prepara(quota: Callable) -> void:
	_quota = quota
	var radice: Node = (load("res://isole/modelli/piante.glb") as PackedScene).instantiate()
	var foto: Dictionary[StringName, Texture2D] = {}
	for f: Node in radice.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (f as MeshInstance3D).mesh
		var nome := StringName(f.name)
		_maglie[nome] = m
		foto[nome] = (m.surface_get_material(0) as BaseMaterial3D).albedo_texture
	radice.free()
	_maglie[&"canna"] = PianteIsole.cartoncini(2, 0.8)
	foto[&"canna"] = load("res://isole/texture/oahu_canna.png")
	_maglie[&"kunai"] = _maglie[&"canna"]
	foto[&"kunai"] = foto[&"canna"]
	for l: Array in [[&"palma-lontana", "res://isole/texture/palma_lontana.png"], [&"albero-lontano", "res://isole/texture/albero_lontano.png"]]:
		_maglie[l[0]] = PianteIsole.cartoncino_lontano()
		foto[l[0]] = load(l[1])
	# nome: tinta, quanto conta sulla foto, centro della chioma, vento
	for v: Array in [[&"albero", Color("#46552a"), 0.9, 6.0, 0.6], [&"albero-media", Color("#46552a"), 0.9, 6.0, 0.6],
			[&"cesp-media", Color("#4b5a2e"), 0.9, 0.7, 0.3], [&"palma", Color("#5a6e30"), 0.6, 8.0, 1.0],
			[&"palma-media", Color("#5a6e30"), 0.6, 8.0, 1.0], [&"palma-lontana", Color("#5a6e30"), 0.6, 8.0, 0.0],
			[&"albero-lontano", Color("#46552a"), 0.9, 6.0, 0.0], [&"canna", Color.WHITE, 0.0, 0.3, 0.7],
			[&"kunai", Color.WHITE, 0.0, 0.3, 1.0]]:
		var s := ShaderMaterial.new()
		s.shader = load("res://isole/pianta.gdshader")
		s.set_shader_parameter(&"foto", foto[v[0]])
		s.set_shader_parameter(&"tinta", v[1])
		s.set_shader_parameter(&"quanto_tinta", v[2])
		s.set_shader_parameter(&"centro", v[3])
		s.set_shader_parameter(&"vento_forza", v[4])
		s.set_shader_parameter(&"luce_foto", 17.0 if v[0] == &"albero-lontano" else 9.0)
		s.set_shader_parameter(&"ciuffo", TONI.has(v[0]))
		s.set_shader_parameter(&"canna", TONI.has(v[0]))
		s.set_shader_parameter(&"cartoncino", v[0] in [&"palma-lontana", &"albero-lontano"])
		_materiali[v[0]] = s


func aggiungi_area(r: Rect2, passo: float, codici: PackedByteArray) -> void:
	_aree.append({"r": r, "passo": passo, "n": roundi(r.size.x / passo), "codici": codici})


func imposta_profilo(p: ProfiloGrafico) -> void:
	_scelta = SCELTE.get(p.nome, SCELTE[p.come()])
	_leggero = p.leggero()
	for nome: StringName in TONI:
		_materiali[nome].set_shader_parameter(&"sfuma", float(_scelta[0]) * (KUNAI_VICINO if nome == &"kunai" else 1.0))
	for nome: StringName in [&"palma-lontana", &"albero-lontano"]:
		_materiali[nome].set_shader_parameter(&"celle_a", float(_scelta[1]))
	for c: Node3D in _celle.values():
		c.queue_free()
	_celle.clear()
	_da_fare.clear()
	_ultima = Vector3(1e9, 0, 0)
	_primo_giro = true


## che cosa cresce in un punto
func cosa(x: float, z: float) -> Cosa:
	for a: Dictionary in _aree:
		var r: Rect2 = a["r"]
		if r.has_point(Vector2(x, z)):
			var i: int = int((x - r.position.x) / float(a["passo"]))
			var j: int = int((z - r.position.y) / float(a["passo"]))
			return (a["codici"] as PackedByteArray)[j * int(a["n"]) + i] as Cosa
	return Cosa.NIENTE


## `occhio` in coordinate vere
func aggiorna(occhio: Vector3) -> void:
	if Vector2(occhio.x - _ultima.x, occhio.z - _ultima.z).length_squared() > 48.0 * 48.0 or absf(occhio.y - _ultima.y) > 40.0:
		_ultima = occhio
		_scegli(occhio)
	var quante: int = _da_fare.size() if _primo_giro else mini(PER_FOTOGRAMMA, _da_fare.size())
	for i: int in quante:
		var c: Vector2i = _da_fare.pop_back()
		_celle[c] = _fai(c)
	_primo_giro = false


## le celle da tenere: vicine e non troppo sotto la camera
func _scegli(occhio: Vector3) -> void:
	var volute: Dictionary[Vector2i, float] = {}
	var raggio: float = _scelta[1]
	var alto: float = occhio.y - maxf(float(_quota.call(occhio.x, occhio.z)), 0.0)
	if alto < raggio:
		var piano: float = sqrt(raggio * raggio - alto * alto * 0.5)
		var qui := Vector2(occhio.x, occhio.z)
		for cz: int in range(floori((qui.y - piano) / CELLA), ceili((qui.y + piano) / CELLA)):
			for cx: int in range(floori((qui.x - piano) / CELLA), ceili((qui.x + piano) / CELLA)):
				var d: float = qui.distance_to(Vector2(cx + 0.5, cz + 0.5) * CELLA)
				if d < piano + CELLA * 0.7:
					volute[Vector2i(cx, cz)] = d
	for c: Vector2i in _celle.keys():
		if not volute.has(c):
			_celle[c].queue_free()
			_celle.erase(c)
	_da_fare.clear()
	for c: Vector2i in volute:
		if not _celle.has(c):
			_da_fare.append(c)
	# pop_back prende per prime le più vicine
	_da_fare.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return volute[a] > volute[b])


## posti e misure di tutte le piante di una cella: nome della maglia -> [posizione, giro, larghezza, altezza, tono]
func piante_della_cella(c: Vector2i) -> Dictionary[StringName, Array]:
	var uscita: Dictionary[StringName, Array] = {&"canna": [], &"kunai": [], &"albero": [], &"cesp-media": [], &"palma": []}
	var mezzo := Vector2(c.x + 0.5, c.y + 0.5) * CELLA
	var area: Dictionary = {}
	for a: Dictionary in _aree:
		if (a["r"] as Rect2).has_point(mezzo):
			area = a
	if area.is_empty():
		return uscita
	var caso := RandomNumberGenerator.new()
	caso.seed = hash(c)
	var passo: float = area["passo"]
	var quanti: int = floori(CELLA / passo)
	for j: int in quanti:
		for i: int in quanti:
			var x: float = c.x * CELLA + (i + 0.5) * passo
			var z: float = c.y * CELLA + (j + 0.5) * passo
			match cosa(x, z):
				Cosa.CANNA:
					for k: int in 5:
						_metti(uscita[&"canna"], caso, x, z, passo, 2.6, 3.8, 2.0, 3.0)
				Cosa.FORESTA:
					if caso.randf() < 0.6:
						_metti(uscita[&"albero"], caso, x, z, passo, 0.6, 1.05, 0.55, 0.95)
				Cosa.BOSCAGLIA:
					if caso.randf() < 0.28:
						_metti(uscita[&"cesp-media"], caso, x, z, passo, 1.6, 3.2, 1.6, 3.0)
				Cosa.PALME:
					if caso.randf() < 0.12:
						_metti(uscita[&"palma"], caso, x, z, passo, 0.7, 1.1, 0.7, 1.15)
				Cosa.PAESE:
					if caso.randf() < 0.16:
						_metti(uscita[&"albero"], caso, x, z, passo, 0.5, 0.9, 0.45, 0.85)
				Cosa.PALMETO:
					# una palma per punto, appena fuori posto: le file si vedono
					if caso.randf() < 0.8:
						_metti(uscita[&"palma"], caso, x, z, passo, 0.75, 1.0, 0.8, 1.1, 0.12)
				Cosa.KUNAI:
					for k: int in 4:
						_metti(uscita[&"kunai"], caso, x, z, passo, 2.4, 3.6, 1.0, 1.7)
	# lontano di alberi se ne disegna una parte sola: mescolati, se no manca sempre il fondo della cella e si vedono strisce
	var alberi: Array = uscita[&"albero"]
	for i: int in range(alberi.size() - 1, 0, -1):
		var j: int = caso.randi_range(0, i)
		var prima: Array = alberi[i]
		alberi[i] = alberi[j]
		alberi[j] = prima
	return uscita


func _metti(elenco: Array, caso: RandomNumberGenerator, x: float, z: float, passo: float, largo_a: float, largo_b: float,
		alto_a: float, alto_b: float, fuori_posto: float = 0.5) -> void:
	var px: float = x + caso.randf_range(-fuori_posto, fuori_posto) * passo
	var pz: float = z + caso.randf_range(-fuori_posto, fuori_posto) * passo
	var k: float = caso.randf()
	# il punto spostato non deve finire fuori (su una strada o una pista)
	if cosa(px, pz) == Cosa.NIENTE:
		return
	elenco.append([Vector3(px, float(_quota.call(px, pz)) - 0.25, pz), caso.randf() * TAU, lerpf(largo_a, largo_b, k),
			lerpf(alto_a, alto_b, k), caso.randf_range(0.8, 1.18)])


func _fai(c: Vector2i) -> Node3D:
	var nodo := Node3D.new()
	nodo.position = Vector3((c.x + 0.5) * CELLA, 0.0, (c.y + 0.5) * CELLA)
	var piante: Dictionary[StringName, Array] = piante_della_cella(c)
	var vicino: float = _scelta[2]
	var medio: float = _scelta[3]
	var margine: float = CELLA * 0.7
	_gruppo(nodo, &"canna", piante[&"canna"], 0.0, float(_scelta[0]) + margine, false)
	_gruppo(nodo, &"kunai", piante[&"kunai"], 0.0, float(_scelta[0]) * KUNAI_VICINO + margine, false)
	for specie: Array in [[&"albero", &"albero", &"albero-media", &"albero-lontano"], [&"palma", &"palma", &"palma-media", &"palma-lontana"]]:
		var fitta: bool = _leggero and piante[specie[0]].size() > CELLA_FITTA
		var intera: float = 0.0 if fitta else vicino
		var media: float = CELLA * 0.7 if fitta else medio
		_gruppo(nodo, specie[1], piante[specie[0]], 0.0, intera, true)
		_gruppo(nodo, specie[2], piante[specie[0]], intera, media, false)
		_gruppo(nodo, specie[3], piante[specie[0]], media, float(_scelta[1]) + margine, false)
	_gruppo(nodo, &"cesp-media", piante[&"cesp-media"], 0.0, float(_scelta[1]) * 0.7 + margine, false)
	add_child(nodo)
	return nodo


func _gruppo(nodo: Node3D, nome: StringName, elenco: Array, da: float, a: float, ombre: bool) -> void:
	var n: int = elenco.size()
	if n == 0 or a <= da:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _maglie[nome]
	mm.instance_count = n
	var tono: Color = TONI.get(nome, ALTRI_TONI if nome in [&"palma", &"palma-media", &"palma-lontana"] else ALTRI_TONI * tono_foresta)
	for i: int in n:
		var p: Array = elenco[i]
		var pos: Vector3 = p[0]
		var base := Basis(Vector3.UP, p[1]).scaled(Vector3(float(p[2]), float(p[3]), float(p[2])))
		mm.set_instance_transform(i, Transform3D(base, pos - nodo.position))
		var t: float = p[4]
		mm.set_instance_color(i, Color(tono.r * t, tono.g * t, tono.b * t))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = _materiali[nome]
	m.visibility_range_begin = da
	m.visibility_range_end = a
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(m)

