class_name CaseAlte
extends Node3D
## Le case vere di una città (modelli Meshy di `mezzi/citta/`), attorno alla camera. Dove stanno gli isolati è cotto da
## `cuoci/case.py` (`case.bin`: un isolato per riga, un bit per casa); quale casa, girata come e di che tono lo decide un seme preso
## dal posto, quindi sono sempre le stesse. Tre misure: vicino il modello intero, poi la copia leggera casa per casa, e nei quartieri
## più lontani un tetto solo per ogni fila di quattro case; oltre resta la città dipinta sul terreno. Coordinate vere.

enum Tipo { CITTA, PAESE, OFFICINE, VILLAGGIO, CASERME, PALAZZI }
const CELLA := 128.0                      ## la stessa di case.py
const QUARTIERE := 4                      ## celle per lato di un quartiere, che si apre in celle quando ci si avvicina
const LATO := CELLA * QUARTIERE
const SPORGE := 70.0                      ## le case di un isolato sporgono dalla cella del suo centro
## come case.py: colonne, righe, passo fra le case
const POSTI: Dictionary[Tipo, Array] = {Tipo.CITTA: [8, 5, 13.6, 11.7], Tipo.PAESE: [4, 6, 24.0, 19.0], Tipo.OFFICINE: [4, 1, 33.0, 40.0],
	Tipo.VILLAGGIO: [8, 6, 17.0, 22.0], Tipo.CASERME: [4, 4, 34.0, 27.0], Tipo.PALAZZI: [2, 2, 37.0, 25.0]}
const FILA := 4                           ## quante case diventano un tetto solo nei quartieri lontani
const TESTA := 8                          ## byte prima dell'indice (quante celle, quanti isolati)
const RIGA := 20                          ## byte per isolato
## per profilo: fin dove si vedono, fin dove i quartieri sono aperti casa per casa, fin dove il modello intero (0 = mai)
const SCELTE: Dictionary[StringName, Array] = {
	&"ultra": [5000.0, 900.0, 420.0], &"high": [3800.0, 600.0, 300.0], &"medium": [3000.0, 420.0, 200.0],
	&"low": [1200.0, 150.0, 0.0], &"mobile": [1700.0, 240.0, 130.0], &"web": [1500.0, 220.0, 120.0],
}
const PIU_IN_LA := 1.7                    ## dove non ci sono città ma solo paesi e baracche, che pesano poco, si vedono da più lontano: di quanto
const TEMPO := 1500                       ## microsecondi al più per fotogramma, dopo il primo giro (sempre almeno un pezzo)…
const TEMPO_TAGLIO := 7000                ## … e quando la camera salta altrove, finché non ha finito
const SALTO := 400.0                      ## metri in un colpo solo: è un'altra inquadratura
## i tetti della fotografia sono più scuri della città dipinta: schiariti e scaldati finché da lontano le due si confondono
const TONO := Color(1.52, 1.46, 1.38)
const TONO_PALAZZI := 0.8                 ## i muri di pietra e mattoni sono già chiari: di quel tono ne basta una parte
const PALAZZI: Array[StringName] = [&"palazzo_mattoni", &"palazzo_pietra", &"palazzo_lungo", &"palazzo_alto"]
## la casa piccola: di solito da lontano è la grande rimpicciolita (un ordine di disegno in meno per cella). A Clark è una capanna col
## tetto di foglie e resta sé stessa; a Oahu capanne non ce n'erano, ed è sempre la grande rimpicciolita
enum Piccole { VICINO, SEMPRE, MAI }

## un quartiere: il nodo da lontano e, se è aperto, le sue celle
class Quartiere:
	extends RefCounted
	var lontano: Node3D
	var palazzi: Node3D                   ## le copie leggere dei palazzi restano a quartieri anche da vicino: quattro forme per cella sarebbero troppi ordini
	var ombre: Node3D                     ## le ombre a terra, sempre a quartieri
	var celle: Dictionary[Vector2i, Node3D] = {}
	var intere: Dictionary[Vector2i, Node3D] = {}
	var aperto: bool = false              ## lo si vuole casa per casa (finché le celle non ci sono tutte si vede quello da lontano)


