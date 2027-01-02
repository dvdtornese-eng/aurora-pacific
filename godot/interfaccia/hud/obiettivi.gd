extends RefCounted
## Gli obiettivi detti dal nucleo (Evento.OBIETTIVO: nome = chiave, forza 0 nuovo, 1 riuscito, -1 fallito), chi va segnato in
## scena finché sono aperti e che cosa dice il riquadro in alto. Chi o che posto riguarda un obiettivo lo dice la missione, nel
## campo `segna` (FORMATO-MISSIONI.md): se manca si legge dalle condizioni («non resta nessuno di questo gruppo»). In volo non ci
## sono ordini scritti: un obiettivo senza niente da segnare lascia chi gioca senza sapere dove andare, e il controllo della
## campagna si ferma. I mezzi li trova la partita (`mezzi_di`), i posti anche (`luogo`): chi non si trova non si segna.

const Segni := preload("res://interfaccia/hud/segni.gd")
const NAVE_VICINA: String = "*nave"
const A_TERRA: String = "*terra"       ## tutto ciò che il nemico ha a terra
const GLI_SPARA_DA: float = 3000.0     ## m: chi ha di mira uno dei nostri ed è più lontano di così non gli sta ancora addosso
const ADDOSSO: float = 900.0           ## m: qui vicino è una minaccia anche se guarda altrove
const RESTA_S: float = 3.0             ## s: il segno non salta a ogni virata
const MINACCE: int = 2                 ## quante se ne segnano insieme, le più vicine a chi gioca
const OGNI_S: float = 0.25
const RISERVA_M: float = 6000.0        ## m: senza un obiettivo aperto, un nemico più lontano di così si lascia dire alla radio
const RESTA_LUI: float = 0.6           ## la riserva passa a un altro solo se è molto più vicino, se no la freccia salta
const SOPRA_CASA: float = 1500.0       ## m: più vicino di così alla pista non serve una freccia che la indichi
const DIETRO_PESA: float = 0.6         ## battaglia aperta: a pari distanza, un obiettivo alle spalle vale come se fosse più del doppio più lontano
const RESTA_FRONTE: float = 0.72       ## e quello di cui si parla lascia il posto solo a uno decisamente più a portata
const DA_CARICO: Array[StringName] = [&"c47"]    ## chi porta uomini e casse: nella missione ha il ruolo «bombardiere», a schermo è un trasporto

var stati: Dictionary[String, int] = {}   ## in ordine di comparsa: 0 aperto, 1 riuscito, -1 fallito
var _detti: Dictionary[String, int] = {}  ## il mezzo indicato dall'evento (`chi`), se il nucleo lo dice
var _colpite: Dictionary[int, bool] = {}  ## navi che il giocatore ha già preso
var _minaccia: Dictionary[int, float] = {}  ## chi attacca chi si scorta, e fino a quando il segno resta suo
var _da_guardare: PackedInt32Array = []   ## l'ultimo elenco guardato, che cosa ne è uscito, e quando
var _guardati: PackedInt32Array = []
var _guardato_a: float = -1.0
var fronti: Array[Dictionary] = []     ## battaglia aperta: gli obiettivi facoltativi aperti, { id, lettera, pos, nemico, dist }
var scelto: String = ""                ## e quello verso cui sta andando chi gioca: di lui parlano segni, guida e riquadro
var _fronti_a: float = -1.0
var _riserva: int = -1                 ## chi indicava la freccia di riserva l'ultima volta


func azzera() -> void:
	stati.clear()
	_detti.clear()
	_colpite.clear()
	_minaccia.clear()
	_guardato_a = -1.0
	_riserva = -1
	fronti.clear()
	scelto = ""
	_fronti_a = -1.0


## la partita sa a che punto sono gli obiettivi anche quando si riprende da metà e gli eventi non si ripetono
func aggiorna(p: Partita) -> void:
	if p is Battaglia:
		var veri: Dictionary[String, StringName] = (p as Battaglia).storia.stati
		for id: String in veri:
			stati[id] = {&"aperto": 0, &"riuscito": 1, &"fallito": -1}[veri[id]]
		if (p as Battaglia).infinita != null:          # un obiettivo facoltativo si può chiudere in silenzio
			for id: String in stati.keys():
				if not veri.has(id):
					stati.erase(id)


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


