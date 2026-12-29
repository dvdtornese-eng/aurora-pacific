class_name VegetazioneAlta
extends Node3D
## La vegetazione vera di un'isola alta, solo attorno alla camera e solo nelle aree fitte: canna da zucchero (cartoncini
## alti 2-3 m), alberi delle gole, kiawe della boscaglia, palme di riva e piantagioni di cocco in file, alberi di paese. Che cosa cresce dove è cotto
## (`piante_<area>.bin`: un numero per punto); i posti esatti nascono cella per cella con un seme fisso, quindi sono
## sempre gli stessi. I modelli sono quelli di `modelli/piante.glb`. Coordinate vere.

enum Cosa { NIENTE, CANNA, FORESTA, BOSCAGLIA, PALME, PAESE, PALMETO, KUNAI, FILARE, ROCCE }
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
## i sassi (blocchi di `piante.glb`) si vedono fin qui, in parte del raggio degli alberi
const SASSI_VICINO := 0.6
## due rumori a seme fisso, uguali su ogni dispositivo: quanto è fitto (0..2 volte il normale) e quanto sono alte le piante, a chiazze
## di qualche decina di metri. Senza, ogni bosco e ogni palmeto erano un tappeto con gli alberi tutti della stessa altezza
const SEME_FITTEZZA := 1942
const SEME_ALTEZZA := 1943
## il cartoncino di canna ed erba alta si ferma a questa parte dell'altezza: più su la foto è vuota
const CIMA_CANNA := 0.89
## le fotografie delle celle vicine, messe insieme, cominciano un soffio prima di dove finisce il modello: la loro distanza viaggia
## in numeri corti, e fra i due non deve restare un buco
const SOVRAPPOSTE := 1.0
## metri in più prima di spegnere un gruppo di canna: la camera si muove anche dopo il conto
const MARGINE_RADENTI := 8.0
## il più alto degli alberi (in misure del modello: circa 17 m)
const ALBERO_MASSIMO := 1.55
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
## le fotografie delle celle vicine stanno in un ordine per specie a quartiere (erano due per cella: fino a 70 ordini di disegno)
var _foto_celle: Dictionary[Vector2i, Array] = {}     ## cella -> [righe degli alberi, righe delle palme, scatola dei posti]
var _blocchi: Dictionary[Vector2i, Node3D] = {}       ## quartiere -> il nodo con i due ordini
var _da_rifare: Dictionary[Vector2i, bool] = {}       ## quartieri di cui è cambiata qualche cella
var _radenti: Dictionary[Vector2i, Array] = {}        ## cella -> [[canna o erba alta, scatola dei cespi, fin dove si vedono], …]
var _leggero: bool = false
var _rade: float = 1.0                  ## parte di alberi e cespugli che si pianta (`ProfiloGrafico.vegetazione`)
var _ultima := Vector3(1e9, 0, 0)
var _primo_giro: bool = true
var _saltato: bool = false
var _maglie: Dictionary[StringName, Mesh] = {}
var _materiali: Dictionary[StringName, ShaderMaterial] = {}
var _ombre: ShaderMaterial                ## nel browser, le ombre a terra degli alberi isolati (null = le fa il sole)
## dove non cresce niente: cerchi (x, z, raggio) attorno alle postazioni e ai mezzi a terra della missione, per casella di 64 m
const CASELLA_LIBERA := 64.0
var _liberi: Dictionary[Vector2i, PackedVector3Array] = {}
## le strade della mappa: per casella i tratti (ax, az, bx, bz) che passano vicino; niente tronchi sulla carreggiata
const BANCHINA := 4.0
var _strade: Dictionary[Vector2i, PackedVector4Array] = {}
var _case: CaseAlte                        ## le case vere di questa mappa: non ci crescono alberi dentro
var _muri: Dictionary[Vector2i, PackedVector3Array] = {}      ## per cella, i cerchi (x, z, raggio) delle sue case (cotti al bisogno)
var _fittezza := FastNoiseLite.new()
var _altezza := FastNoiseLite.new()


