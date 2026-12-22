class_name VegetazioneAlta
extends Node3D
## La vegetazione vera di un'isola alta, solo attorno alla camera e solo nelle aree fitte: canna da zucchero (cartoncini
## alti 2-3 m), alberi delle gole, kiawe della boscaglia, palme di riva e piantagioni di cocco in file, alberi di paese. Che cosa cresce dove è cotto
## (`piante_<area>.bin`: un numero per punto); i posti esatti nascono cella per cella con un seme fisso, quindi sono
## sempre gli stessi. I modelli sono quelli di `modelli/piante.glb`. Coordinate vere.

enum Cosa { NIENTE, CANNA, FORESTA, BOSCAGLIA, PALME, PAESE, PALMETO, KUNAI, FILARE }
const CELLA := 128.0
## per profilo: raggio della canna, raggio degli alberi, e, dal centro della cella, fin dove si vede la pianta intera (0 = mai) e fin
## dove quella media; oltre c'è la sua fotografia su due triangoli. Nel browser i palmeti di Guadalcanal erano 1,9 milioni di triangoli
const SCELTE: Dictionary[StringName, Array] = {
	&"ultra": [650.0, 1400.0, 200.0, 510.0], &"high": [450.0, 1000.0, 170.0, 390.0], &"medium": [350.0, 800.0, 150.0, 320.0],
	&"low": [170.0, 450.0, 0.0, 120.0], &"mobile": [230.0, 600.0, 75.0, 130.0],
	&"web": [200.0, 600.0, 75.0, 130.0],
}
## per profilo: fin dove arrivano gli alberi lontani (0 = niente). Oltre il raggio degli alberi veri ogni quartiere di 512 m ha le sue
## fotografie, due triangoli l'una, in un ordine di disegno per specie: gole, paesi e savane non restano nudi a 600 m
const LONTANI: Dictionary[StringName, float] = {&"ultra": 4000.0, &"high": 3000.0, &"medium": 2200.0, &"low": 0.0, &"mobile": 1900.0, &"web": 1700.0}
const QUARTIERE := 512.0
const PASSO_LARGO := 8.0                  ## metri fra una pianta e l'altra fuori dalle aree fitte
const RIVA_LARGA := 0.8                   ## lì la riva è a passi di 30-47 m: sotto questa quota è spiaggia o mare
const CHIOMA := Vector3(4.8, 10.5, 4.8)     ## l'albero di piante.glb per la sua ombra: raggio e altezza in metri
const CHIOMA_PALMA := Vector3(2.9, 11.0, 2.9)
const SOVRAPPOSTI := 24.0                ## metri in cui un albero c'è sia vero sia in fotografia: meglio due che nessuno
const RIGHE_PER_FOTOGRAMMA := 16         ## di un quartiere, a costruirlo in volo
## alberi isolati: quanti per punto da 8 m, larghezza e altezza (minima, massima) rispetto al modello. Li decide il posto e non la cella,
## così il modello vicino e la fotografia lontana sono lo stesso albero e non salta niente
const ISOLATI: Dictionary[Cosa, Array] = {
	Cosa.PAESE: [0.16, 0.5, 0.9, 0.45, 0.85], Cosa.KUNAI: [0.15, 0.6, 1.2, 0.45, 0.85], Cosa.FILARE: [0.42, 0.55, 0.85, 0.75, 1.15],
}
## i toni rispetto alla foto: la canna un poco più chiara, come il campo verde sotto; il kunai (erba alta) giallo come il suo prato
const TONI: Dictionary[StringName, Color] = {&"canna": Color(1.22, 1.34, 0.92), &"kunai": Color(1.9, 1.95, 1.7)}
## il kunai è basso: dall'alto i cartoncini sembrano bastoncini, quindi si fermano prima della canna
const KUNAI_VICINO := 0.5
const ALTRI_TONI := Color(1.0, 1.0, 0.95)
## sul telefono e nel browser una cella con più piante di così (la giungla di Munda, i cocchi di Tarawa) ha solo il modello medio, e
## solo da vicino: in un bosco così fitto la pianta intera non si distingue, e da sola valeva mezzo milione di triangoli
const CELLA_FITTA := 100
## altezza massima ammessa della canna (la controlla la prova)
const CANNA_MASSIMA := 3.2
## quanto si può costruire in un fotogramma, dopo il primo giro: microsecondi (sempre almeno una cella o un pezzo di quartiere)
const TEMPO := 1800
## la camera ha saltato lontano (un taglio del filmato, si riparte da un'altra base): per qualche fotogramma si costruisce di più
const TEMPO_SALTO := 9000
const SALTO := 400.0

