extends "res://prove/nucleo/base_battaglia.gd"
## Le operazioni da portaerei: stare sul ponte, partire, tornare. La nave è una Hornet verso est; chi vola è il pilota finto o uno stick tenuto fermo.

const NODI: float = 25.0


func _cv(nodi: float = NODI, altro: Dictionary = {}) -> Dictionary:
	var n: Dictionary = {"id": "cv", "tipo": "hornet", "classe": "portaerei", "parte": "usa", "pos": [0, 0, 0], "rotta": 90, "nodi": nodi,
		"compito": {"tipo": "naviga", "schiva_m": 0}}
	n.merge(altro, true)
	return n


## il giocatore in fila sul ponte della Hornet; `mosso` è il livello del tempo, da 0 a 3
func _dal_ponte(tipo: String, posto: int = 0, nodi: float = NODI, mosso: float = 1.0, altro: Dictionary = {}, gruppi: Array = []) -> Dictionary:
	var a: Dictionary = TERRA.duplicate()
	a["livello"] = mosso
	var m: Dictionary = {"ambiente": a, "navi": [_cv(nodi)],
		"giocatore": {"tipo": tipo, "parte": "usa", "ruolo": "picchiatore", "sul_ponte": {"nave": "cv", "posto": posto}}}
	m.merge(altro, true)
	return _missione(gruppi, m)


func _pilota(bravura: float, seme: int = 1) -> PilotaFinto:
	var p: PilotaFinto = PilotaFinto.new()
	p.bravura = bravura
	p.ponte = &"cv"
	p._caso = Caso.new(4242 + seme)
	return p


## dove sta l'aereo visto dalla nave, senza passare da Ponte
func _da_bordo(b: Battaglia) -> Vector3:
	var n: Nave = b.per_nave[&"cv"]
	return n.assetto.inverse() * (b.giocatore.pos - n.pos)


func _tieni(b: Battaglia, secondi: float, tira: float, gas: bool = true, rollio: float = 0.0) -> Array[Evento]:
	var c: ComandiVolo = ComandiVolo.new()
	c.carrello = true
	c.emergenza = gas
	c.beccheggio = tira
	c.rollio = rollio
	var tutti: Array[Evento] = []
	for i: int in int(secondi * 60.0):
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		tutti.append_array(b.eventi)
	return tutti


func _primo(e: Array[Evento], tipo: Evento.Tipo) -> Evento:
	for x: Evento in e:
		if x.tipo == tipo:
			return x
	return null


## fino a quando è fermo sul ponte, è perduto o passano `secondi`
func _torna(b: Battaglia, chi: PilotaFinto, secondi: float) -> Array[Evento]:
	var e: Array[Evento] = []
	for i: int in int(secondi * 2.0):
		e.append_array(_vola(b, 0.5, chi))
		if not b.giocatore.vivo or (chi._fermato and Rullaggio.velocita_a_terra(b.giocatore) <= 0.0):
			break
	return e


# ---- il ponte ----

func prova_misure_del_modello() -> void:
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://mezzi/navi/yorktown/scheda.json"))
	var p: Dictionary = s["ponte"]
	uguale([Ponte.YORKTOWN["quota"], Ponte.YORKTOWN["prua"], Ponte.YORKTOWN["poppa"], Ponte.YORKTOWN["corsia"]], [p["quota"], p["prua_z"], p["poppa_z"], p["corsia_x"]],
			"il ponte è quello che si vede")
	var cavi: Array = (p["cavi_z"] as Array).duplicate()
	cavi.reverse()
	uguale(Ponte.YORKTOWN["cavi"], cavi, "e i cavi anche")


## 22/12: gli aerei parcheggiati affondavano nel ponte della Kaga e stavano per aria sopra quello della Hiryu
func prova_ogni_portaerei_ha_il_ponte_del_suo_modello() -> void:
	for id: String in DirAccess.get_directories_at("res://mezzi/navi/"):
		var via: String = "res://mezzi/navi/%s/scheda.json" % id
		if not FileAccess.file_exists(via):
			continue
		var piano: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(via)) as Dictionary).get("ponte", {})
		if not piano.has("cavi_z"):                 # solo chi ha un ponte di volo
			continue
		var n: Nave = Nave.new()
		n.tipo = StringName(id)
		n.classe = &"portaerei"
		vicino(n.ponte(), float(piano["quota"]), 0.01, "%s: la quota del ponte è quella del modello" % id)
		vicino(Ponte.di_nave(n).quota, float(piano["quota"]), 0.01, "%s: anche per chi ci corre sopra" % id)