var _byte: PackedByteArray
var _celle: Dictionary[Vector2i, Vector2i] = {}      ## cella -> primo isolato, quanti
var _per_quartiere: Dictionary[Vector2i, Array] = {}     ## quartiere -> le sue celle con delle case
var _inizio: int = 0                      ## dove cominciano le righe
var _quota: Callable
var _scelta: Array = SCELTE[&"high"]
var _fin_dove: float = 3800.0             ## fin dove si vedono, con questo profilo e questa mappa
var _ombre: bool = true
var _vivi: Dictionary[Vector2i, Quartiere] = {}
var _da_fare: Array[Array] = []           ## [distanza, quartiere, cella o null, modello intero]
var _ultima := Vector3(1e9, 0, 0)
var _primo_giro: bool = true
var _taglio: bool = false
var _maglie: Dictionary[StringName, Mesh] = {}
var _materiali: Dictionary[StringName, ShaderMaterial] = {}      ## maglia -> il materiale del suo file
var _palazzi_lontani: ShaderMaterial
var _ombre_a_terra: ShaderMaterial        ## nel browser (null = le fa il sole)
var _piccole: Piccole = Piccole.VICINO
var _rimpicciolita := Vector3.ONE         ## quanto si stringe la grande per fare la piccola


## quanto è grande il modello di una casa (a scala 1): la vegetazione non ci cresce dentro
func misura(nome: StringName) -> Vector3:
	return _maglie[nome].get_aabb().size


## `modelli`: il .glb con casa_grande, casa_piccola, capannone, ciminiera e, se ci sono, le copie leggere «_lontana» o «_lontano»
func prepara(quota: Callable, modelli: PackedScene, byte: PackedByteArray, piccole: Piccole = Piccole.VICINO) -> void:
	_quota = quota
	_piccole = piccole
	_byte = byte
	var quante: int = byte.decode_s32(0)
	_inizio = TESTA + quante * 16
	var indice: PackedInt32Array = byte.slice(TESTA, _inizio).to_int32_array()
	for i: int in quante:
		var c := Vector2i(indice[i * 4], indice[i * 4 + 1])
		_celle[c] = Vector2i(indice[i * 4 + 2], indice[i * 4 + 3])
		var q := Vector2i(floori(c.x / float(QUARTIERE)), floori(c.y / float(QUARTIERE)))
		if not _per_quartiere.has(q):
			_per_quartiere[q] = []
		_per_quartiere[q].append(c)
	aggiungi_modelli(modelli)
	_rimpicciolita = _maglie[&"casa_piccola"].get_aabb().size / _maglie[&"casa_grande"].get_aabb().size


func _solo_paesi() -> bool:
	for i: int in range(_inizio + 9, _byte.size(), RIGA):          # il tipo sta al nono byte (RIGA in case.py)
		if _byte[i] != Tipo.VILLAGGIO and _byte[i] != Tipo.CASERME and _byte[i] != Tipo.OFFICINE:
			return false
	return true


## un altro file di modelli con la sua fotografia (i palazzi del centro); prima di `imposta_profilo`
func aggiungi_modelli(modelli: PackedScene) -> void:
	var materiale := ShaderMaterial.new()
	materiale.shader = load("res://isole/casa.gdshader")
	materiale.set_shader_parameter(&"foto", load(modelli.resource_path.get_basename() + "_colore.webp"))
	var radice: Node = modelli.instantiate()
	for f: Node in radice.find_children("*", "MeshInstance3D", true, false):
		_maglie[StringName(f.name)] = (f as MeshInstance3D).mesh
		_materiali[StringName(f.name)] = materiale
	radice.free()


## le ombre a terra, dove il sole non ne fa: `terreno` è un materiale del terreno
func fai_ombre(terreno: ShaderMaterial) -> void:
	_ombre_a_terra = OmbreTerra.materiale(terreno, false)


func imposta_profilo(p: ProfiloGrafico) -> void:
	_scelta = SCELTE.get(p.nome, SCELTE[p.come()])
	_fin_dove = float(_scelta[0]) * (PIU_IN_LA if _solo_paesi() else 1.0)
	_ombre = not p.leggero()
	for m: ShaderMaterial in _materiali.values():
		m.set_shader_parameter(&"sfuma", _fin_dove)
	if _maglie.has(PALAZZI[0]):
		_palazzi_lontani = _materiali[PALAZZI[0]].duplicate() as ShaderMaterial
		_palazzi_lontani.set_shader_parameter(&"celle_da", _fin_dove_intere())
	for f: Node in get_children():
		f.queue_free()
	_vivi.clear()
	_da_fare.clear()
	_ultima = Vector3(1e9, 0, 0)
	_primo_giro = true