## la battaglia aperta ha più obiettivi aperti insieme e nessuno è obbligatorio: ognuno ha una lettera (la pista su cui sta) e un posto. Quello di
## cui si parla lo sceglie chi gioca andandoci: il più vicino, contando di più ciò che ha davanti
func guarda_fronti(p: Partita, dati: Dictionary, senza_carico: bool) -> void:
	var regia: Infinita = (p as Battaglia).infinita if p is Battaglia else null
	if regia == null or p.giocatore == null or not (dati.get("infinita", {}) as Dictionary).get("facoltativi", false):
		return
	var ora: float = p.secondi()
	if ora >= _fronti_a and ora < _fronti_a + OGNI_S and stati.get(scelto, 1) == 0:
		return
	_fronti_a = ora
	fronti.clear()
	var io: Aereo = p.giocatore
	var migliore: float = INF
	var nuovo: String = ""
	var piste: Array = (regia.dati["piste"] as Dictionary).keys()
	for pista: String in regia.aperti:
		var id: String = regia.aperti[pista]
		if stati.get(id, 1) != 0:
			continue
		var cose: Dictionary = di(p, dati, id, senza_carico)
		var dove: Vector3 = Vector3.INF
		var nemico: bool = true
		for m: Mezzo in cose["mezzi"]:
			if not dove.is_finite() or io.pos.distance_squared_to(m.pos) < io.pos.distance_squared_to(dove):
				dove = m.pos
				nemico = m.pare_nemico(io)
		if not dove.is_finite() and not (cose["posti"] as PackedVector3Array).is_empty():
			dove = cose["posti"][0]
		if not dove.is_finite():
			continue
		var d: float = io.pos.distance_to(dove)
		fronti.append({"id": id, "lettera": char(65 + piste.find(pista)), "pos": dove, "nemico": nemico, "dist": d})
		var voto: float = d * (1.0 + DIETRO_PESA * (1.0 - io.avanti().dot((dove - io.pos) / maxf(d, 1.0)))) * (RESTA_FRONTE if id == scelto else 1.0)
		if voto < migliore:
			migliore = voto
			nuovo = id
	scelto = nuovo


## vero se quell'obiettivo è aperto ma adesso chi gioca sta andando altrove
func _altrove(id: String) -> bool:
	return scelto != "" and id != scelto


## i mezzi e i posti di un obiettivo solo ("" = i segni che la missione tiene fuori dagli obiettivi): per la guida, che dice che cosa
## fare adesso (`PassoVolo`)
func di(p: Partita, dati: Dictionary, id: String, senza_carico: bool) -> Dictionary:
	var elenco: Array = _valide(p, dati.get("segna", []), senza_carico)
	if id != "":
		var scritto: Dictionary = {"id": id}
		for o: Dictionary in dati.get("obiettivi", []):
			if o["id"] == id:
				scritto = o
		elenco = _voci(p, dati, scritto, senza_carico)
	var posti: PackedVector3Array = []
	var casa: bool = false
	for voce: Dictionary in elenco:
		for posto: Vector3 in _posti(p, dati, voce):
			posti.append(posto)
			casa = casa or voce.get("casa", false)
	return {"mezzi": _mezzi(p, elenco), "posti": posti, "casa": casa}


## gli id dei mezzi da segnare adesso. `senza_carico`: non c'è più niente da sganciare
func segnati(p: Partita, dati: Dictionary, senza_carico: bool) -> PackedInt32Array:
	var v: PackedInt32Array = []
	if p.giocatore == null:
		return v
	for elenco: Array in _aperti(p, dati, senza_carico):
		for m: Mezzo in _mezzi(p, elenco):
			if not v.has(m.id):
				v.append(m.id)
	return _chi_li_attacca(p, dati, v)