func prova_fermo_sul_ponte() -> void:
	var b: Battaglia = _apri(_dal_ponte("sbd", 3, NODI, 3.0))
	var n: Nave = b.per_nave[&"cv"]
	var inizio: Vector3 = _da_bordo(b)
	var deriva: float = 0.0
	var rolla: float = 0.0
	var salto: float = 0.0
	for s: int in 60:
		if s % 20 == 5:
			n.rotta_ordinata = Navigazione._giro(n.rotta + 2.5)        # vira più stretto che può, una volta da una parte e una dall'altra
		for i: int in 60:
			var prima: Vector3 = b.giocatore.pos
			_vola(b, 0.017)
			salto = maxf(salto, ((b.giocatore.pos - prima) / Partita.DT - b.giocatore.vel).length())
			rolla = maxf(rolla, absf((n.assetto * Vector3.RIGHT).y))
			deriva = maxf(deriva, (_da_bordo(b) - inizio).length())
	verifica(rolla > 0.06 and absf(n.rotta - PI / 2.0) > 0.5, "la nave balla e vira davvero (%.2f, rotta %.1f)" % [rolla, n.rotta])
	verifica(deriva < 0.05, "in un minuto non scivola (%.3f m)" % deriva)
	verifica(salto < 0.5, "la velocità dell'aereo è quella con cui si sposta, nave compresa (%.2f m/s)" % salto)
	verifica(b.giocatore.a_terra and Rullaggio.velocita_a_terra(b.giocatore) == 0.0 and b.giocatore.vivo, "è fermo")
	verifica(b.giocatore.assetto.dot(n.assetto * Quaternion(Vector3.RIGHT, 0.191)) > 0.9999, "e sta inclinato come il ponte")
	nota("deriva %.4f m" % deriva)


## l'isola comincia a 6 m dalla mezzeria e l'ala del B-25 arriva a 10,3: «lato» lo mette in fila più a sinistra
func prova_spostato_di_lato() -> void:
	var m: Dictionary = _dal_ponte("b25")
	m["giocatore"]["sul_ponte"]["lato"] = -5
	var b: Battaglia = _apri(m)
	vicino(_da_bordo(b).x, Ponte.YORKTOWN["corsia"] - 5.0, 0.05, "sta cinque metri a sinistra della mezzeria")
	verifica(_da_bordo(b).x + 10.3 < 6.0, "e l'ala non entra nell'isola")
	_vola(b, 3.0)
	vicino(_da_bordo(b).x, Ponte.YORKTOWN["corsia"] - 5.0, 0.05, "e lì resta")


# ---- partire ----

func prova_decollo() -> void:
	for tipo: String in ["f4f", "sbd", "tbf"]:
		var carico: Dictionary = {"sbd": {"carico": "bomba_1000"}, "tbf": {"carico": "siluro_mk13", "ruolo": "silurante"}}.get(tipo, {})
		var d: Dictionary = _dal_ponte(tipo)
		(d["giocatore"] as Dictionary).merge(carico, true)
		var b: Battaglia = _apri(d)
		var da: float = _da_bordo(b).z
		var r: Rullaggio = b.giocatore.modello as Rullaggio
		var corsa: float = INF
		var basso: float = INF
		var strappo: float = 0.0
		var e: Array[Evento] = []
		_tieni(b, 0.017, 0.5)
		for i: int in 60 * 14:
			var prima: Vector3 = b.giocatore.vel
			e.append_array(_tieni(b, 0.017, 0.5))
			strappo = maxf(strappo, (b.giocatore.vel - prima).length())
			if is_inf(corsa) and r.sopra > 0.05:
				corsa = da - _da_bordo(b).z
			basso = minf(basso, b.giocatore.pos.y)
		verifica(corsa < da + 114.43, "%s: si stacca prima della prua (%.0f m)" % [tipo, corsa])
		uguale(_quanti(e, Evento.Tipo.DECOLLO, &"ponte"), 1, "%s: un DECOLLO solo" % tipo)
		uguale(_primo(e, Evento.Tipo.DECOLLO).da, b.per_nave[&"cv"].id, "%s: da quella nave" % tipo)
		verifica(b.giocatore.vivo and basso > 17.0 and b.giocatore.modello is VoloArcade and not b.giocatore.a_terra, "%s: e vola" % tipo)
		verifica(strappo < 2.5, "%s: il distacco non dà strappi (%.1f m/s in un passo)" % [tipo, strappo])
		nota("%s carico, 25 nodi: corsa %.0f m" % [tipo, corsa])


func prova_sul_ponte_non_si_sgancia() -> void:
	var d: Dictionary = _dal_ponte("sbd")
	d["giocatore"]["carico"] = "bomba_1000"
	var b: Battaglia = _apri(d)
	var c: ComandiVolo = ComandiVolo.new()
	for i: int in 60:
		c.sgancio = i % 20 < 3
		b.passo(c)
		b.passo_n += 1
	uguale([b.giocatore.carico_rimasto, b.ordigni.size()], [1, 0], "la bomba resta attaccata")


## la stessa corsa con la nave ferma: il TBF dal primo posto finisce in mare, dall'ultimo no; e il vento vale quanto la nave
func prova_decollo_da_nave_ferma() -> void:
	var b: Battaglia = _apri(_dal_ponte("tbf", 0, 0.0))
	var e: Array[Evento] = _tieni(b, 20.0, 0.5)
	uguale([_quanti(e, Evento.Tipo.DECOLLO), _quanti(e, Evento.Tipo.SCHIANTO_MARE)], [0, 1], "dal primo posto cade in mare")
	b = _apri(_dal_ponte("tbf", 6, 0.0))
	uguale(_quanti(_tieni(b, 20.0, 0.5), Evento.Tipo.DECOLLO), 1, "dall'ultimo ha il ponte che gli serve")
	b = _apri(_dal_ponte("tbf", 0, 0.0))
	b.mondo.vento = Vector3(-NODI * Navigazione.NODO, 0.0, 0.0)
	var r: Rullaggio = b.giocatore.modello as Rullaggio
	var da: float = r.z
	for i: int in 60 * 20:
		_tieni(b, 0.017, 0.5)
		if r.sopra > 0.05:
			break
	vicino(da - r.z, 139.0, 3.0, "col vento in prua parte anche da ferma, con la stessa corsa che a 25 nodi")