## la tinta delle chiome di questa mappa rispetto a Oahu (giungla più verde, foreste secche…); si dà prima di aggiungere le aree
var tono_foresta := Color.WHITE
## un'isola piccola in mezzo al mare si guarda tutta da fuori: gli alberi arrivano almeno fin qui (metri; 0 = come dice il profilo)
var almeno_lontano: float = 0.0

var _aree: Array[Dictionary] = []        ## rettangolo, passo, lati, codici
var _quota: Callable
var _scelta: Array = SCELTE[&"high"]
var _celle: Dictionary[Vector2i, Node3D] = {}
var _da_fare: Array[Vector2i] = []
var _lontano: float = 0.0
var _quartieri: Dictionary[Vector2i, Node3D] = {}
var _quartieri_da_fare: Array[Vector2i] = []
var _in_corso: Array = []                ## [quartiere, riga a cui è arrivato, numeri degli alberi, numeri delle palme]
var _leggero: bool = false
var _ultima := Vector3(1e9, 0, 0)
var _primo_giro: bool = true
var _saltato: bool = false
var _maglie: Dictionary[StringName, Mesh] = {}
var _materiali: Dictionary[StringName, ShaderMaterial] = {}
var _ombre: ShaderMaterial                ## nel browser, le ombre a terra degli alberi isolati (null = le fa il sole)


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
	for nome: StringName in [&"palma", &"albero"]:
		_materiali[nome + "-quartiere"] = _materiali[nome + ("-lontana" if nome == &"palma" else "-lontano")].duplicate()


## le ombre a terra, dove il sole non ne fa: `terreno` è un materiale del terreno
func fai_ombre(terreno: ShaderMaterial) -> void:
	_ombre = OmbreTerra.materiale(terreno, true)


func aggiungi_area(r: Rect2, passo: float, codici: PackedByteArray) -> void:
	_aree.append({"r": r, "passo": passo, "n": roundi(r.size.x / passo), "codici": codici, "maglia": 0.0, "lato": 0})


## tutta la mappa, dopo le aree fitte: un codice ogni `maglia` metri (30-47), le piante si mettono lo stesso ogni PASSO_LARGO
func aggiungi_mappa(r: Rect2, maglia: float, codici: PackedByteArray) -> void:
	_aree.append({"r": r, "passo": PASSO_LARGO, "n": roundi(r.size.x / PASSO_LARGO), "codici": codici, "maglia": maglia, "lato": roundi(r.size.x / maglia)})