## `occhio` in coordinate vere
func aggiorna(occhio: Vector3) -> void:
	if Vector2(occhio.x - _ultima.x, occhio.z - _ultima.z).length_squared() > 40.0 * 40.0 or absf(occhio.y - _ultima.y) > 30.0:
		_taglio = _taglio or occhio.distance_squared_to(_ultima) > SALTO * SALTO
		_ultima = occhio
		_scegli(occhio)
	var via: int = Time.get_ticks_usec()
	while not _da_fare.is_empty():
		_costruisci(_da_fare.pop_back())
		if not _primo_giro and Time.get_ticks_usec() - via > (TEMPO_TAGLIO if _taglio else TEMPO):
			break
	_taglio = _taglio and not _da_fare.is_empty()
	_primo_giro = false


## quanto manca dalla camera all'orlo di un riquadro di lato `lato` con l'angolo in `c` * lato
static func _distanza(occhio: Vector3, alto: float, c: Vector2i, lato: float) -> float:
	var mezzo: Vector2 = (Vector2(c) + Vector2(0.5, 0.5)) * lato
	var fuori := Vector2(maxf(absf(occhio.x - mezzo.x) - lato * 0.5, 0.0), maxf(absf(occhio.z - mezzo.y) - lato * 0.5, 0.0))
	return Vector2(fuori.length(), alto).length()


## quali quartieri tenere, quali aprire, che cosa resta da costruire
func _scegli(occhio: Vector3) -> void:
	var alto: float = maxf(occhio.y - maxf(float(_quota.call(occhio.x, occhio.z)), 0.0), 0.0)
	var apri: float = _scelta[1]
	var intero: float = _fin_dove_intere()
	var mio := Vector2i(floori(occhio.x / LATO), floori(occhio.z / LATO))
	var giro: int = ceili(_fin_dove / LATO)
	_da_fare.clear()
	for q: Vector2i in _vivi.keys():
		if _distanza(occhio, alto, q, LATO) > _fin_dove + SPORGE * 2.0:
			_chiudi(_vivi[q])
			for n: Node3D in [_vivi[q].lontano, _vivi[q].palazzi, _vivi[q].ombre]:
				if n != null:
					n.queue_free()
			_vivi.erase(q)
	for z: int in range(mio.y - giro, mio.y + giro + 1):
		for x: int in range(mio.x - giro, mio.x + giro + 1):
			var q := Vector2i(x, z)
			if not _per_quartiere.has(q):
				continue
			var d: float = _distanza(occhio, alto, q, LATO)
			if d > _fin_dove:
				continue
			if not _vivi.has(q):
				_vivi[q] = Quartiere.new()
			var v: Quartiere = _vivi[q]
			if v.lontano == null:
				_da_fare.append([d, q, null, false])
			# si richiude un poco più in là di dove si apre: volando sul confine non va avanti e indietro
			if d < apri:
				v.aperto = true
			elif v.aperto and d > apri * 1.25 + 60.0:
				_chiudi(v)
			if not v.aperto:
				continue
			for c: Vector2i in _per_quartiere[q]:
				var vicino: float = _distanza(occhio, alto, c, CELLA)
				if not v.celle.has(c):
					_da_fare.append([vicino, q, c, false])
				if intero > 0.0 and vicino < intero + CELLA and not v.intere.has(c):
					_da_fare.append([vicino - 1.0, q, c, true])
				elif v.intere.has(c) and vicino > intero + CELLA * 3.0:
					v.intere[c].queue_free()
					v.intere.erase(c)
	# pop_back prende per prime le più vicine
	_da_fare.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])


func _chiudi(v: Quartiere) -> void:
	v.aperto = false
	for n: Node3D in v.celle.values() + v.intere.values():
		n.queue_free()
	v.celle.clear()
	v.intere.clear()
	if v.lontano != null:
		v.lontano.visible = true


func _costruisci(che: Array) -> void:
	var q: Vector2i = che[1]
	var v: Quartiere = _vivi[q]
	if che[2] == null:
		_fai_quartiere(q, v)
	elif che[3]:
		v.intere[che[2]] = _fai_cella(che[2], true)
	else:
		v.celle[che[2]] = _fai_cella(che[2], false)
	if v.aperto:
		var pronte: bool = v.celle.size() == _per_quartiere[q].size()
		if v.lontano != null:
			v.lontano.visible = not pronte
		for n: Node3D in v.celle.values() + v.intere.values():
			n.visible = pronte