## un caccia dell'Esercito su una portaerei di scorta a quindici nodi: agganciato non si muove finché non dà motore, poi in un secondo e mezzo è
## in aria e non tocca l'acqua. Di corsa, dallo stesso ponte, non ce la fa
func prova_catapulta() -> void:
	var nave: Dictionary = {"tipo": "casablanca"}
	var b: Battaglia = _apri(_dal_ponte("p47", 0, 15.0, 1.0, {"navi": [_cv(15.0, nave)], "giocatore": {"tipo": "p47", "parte": "usa", "ruolo": "caccia",
		"sul_ponte": {"nave": "cv", "catapulta": true}}}))
	var da: Vector3 = _da_bordo(b)
	_tieni(b, 3.0, 0.0, false)
	verifica(_da_bordo(b).distance_to(da) < 0.3, "senza motore resta agganciato (si è mosso di %.2f m)" % _da_bordo(b).distance_to(da))
	var e: Array[Evento] = _tieni(b, Rullaggio.CAT_MOTORE * 0.8, 0.0)
	verifica(_da_bordo(b).distance_to(da) < 0.3, "col motore al massimo aspetta ancora l'ufficiale")
	e = _tieni(b, 4.0, 0.5)
	var via: Evento = _primo(e, Evento.Tipo.DECOLLO)
	verifica(via != null and via.nome == &"ponte", "in quattro secondi è in volo")
	if via != null:
		verifica(via.forza > 40.0 and via.forza < 60.0, "e va già a %.0f m/s" % via.forza)
	var basso: float = 999.0
	for i: int in 20:
		_tieni(b, 0.5, 0.3)
		basso = minf(basso, b.giocatore.pos.y)
	verifica(b.giocatore.vivo and basso > 6.0, "non tocca l'acqua: il punto più basso è a %.1f m" % basso)
	b = _apri(_dal_ponte("p47", 0, 15.0, 1.0, {"navi": [_cv(15.0, nave)]}))
	_tieni(b, 14.0, 0.5)
	verifica(not b.giocatore.vivo or b.giocatore.pos.y < basso, "di corsa, dallo stesso ponte, finisce in acqua o quasi (%.1f m)" % b.giocatore.pos.y)


func prova_bordo_e_isola() -> void:
	# sul ponte piano piano fuori dal lato sinistro: si cade
	var b: Battaglia = _apri(_dal_ponte("sbd", 3))
	var r: Rullaggio = b.giocatore.modello as Rullaggio
	r.x = -9.0
	r.muso = -1.4
	r.v = 8.0
	var e: Array[Evento] = _tieni(b, 8.0, 0.0, false)
	uguale([_quanti(e, Evento.Tipo.SCHIANTO_MARE), b.giocatore.vivo], [1, false], "chi esce piano dal bordo cade in mare")
	# contro l'isola: piano ci si appoggia, di corsa si esplode
	for corre: float in [8.0, 30.0]:
		b = _apri(_dal_ponte("sbd", 3))
		r = b.giocatore.modello as Rullaggio
		r.x = 2.0
		r.z = 10.0
		r.muso = 0.9
		r.v = corre
		e = _tieni(b, 3.0, 0.0, false)
		uguale(b.giocatore.vivo, corre < 20.0, "contro l'isola a %.0f m/s" % corre)
		uguale(_quanti(e, Evento.Tipo.ESPLOSIONE), 0 if corre < 20.0 else 1, "a %.0f m/s" % corre)
		verifica(_da_bordo(b).x < 6.5 and _da_bordo(b).x > 4.0, "a %.0f m/s non ci passa attraverso (%.1f)" % [corre, _da_bordo(b).x])


## chi parte prima del suo turno trova un compagno davanti: piano ci si ferma dietro, di corsa sono perduti tutti e due
func prova_ponte_occupato() -> void:
	for davanti: int in [4, 0]:
		var g: Dictionary = {"id": "rossi", "tipo": "sbd", "parte": "usa", "ruolo": "picchiatore", "quanti": 1, "formazione": "sezione", "esperienza": "normale",
			"sul_ponte": {"nave": "cv", "posto": davanti}, "compito": {"tipo": "pattuglia", "centro": "cv", "raggio_m": 1500, "ingaggia_m": 0}}
		var b: Battaglia = _apri(_dal_ponte("f4f", 6, NODI, 1.0, {}, [g]))
		b.gruppi[&"rossi"].partenza = GruppoMissione.Partenza.IN_VOLO       # un aereo in avaria: sta lì e non parte
		_tieni(b, 6.0, 0.0)
		uguale([b.giocatore.vivo, b.vivi(&"rossi")], [true, 1] if davanti == 4 else [false, 0], "con un aereo al posto %d" % davanti)