func prepara(quota: Callable) -> void:
	_quota = quota
	_rumore(_fittezza, SEME_FITTEZZA, 1.0 / 150.0)
	_rumore(_altezza, SEME_ALTEZZA, 1.0 / 90.0)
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
			[&"kunai", Color.WHITE, 0.0, 0.3, 1.0], [&"roccia-media", Color("#9b927f"), 0.55, 1.0, 0.0]]:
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
		if v[0] in [&"palma-lontana", &"albero-lontano"]:
			PianteIsole.ritaglia(s, foto[v[0]])
		s.set_shader_parameter(&"cima", CIMA_CANNA if TONI.has(v[0]) else 1.0)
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
	_rade = p.vegetazione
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
		_materiali[nome].set_shader_parameter(&"blocco_fino", float(_scelta[1]) + CELLA * 0.7)
	for nome: StringName in [&"palma-quartiere", &"albero-quartiere"]:
		_materiali[nome].set_shader_parameter(&"celle_da", float(_scelta[1]) + CELLA * 0.7 - SOVRAPPOSTI)
		_materiali[nome].set_shader_parameter(&"celle_a", _lontano)
	_ripianta()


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
			break
	if _da_fare.is_empty() and _quartieri_da_fare.is_empty() and _in_corso.is_empty():
		_primo_giro = false
		_saltato = false
	for q: Vector2i in _da_rifare:
		_rifai_blocco(q)
	_da_rifare.clear()
	_spegni_i_radenti(occhio)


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
			_radenti.erase(c)
			if _foto_celle.erase(c):
				_da_rifare[_blocco(c)] = true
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
			if che <= Cosa.CANNA or che == Cosa.ROCCE:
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
			# un albero ogni quattro punti può finire dovunque fra loro, se no si vede la griglia
			var spargi: float = 2.2
			var x: float = r.position.x + (i + 1.0 + ((dado & 1023) / 1023.0 - 0.5) * spargi) * passo
			var z: float = r.position.y + (j + 1.0 + ((dado >> 10 & 1023) / 1023.0 - 0.5) * spargi) * passo
			var sorte: float = (dado >> 20 & 1023) / 1023.0
			var tono: float = 0.8 + 0.38 * ((dado >> 5 & 1023) / 1023.0)
			var y: float = float(_quota.call(x, z)) - 0.25
			if (larga and y < RIVA_LARGA) or y < 0.15 or not libero(x, z):
				continue
			var giro: float = (dado >> 15 & 1023) / 1023.0 * TAU
			# le stesse chiazze rade o fitte, basse o alte, che hanno le piante vicine
			var f: float = fittezza(x, z)
			var h: float = altezza_qui(x, z)
			match che:
				Cosa.FORESTA:
					if sorte < 0.55 * f:       # pochi e con la chioma larga: la giungla fitta tutto attorno sono 30 mila fotografie
						_numeri(alberi, mezzo, [Vector3(x, y, z), giro, 1.2 + 0.8 * sorte, (0.75 + 0.7 * sorte) * h, tono], foresta)
				Cosa.BOSCAGLIA:
					if sorte < 0.5 * f:
						_numeri(alberi, mezzo, [Vector3(x, y, z), giro, 0.4 + 0.5 * sorte, (0.28 + 0.3 * sorte) * h, tono], foresta)
				Cosa.PALMETO, Cosa.PALME:
					# ognuna sta per quattro, quindi ha la chioma più larga; la sua ombra è ciò che dall'alto fa riconoscere un palmeto
					if sorte < (0.76 if che == Cosa.PALMETO else 0.4) * f:
						_numeri(palme, mezzo, [Vector3(x, y, z), giro, 1.2 + 0.5 * sorte, (0.85 + 0.35 * sorte) * h, tono], ALTRI_TONI)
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
	if (area["maglia"] > 0.0 and y < RIVA_LARGA) or y < 0.15 or not libero(x, z):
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


static func _rumore(n: FastNoiseLite, seme: int, frequenza: float) -> void:
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = seme
	n.frequency = frequenza
	n.fractal_octaves = 2