func imposta_profilo(p: ProfiloGrafico) -> void:
	_scelta = SCELTE.get(p.nome, SCELTE[p.come()])
	_leggero = p.leggero()
	for nome: StringName in TONI:
		_materiali[nome].set_shader_parameter(&"sfuma", float(_scelta[0]) * (KUNAI_VICINO if nome == &"kunai" else 1.0))
	_lontano = LONTANI.get(p.nome, LONTANI[p.come()])
	if _lontano > 0.0:
		_lontano = maxf(_lontano, almeno_lontano)
	# gli alberi veri finiscono dove cominciano i quartieri, cella per cella: senza quartieri rimpiccioliscono fino a sparire
	for nome: StringName in [&"palma-lontana", &"albero-lontano"]:
		_materiali[nome].set_shader_parameter(&"celle_a", float(_scelta[1]) if _lontano <= 0.0 else 1e6)
	for nome: StringName in [&"palma-quartiere", &"albero-quartiere"]:
		_materiali[nome].set_shader_parameter(&"celle_da", float(_scelta[1]) + CELLA * 0.7 - SOVRAPPOSTI)
		_materiali[nome].set_shader_parameter(&"celle_a", _lontano)
	for c: Node3D in _celle.values() + _quartieri.values():
		c.queue_free()
	_celle.clear()
	_quartieri.clear()
	_quartieri_da_fare.clear()
	_in_corso.clear()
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
			if a["maglia"] > 0.0:
				return (_codice_largo(a, i, j, hash(Vector2i(i, j))) if float(_quota.call(x, z)) > RIVA_LARGA else Cosa.NIENTE) as Cosa
			return (a["codici"] as PackedByteArray)[j * int(a["n"]) + i] as Cosa
	return Cosa.NIENTE


## il codice di un punto dell'area larga: a caso fra i quattro più vicini, così gli orli dei boschi sono sfrangiati e non a quadretti
static func _codice_largo(a: Dictionary, i: int, j: int, dado: int) -> int:
	var lato: int = a["lato"]
	var k: float = PASSO_LARGO / float(a["maglia"])
	var u: int = clampi(int((i + 0.5) * k + (dado >> 3 & 127) / 127.0 - 0.5), 0, lato - 1)
	var v: int = clampi(int((j + 0.5) * k + (dado >> 11 & 127) / 127.0 - 0.5), 0, lato - 1)
	return (a["codici"] as PackedByteArray)[v * lato + u]


## `occhio` in coordinate vere
func aggiorna(occhio: Vector3) -> void:
	if Vector2(occhio.x - _ultima.x, occhio.z - _ultima.z).length_squared() > 48.0 * 48.0 or absf(occhio.y - _ultima.y) > 40.0:
		_saltato = _saltato or occhio.distance_squared_to(_ultima) > SALTO * SALTO
		_ultima = occhio
		_scegli(occhio)
	var via: int = Time.get_ticks_usec()
	var tempo: int = TEMPO_SALTO if _saltato else TEMPO
	while not (_da_fare.is_empty() and _quartieri_da_fare.is_empty() and _in_corso.is_empty()):
		if not _da_fare.is_empty():
			var c: Vector2i = _da_fare.pop_back()
			_celle[c] = _fai(c)
		else:
			_avanti_un_quartiere(int(QUARTIERE) if _primo_giro else RIGHE_PER_FOTOGRAMMA)
		if not _primo_giro and Time.get_ticks_usec() - via > tempo:
			return
	_primo_giro = false
	_saltato = false


## le celle da tenere: vicine e non troppo sotto la camera
func _scegli(occhio: Vector3) -> void:
	var volute: Dictionary[Vector2i, float] = {}
	var raggio: float = _scelta[1]
	var alto: float = occhio.y - maxf(float(_quota.call(occhio.x, occhio.z)), 0.0)
	_scegli_quartieri(Vector2(occhio.x, occhio.z), alto)
	if alto < raggio + CELLA * 0.7:
		var piano: float = sqrt(maxf(raggio * raggio - alto * alto * 0.5, 0.0)) + (CELLA * 0.5 if _lontano > 0.0 else 0.0)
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