## la distanza dal centro della cella fino a cui si disegna il modello intero (0 = mai)
func _fin_dove_intere() -> float:
	return 0.0 if float(_scelta[2]) <= 0.0 else float(_scelta[2]) + CELLA * 0.5


## le case di una cella: nome della maglia -> 16 numeri per casa, come li vuole un MultiMesh (posto rispetto a `mezzo`, colore).
## `a_file`: in città un tetto lungo per ogni fila di case, per i quartieri lontani
func case_della_cella(c: Vector2i, mezzo: Vector2, a_file: bool = false) -> Dictionary[StringName, PackedFloat32Array]:
	var grandi: PackedFloat32Array = []
	var piccole: PackedFloat32Array = []
	var capannoni: PackedFloat32Array = []
	var ciminiere: PackedFloat32Array = []
	var palazzi: Dictionary[StringName, PackedFloat32Array] = {}
	var caso := RandomNumberGenerator.new()
	var quali: Vector2i = _celle.get(c, Vector2i.ZERO)
	for i: int in range(quali.x, quali.x + quali.y):
		var da: int = _inizio + i * RIGA
		var centro := Vector2(_byte.decode_float(da), _byte.decode_float(da + 4))
		var giro: float = _byte[da + 8] / 256.0 * TAU
		var tipo: Tipo = _byte[da + 9] as Tipo
		var posti: int = _byte.decode_u64(da + 12)
		var forma: Array = POSTI[tipo]
		var colonne: int = forma[0]
		var passo := Vector2(forma[2], forma[3])
		var primo: Vector2 = -Vector2(colonne - 1, int(forma[1]) - 1) * 0.5 * passo
		caso.seed = hash(Vector2i(centro.round()))
		if a_file and tipo == Tipo.CITTA:
			for k: int in range(0, colonne * int(forma[1]), FILA):
				var fila: int = (posti >> k) & ((1 << FILA) - 1)
				if fila == 0:
					continue
				var a: int = 0
				while fila & (1 << a) == 0:
					a += 1
				var b: int = FILA - 1
				while fila & (1 << b) == 0:
					b -= 1
				var p: Vector2 = primo + Vector2(k % colonne + (a + b) * 0.5, k / colonne) * passo
				_metti(grandi, mezzo, centro + p.rotated(giro), giro, caso, caso.randf_range(0.93, 1.04), (b - a) * passo.x / 12.0 + 1.0, b - a + 1)
			continue
		for k: int in colonne * int(forma[1]):
			if posti & (1 << k) == 0:
				continue
			var p: Vector2 = primo + Vector2(k % colonne, k / colonne) * passo
			var sorte: float = caso.randf()
			var tono: float = caso.randf_range(0.76, 1.18)
			match tipo:
				Tipo.CITTA:
					# case a schiera lungo la via: due falde uguali, qualche lotto con due casette
					var mezzo_giro: float = PI if caso.randf() < 0.5 else 0.0
					if sorte < 0.66:
						_metti(grandi, mezzo, centro + p.rotated(giro), giro + mezzo_giro, caso, tono)
					else:
						_metti(piccole, mezzo, centro + (p + Vector2(-3.3, 0.0)).rotated(giro), giro + mezzo_giro, caso, tono)
						if sorte < 0.92:
							_metti(piccole, mezzo, centro + (p + Vector2(3.3, caso.randf_range(-1.5, 1.5))).rotated(giro), giro, caso, tono * 0.94)
				Tipo.PAESE:
					# fattorie sparse: girate a caso di un quarto di giro, metà con una rimessa accanto
					var verso: float = giro + PI * 0.5 * caso.randi_range(0, 3)
					p += Vector2(caso.randf_range(-2.5, 2.5), caso.randf_range(-2.0, 2.0))
					_metti(grandi, mezzo, centro + p.rotated(giro), verso, caso, tono)
					if sorte < 0.5:
						_metti(piccole, mezzo, centro + (p + Vector2(10.5 if sorte < 0.25 else -10.5, caso.randf_range(-1.0, 1.0))).rotated(giro), verso, caso, tono * 0.92)
				Tipo.OFFICINE:
					if sorte < 0.12:
						_metti(ciminiere, mezzo, centro + p.rotated(giro), giro, caso, tono)
					else:
						_metti(capannoni, mezzo, centro + p.rotated(giro), giro + (PI if sorte < 0.56 else 0.0), caso, tono)
				Tipo.VILLAGGIO:
					# le case dei lavoratori delle piantagioni: in fila lungo la via, tutte girate uguali, ogni tanto una casetta dietro
					p += Vector2(caso.randf_range(-1.2, 1.2), caso.randf_range(-1.0, 1.0))
					_metti(grandi if sorte < 0.6 else piccole, mezzo, centro + p.rotated(giro), giro, caso, tono)
					if sorte < 0.2:
						_metti(piccole, mezzo, centro + (p + Vector2(caso.randf_range(-3.0, 3.0), 10.0)).rotated(giro), giro + PI * 0.5, caso, tono * 0.9)
				Tipo.PALAZZI:
					# uffici, banche e grandi magazzini: ognuno il suo, con la facciata su una delle due vie
					var quale: StringName = PALAZZI[0 if sorte < 0.34 else 1 if sorte < 0.62 else 2 if sorte < 0.84 else 3]
					if not palazzi.has(quale):
						palazzi[quale] = PackedFloat32Array()
					_metti(palazzi[quale], mezzo, centro + p.rotated(giro), giro + (PI if k < colonne else 0.0), caso, tono * TONO_PALAZZI, 0.86 if quale == &"palazzo_lungo" else 1.0)
				Tipo.CASERME:
					_metti(capannoni, mezzo, centro + p.rotated(giro), giro, caso, lerpf(1.0, tono, 0.4))
	palazzi.merge({&"casa_grande": grandi, &"casa_piccola": piccole, &"capannone": capannoni, &"ciminiera": ciminiere})
	return palazzi