## butta via le piante costruite: al prossimo giro rinascono
func _ripianta() -> void:
	for c: Node3D in _celle.values() + _quartieri.values() + _blocchi.values():
		c.queue_free()
	_celle.clear()
	_blocchi.clear()
	_foto_celle.clear()
	_da_rifare.clear()
	_radenti.clear()
	_quartieri.clear()
	_quartieri_da_fare.clear()
	_in_corso.clear()
	_da_fare.clear()
	_ultima = Vector3(1e9, 0, 0)
	_primo_giro = true


## le strade del file della mappa (nome -> [[x, z], ...]): il codice cotto ha passo 8-10 m e le piante spostate ci finivano sopra
func evita_le_strade(strade: Dictionary) -> void:
	_strade.clear()
	for nome: String in strade:
		var linea: Array = strade[nome]
		for i: int in linea.size() - 1:
			var tratto := Vector4(linea[i][0], linea[i][1], linea[i + 1][0], linea[i + 1][1])
			var lunghezza: float = Vector2(tratto.z - tratto.x, tratto.w - tratto.y).length()
			var pezzi: int = maxi(ceili(lunghezza / CASELLA_LIBERA), 1)
			for k: int in pezzi:
				var a := Vector2(tratto.x, tratto.y).lerp(Vector2(tratto.z, tratto.w), float(k) / pezzi)
				var b := Vector2(tratto.x, tratto.y).lerp(Vector2(tratto.z, tratto.w), float(k + 1) / pezzi)
				for v: int in range(floori((minf(a.y, b.y) - BANCHINA) / CASELLA_LIBERA), floori((maxf(a.y, b.y) + BANCHINA) / CASELLA_LIBERA) + 1):
					for u: int in range(floori((minf(a.x, b.x) - BANCHINA) / CASELLA_LIBERA), floori((maxf(a.x, b.x) + BANCHINA) / CASELLA_LIBERA) + 1):
						var q := Vector2i(u, v)
						var qui: PackedVector4Array = _strade.get(q, PackedVector4Array())
						qui.append(Vector4(a.x, a.y, b.x, b.y))
						_strade[q] = qui
	_ripianta()


## le case vere della mappa (Isole le dà dopo aver montato tutto)
func evita_le_case(case: CaseAlte) -> void:
	_case = case
	_muri.clear()


## dove non deve crescere niente: un cerchio (x, z, raggio in metri) per ogni cosa posata a terra. Ripianta tutto
func lascia_liberi(cerchi: Array[Vector3]) -> void:
	_liberi.clear()
	for c: Vector3 in cerchi:
		for v: int in range(floori((c.y - c.z) / CASELLA_LIBERA), floori((c.y + c.z) / CASELLA_LIBERA) + 1):
			for u: int in range(floori((c.x - c.z) / CASELLA_LIBERA), floori((c.x + c.z) / CASELLA_LIBERA) + 1):
				var q := Vector2i(u, v)
				var qui: PackedVector3Array = _liberi.get(q, PackedVector3Array())
				qui.append(c)
				_liberi[q] = qui
	_ripianta()


## vero se in (x, z) non c'è niente di costruito né di posato dalla missione
func libero(x: float, z: float) -> bool:
	if not _liberi.is_empty():
		for c: Vector3 in _liberi.get(Vector2i(floori(x / CASELLA_LIBERA), floori(z / CASELLA_LIBERA)), PackedVector3Array()):
			if Vector2(x - c.x, z - c.y).length_squared() < c.z * c.z:
				return false
	if not _strade.is_empty():
		var p := Vector2(x, z)
		for t: Vector4 in _strade.get(Vector2i(floori(x / CASELLA_LIBERA), floori(z / CASELLA_LIBERA)), PackedVector4Array()):
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, Vector2(t.x, t.y), Vector2(t.z, t.w))) < BANCHINA * BANCHINA:
				return false
	if _case != null:
		var cella := Vector2i(floori(x / CELLA), floori(z / CELLA))
		for v: int in range(cella.y - 1, cella.y + 2):
			for u: int in range(cella.x - 1, cella.x + 2):
				for c: Vector3 in _muri_di(Vector2i(u, v)):
					if Vector2(x - c.x, z - c.y).length_squared() < c.z * c.z:
						return false
	return true