func _scegli_quartieri(qui: Vector2, alto: float) -> void:
	var voluti: Dictionary[Vector2i, float] = {}
	if _lontano > 0.0 and alto < _lontano:
		var piano: float = sqrt(_lontano * _lontano - alto * alto)
		for qz: int in range(floori((qui.y - piano) / QUARTIERE), ceili((qui.y + piano) / QUARTIERE)):
			for qx: int in range(floori((qui.x - piano) / QUARTIERE), ceili((qui.x + piano) / QUARTIERE)):
				var fuori: Vector2 = ((qui - Vector2(qx + 0.5, qz + 0.5) * QUARTIERE).abs() - Vector2.ONE * QUARTIERE * 0.5).max(Vector2.ZERO)
				if fuori.length() < piano and not _area_del_quartiere(Vector2(qx + 0.5, qz + 0.5) * QUARTIERE).is_empty():
					voluti[Vector2i(qx, qz)] = fuori.length()
	for q: Vector2i in _quartieri.keys():
		if not voluti.has(q):
			_quartieri[q].queue_free()
			_quartieri.erase(q)
	if not _in_corso.is_empty() and not voluti.has(_in_corso[0]):
		_in_corso.clear()
	_quartieri_da_fare.clear()
	for q: Vector2i in voluti:
		if not _quartieri.has(q) and (_in_corso.is_empty() or _in_corso[0] != q):
			_quartieri_da_fare.append(q)
	_quartieri_da_fare.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return voluti[a] > voluti[b])