## `giro` in senso orario visto dall'alto, come le piste e gli isolati (x est, z sud); `lunga`: quante volte più lunga lungo il colmo,
## `quante` case fa finta di essere (lo legge casa.gdshader)
func _metti(elenco: PackedFloat32Array, mezzo: Vector2, p: Vector2, giro: float, caso: RandomNumberGenerator, tono: float, lunga: float = 1.0, quante: int = 1) -> void:
	var largo: float = caso.randf_range(0.94, 1.08)
	var alta: float = caso.randf_range(0.9, 1.14)
	var c: float = cos(giro) * largo
	var s: float = sin(giro) * largo
	var calda: float = caso.randf_range(-0.04, 0.06)
	elenco.append_array([c * lunga, 0.0, -s, p.x - mezzo.x, 0.0, alta, 0.0, float(_quota.call(p.x, p.y)) - 0.35, s * lunga, 0.0, c, p.y - mezzo.y,
			TONO.r * tono * (1.0 + calda), TONO.g * tono, TONO.b * tono * (1.0 - calda), float(quante)])


func _fai_cella(c: Vector2i, intere: bool) -> Node3D:
	var mezzo: Vector2 = (Vector2(c) + Vector2(0.5, 0.5)) * CELLA
	var case: Dictionary[StringName, PackedFloat32Array] = case_della_cella(c, mezzo)
	var fino: float = _fin_dove_intere()
	if not intere:
		_solo_palazzi(case)
		return _nodo(mezzo, CELLA, _alleggerisci(case), fino, 0.0, false)
	var nodo: Node3D = _nodo(mezzo, CELLA, {}, 0.0, 0.0, false)
	if _piccole == Piccole.MAI:
		case = _unisci(case)
	for nome: StringName in case:
		_gruppo(nodo, nome, case[nome], CELLA, 0.0, fino, _ombre)
	return nodo


