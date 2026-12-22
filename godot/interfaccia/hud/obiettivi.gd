extends RefCounted
## Gli obiettivi detti dal nucleo (Evento.OBIETTIVO: nome = chiave, forza 0 nuovo, 1 riuscito, -1 fallito) e chi va
## segnato in scena finché sono aperti. I dati delle missioni non dicono su quale mezzo cade un obiettivo: sta scritto qui.
## Un mezzo si riconosce, nell'ordine: dal campo `gruppo` se il nucleo lo dà; per le navi dal tipo scritto nella
## missione; per un gruppo di aerei dal tipo, solo se in quella missione non lo ha nessun altro gruppo. Se non si
## riconosce con certezza non si segna niente.

const NAVE_VICINA: String = "*nave"
## id dell'obiettivo -> gruppi o navi della missione
const BERSAGLI: Dictionary[String, Array] = {
	"difendi": ["kate", "val"], "salva_tre": ["zero_b"],
	"siluro": ["hiryu"], "incrociatore": [NAVE_VICINA], "copri_sei": ["zero_coda"],
	"bomba": ["kaga"], "secondo": ["kaga"], "stringiti": ["compagni"], "davanti": ["zero_fronte"],
}

var stati: Dictionary[String, int] = {}   ## in ordine di comparsa: 0 aperto, 1 riuscito, -1 fallito
var _detti: Dictionary[String, int] = {}  ## il mezzo indicato dall'evento (`chi`), se il nucleo lo dice
var _colpite: Dictionary[int, bool] = {}  ## navi che il giocatore ha già preso


func azzera() -> void:
	stati.clear()
	_detti.clear()
	_colpite.clear()


func evento(e: Evento, io: int) -> void:
	match e.tipo:
		Evento.Tipo.OBIETTIVO:
			var id: String = String(e.nome).get_slice(".", String(e.nome).get_slice_count(".") - 1)
			stati[id] = int(signf(e.forza))
			if e.chi >= 0 and e.chi != io:
				_detti[id] = e.chi
		Evento.Tipo.NAVE_COLPITA, Evento.Tipo.SILURO_A_SEGNO:
			if e.da == io and e.chi >= 0:
				_colpite[e.chi] = true


## gli id dei mezzi da segnare adesso. `senza_carico`: non c'è più niente da sganciare, le navi non si segnano più
func segnati(p: Partita, dati: Dictionary, senza_carico: bool) -> PackedInt32Array:
	var v: PackedInt32Array = []
	var io: Aereo = p.giocatore
	if io == null:
		return v
	for id: String in stati:
		if stati[id] != 0:
			continue
		var trovati: Array[Mezzo] = []
		if _detti.has(id):
			var m: Mezzo = p.mezzo(_detti[id])
			if m != null:
				trovati.append(m)
		else:
			for nome: String in BERSAGLI.get(id, []):
				trovati.append_array(_cerca(p, dati, nome))
		for m: Mezzo in trovati:
			if m == io or not m.vivo or v.has(m.id) or (m is Nave and (senza_carico or _colpite.has(m.id))):
				continue
			v.append(m.id)
	return v


## le installazioni proprie che un obiettivo ancora aperto chiede di tenere in piedi: le sole che si segnano
func difesi(p: Partita, dati: Dictionary) -> PackedInt32Array:
	var v: PackedInt32Array = []
	if p.giocatore == null or stati.is_empty():
		return v
	var nomi: Array = []
	for o: Dictionary in dati.get("obiettivi", []):
		if stati.get(String(o["id"]), 1) == 0:
			for parte: String in ["riesce", "fallisce"]:
				_bersagli_di(o.get(parte, {}), nomi)
	if nomi.is_empty():
		return v
	for m: Mezzo in p.altri:
		if m is Installazione and m.vivo and m.squadra == p.giocatore.squadra and nomi.has(String((m as Installazione).nome)):
			v.append(m.id)
	return v


## i nomi elencati dalle condizioni «bersagli» di un obiettivo, anche dentro «tutte» e «una»
static func _bersagli_di(c: Variant, nomi: Array) -> void:
	if c is Dictionary:
		if c.get("tipo", "") == "bersagli":
			nomi.append_array(c.get("elenco", []))
		for figlio: Variant in c.get("di", []):
			_bersagli_di(figlio, nomi)


func _cerca(p: Partita, dati: Dictionary, nome: String) -> Array[Mezzo]:
	var v: Array[Mezzo] = []
	if nome == NAVE_VICINA:
		var vicina: Nave = null
		for n: Nave in p.navi:
			if n.vivo and n.squadra != p.giocatore.squadra and (vicina == null or n.pos.distance_squared_to(p.giocatore.pos) < vicina.pos.distance_squared_to(p.giocatore.pos)):
				vicina = n
		if vicina != null:
			v.append(vicina)
		return v
	for lista: Array in [p.aerei, p.navi]:
		for m: Mezzo in lista:
			var g: Variant = m.get(&"gruppo")
			if g != null and str(g) == nome:
				v.append(m)
	if not v.is_empty():
		return v
	for n: Dictionary in dati.get("navi", []):
		if n["id"] == nome:
			for m: Nave in p.navi:
				if m.tipo == StringName(n["tipo"]):
					v.append(m)
			return v
	var gruppo: Dictionary = {}
	for g: Dictionary in dati.get("gruppi", []):
		if g["id"] == nome:
			gruppo = g
	if gruppo.is_empty():
		return v
	for g: Dictionary in (dati["gruppi"] as Array) + [dati.get("giocatore", {})]:
		if g.get("id", "giocatore") != nome and g.get("tipo") == gruppo["tipo"] and g.get("parte") == gruppo["parte"]:
			return v
	for a: Aereo in p.aerei:
		if a.tipo == StringName(gruppo["tipo"]) and a.squadra != p.giocatore.squadra:
			v.append(a)
	return v
