extends Prova
## «Ogni mezzo attivo si deve poter colpire e distruggere» (Davide, 23/12). Per ogni tipo che compare in campagna e nelle battaglie
## (aerei, navi, edifici, cannoni, carri, jeep, mezzi da sbarco) i colpi del giocatore, mitraglia o bombe, lo danneggiano e lo abbattono.
## I compagni no: il fuoco amico è spento, per scelta di gioco.

const BATTAGLIE: Array[StringName] = [&"libera", &"dogfight", &"sopravvivenza", &"scuola", &"atollo"]
const MARE := Vector3(9000.0, 0.0, 9000.0)        ## mare aperto a Midway
const ISOLA := Vector3(-2500.0, 1.0, 0.0)         ## la terra piana di Midway

var _ferma: ComandiVolo = ComandiVolo.new()


func _tutte() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for id: StringName in Campagna.giocabili():
		r.append(Campagna.missione(id))
	for id: StringName in BATTAGLIE:
		r.append(Modi.missione(id, {"seme": 7, "aereo": "f6f"}))
	return r


func _poligono() -> Battaglia:
	var b := Battaglia.new()
	b.prepara(Modi.missione(&"libera", {"seme": 7, "aereo": "f6f"}), 3)
	b.giocatore.pos = Vector3(30000.0, 3000.0, 30000.0)          # lontano: qui sparano solo i colpi della prova
	return b


func _nemica(b: Battaglia) -> String:
	return "giappone" if b.giocatore.squadra == Mezzo.USA else "usa"


func _passi(b: Battaglia, quanti: int) -> void:
	for i: int in quanti:
		b.eventi.clear()
		b.passo(_ferma)
		b.passo_n += 1
		b.giocatore.pos = Vector3(30000.0, 3000.0, 30000.0)


## una raffica del giocatore da vicino, dietro (o sopra) il bersaglio
func _raffica(b: Battaglia, da: Vector3, v: Vector3, quanti: int = 8) -> void:
	var arma: int = 0
	for w: Armi.Arma in b.armi.elenco:
		if w.chiave == &"m2_50":
			arma = w.indice
	for i: int in quanti:
		b.colpi.lancia(da + Vector3((i % 3 - 1) * 0.4, (i % 2) * 0.3, 0.0), v, arma, b.giocatore.id, b.giocatore.squadra, false, 1.0)


## una bomba del giocatore lasciata appena sopra
func _bomba(b: Battaglia, dove: Vector3, v_nave: Vector3 = Vector3.ZERO) -> void:
	var o := Ordigno.new()
	o.id = b._prossimo_id
	b._prossimo_id += 1
	o.tipo = &"bomba_500"
	o.squadra = b.giocatore.squadra
	o.padrone = b.giocatore.id
	o.pos = dove + Vector3.UP * 30.0
	o.vel = v_nave + Vector3.DOWN * 80.0
	b.ordigni.append(o)
	b.altri.append(o)
	_passi(b, 45)


func prova_in_ogni_partita_tutto_ciò_che_c_è_si_può_colpire() -> void:
	for m: Dictionary in _tutte():
		var b := Battaglia.new()
		b.prepara(m, 3)
		verifica(not b.colpi.fuoco_amico, "%s: fuoco amico acceso" % m.get("id"))
		for a: Aereo in b.aerei:
			verifica(a.danni is Danni, "%s: aereo «%s» senza danni" % [m.get("id"), a.tipo])
		for x: Mezzo in b.altri:
			if not x is Ordigno:
				verifica(x is Installazione and b.installazioni.get((x as Installazione).nome) == x, "%s: «%s» a terra non è un bersaglio" % [m.get("id"), x.tipo])


func prova_ogni_tipo_di_aereo_si_abbatte() -> void:
	var tipi: Dictionary = {}
	for m: Dictionary in _tutte():
		for g: Dictionary in m.get("gruppi", []):
			tipi[g["tipo"]] = g.get("ruolo", "caccia")
	verifica(tipi.size() >= 15, "letti %d tipi di aereo" % tipi.size())
	for tipo: String in tipi:
		var b: Battaglia = _poligono()
		b.arruola_in_volo({"id": "bersaglio", "tipo": tipo, "parte": _nemica(b), "ruolo": tipi[tipo], "quanti": 1, "esperienza": "novellino", "formazione": "colonna",
			"pos": [6000.0, 900.0, 6000.0], "verso": Vector3(0, 0, -1), "compito": {"tipo": "pattuglia", "centro": "isola", "raggio_m": 3000, "ingaggia_m": 0}})
		var a: Aereo = (b.gruppi[&"bersaglio"] as GruppoMissione).membri[0]
		var ferito: bool = false
		for i: int in 400:
			if not a.vivo:
				break
			var via: Vector3 = a.vel.normalized()
			_raffica(b, a.pos - via * 12.0, via * 850.0 + a.vel, 6)
			_passi(b, 1)
			ferito = ferito or a.salute < 0.999
		verifica(ferito, "%s: i colpi non lo danneggiano" % tipo)
		verifica(not a.vivo, "%s: i colpi non lo abbattono (salute %.2f)" % [tipo, a.salute])