## chi è ancora a bordo quando la nave affonda va giù con lei
func prova_la_nave_affonda() -> void:
	var b: Battaglia = _apri(_dal_ponte("sbd", 0, NODI, 1.0, {"navi": [_cv(NODI, {"resiste": 1})],
		"inneschi": [{"id": "colpita", "se": {"tipo": "tempo", "secondi": 2}, "allora": [{"tipo": "colpisci", "bersaglio": "cv", "colpi": 1}]}]}))
	var e: Array[Evento] = _tieni(b, 10.0, 0.0, false)
	verifica(b.giocatore.vivo and b.giocatore.pos.y > 5.0, "all'inizio la nave lo regge ancora")
	e.append_array(_tieni(b, 150.0, 0.0, false))
	uguale([b.giocatore.vivo, _quanti(e, Evento.Tipo.SCHIANTO_MARE)], [false, 1], "poi finisce in acqua, una volta sola")


## un gruppo in attesa compare sul ponte quando la missione lo chiama, e parte
func prova_il_gruppo_entra_sul_ponte() -> void:
	var g: Dictionary = {"id": "rossi", "tipo": "f4f", "parte": "usa", "ruolo": "caccia", "quanti": 1, "formazione": "sezione", "esperienza": "normale", "in_attesa": true,
		"sul_ponte": {"nave": "cv", "posto": 0}, "compito": {"tipo": "pattuglia", "centro": "cv", "raggio_m": 1500, "ingaggia_m": 0}}
	var b: Battaglia = _apri(_missione([g], {"navi": [_cv()], "inneschi": [{"id": "via", "se": {"tipo": "tempo", "secondi": 20}, "allora": [{"tipo": "entra", "gruppo": "rossi"}]}]}))
	uguale(_quanti(_vola(b, 19.0), Evento.Tipo.DECOLLO), 0, "prima non c'è")
	var e: Array[Evento] = _vola(b, 3.0)
	verifica(b.aerei.has(b.primo_di(&"rossi")) and b.primo_di(&"rossi").a_terra, "arriva sul ponte, dove la nave è adesso")
	e.append_array(_vola(b, 15.0))
	uguale([_quanti(e, Evento.Tipo.DECOLLO, &"ponte"), b.vivi(&"rossi")], [1, 1], "e decolla")


func prova_il_gruppo_parte_e_si_riunisce() -> void:
	var g: Dictionary = {"id": "rossi", "tipo": "sbd", "parte": "usa", "ruolo": "picchiatore", "quanti": 5, "formazione": "chutai", "esperienza": "normale", "velocita": 75,
		"sul_ponte": {"nave": "cv", "posto": 1}, "compito": {"tipo": "rotta", "punti": [[0, 1500, -20000]], "poi": "avanti"}}
	var b: Battaglia = _apri(_dal_ponte("sbd", 0, NODI, 1.0, {}, [g]))
	var rossi: GruppoMissione = b.gruppi[&"rossi"]
	var stretti: float = INF
	for a: Aereo in rossi.membri:
		stretti = minf(stretti, a.pos.distance_to(b.giocatore.pos))
	verifica(stretti > 12.5, "in fila non si toccano (%.1f m)" % stretti)
	var chi: PilotaFinto = _pilota(1.0)
	chi.ponte = &""
	chi.poi = &"cv"
	var partiti: Array[float] = []
	var pronto: float = -1.0
	var insieme: int = 0
	for s: int in 60 * 200:
		for x: Evento in _vola(b, 0.017, chi):
			if x.tipo == Evento.Tipo.DECOLLO:
				partiti.append(b.secondi())
		var corrono: int = 0
		for a: Aereo in rossi.membri:
			corrono += int(a.modello is Rullaggio and Rullaggio.velocita_a_terra(a) > 3.0)
		insieme = maxi(insieme, corrono)
		if rossi.partenza == GruppoMissione.Partenza.FATTA:
			pronto = b.secondi()
			break
	uguale([partiti.size(), insieme], [6, 1], "partono tutti, uno alla volta")
	verifica(pronto > 0.0 and b.vivi(&"rossi") == 5, "e si riuniscono (%.0f s)" % pronto)
	var largo: float = 0.0
	for a: Aereo in rossi.sq.membri:
		largo = maxf(largo, a.pos.distance_to(rossi.sq.capo.pos))
	verifica(largo < 400.0, "in formazione (%.0f m)" % largo)
	_vola(b, 60.0, chi)
	verifica(rossi.sq.capo.pos.z < -1500.0 and rossi.sq.capo.tas > 65.0, "poi vanno per la loro strada, alla loro velocità (%s, %.0f m/s)" % [rossi.sq.capo.pos, rossi.sq.capo.tas])
	uguale(b.vivi(&"rossi"), 5, "tutti")
	nota("cinque SBD: ultimo decollo a %.0f s, riuniti a %.0f s" % [partiti[-1], pronto])


# ---- tornare ----