func _muri_di(c: Vector2i) -> PackedVector3Array:
	if _muri.has(c):
		return _muri[c]
	var cerchi := PackedVector3Array()
	var case: Dictionary[StringName, PackedFloat32Array] = _case.case_della_cella(c, Vector2.ZERO)
	for nome: StringName in case:
		var misura: Vector3 = _case.misura(nome)
		var righe: PackedFloat32Array = case[nome]
		for i: int in range(0, righe.size(), 16):
			var largo: float = Vector3(righe[i], righe[i + 4], righe[i + 8]).length() * misura.x
			var lungo: float = Vector3(righe[i + 2], righe[i + 6], righe[i + 10]).length() * misura.z
			# un po' meno della diagonale: gli angoli di un capannone lungo lasciano posto a un cespuglio, i muri no
			cerchi.append(Vector3(righe[i + 3], righe[i + 11], 0.5 * maxf(largo, lungo) + 2.0))
	_muri[c] = cerchi
	return cerchi


## quanto è fitto qui: 0 = radura, 1 = come di solito, fino a 1,7 = macchia. Vale per le piante vicine e per quelle lontane
func fittezza(x: float, z: float) -> float:
	return clampf(1.0 + 2.2 * _fittezza.get_noise_2d(x, z), 0.0, 1.7) * _rade


## quanto sono alte qui (0,7 = giovani, 1,35 = vecchie)
func altezza_qui(x: float, z: float) -> float:
	return clampf(1.0 + 0.8 * _altezza.get_noise_2d(x, z), 0.7, 1.35)


## posti e misure di tutte le piante di una cella: nome della maglia -> [posizione, giro, larghezza, altezza, tono]
func piante_della_cella(c: Vector2i) -> Dictionary[StringName, Array]:
	var uscita: Dictionary[StringName, Array] = {&"canna": [], &"kunai": [], &"albero": [], &"cesp-media": [], &"palma": [], &"roccia-media": []}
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
					var f: float = fittezza(x, z)
					var h: float = altezza_qui(x, z)
					if caso.randf() < 0.55 * f:
						# qualche gigante sopra le altre chiome, e verso il mare palme in mezzo al bosco
						var grande: float = 1.45 if caso.randf() < 0.04 else 1.0
						if caso.randf() < 0.10 and float(_quota.call(x, z)) < 25.0:
							_metti(uscita[&"palma"], caso, x, z, passo, 0.7, 1.0, 0.7 * h, 1.1 * h)
						else:
							_metti(uscita[&"albero"], caso, x, z, passo, 0.55 * grande, 1.15 * grande, minf(0.5 * h * grande, ALBERO_MASSIMO), minf(1.0 * h * grande, ALBERO_MASSIMO))
					elif caso.randf() < 0.12:
						_metti(uscita[&"cesp-media"], caso, x, z, passo, 1.6, 3.2, 1.4, 2.8)
				Cosa.BOSCAGLIA:
					if caso.randf() < 0.28 * fittezza(x, z):
						_metti(uscita[&"cesp-media"], caso, x, z, passo, 1.6, 3.2, 1.6, 3.0)
				Cosa.PALME:
					if caso.randf() < 0.12 * fittezza(x, z):
						var h: float = altezza_qui(x, z)
						_metti(uscita[&"palma"], caso, x, z, passo, 0.7, 1.1, 0.65 * h, 1.2 * h)
					elif caso.randf() < 0.05:
						_metti(uscita[&"cesp-media"], caso, x, z, passo, 1.2, 2.4, 1.0, 2.2)
				Cosa.PALMETO:
					# fuori posto quanto basta perché le file si perdano; a chiazze rade o fitte, giovani o vecchie, e qualche cespuglio
					var f: float = fittezza(x, z)
					var h: float = altezza_qui(x, z)
					if caso.randf() < 0.76 * f:
						_metti(uscita[&"palma"], caso, x, z, passo, 0.65, 1.1, 0.7 * h, 1.15 * h, 0.48)
					elif caso.randf() < 0.14:
						_metti(uscita[&"cesp-media"], caso, x, z, passo, 1.2, 2.6, 1.0, 2.4)
				Cosa.KUNAI:
					if fittezza(x, z) > 0.25:
						var h: float = altezza_qui(x, z)
						for k: int in 4:
							_metti(uscita[&"kunai"], caso, x, z, passo, 2.4, 3.6, 0.9 * h, 1.6 * h)
				Cosa.ROCCE:
					for k: int in 2:
						if caso.randf() < 0.45:
							_metti(uscita[&"roccia-media"], caso, x, z, passo, 0.35, 1.5, 0.25, 1.3)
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
	# il punto spostato non deve finire fuori (su una strada o una pista), né in mare
	if cosa(px, pz) == Cosa.NIENTE:
		return
	var y: float = float(_quota.call(px, pz))
	if y < 0.4 or not libero(px, pz):
		return
	elenco.append([Vector3(px, y - 0.25, pz), caso.randf() * TAU, lerpf(largo_a, largo_b, k),
			lerpf(alto_a, alto_b, k), caso.randf_range(0.72, 1.24)])