func prova_ogni_tipo_di_nave_si_affonda() -> void:
	var tipi: Dictionary = {}
	for m: Dictionary in _tutte():
		for n: Dictionary in m.get("navi", []):
			tipi[n["tipo"]] = n
	verifica(tipi.size() >= 60, "letti %d tipi di nave" % tipi.size())
	var i: int = 0
	for tipo: String in tipi:
		var b: Battaglia = _poligono()
		var d: Dictionary = (tipi[tipo] as Dictionary).duplicate(true)
		d.merge({"id": "nave_%d" % i, "parte": _nemica(b), "pos": [6000.0, 0.0, 6000.0], "nodi": 0, "rotta": 0,
			"compito": {"tipo": "naviga", "schiva_m": 0}}, true)
		for k: String in ["urta", "esplode", "resiste"]:     # anche quelle che la missione tiene a galla: chi gioca le affonda
			d.erase(k)
		b._metti_nave(d)
		i += 1
		var n: Nave = b.navi[-1]
		var prima: float = n.integrita
		var bombe: int = 0
		while bombe < 30 and n.vivo and not n.affonda:
			_bomba(b, n.pos, n.vel)
			bombe += 1
		verifica(n.integrita < prima, "%s: le bombe non la danneggiano" % tipo)
		verifica(n.affonda or not n.vivo, "%s: %d bombe non la affondano (integrità %.2f)" % [tipo, bombe, n.integrita])


func _a_terra() -> Array[Array]:
	var r: Dictionary = {}
	for m: Dictionary in _tutte():
		for x: Dictionary in m.get("bersagli", []):
			if x["tipo"] == "fumogeno" or int(x.get("bombe_per_cadere", 1)) > 10:
				continue                                     # fumate e sagome finte: segnali di scena, non mezzi
			r["edificio " + String(x["tipo"]) + (" mitragliabile" if int(x.get("raffiche_per_cadere", 0)) > 0 else "")] = x
		for x: Dictionary in m.get("contraerea", []):
			if not x.has("nave"):
				r["cannone " + String(x["arma"])] = x
	var v: Array[Array] = []
	for k: String in r:
		v.append([k, r[k]])
	return v


func _abbatti_a_terra(chi: String, b: Battaglia, x: Installazione, mitraglia: bool, bombe: bool) -> void:
	if mitraglia:
		for passata: int in 12:
			if not x.vivo:
				break
			b.passo_n += Installazione.PAUSA + 1
			for colpo: int in 3:
				_raffica(b, x.pos + Vector3(0.0, 25.0, 0.0), Vector3(0.0, -850.0, 0.0) + x.vel, 4)
				_passi(b, 3)
		verifica(not x.vivo, "%s: la mitraglia non lo distrugge (raffiche %d di %d)" % [chi, x.raffiche, x.raffiche_per_cadere])
	if bombe:
		x.vivo = true
		x.colpi = 0
		x.raffiche = 0
		var tiri: int = 0
		while tiri < x.bombe_per_cadere + 3 and x.vivo:
			_bomba(b, x.pos, x.vel)
			tiri += 1
		verifica(not x.vivo, "%s: le bombe non lo distruggono (%d a segno di %d, quota %.1f)" % [chi, x.colpi, x.bombe_per_cadere, x.pos.y])


func prova_edifici_e_cannoni_si_distruggono() -> void:
	var tutti: Array[Array] = _a_terra()
	verifica(tutti.size() >= 15, "letti %d tipi a terra" % tutti.size())
	var b: Battaglia = _poligono()
	var i: int = 0
	for voce: Array in tutti:
		var d: Dictionary = (voce[1] as Dictionary).duplicate(true)
		var dove: Vector3 = ISOLA + Vector3((i % 6) * 90.0 - 225.0, 0.0, (i / 6) * 90.0 - 225.0)
		d.merge({"id": "bersaglio_%d" % i, "parte": _nemica(b), "pos": [dove.x, dove.z]}, true)
		d.erase("gia_in_fiamme")
		i += 1
		if d.has("arma"):
			b._metti_batteria(d)
		else:
			b._metti_installazione(d)
		var x: Installazione = b.installazioni[StringName(d["id"])]
		_abbatti_a_terra(voce[0], b, x, x.raffiche_per_cadere > 0, true)