func prova_appontaggio() -> void:
	var presi: Array[int] = []
	var primi: int = 0
	for seme: int in 8:
		var b: Battaglia = _apri(_dal_ponte("sbd"), seme + 1)
		_vola(b, seme * 1.1)                                   # ogni volta il ponte sale e scende in un altro momento
		var chi: PilotaFinto = _pilota(0.7, seme)
		var e: Array[Evento] = _torna(b, chi, 300.0)
		var preso: Evento = _primo(e, Evento.Tipo.AGGANCIO)
		if preso == null:
			verifica(false, "seme %d: nessun cavo" % seme)
			continue
		presi.append(int(preso.forza))
		primi += int(_quanti(e, Evento.Tipo.TOCCO) == 1)
		var dove: Vector3 = _da_bordo(b)
		verifica(b.giocatore.vivo and b.giocatore.a_terra and absf(dove.x) < 12.8 and dove.z > -60.0 and dove.z < 122.0, "seme %d: fermo sul ponte (%s)" % [seme, dove])
		verifica(b.giocatore.salute >= 1.0, "seme %d: intero" % seme)
		_vola(b, 2.0)                                           # intanto è rimesso in cima al ponte (prova_decollo_vero)
		var prima: Vector3 = _da_bordo(b)
		verifica(prima.z > 100.0, "seme %d: ricomincia da poppa (%.0f)" % [seme, prima.z])
		_vola(b, 5.0)
		vicino((_da_bordo(b) - prima).length(), 0.0, 0.05, "seme %d: e la nave lo porta" % seme)
	uguale(presi.size(), 8, "tutti e otto presi")
	verifica(primi >= 6, "quasi sempre al primo giro (%d su 8)" % primi)
	verifica(presi.all(func(n: int) -> bool: return n >= 1 and n <= 8), "cavi %s" % [presi])
	nota("SBD, bravura 0,7: %d su 8, %d al primo giro, cavi %s" % [presi.size(), primi, presi])


## ponte chiuso: nessun cavo, si riattacca; riaperto dalla missione, il giro dopo riesce
func prova_ponte_chiuso_e_riattaccata() -> void:
	var inneschi: Array = [
		{"id": "colpita", "se": {"tipo": "tempo", "secondi": 5}, "allora": [{"tipo": "ponte", "nave": "cv", "stato": "chiuso"}]},
		{"id": "libera", "se": {"tipo": "evento", "evento": "TOCCO", "chi": "giocatore", "da": "cv", "nome": "mancato", "almeno": 1}, "allora": [{"tipo": "ponte", "nave": "cv", "stato": "aperto"}]}]
	var b: Battaglia = _apri(_dal_ponte("sbd", 0, NODI, 1.0, {"inneschi": inneschi}))
	var chi: PilotaFinto = _pilota(1.0)
	var e: Array[Evento] = _torna(b, chi, 120.0)
	uguale([_quanti(e, Evento.Tipo.TOCCO, &"ponte"), _quanti(e, Evento.Tipo.TOCCO, &"mancato"), _quanti(e, Evento.Tipo.AGGANCIO)], [1, 1, 0], "tocca e nessun cavo lo ferma")
	uguale([_quanti(e, Evento.Tipo.DECOLLO), b.giocatore.vivo], [2, true], "dà motore e riparte")
	e = _torna(b, chi, 120.0)
	uguale([_quanti(e, Evento.Tipo.AGGANCIO), b.giocatore.a_terra], [1, true], "il giro dopo lo prende")


## parcheggiati a prua («fermi»): la nave se li porta dietro e nessuno parte. Chi prende un cavo si ferma prima; chi non lo prende dà motore e
## ci passa sopra; chi corre sul ponte ci finisce dentro
func prova_parcheggiati_a_prua() -> void:
	var file: Array = []
	for f: Array in [["sinistra", 3, -9, -4.0], ["destra", 2, -6, 4.0]]:
		file.append({"id": f[0], "tipo": "sbd", "parte": "usa", "ruolo": "picchiatore", "quanti": f[1], "formazione": "colonna", "esperienza": "normale",
			"sul_ponte": {"nave": "cv", "posto": f[2], "lato": f[3], "fermi": true}, "compito": {"tipo": "pattuglia", "centro": "cv", "raggio_m": 1500, "ingaggia_m": 0}})
	var chiuso: Array = [{"id": "colpita", "se": {"tipo": "tempo", "secondi": 5}, "allora": [{"tipo": "ponte", "nave": "cv", "stato": "chiuso"}]},
		{"id": "libera", "se": {"tipo": "evento", "evento": "TOCCO", "chi": "giocatore", "da": "cv", "nome": "mancato", "almeno": 1}, "allora": [{"tipo": "ponte", "nave": "cv", "stato": "aperto"}]}]
	var b: Battaglia = _apri(_missione(file, {"navi": [_cv()], "inneschi": chiuso,
		"giocatore": {"tipo": "sbd", "parte": "usa", "ruolo": "picchiatore", "pos": [-2600, 150, 0], "rotta": 90, "velocita": 60}}))
	var cv: Nave = b.per_nave[&"cv"]
	var chi: PilotaFinto = _pilota(1.0)
	var e: Array[Evento] = _torna(b, chi, 120.0)
	uguale([_quanti(e, Evento.Tipo.TOCCO, &"mancato"), b.giocatore.vivo], [1, true], "senza cavo tocca, dà motore e passa sopra a chi è fermo")
	e = _torna(b, chi, 180.0)
	uguale([_quanti(e, Evento.Tipo.AGGANCIO), b.giocatore.a_terra, b.vivi(&"sinistra") + b.vivi(&"destra")], [1, true, 5], "il giro dopo il cavo lo ferma prima di loro")
	for id: StringName in [&"sinistra", &"destra"]:
		for a: Aereo in b.gruppi[id].membri:
			var dove: Vector3 = cv.assetto.inverse() * (a.pos - cv.pos)
			verifica(a.a_terra and dove.z < -35.0 and dove.z > -105.0 and absf(dove.x) < 10.0, "%s: ancora a prua, sul ponte (%s)" % [id, dove])
	b = _apri(_dal_ponte("sbd", 4, NODI, 1.0, {}, file))
	_tieni(b, 12.0, 0.0)
	uguale([b.giocatore.vivo, b.vivi(&"destra")], [false, 1], "chi corre verso prua ci finisce dentro (%s)" % _da_bordo(b))