func _fai(c: Vector2i) -> Node3D:
	var nodo := Node3D.new()
	nodo.position = Vector3((c.x + 0.5) * CELLA, 0.0, (c.y + 0.5) * CELLA)
	var piante: Dictionary[StringName, Array] = piante_della_cella(c)
	var vicino: float = _scelta[2]
	var medio: float = _scelta[3]
	var margine: float = CELLA * 0.7
	var radenti: Array[Array] = []
	for erba: Array in [[&"canna", float(_scelta[0])], [&"kunai", float(_scelta[0]) * KUNAI_VICINO]]:
		var m: MultiMeshInstance3D = _gruppo(nodo, erba[0], piante[erba[0]], 0.0, float(erba[1]) + margine, false)
		if m != null:
			radenti.append([m, _scatola(piante[erba[0]]), float(erba[1]) + MARGINE_RADENTI])
	if not radenti.is_empty():
		_radenti[c] = radenti
	# le fotografie di questa cella vanno nell'ordine del quartiere, insieme a quelle delle vicine. `suolo` è la quota del centro della
	# cella, da cui il motore misura i modelli (vedi `_gruppo`)
	var suolo: float = _quota.call(nodo.position.x, nodo.position.z)
	var foto: Array = [PackedFloat32Array(), PackedFloat32Array(), AABB(Vector3(nodo.position.x, suolo, nodo.position.z), Vector3.ZERO)]
	var quale: int = 0
	for specie: Array in [[&"albero", &"albero", &"albero-media", &"albero-lontano"], [&"palma", &"palma", &"palma-media", &"palma-lontana"]]:
		var fitta: bool = _leggero and piante[specie[0]].size() > CELLA_FITTA
		var intera: float = 0.0 if fitta else vicino
		var media: float = CELLA * 0.7 if fitta else medio
		_gruppo(nodo, specie[1], piante[specie[0]], 0.0, intera, true)
		_gruppo(nodo, specie[2], piante[specie[0]], intera, media, false)
		_fotografie(foto, quale, c, suolo, specie[3], piante[specie[0]], media)
		quale += 1
	_gruppo(nodo, &"cesp-media", piante[&"cesp-media"], 0.0, float(_scelta[1]) * 0.7 + margine, false)
	_gruppo(nodo, &"roccia-media", piante[&"roccia-media"], 0.0, float(_scelta[1]) * SASSI_VICINO + margine, false)
	add_child(nodo)
	if not ((foto[0] as PackedFloat32Array).is_empty() and (foto[1] as PackedFloat32Array).is_empty()):
		_foto_celle[c] = foto
		_da_rifare[_blocco(c)] = true
	return nodo


func _tono(nome: StringName) -> Color:
	return TONI.get(nome, ALTRI_TONI if nome in [&"palma", &"palma-media", &"palma-lontana", &"roccia-media"] else ALTRI_TONI * tono_foresta)


static func _blocco(c: Vector2i) -> Vector2i:
	return Vector2i((Vector2(c) * CELLA / QUARTIERE).floor())