## Chi si scorta ha il segno finché nessuno gli sta addosso; poi il segno passa a chi lo attacca, ed è lì che un caccia deve andare. Il 22/12,
## giocando le scorte col pollice (op3-g1, op6-m2, op7-g2), si restava dietro ai compagni segnati mentre qualcuno li abbatteva. Vale solo per
## chi l'obiettivo chiede vivo («vivi»): il capo a cui stare accanto resta segnato lui
func _chi_li_attacca(p: Partita, dati: Dictionary, v: PackedInt32Array) -> PackedInt32Array:
	if not p is Battaglia or p.giocatore.ruolo != &"caccia":
		return v
	var ora: float = p.secondi()
	if v == _da_guardare and ora >= _guardato_a and ora < _guardato_a + OGNI_S:
		return _guardati
	_da_guardare = v.duplicate()
	_guardato_a = ora
	_guardati = v
	var chiesti: Array = []
	for o: Dictionary in dati.get("obiettivi", []):
		if stati.get(String(o["id"]), 1) == 0:
			for parte: String in ["riesce", "fallisce"]:
				_chiesti_vivi(o.get(parte, {}), chiesti)
	# chi va tenuto vivo, anche se il segno è solo su qualcuno di loro (op3-g1: segnata la guida, contati anche i Kate dietro)
	var nostri: Dictionary[int, Aereo] = {}
	for a: Aereo in p.aerei:
		if a.vivo and a != p.giocatore and a.squadra == p.giocatore.squadra and chiesti.has(String((p as Battaglia).gruppo_di(a.id))):
			nostri[a.id] = a
	var segnato: bool = false
	for id: int in v:
		segnato = segnato or nostri.has(id)
	if not segnato:
		_minaccia.clear()
		return v
	var loro: Array[Array] = []
	for a: Aereo in p.aerei:
		# chi se ne va e passa vicino ai compagni non è una minaccia: in op3-g1 teneva il segno per mezzo minuto e chi gioca lasciava la guida sola
		if not a.vivo or a.a_terra or not a.pare_nemico(p.giocatore) or Segni.se_ne_va(p, a):
			_minaccia.erase(a.id)
			continue
		if _gli_sta_addosso(a, nostri):
			_minaccia[a.id] = ora + RESTA_S
		if _minaccia.get(a.id, -1.0) > ora:
			loro.append([a.pos.distance_squared_to(p.giocatore.pos), a.id])
	if loro.is_empty():
		return v
	loro.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var nuovi: PackedInt32Array = []
	for id: int in v:
		if not nostri.has(id):
			nuovi.append(id)
	for x: Array in loro.slice(0, MINACCE):
		if not nuovi.has(x[1]):
			nuovi.append(x[1])
	_guardati = nuovi
	return nuovi


## Dove andare quando la missione, in questo momento, non segna niente e intorno non c'è nessuno: { id, pos }, o vuoto. Il 22/12, rigiocandole
## col pollice, c'erano tratti di mezzo minuto senza un solo segno. In ordine: il centro della zona se se ne è usciti; i nemici di un obiettivo
## aperto, ovunque siano, e gli altri se sono vicini; chi si deve tenere vivo; il capo; un nemico lontano; la pista. Mai chi se ne va, mai chi
## non si sa ancora chi è (`visto_come`): per quello parla la radio
func riserva(p: Partita, dati: Dictionary) -> Dictionary:
	var io: Aereo = p.giocatore
	if io == null or not io.vivo or io.a_terra:
		return {}
	var area: Dictionary = dati.get("area", {})
	var centro: Vector3 = Vector3(area["centro"][0], io.pos.y, area["centro"][1]) if area.has("centro") else Vector3.ZERO
	var raggio: float = float(area.get("raggio_m", INF))
	if Compiti.piano(io.pos, centro) > raggio:
		return {"id": Segni.RISERVA, "pos": centro}
	var b: Battaglia = p as Battaglia
	var da_fermare: Array = []
	var chiesti: Array = []
	for o: Dictionary in dati.get("obiettivi", []):
		if stati.get(String(o["id"]), 1) == 0:
			_da_fermare(o.get("riesce", {}), da_fermare)
			for parte: String in ["riesce", "fallisce"]:
				_chiesti_vivi(o.get(parte, {}), chiesti)
	var meglio: Aereo = null
	var voto: Vector2 = Vector2(INF, INF)          # x: quanto conta (meno è meglio), y: distanza
	for a: Aereo in p.aerei:
		if a == io or not a.vivo or a.a_terra or a.visto_come != &"" or Compiti.piano(a.pos, centro) > raggio:
			continue
		var di: String = String(b.gruppo_di(a.id)) if b != null else ""
		if b != null and not b.in_scena(StringName(di)).has(a):          # ancora da entrare, o già uscito
			continue
		var d: float = io.pos.distance_to(a.pos)
		var conta: float
		if a.pare_nemico(io):
			if Segni.se_ne_va(p, a):
				continue
			conta = 0.0 if da_fermare.has(di) else (1.0 if d < RISERVA_M or b == null else 4.0)
		elif chiesti.has(di):
			conta = 2.0
		elif di == "capo":
			conta = 3.0
		else:
			continue
		var suo: Vector2 = Vector2(conta, d * (RESTA_LUI if a.id == _riserva else 1.0))
		if suo < voto:                                   # Vector2 si confronta prima per x, poi per y
			voto = suo
			meglio = a
	_riserva = meglio.id if meglio != null else -1
	if meglio != null:
		return {"id": meglio.id, "pos": meglio.pos}
	if b == null:
		return {}
	var pista: Vector3 = Vector3.INF
	for x: Ponte in b.ponti:
		var qui: Vector3 = x.punto(0.0, 0.0)
		if b.secondo.amica(b, x) and (x.nave == null or (x.nave.vivo and not io.tipo in Rullaggio.SENZA_GANCIO)) \
				and Compiti.piano(io.pos, qui) < Compiti.piano(io.pos, pista):
			pista = qui
	if not pista.is_finite() or Compiti.piano(io.pos, pista) < SOPRA_CASA:
		return {}
	return {"id": Segni.RISERVA, "pos": pista}