func prova_senza_ruote_niente_ponte() -> void:
	var b: Battaglia = _apri(_dal_ponte("sbd"))
	var chi: PilotaFinto = _pilota(1.0)
	chi.senza_carrello = true
	var e: Array[Evento] = _torna(b, chi, 150.0)
	uguale([_quanti(e, Evento.Tipo.TOCCO), _quanti(e, Evento.Tipo.AGGANCIO), b.giocatore.vivo], [0, 0, false], "a ruote su ci si schianta sul ponte")


## arriva sul punto di contatto con la discesa, il lato e l'inclinazione che si vogliono: la battaglia, gli eventi, a quanto correva sul ponte
func _tocco(scende: float, storto: float = 0.0, bancata: float = 0.0, tipo: String = "sbd") -> Array:
	var b: Battaglia = _apri(_missione([], {"navi": [_cv()], "giocatore": {"tipo": tipo, "parte": "usa", "ruolo": "picchiatore", "pos": [-300, 60, 0], "rotta": 90, "velocita": 44}}))
	var a: Aereo = b.giocatore
	var p: Ponte = b.ponti[0]
	var c: ComandiVolo = ComandiVolo.new()
	c.carrello = true
	c.freno = true
	a.carrello = 1.0
	a.pos = p.punto(p.corsia, p.contatto, Rullaggio.ruote(a.tipo) + 0.01)
	var m: VoloArcade = a.modello as VoloArcade
	var giu: float = asin(scende / 44.0)
	# il muso non è mai troppo basso di suo: a decidere dev'essere la discesa
	a.assetto = Ponte.verso(PI / 2.0 + storto) * Quaternion(Vector3.RIGHT, -minf(giu, 0.2)) * Quaternion(Vector3.BACK, -bancata)
	a.tas = 44.0
	m.inizia(a)
	m.dy = -sin(giu)
	var e: Array[Evento] = []
	var corre: float = -1.0
	for i: int in 90:
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		e.append_array(b.eventi)
		if corre < 0.0 and _quanti(b.eventi, Evento.Tipo.TOCCO) > 0:
			corre = Rullaggio.velocita_a_terra(a)
	return [b, e, corre]


func prova_tocco_duro_e_storto() -> void:
	var casi: Array = [
		# scende, storto, bancata, vivo, intero
		[2.0, 0.0, 0.0, true, true, "un tocco normale"], [8.0, 0.0, 0.0, true, false, "duro: le gambe piegano le ali"], [12.0, 0.0, 0.0, false, false, "troppo duro"],
		[2.0, 0.4, 0.0, true, true, "un po' storto"], [2.0, 0.8, 0.0, false, false, "di traverso"], [2.0, 0.0, 0.5, false, false, "con un'ala giù"]]
	for c: Array in casi:
		var r: Array = _tocco(c[0], c[1], c[2])
		var a: Aereo = (r[0] as Battaglia).giocatore
		uguale([a.vivo, a.vivo and a.salute >= 1.0], [c[3], c[4]], "%s (salute %.2f)" % [c[5], a.salute])
		uguale(_quanti(r[1], Evento.Tipo.TOCCO, &"ponte"), int(c[3]), "%s: TOCCO solo se le ruote reggono" % c[5])
	vicino(_tocco(2.0)[2], 44.0 - NODI * Navigazione.NODO, 1.0, "sul ponte corre meno che nell'aria: la nave scappa")
	var p51: Array = _tocco(2.0, 0.0, 0.0, "p51")
	uguale([_quanti(p51[1], Evento.Tipo.AGGANCIO), _quanti(p51[1], Evento.Tipo.TOCCO, &"mancato")], [0, 1], "un aereo di terra non ha il gancio")


# ---- l'ufficiale di segnalazione ----