static func _scatola(elenco: Array) -> AABB:
	var scatola := AABB(elenco[0][0], Vector3.ZERO)
	for p: Array in elenco:
		scatola = scatola.expand(p[0])
	return scatola


## le righe delle fotografie di una cella: come le vuole il MultiMesh del quartiere, con in più (`INSTANCE_CUSTOM`) il centro della
## cella rispetto alla pianta, la sua quota (`suolo`) e la distanza da cui comincia la fotografia
func _fotografie(foto: Array, quale: int, c: Vector2i, suolo: float, nome: StringName, elenco: Array, da: float) -> void:
	var righe: PackedFloat32Array = foto[quale]
	var blocco: Vector2 = (Vector2(_blocco(c)) + Vector2(0.5, 0.5)) * QUARTIERE
	var centro: Vector2 = (Vector2(c) + Vector2(0.5, 0.5)) * CELLA
	var scatola: AABB = foto[2]
	var tono: Color = _tono(nome)
	for p: Array in elenco:
		var pos: Vector3 = p[0]
		_numeri(righe, blocco, p, tono)
		righe.append_array([centro.x - pos.x, centro.y - pos.z, suolo, da - SOVRAPPOSTE])
		scatola = scatola.expand(pos)
	foto[2] = scatola


## rifà i due ordini di un quartiere dalle celle che ci sono adesso
func _rifai_blocco(q: Vector2i) -> void:
	var lato: int = int(QUARTIERE / CELLA)
	var righe: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
	var scatola := AABB()
	var vuoto: bool = true
	for v: int in lato:
		for u: int in lato:
			var c: Vector2i = q * lato + Vector2i(u, v)
			if not _foto_celle.has(c):
				continue
			righe[0].append_array(_foto_celle[c][0])
			righe[1].append_array(_foto_celle[c][1])
			scatola = _foto_celle[c][2] if vuoto else scatola.merge(_foto_celle[c][2])
			vuoto = false
	if _blocchi.has(q):
		_blocchi[q].queue_free()
		_blocchi.erase(q)
	if vuoto:
		return
	var nodo := Node3D.new()
	var mezzo: Vector2 = (Vector2(q) + Vector2(0.5, 0.5)) * QUARTIERE
	nodo.position = Vector3(mezzo.x, 0.0, mezzo.y)
	# quanto sporge un cartoncino attorno al piede della sua pianta
	scatola = AABB(scatola.position - nodo.position - Vector3(10.0, 4.0, 10.0), scatola.size + Vector3(20.0, 24.0, 20.0))
	for k: int in 2:
		if righe[k].is_empty():
			continue
		var nome: StringName = [&"albero-lontano", &"palma-lontana"][k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _maglie[nome]
		mm.instance_count = righe[k].size() / 20
		mm.buffer = righe[k]
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.material_override = _materiali[nome]
		m.custom_aabb = scatola
		# oltre, tutte le celle del quartiere sono più lontane di dove arrivano le fotografie
		m.visibility_range_end = float(_scelta[1]) + CELLA * 0.7 + scatola.size.length() * 0.5
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(m)
	add_child(nodo)
	_blocchi[q] = nodo


## canna ed erba alta spariscono cespo per cespo a qualche centinaio di metri (lo fa lo shader): il gruppo intero si spegne appena
## anche il punto più vicino è oltre, se no in quota erano decine di ordini e centomila vertici per non disegnare niente
func _spegni_i_radenti(occhio: Vector3) -> void:
	for gruppi: Array in _radenti.values():
		for g: Array in gruppi:
			var scatola: AABB = g[1]
			(g[0] as MultiMeshInstance3D).visible = occhio.distance_squared_to(occhio.clamp(scatola.position, scatola.end)) < float(g[2]) * float(g[2])


func _gruppo(nodo: Node3D, nome: StringName, elenco: Array, da: float, a: float, ombre: bool) -> MultiMeshInstance3D:
	var n: int = elenco.size()
	if n == 0 or a <= da:
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _maglie[nome]
	mm.instance_count = n
	var tono: Color = _tono(nome)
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
	return m

