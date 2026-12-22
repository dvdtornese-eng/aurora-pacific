extends RefCounted
## Gli obiettivi detti dal nucleo (Evento.OBIETTIVO: nome = chiave, forza 0 nuovo, 1 riuscito, -1 fallito), chi va segnato in
## scena finché sono aperti e che cosa dice il riquadro in alto. Chi riguarda un obiettivo si legge dalle sue condizioni («non
## resta nessuno di questo gruppo»); dove non lo dicono c'è BERSAGLI, coi nomi della missione. I mezzi li trova la partita
## (`mezzi_di`): chi non si trova non si segna.

const Segni := preload("res://interfaccia/hud/segni.gd")
const NAVE_VICINA: String = "*nave"
const A_TERRA: String = "*terra"       ## tutto ciò che il nemico ha a terra
## missione.obiettivo -> gruppi, navi o cose a terra; anche i compagni da coprire
const BERSAGLI: Dictionary[String, Array] = {
	"op1-g1.scorta": ["nell"], "op1-g1.ferma": ["capo"], "op1-g1.tre": ["quarto"],
	"op1-m1.difendi": ["giro", "solo"],
	"op1-m2.trasporto": ["trasporto"], "op1-m2.fusti": ["trasporto"], "op1-m2.finisci": ["kisaragi"], "op1-m2.porta_due": ["due"],
	"op1-m3.roi": [A_TERRA], "op1-m3.segna": ["munizioni"],
	"op1-m4.torna": ["bettyb"], "op1-m4.ultimo": ["capofila"],
	"op1-s1.nome": ["cisterna"],
	"op3-m2.siluro": ["hiryu"], "op3-m2.incrociatore": [NAVE_VICINA],
	"op3-m3.bomba": ["kaga"], "op3-m3.secondo": ["kaga"], "op3-m3.stringiti": ["compagni"],
	"op4-m2.campo": ["betty_a", "betty_b"], "op4-m2.sopra": ["betty_a"], "op4-m2.risali": ["betty_b"], "op4-m2.tre": ["zero_solo"],
	"op4-m4.convoglio": ["canberra", "nagara", "brisbane", "nako", "hirokawa", "kinugawa", "yamaura", "yamatsuki"],
	"op7-m3.campo": ["pronti_nord", "pronti_ovest", "fila_1", "fila_2", "fila_3", "bimotore"], "op7-m3.capo": ["falsi_b"],
	"op7-m3.pronti": ["pronti_nord", "pronti_ovest"], "op7-m4.pilota": ["kingfisher"], "op7-m4.nave": ["fumizuki"],
	"op8-m1.quattro": ["quattro"], "op8-g1.virata": ["jill"], "op8-g1.capo": ["capo"],
	"op9-g2.campo": ["nord", "sud"], "op9-g2.bassi": ["bassi", "altri_bassi"],
	"op10-m4.navi": ["n1", "n2", "n3", "z1", "h1", "h2", "e4", "h3", "h4", "h5", "h6", "e5"], "op10-m4.fermo": ["evans"],
	"op10-g1.campo": ["corsari_a", "corsari_b", "bassi_a", "bassi_b"], "op10-g1.vecchio": ["cacciatori"],
}
## dove si va quando non c'è più niente da colpire
const METE: Dictionary[String, StringName] = {
	"op1-s1.arriva": &"ford",
	"op3-m2.siluro": &"sand",
	"op4-m4.convoglio": &"henderson",
	"op9-g2.campo": &"hangar_1",
	"op10-m4.navi": &"hadley",
	"op10-g1.campo": &"hangar_2", "op10-g1.nuvola": &"nuvola",
}
## qui la nave si prende solo con ciò che si porta: sganciato quello, non si segna più (altrove restano le mitragliatrici)
const SOLO_COL_CARICO: Array[String] = ["op3-m2.siluro", "op3-m2.incrociatore", "op4-m4.convoglio"]

var stati: Dictionary[String, int] = {}   ## in ordine di comparsa: 0 aperto, 1 riuscito, -1 fallito
var _detti: Dictionary[String, int] = {}  ## il mezzo indicato dall'evento (`chi`), se il nucleo lo dice
var _colpite: Dictionary[int, bool] = {}  ## navi che il giocatore ha già preso


func azzera() -> void:
	stati.clear()
	_detti.clear()
	_colpite.clear()


## la partita sa a che punto sono gli obiettivi anche quando si riprende da metà e gli eventi non si ripetono
func aggiorna(p: Partita) -> void:
	if p is Battaglia:
		var veri: Dictionary[String, StringName] = (p as Battaglia).storia.stati
		for id: String in veri:
			stati[id] = {&"aperto": 0, &"riuscito": 1, &"fallito": -1}[veri[id]]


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


## gli id dei mezzi da segnare adesso. `senza_carico`: non c'è più niente da sganciare
func segnati(p: Partita, dati: Dictionary, senza_carico: bool) -> PackedInt32Array:
	var v: PackedInt32Array = []
	if p.giocatore == null:
		return v
	for id: String in stati:
		if stati[id] == 0:
			for m: Mezzo in _mezzi(p, dati, id, senza_carico):
				if not v.has(m.id):
					v.append(m.id)
	return v