func prova_errori_sul_sentiero() -> void:
	var nomi: Array[StringName] = [&"alto", &"basso", &"destra", &"sinistra", &"lento", &"veloce", &"buono"]
	# metri dietro la poppa, a destra, sopra la linea, velocità → l'errore giusto; «» = nessuno di questi
	var casi: Array = [[600.0, 0.0, 16.0, 44.0, &"alto"], [600.0, 0.0, -10.0, 44.0, &"basso"], [600.0, 20.0, 0.0, 44.0, &"destra"], [600.0, -20.0, 0.0, 44.0, &"sinistra"],
		[600.0, 0.0, 0.0, 37.0, &"lento"], [600.0, 0.0, 0.0, 56.0, &"veloce"], [600.0, 0.0, 2.0, 44.0, &"buono"], [600.0, 0.0, 7.0, 44.0, &""],
		[600.0, 40.0, 14.0, 44.0, &"destra"], [600.0, 16.0, 30.0, 44.0, &"alto"]]
	for c: Array in casi:
		var b: Battaglia = _apri(_missione([], {"navi": [_cv()], "giocatore": {"tipo": "sbd", "parte": "usa", "ruolo": "picchiatore", "pos": [-2000, 60, 0], "rotta": 90, "velocita": 44}}))
		var p: Ponte = b.ponti[0]
		var a: Aereo = b.giocatore
		a.carrello = 1.0
		a.tas = c[3]
		a.pos = Vector3(-(p.poppa + c[0]), p.quota + Rullaggio.ruote(a.tipo) + c[2] + tan(deg_to_rad(3.5)) * (p.poppa + c[0] - p.contatto), p.corsia + c[1])
		var visti: Array[StringName] = nomi.filter(func(n: StringName) -> bool:
			return Portaerei.sul_sentiero(b, {"chi": "giocatore", "nave": "cv", "errore": String(n), "da_m": 1000, "a_m": 200}))
		uguale(visti, [c[4]] if c[4] != &"" else [], "a %.0f m, %.0f a destra, %.0f sopra, %.0f m/s" % c.slice(0, 4))
		if c[4] == &"veloce":
			a.pos.x -= 600.0
			a.pos.y += 600.0 * tan(deg_to_rad(3.5))
			uguale(Portaerei.errore(a, p), &"buono", "a 1200 m può ancora correre")
		if c[4] == &"buono":
			for x: Array in [["da_m", 500], ["a_m", 700]]:
				var fuori: Dictionary = {"chi": "giocatore", "nave": "cv", "errore": "buono", "da_m": 1000, "a_m": 200}
				fuori[x[0]] = x[1]
				verifica(not Portaerei.sul_sentiero(b, fuori), "fuori dalla distanza chiesta non vale (%s)" % x[0])
			a.carrello = 0.5
			uguale(Portaerei.errore(a, p), &"", "a ruote su non sta appontando")
			a.carrello = 1.0
			a.vel = -a.vel
			uguale(Portaerei.errore(a, p), &"", "chi va dall'altra parte nemmeno")


## la condizione vera e propria: conta i secondi di fila, e la voce arriva quando deve
func prova_condizione_sentiero() -> void:
	var c: Dictionary = {"tipo": "sentiero", "chi": "giocatore", "nave": "cv", "errore": "buono", "da_m": 900, "a_m": 100, "secondi": 4}
	var mai: Dictionary = {"tipo": "sentiero", "chi": "giocatore", "nave": "cv", "errore": "veloce", "da_m": 900, "a_m": 100, "secondi": 1}
	var b: Battaglia = _apri(_dal_ponte("sbd", 0, NODI, 0.2, {"inneschi": [
		{"id": "bene", "se": c, "allora": [{"tipo": "fase", "id": "bene"}]}, {"id": "veloce", "se": mai, "allora": [{"tipo": "fase", "id": "veloce"}]}]}))
	var chi: PilotaFinto = _pilota(1.0)
	var lontano: float = -1.0
	for i: int in 60 * 100:
		_vola(b, 0.017, chi)
		if b.storia.scattati.has("bene"):
			lontano = b.ponti[0].sentiero(b.giocatore.pos).z
			break
	verifica(lontano < 800.0 and lontano > 700.0, "quattro secondi dopo i 900 m, a 32 m/s sulla nave: a %.0f m" % lontano)
	_torna(b, chi, 60.0)
	verifica(not b.storia.scattati.has("veloce"), "chi viene giù bene non è mai veloce")


# ---- tutto insieme ----

func prova_istantanea_a_meta() -> void:
	for quando: float in [6.0, 86.5]:                       # in piena corsa; col cavo appena preso
		var b: Battaglia = _apri(_dal_ponte("sbd", 0, NODI, 1.0, {}, [{"id": "rossi", "tipo": "f4f", "parte": "usa", "ruolo": "caccia", "quanti": 2, "formazione": "sezione",
			"esperienza": "normale", "velocita": 80, "sul_ponte": {"nave": "cv", "posto": 5}, "compito": {"tipo": "pattuglia", "centro": "cv", "raggio_m": 1500, "ingaggia_m": 0}}]))
		var chi: PilotaFinto = _pilota(1.0)
		_vola(b, quando, chi)
		var r: Battaglia = b.istantanea() as Battaglia
		var chi_r: PilotaFinto = Copia.di(chi) as PilotaFinto
		verifica(b.giocatore.modello is Rullaggio, "a %.0f s è con le ruote sul ponte" % quando)
		verifica(r.ponti[0] != b.ponti[0] and r.ponti[0].nave == r.navi[0] and (r.giocatore.modello as Rullaggio).ponte == r.ponti[0], "la copia ha il suo ponte e la sua nave")
		_vola(b, 40.0, chi)
		_vola(r, 40.0, chi_r)
		uguale(_impronta(r), _impronta(b), "ripresa a %.0f s: identica" % quando)