func prova_carri_jeep_contraerea_e_mezzi_da_sbarco_si_distruggono() -> void:
	var b: Battaglia = _poligono()
	var casi: Array[Dictionary] = []
	for parte: String in ["giappone", "usa"]:
		for cosa: String in ["carro", "jeep", "contraerea"]:
			casi.append({"cosa": cosa, "parte": parte})
	var i: int = 0
	for caso: Dictionary in casi:
		var dove: Vector3 = ISOLA + Vector3(i * 60.0 - 180.0, 0.0, 400.0)
		var p := StringName("prova_%d" % i)
		b._punti[String(p)] = [dove.x, 0.0, dove.z]
		b.schiera.aggiungi(b, {"id": String(p), "cosa": caso["cosa"], "parte": caso["parte"], "quanti": 1, "punto": [dove.x, dove.z], "compito": "difendi", "raggio_m": 20})
		i += 1
	_passi(b, 30)
	var visti: int = 0
	for m: Mezzo in b.altri.duplicate():
		if m is Veicolo and (m as Veicolo).nome.begins_with("prova_"):
			visti += 1
			var x: Installazione = m as Installazione
			x.squadra = Mezzo.GIAPPONE if b.giocatore.squadra == Mezzo.USA else Mezzo.USA
			_abbatti_a_terra("%s %s" % [(m as Veicolo).cosa, m.tipo], b, x, true, true)
	verifica(visti == casi.size(), "messi in campo %d mezzi su %d" % [visti, casi.size()])


## i mezzi da sbarco stanno sull'acqua: si affondano con la mitraglia e con le bombe; quelli dei compagni le raffiche li risparmiano
func prova_i_mezzi_da_sbarco_in_mare_si_affondano() -> void:
	var trasporto: Dictionary = {}
	for m: Dictionary in _tutte():
		for n: Dictionary in m.get("navi", []):
			if trasporto.is_empty() and String(n.get("classe", "")) == "trasporto":
				trasporto = n
	for amici: bool in [false, true]:
		var b: Battaglia = _poligono()
		var mio: String = "usa" if b.giocatore.squadra == Mezzo.USA else "giappone"
		var parte: String = mio if amici else _nemica(b)
		var d: Dictionary = trasporto.duplicate(true)
		d.merge({"id": "nave_sb", "parte": parte, "pos": [MARE.x, 0.0, MARE.z], "nodi": 0, "rotta": 0, "compito": {"tipo": "naviga", "schiva_m": 0}}, true)
		b._metti_nave(d)
		var voce: Dictionary = {"id": "sb", "cosa": "sbarco", "parte": parte, "da": "nave_sb", "quanti": 1, "punto": [ISOLA.x, ISOLA.z]}
		b.schiera.aggiungi(b, voce)
		b.schiera.sbarchi._cala(b, &"sb", voce, b.navi[-1])
		var x: Installazione = b.schiera.veicoli[-1]
		verifica(x.pos.y < 0.5 and b.mondo.quota_suolo(x.pos.x, x.pos.z) <= 0.3, "il mezzo da sbarco non è in mare")
		if amici:
			for passata: int in 4:
				b.passo_n += Installazione.PAUSA + 1
				_raffica(b, x.pos + Vector3(0.0, 25.0, 0.0), Vector3(0.0, -850.0, 0.0), 4)
				_passi(b, 3)
			verifica(x.vivo, "la mitraglia di chi gioca affonda il mezzo da sbarco di un compagno")
		else:
			_abbatti_a_terra("mezzo da sbarco", b, x, true, true)


## le due missioni rimaste spoglie hanno mezzi veri in più, di cui nessuno di scena
func prova_le_missioni_spoglie_hanno_nemici_veri() -> void:
	var b := Battaglia.new()
	b.prepara(Campagna.missione(&"op2-s2"), 3)
	b.entra(&"osservatori")
	var osservatori: int = b.aerei.filter(func(a: Aereo) -> bool: return a.tipo == &"b5n" and a.squadra != b.giocatore.squadra).size()
	verifica(osservatori == 2, "op2-s2: %d ricognitori in volo" % osservatori)
	b = Battaglia.new()
	b.prepara(Campagna.missione(&"op7-s2"), 3)
	for nome: StringName in [&"rada_1", &"rada_2", &"rada_3"]:
		var n: Nave = b.per_nave.get(nome)
		verifica(n != null and n.squadra != b.giocatore.squadra and b.mondo.quota_suolo(n.pos.x, n.pos.z) <= 0.3, "op7-s2: «%s» manca o è in secca" % nome)