## il riquadro in alto: [scritta da tradurre, valore, è dei nostri]; vuoto se non c'è niente da dire. Parla dell'obiettivo
## principale: quanti bombardieri restano (o quanti da riportare a casa), la nave o il bersaglio con la distanza, poi la base a
## cui tornare. Senza un obiettivo che si conti, gli aerei nemici in volo
func quadro(p: Partita, dati: Dictionary, senza_carico: bool) -> Array:
	var io: Aereo = p.giocatore
	if io == null:
		return []
	for o: Dictionary in dati.get("obiettivi", []):
		var id: String = o["id"]
		if o["genere"] != "principale" or stati.get(id, 1) != 0:
			continue
		var aerei: Array[Aereo] = []
		var vicino: Mezzo = null
		for m: Mezzo in _mezzi(p, dati, id, senza_carico):
			if m is Aereo:
				aerei.append(m as Aereo)
			elif vicino == null or io.pos.distance_squared_to(m.pos) < io.pos.distance_squared_to(vicino.pos):
				vicino = m
		if not aerei.is_empty():
			return [_nome_degli_aerei(aerei), str(aerei.size()), aerei[0].squadra == io.squadra]
		if vicino != null:
			# le navi che hanno un nome si chiamano per nome
			var nome: String = String(vicino.tipo).to_upper() if vicino is Nave and Nave.LUNGHE.has(vicino.tipo) else "TARGET"
			return [nome, Segni.distanza(io.pos.distance_to(vicino.pos)), vicino.squadra == io.squadra]
		var meta: StringName = METE.get("%s.%s" % [p.missione, id], &"")
		if meta != &"" and p.has_method(&"luogo"):
			return ["BASE", Segni.distanza(io.pos.distance_to(p.call(&"luogo", meta))), true]
	var nemici: Array[Aereo] = []
	for a: Aereo in p.aerei:
		if a.vivo and a.pare_nemico(io):
			nemici.append(a)
	if nemici.is_empty():
		return []
	return [_nome_degli_aerei(nemici) if dati.is_empty() else "ENEMY", str(nemici.size()), false]


static func _nome_degli_aerei(di: Array[Aereo]) -> String:
	var zero: bool = true
	var caccia: bool = false
	for a: Aereo in di:
		var bombe: bool = a.carico_rimasto > 0          # uno Zero con la bomba (op8-m2) è un bombardiere da fermare
		zero = zero and a.tipo == &"a6m" and not bombe
		caccia = caccia or (a.ruolo == &"caccia" and not bombe)
	return "ZEROS" if zero else ("ENEMY" if caccia else "BOMBERS")


## i mezzi vivi di un obiettivo aperto. Una nave già presa non conta più, e nemmeno una da siluro quando il siluro è partito
func _mezzi(p: Partita, dati: Dictionary, id: String, senza_carico: bool) -> Array[Mezzo]:
	var trovati: Array[Mezzo] = []
	var chiave: String = "%s.%s" % [p.missione, id]
	if _detti.has(id):
		var m: Mezzo = p.mezzo(_detti[id])
		if m != null:
			trovati.append(m)
	else:
		var nomi: Array = []
		if BERSAGLI.has(chiave):
			nomi = BERSAGLI[chiave]
		else:
			for o: Dictionary in dati.get("obiettivi", []):
				if o["id"] == id:
					_da_fermare(o.get("riesce", {}), nomi)
		for nome: String in nomi:
			trovati.append_array(_cerca(p, nome))
	return trovati.filter(func(m: Mezzo) -> bool:
		return m.vivo and m != p.giocatore and m.visto_come == &"" and not (m is Nave and (_colpite.has(m.id) or (senza_carico and chiave in SOLO_COL_CARICO))))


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


## i gruppi di cui non deve restare nessuno, o di cui qualcuno va abbattuto
static func _da_fermare(c: Variant, nomi: Array) -> void:
	if c is Dictionary:
		var tipo: String = c.get("tipo", "")
		if tipo in ["attivi", "abbattuti"] or (tipo == "vivi" and c.has("al_massimo")):
			if c["gruppo"] is Array:
				nomi.append_array(c["gruppo"])
			else:
				nomi.append(c["gruppo"])
		for figlio: Variant in c.get("di", []):
			_da_fermare(figlio, nomi)


func _cerca(p: Partita, nome: String) -> Array[Mezzo]:
	var v: Array[Mezzo] = []
	if nome == NAVE_VICINA:
		var vicina: Nave = null
		for n: Nave in p.navi:
			if n.vivo and n.squadra != p.giocatore.squadra and (vicina == null or n.pos.distance_squared_to(p.giocatore.pos) < vicina.pos.distance_squared_to(p.giocatore.pos)):
				vicina = n
		if vicina != null:
			v.append(vicina)
		return v
	for m: Mezzo in p.altri:
		if m is Installazione and (String((m as Installazione).nome) == nome or (nome == A_TERRA and m.squadra != p.giocatore.squadra)):
			v.append(m)
	if v.is_empty() and p.has_method(&"mezzi_di"):
		v.append_array(p.call(&"mezzi_di", StringName(nome)))
	return v