## una pista è un ponte fermo: Midway, si parte, si fa il giro e si torna; niente cavi, si frena
func prova_pista_di_terra() -> void:
	var a: Dictionary = TERRA.duplicate()
	a["mappa"] = "midway"
	var b: Battaglia = _apri(_missione([], {"ambiente": a, "giocatore": {"tipo": "f4f", "parte": "usa", "ruolo": "caccia", "pos": [0, 500, 0], "rotta": 0, "velocita": 80}}))
	var p: Ponte = Portaerei.di(b, &"sud")
	Portaerei.posa(b.giocatore, p, 0)
	var chi: PilotaFinto = _pilota(1.0)
	chi.ponte = &"sud"
	_vola(b, 0.2)
	vicino(b.giocatore.pos.y, 3.0 + Rullaggio.ruote(&"f4f"), 0.1, "fermo sulla pista")
	var e: Array[Evento] = _torna(b, chi, 200.0)
	uguale([_quanti(e, Evento.Tipo.DECOLLO, &"pista"), _quanti(e, Evento.Tipo.TOCCO, &"pista"), _quanti(e, Evento.Tipo.AGGANCIO), _quanti(e, Evento.Tipo.TOCCO, &"mancato")], [1, 1, 0, 0], "parte e torna")
	verifica(b.giocatore.vivo and b.giocatore.a_terra and p.sopra(p.dentro(b.giocatore.pos).x, p.dentro(b.giocatore.pos).z), "fermo sulla pista, intero")


## col volo fisico la manetta è una leva: si parte lo stesso, e il distacco non dà strappi
func prova_volo_fisico() -> void:
	var b: Battaglia = _apri(_dal_ponte("sbd", 0, NODI, 1.0, {"volo": {"profilo": "realistica"}}))
	verifica((b.giocatore.modello as Rullaggio).volo is VoloFisico, "quando si stacca vola sul modello fisico")
	var c: ComandiVolo = ComandiVolo.new()
	c.carrello = true
	c.manetta = 1.0
	c.flap = 0.5
	b.passo(c)
	var via: bool = false
	var strappo: float = 0.0
	var basso: float = INF
	for i: int in 60 * 15:
		var prima: Vector3 = b.giocatore.vel
		c.beccheggio = 0.5 if b.giocatore.modello is Rullaggio else clampf((0.2 - b.giocatore.avanti().y) * 8.0, -1.0, 1.0)
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		via = via or _quanti(b.eventi, Evento.Tipo.DECOLLO) == 1
		strappo = maxf(strappo, (b.giocatore.vel - prima).length())
		basso = minf(basso, b.giocatore.pos.y)
	verifica(via and b.giocatore.vivo and basso > 8.0, "parte e vola (il punto più basso a %.0f m)" % basso)
	verifica(strappo < 0.3, "senza strappi (%.2f m/s in un passo)" % strappo)


## la missione più corta che ci sia: si parte, si fa un giro, si torna. Vince chi è fermo sul ponte
func prova_missione_minima() -> void:
	var torna: Dictionary = {"tipo": "tutte", "di": [{"tipo": "evento", "evento": "AGGANCIO", "chi": "giocatore", "da": "cv", "almeno": 1}, {"tipo": "a_terra", "chi": "giocatore", "dove": "cv"}]}
	var m: Dictionary = _dal_ponte("sbd", 0, NODI, 1.0, {
		"obiettivi": [{"id": "torna", "genere": "principale", "testo": "torna", "riesce": torna, "fallisce": {"tipo": "vivi", "gruppo": "giocatore", "al_massimo": 0}}],
		"esito": {"vittoria": {"se": {"tipo": "obiettivo", "id": "torna", "stato": "riuscito"}, "attesa_s": 1}, "sconfitta": {"se": {"tipo": "vivi", "gruppo": "giocatore", "al_massimo": 0}, "attesa_s": 1}},
		"stelle": [{"testo": "uno", "se": {"tipo": "obiettivo", "id": "torna", "stato": "riuscito"}},
			{"testo": "al primo", "se": {"tipo": "non", "di": {"tipo": "evento", "evento": "TOCCO", "chi": "giocatore", "nome": "mancato", "almeno": 1}}}]})
	var finali: Array[int] = []
	for volta: int in 2:
		var b: Battaglia = _apri(m, 3)
		var e: Array[Evento] = _vola(b, 100.0, _pilota(1.0))
		uguale([_quanti(e, Evento.Tipo.DECOLLO), _quanti(e, Evento.Tipo.AGGANCIO), _quanti(e, Evento.Tipo.FINE, &"vittoria")], [1, 1, 1], "decollo, giro, appontaggio, vittoria")
		uguale(b.storia.stelle(b), [true, true] as Array[bool], "al primo tentativo")
		finali.append(_impronta(b))
	uguale(finali[0], finali[1], "due volte uguale")