## qualche riga di punti del quartiere in costruzione; all'ultima lo mette in scena
func _avanti_un_quartiere(righe: int) -> void:
	if _in_corso.is_empty():
		_in_corso = [_quartieri_da_fare.pop_back(), 0, PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var q: Vector2i = _in_corso[0]
	var mezzo: Vector2 = Vector2(q.x + 0.5, q.y + 0.5) * QUARTIERE
	var area: Dictionary = _area_del_quartiere(mezzo)
	var passo: float = area["passo"]
	var quanti: int = ceili(QUARTIERE / passo)
	var fine: int = mini(int(_in_corso[1]) + righe, quanti)
	_alberi_lontani(area, mezzo, int(_in_corso[1]), fine, _in_corso[2], _in_corso[3], _in_corso[4])
	_in_corso[1] = fine
	if fine < quanti:
		return
	var nodo := Node3D.new()
	nodo.position = Vector3(mezzo.x, 0.0, mezzo.y)
	for g: Array in [[&"albero-quartiere", &"albero-lontano", _in_corso[2]], [&"palma-quartiere", &"palma-lontana", _in_corso[3]]]:
		var righe_sue: PackedFloat32Array = g[2]
		if righe_sue.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _maglie[g[1]]
		mm.instance_count = righe_sue.size() / 16
		mm.buffer = righe_sue
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.material_override = _materiali[g[0]]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(m)
	if not (_in_corso[4] as PackedFloat32Array).is_empty():
		nodo.add_child(OmbreTerra.nodo(_in_corso[4], _ombre))
	add_child(nodo)
	_quartieri[q] = nodo
	_in_corso = []


## le righe di punti da `da` ad `a` di un quartiere: nel bosco un albero ogni quattro punti, più grande; gli isolati tutti, al loro posto
func _alberi_lontani(area: Dictionary, mezzo: Vector2, da: int, a: int, alberi: PackedFloat32Array, palme: PackedFloat32Array,
		ombre: PackedFloat32Array) -> void:
	var passo: float = area["passo"]
	var r: Rect2 = area["r"]
	var n: int = area["n"]
	var codici: PackedByteArray = area["codici"]
	var i0: int = ceili((mezzo.x - QUARTIERE * 0.5 - r.position.x) / passo - 0.5)
	var j0: int = ceili((mezzo.y - QUARTIERE * 0.5 - r.position.y) / passo - 0.5)
	var i1: int = mini(ceili((mezzo.x + QUARTIERE * 0.5 - r.position.x) / passo - 0.5), n)
	var j1: int = mini(ceili((mezzo.y + QUARTIERE * 0.5 - r.position.y) / passo - 0.5), n)
	var foresta: Color = ALTRI_TONI * tono_foresta
	var larga: bool = area["maglia"] > 0.0
	for j: int in range(j0 + da, mini(j0 + a, j1)):
		var riga: int = j * n
		var pari: bool = j & 1 == 0
		for i: int in range(i0, i1):
			var dado: int = hash(Vector2i(i, j)) if larga else 0
			var che: int = _codice_largo(area, i, j, dado) if larga else codici[riga + i]
			if che <= Cosa.CANNA:
				continue
			if not larga:
				dado = hash(Vector2i(i, j))
			if ISOLATI.has(che):
				var uno: Array = _isolato(area, i, j, che, dado)
				if not uno.is_empty():
					_numeri(alberi, mezzo, uno, foresta)
					if _ombre != null:
						OmbreTerra.riga(ombre, alberi, alberi.size() - 16, CHIOMA)
				continue
			if not pari or i & 1 == 1:
				continue
			# un albero ogni quattro punti può finire dovunque fra loro, se no nel bosco si vede la griglia; il palmeto invece sta in fila
			var spargi: float = 1.0 if che == Cosa.PALMETO else 2.2
			var x: float = r.position.x + (i + 1.0 + ((dado & 1023) / 1023.0 - 0.5) * spargi) * passo
			var z: float = r.position.y + (j + 1.0 + ((dado >> 10 & 1023) / 1023.0 - 0.5) * spargi) * passo
			var sorte: float = (dado >> 20 & 1023) / 1023.0
			var tono: float = 0.8 + 0.38 * ((dado >> 5 & 1023) / 1023.0)
			var y: float = float(_quota.call(x, z)) - 0.25
			if larga and y < RIVA_LARGA:
				continue
			var giro: float = (dado >> 15 & 1023) / 1023.0 * TAU
			match che:
				Cosa.FORESTA:
					if sorte < 0.62:           # pochi e con la chioma larga: la giungla fitta tutto attorno sono 30 mila fotografie
						_numeri(alberi, mezzo, [Vector3(x, y, z), giro, 1.28 + 0.7 * sorte, 0.82 + 0.6 * sorte, tono], foresta)
				Cosa.BOSCAGLIA:
					if sorte < 0.5:
						_numeri(alberi, mezzo, [Vector3(x, y, z), giro, 0.4 + 0.5 * sorte, 0.28 + 0.3 * sorte, tono], foresta)
				Cosa.PALMETO, Cosa.PALME:
					# ognuna sta per quattro, quindi ha la chioma più larga; la sua ombra è ciò che dall'alto fa riconoscere un palmeto
					if sorte < (0.86 if che == Cosa.PALMETO else 0.4):
						_numeri(palme, mezzo, [Vector3(x, y, z), giro, 1.3 + 0.4 * sorte, 0.9 + 0.3 * sorte, tono], ALTRI_TONI)
						if _ombre != null:
							OmbreTerra.riga(ombre, palme, palme.size() - 16, CHIOMA_PALMA)


## l'albero isolato del punto (i, j) di un'area, o niente: lo stesso da vicino e da lontano
func _isolato(area: Dictionary, i: int, j: int, che: int, dado: int) -> Array:
	var come: Array = ISOLATI[che]
	var quanti: float = come[0]
	if che == Cosa.KUNAI and hash(Vector2i(i >> 3, j >> 3)) & 7 > 0:
		quanti *= 0.04                   # nell'erba alta gli alberi stanno a boschetti: un riquadro da 64 m su otto
	if (dado >> 20 & 1023) / 1023.0 > quanti:
		return []
	var passo: float = area["passo"]
	var r: Rect2 = area["r"]
	# un filare sta in riga: appena fuori posto
	var spargi: float = 0.25 if che == Cosa.FILARE else 0.9
	var x: float = r.position.x + (i + 0.5 + ((dado & 1023) / 1023.0 - 0.5) * spargi) * passo
	var z: float = r.position.y + (j + 0.5 + ((dado >> 10 & 1023) / 1023.0 - 0.5) * spargi) * passo
	var k: float = (dado >> 5 & 1023) / 1023.0
	var y: float = float(_quota.call(x, z)) - 0.25
	if area["maglia"] > 0.0 and y < RIVA_LARGA:
		return []
	return [Vector3(x, y, z), (dado >> 15 & 1023) / 1023.0 * TAU, lerpf(come[1], come[2], k), lerpf(come[3], come[4], k), 0.8 + 0.38 * k]


## una pianta come la vuole un MultiMesh: 12 numeri di posto e 4 di colore
static func _numeri(elenco: PackedFloat32Array, mezzo: Vector2, p: Array, tono: Color) -> void:
	var pos: Vector3 = p[0]
	var c: float = cos(p[1]) * float(p[2])
	var s: float = sin(p[1]) * float(p[2])
	var t: float = p[4]
	elenco.append_array([c, 0.0, s, pos.x - mezzo.x, 0.0, p[3], 0.0, pos.y, -s, 0.0, c, pos.z - mezzo.y, tono.r * t, tono.g * t, tono.b * t, 1.0])


func _area_di(p: Vector2) -> Dictionary:
	for a: Dictionary in _aree:
		if (a["r"] as Rect2).has_point(p):
			return a
	return {}


## l'area che dà gli alberi lontani di un quartiere: quella che lo contiene tutto (dove non c'è la mappa larga basta il centro);
## niente se è tutto mare o deserto
func _area_del_quartiere(mezzo: Vector2) -> Dictionary:
	var suo := Rect2(mezzo - Vector2.ONE * QUARTIERE * 0.5, Vector2.ONE * QUARTIERE)
	for a: Dictionary in _aree:
		if (a["r"] as Rect2).encloses(suo):
			return a if a["maglia"] == 0.0 or _cresce(a, suo) else {}
	return _area_di(mezzo) if _aree.is_empty() or _aree[-1]["maglia"] == 0.0 else {}


static func _cresce(a: Dictionary, suo: Rect2) -> bool:
	var maglia: float = a["maglia"]
	var lato: int = a["lato"]
	var da: Vector2i = ((suo.position - (a["r"] as Rect2).position) / maglia).floor() - Vector2.ONE
	var fino: Vector2i = ((suo.end - (a["r"] as Rect2).position) / maglia).ceil() + Vector2.ONE
	for v: int in range(maxi(da.y, 0), mini(fino.y, lato)):
		for u: int in range(maxi(da.x, 0), mini(fino.x, lato)):
			if (a["codici"] as PackedByteArray)[v * lato + u] > Cosa.CANNA:
				return true
	return false


## posti e misure di tutte le piante di una cella: nome della maglia -> [posizione, giro, larghezza, altezza, tono]
func piante_della_cella(c: Vector2i) -> Dictionary[StringName, Array]:
	var uscita: Dictionary[StringName, Array] = {&"canna": [], &"kunai": [], &"albero": [], &"cesp-media": [], &"palma": []}
	var mezzo := Vector2(c.x + 0.5, c.y + 0.5) * CELLA
	var area: Dictionary = _area_di(mezzo)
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
			var che: Cosa = cosa(x, z)
			if ISOLATI.has(che):
				var r: Rect2 = area["r"]
				var qui := Vector2i(floori((x - r.position.x) / passo), floori((z - r.position.y) / passo))
				var uno: Array = _isolato(area, qui.x, qui.y, che, hash(qui))
				if not uno.is_empty():
					uscita[&"albero"].append(uno)
			match che:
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
	# le distanze si misurano dal centro della cella, anche se gli alberi stanno in un angolo: lo stesso conto lo fa pianta.gdshader
	var suolo: float = _quota.call(nodo.position.x, nodo.position.z)
	m.custom_aabb = AABB(Vector3(-CELLA * 0.55, suolo - 60.0, -CELLA * 0.55), Vector3(CELLA * 1.1, 120.0, CELLA * 1.1))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(m)