static func _gli_sta_addosso(a: Aereo, nostri: Dictionary[int, Aereo]) -> bool:
	var suo: Aereo = nostri.get(a.intento.bersaglio)
	if suo != null and a.pos.distance_squared_to(suo.pos) < GLI_SPARA_DA * GLI_SPARA_DA:
		return true
	for id: int in nostri:
		if a.pos.distance_squared_to(nostri[id].pos) < ADDOSSO * ADDOSSO:
			return true
	return false


## i gruppi che un obiettivo chiede di tenere vivi, anche dentro «tutte» e «una»
static func _chiesti_vivi(c: Variant, nomi: Array) -> void:
	if c is Dictionary:
		if c.get("tipo", "") == "vivi":
			if c["gruppo"] is Array:
				nomi.append_array(c["gruppo"])
			else:
				nomi.append(c["gruppo"])
		for figlio: Variant in c.get("di", []):
			_chiesti_vivi(figlio, nomi)


## i posti da segnare adesso (metri del mondo): i punti della missione, e chi è ancora nascosto ma la radio dice dov'è
func luoghi(p: Partita, dati: Dictionary, senza_carico: bool) -> PackedVector3Array:
	var v: PackedVector3Array = []
	if p.giocatore == null:
		return v
	for elenco: Array in _aperti(p, dati, senza_carico):
		for voce: Dictionary in elenco:
			for posto: Vector3 in _posti(p, dati, voce):
				if not v.has(posto):
					v.append(posto)
	return v


## vero finché la missione non ha dato l'ordine di sganciare: un obiettivo aperto dice contro chi va il carico (`col_carico`) e nessuna di quelle
## voci vale ancora. Il mirino di caduta aspetta: in op7-g1 si accendeva sulla nave di guardia mentre il capo diceva di seguirlo, il pollice
## lanciava l'unico siluro a quindici secondi dal via e la missione era persa
func trattieni(p: Partita, dati: Dictionary) -> bool:
	var dopo: bool = false
	for o: Dictionary in dati.get("obiettivi", []):
		if stati.get(o["id"], -1) != 0:
			continue
		for voce: Variant in o.get("segna", []):
			if voce is Dictionary and (voce as Dictionary).get("col_carico", false):
				if not _valide(p, [voce], false).is_empty():
					return false
				dopo = dopo or ((voce as Dictionary).has("dopo") and _da_quanto(p, voce["dopo"]) < 0.0)
	return dopo