func _fai_quartiere(q: Vector2i, v: Quartiere) -> void:
	var mezzo: Vector2 = (Vector2(q) + Vector2(0.5, 0.5)) * LATO
	var tutte: Dictionary[StringName, PackedFloat32Array] = {}
	for c: Vector2i in _per_quartiere[q]:
		var case: Dictionary[StringName, PackedFloat32Array] = _alleggerisci(case_della_cella(c, mezzo, true))
		for nome: StringName in case:
			if not tutte.has(nome):
				tutte[nome] = PackedFloat32Array()
			tutte[nome].append_array(case[nome])
	var ombre: PackedFloat32Array = _ombre_di(tutte)
	var palazzi: Dictionary[StringName, PackedFloat32Array] = _solo_palazzi(tutte)
	v.lontano = _nodo(mezzo, LATO, tutte, 0.0, 0.0, false)
	if not palazzi.is_empty():
		v.palazzi = _nodo(mezzo, LATO, palazzi, 0.0, 0.0, false)
		for m: MultiMeshInstance3D in v.palazzi.get_children():
			m.material_override = _palazzi_lontani
	if not ombre.is_empty():
		v.ombre = Node3D.new()
		v.ombre.position = Vector3(mezzo.x, 0.0, mezzo.y)
		v.ombre.add_child(OmbreTerra.nodo(ombre, _ombre_a_terra))
		add_child(v.ombre)


## le ombre di un quartiere: ogni casa la sua, tranne in città, dove i tetti a file si toccano
func _ombre_di(case: Dictionary[StringName, PackedFloat32Array]) -> PackedFloat32Array:
	var ombre: PackedFloat32Array = []
	if _ombre_a_terra == null:
		return ombre
	for nome: StringName in case:
		var misura: Vector3 = _maglie[nome].get_aabb().size * Vector3(0.5, 1.0, 0.5)
		var righe: PackedFloat32Array = case[nome]
		for i: int in range(0, righe.size(), 16):
			if righe[i + 15] < 1.5:
				OmbreTerra.riga(ombre, righe, i, misura)
	return ombre


## toglie i palazzi dall'elenco e li ritorna
static func _solo_palazzi(case: Dictionary[StringName, PackedFloat32Array]) -> Dictionary[StringName, PackedFloat32Array]:
	var suoi: Dictionary[StringName, PackedFloat32Array] = {}
	for nome: StringName in PALAZZI:
		if case.has(nome):
			suoi[nome] = case[nome]
			case.erase(nome)
	return suoi


func _alleggerisci(case: Dictionary[StringName, PackedFloat32Array]) -> Dictionary[StringName, PackedFloat32Array]:
	return case if _piccole == Piccole.SEMPRE else _unisci(case)


## le casette diventano la casa grande rimpicciolita
func _unisci(case: Dictionary[StringName, PackedFloat32Array]) -> Dictionary[StringName, PackedFloat32Array]:
	var tutte: PackedFloat32Array = case[&"casa_grande"]
	var piccole: PackedFloat32Array = case[&"casa_piccola"]
	for i: int in range(0, piccole.size(), 16):
		for r: int in 3:
			piccole[i + r * 4] *= _rimpicciolita.x
			piccole[i + r * 4 + 1] *= _rimpicciolita.y
			piccole[i + r * 4 + 2] *= _rimpicciolita.z
	tutte.append_array(piccole)
	var unite: Dictionary[StringName, PackedFloat32Array] = case.duplicate()
	unite.erase(&"casa_piccola")
	unite[&"casa_grande"] = tutte
	return unite


func _nodo(mezzo: Vector2, lato: float, case: Dictionary[StringName, PackedFloat32Array], da: float, a: float, ombre: bool) -> Node3D:
	var nodo := Node3D.new()
	nodo.position = Vector3(mezzo.x, 0.0, mezzo.y)
	for nome: StringName in case:
		_gruppo(nodo, _lontana(nome), case[nome], lato, da, a, ombre)
	add_child(nodo)
	return nodo


## la copia leggera, se il file dei modelli ce l'ha
func _lontana(nome: StringName) -> StringName:
	for fine: String in ["_lontana", "_lontano"]:
		if _maglie.has(StringName(nome + fine)):
			return StringName(nome + fine)
	return nome


func _gruppo(nodo: Node3D, nome: StringName, righe: PackedFloat32Array, lato: float, da: float, a: float, ombre: bool) -> void:
	if righe.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _maglie[nome]
	mm.instance_count = righe.size() / 16
	mm.buffer = righe
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = _materiali[nome]
	# la stessa scatola per il modello intero e per quello leggero: il motore misura la distanza dal suo centro, così il cambio è insieme
	var largo: float = lato * 0.5 + SPORGE
	m.custom_aabb = AABB(Vector3(-largo, float(_quota.call(nodo.position.x, nodo.position.z)) - 60.0, -largo), Vector3(largo * 2.0, 180.0, largo * 2.0))
	m.visibility_range_begin = da
	m.visibility_range_end = a
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(m)