## il riquadro in alto: [scritta da tradurre, valore, è dei nostri]; vuoto se non c'è niente da dire. Parla dell'obiettivo
## principale: quanti bombardieri restano (o quanti da riportare a casa), la nave o il bersaglio con la distanza, poi il posto a
## cui andare. Senza un obiettivo che si conti, gli aerei nemici in volo
func quadro(p: Partita, dati: Dictionary, senza_carico: bool) -> Array:
	var io: Aereo = p.giocatore
	if io == null:
		return []
	# finché il principale non è comparso si parla di quello che c'è (op10-s2: prima le file in vista, che sono finte)
	var tutti: Array = dati.get("obiettivi", [])
	var da_venire: bool = tutti.all(func(o: Dictionary) -> bool: return o["genere"] != "principale" or not stati.has(o["id"]))
	for o: Dictionary in tutti:
		if stati.get(o["id"], 1) != 0 or (o["genere"] != "principale" and not da_venire) or _altrove(o["id"]):
			continue
		# `conta`: chi si scorta, quando i segni ambra stanno su chi lo attacca (op5-m2)
		var elenco: Array = _valide(p, o["conta"], senza_carico) if o.has("conta") else _voci(p, dati, o, senza_carico)
		var aerei: Array[Aereo] = []
		var vicino: Mezzo = null
		for m: Mezzo in _mezzi(p, elenco):
			if m is Aereo:
				if aerei.is_empty() or m.squadra == aerei[0].squadra:      # chi si scorta e chi lo attacca non si sommano
					aerei.append(m as Aereo)
			elif vicino == null or io.pos.distance_squared_to(m.pos) < io.pos.distance_squared_to(vicino.pos):
				vicino = m
		if not aerei.is_empty():
			var nostri: bool = aerei[0].squadra == io.squadra
			var chi: String = _nome_degli_aerei(aerei)
			return ["FRIEND" if nostri and chi not in ["BOMBERS", "TRANSPORTS"] else chi, str(aerei.size()), nostri]
		if vicino != null:
			# le navi che hanno un nome si chiamano per nome
			var nome: String = (vicino as Nave).insegna if vicino is Nave and (vicino as Nave).insegna != "" else String(vicino.tipo).to_upper() if vicino is Nave and Nave.LUNGHE.has(vicino.tipo) else ("BASE" if vicino.squadra == io.squadra else "TARGET")
			return [nome, Segni.distanza(io.pos.distance_to(vicino.pos)), vicino.squadra == io.squadra]
		for voce: Dictionary in elenco:
			for posto: Vector3 in _posti(p, dati, voce):
				var casa: bool = voce.get("casa", false)
				return ["BASE" if casa else "TARGET", Segni.distanza(io.pos.distance_to(posto)), casa]
	var nemici: Array[Aereo] = []
	for a: Aereo in p.aerei:
		if a.vivo and a.pare_nemico(io):
			nemici.append(a)
	if nemici.is_empty():
		return []
	return [_nome_degli_aerei(nemici) if dati.is_empty() else "ENEMY", str(nemici.size()), false]


static func _nome_degli_aerei(di: Array[Aereo]) -> String:
	if di.all(func(a: Aereo) -> bool: return a.tipo in DA_CARICO):
		return "TRANSPORTS"
	var zero: bool = true
	var caccia: bool = false
	for a: Aereo in di:
		var bombe: bool = a.carico_rimasto > 0          # uno Zero con la bomba (op8-m2) è un bombardiere da fermare
		zero = zero and a.tipo == &"a6m" and not bombe
		caccia = caccia or (a.ruolo == &"caccia" and not bombe)
	return "ZEROS" if zero else ("ENEMY" if caccia else "BOMBERS")


## le voci da segnare adesso: quelle della missione (fra un obiettivo e l'altro) e quelle di ogni obiettivo aperto
func _aperti(p: Partita, dati: Dictionary, senza_carico: bool) -> Array[Array]:
	var v: Array[Array] = [_valide(p, dati.get("segna", []), senza_carico)]
	for id: String in stati:
		if stati[id] == 0 and not _altrove(id):
			var scritto: Dictionary = {"id": id}
			for o: Dictionary in dati.get("obiettivi", []):
				if o["id"] == id:
					scritto = o
			v.append(_voci(p, dati, scritto, senza_carico))
	return v


## le voci di un obiettivo: il mezzo che ha detto l'evento, se l'ha detto; `segna`; quello che si legge dalle condizioni. Quando
## lì non è rimasto niente da mostrare, `poi`: dove si va dopo
func _voci(p: Partita, dati: Dictionary, o: Dictionary, senza_carico: bool) -> Array:
	if _detti.has(o["id"]):
		return [{"id": _detti[o["id"]]}]
	var scritte: Array = []
	if o.has("segna"):
		scritte = o["segna"]
	else:
		_da_fermare(o.get("riesce", {}), scritte)
	var v: Array = _valide(p, scritte, senza_carico)
	if o.has("poi") and _mezzi(p, v).is_empty() and v.all(func(x: Dictionary) -> bool: return _posti(p, dati, x).is_empty()):
		return _valide(p, o["poi"], senza_carico)
	return v


## da «nome» o { cosa, dopo, attesa_s, fino, col_carico, nascosto, casa } alle voci che valgono in questo momento
static func _valide(p: Partita, scritte: Array, senza_carico: bool) -> Array:
	var v: Array = []
	for x: Variant in scritte:
		var voce: Dictionary = x if x is Dictionary else {"cosa": x}
		if voce.has("dopo") and _da_quanto(p, voce["dopo"]) < float(voce.get("attesa_s", 0.0)):
			continue
		if (voce.has("fino") and _da_quanto(p, voce["fino"]) >= 0.0) or (senza_carico and voce.get("col_carico", false)):
			continue
		v.append(voce)
	return v


## da quanti secondi è scattato un innesco della missione; -1 se non è ancora scattato
static func _da_quanto(p: Partita, innesco: String) -> float:
	if not p is Battaglia or not (p as Battaglia).storia.scattati.has(innesco):
		return -1.0
	return p.secondi() - (p as Battaglia).storia.scattati[innesco]


## i mezzi vivi di quelle voci che l'HUD può mostrare. Fra le navi qualunque, quella già presa non conta più
func _mezzi(p: Partita, elenco: Array) -> Array[Mezzo]:
	var trovati: Array[Mezzo] = []
	for voce: Dictionary in elenco:
		if voce.has("id"):
			var m: Mezzo = p.mezzo(voce["id"])
			if m != null:
				trovati.append(m)
		else:
			trovati.append_array(_cerca(p, voce["cosa"]))
	trovati = trovati.filter(func(m: Mezzo) -> bool: return m.vivo and m != p.giocatore and m.visto_come == &"")
	var attaccano: Array[Mezzo] = trovati.filter(func(m: Mezzo) -> bool: return not _se_ne_va(p, m))
	if not attaccano.is_empty():
		return attaccano
	return trovati.filter(func(m: Mezzo) -> bool: return p.giocatore.pos.distance_squared_to(m.pos) < Segni.VIA_DA * Segni.VIA_DA)


## Un nemico che ha sganciato e torna a casa non è più da segnare: in op3-g2 un bimotore restava l'obiettivo e chi lo seguiva, a 800 m e alla
## stessa velocità, usciva dalla zona e perdeva la missione (22/12). Se non ne resta nessun altro, chi l'ha a tiro può finirlo
static func _se_ne_va(p: Partita, m: Mezzo) -> bool:
	return m is Aereo and Segni.se_ne_va(p, m as Aereo)


## il posto di una voce: un punto della missione, o il primo di chi è `nascosto`, finché non lo si riconosce
func _posti(p: Partita, dati: Dictionary, voce: Dictionary) -> PackedVector3Array:
	if voce.has("id"):
		return []
	if (dati.get("punti", {}) as Dictionary).has(voce["cosa"]) and p.has_method(&"luogo"):
		return [p.call(&"luogo", StringName(voce["cosa"]))]
	if voce.get("nascosto", false):
		for m: Mezzo in _cerca(p, voce["cosa"]):
			if m.vivo and m.visto_come != &"":
				return [m.pos]
	return []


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
			if n.vivo and not n.immersa() and n.squadra != p.giocatore.squadra and not _colpite.has(n.id) and (vicina == null or n.pos.distance_squared_to(p.giocatore.pos) < vicina.pos.distance_squared_to(p.giocatore.pos)):
				vicina = n
		if vicina != null:
			v.append(vicina)
		return v
	var cercato: StringName = StringName(nome)        # convertito una volta: farlo per ognuno dei 290 mezzi a terra costava
	for m: Mezzo in p.altri:
		if m is Installazione and ((m as Installazione).nome == cercato or (nome == A_TERRA and m.squadra != p.giocatore.squadra)):
			v.append(m)
	if v.is_empty() and p.has_method(&"mezzi_di"):
		v.append_array(p.call(&"mezzi_di", StringName(nome)))
	return v
