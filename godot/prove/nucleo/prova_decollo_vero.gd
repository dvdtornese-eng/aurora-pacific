extends "res://prove/nucleo/base_battaglia.gd"
## Decollo e atterraggio di chi gioca, sul ponte e su una pista: il muso alto in avvicinamento, la richiamata, il tocco a tre punti, il freno
## che non inchioda, il motore su di giri coi freni tirati e una salita che non schizza via. Fuori da una pista o da un ponte nessuna protezione.

const CV: Dictionary = {"id": "cv", "tipo": "hornet", "classe": "portaerei", "parte": "usa", "pos": [0, 0, 0], "rotta": 90, "nodi": 25.0,
	"compito": {"tipo": "naviga", "schiva_m": 0}}


func _dito() -> ComandiVolo:
	var c: ComandiVolo = ComandiVolo.new()
	c.automatico = true
	return c


func _passo(b: Battaglia, c: ComandiVolo) -> void:
	b.eventi.clear()
	b.passo(c)
	b.passo_n += 1


## quanto è alto il muso, rad
static func _muso(a: Aereo) -> float:
	return asin(clampf(a.avanti().y, -1.0, 1.0))


static func _su(a: Aereo, p: Ponte) -> float:
	return p.dentro(a.pos).y - Rullaggio.ruote(a.tipo)


## il giocatore in volo su Midway, a 2000 m dal capo di poppa della pista sud, con la missione che lo vuole giù lì
func _midway(tipo: String) -> Battaglia:
	var pista: Dictionary = {}
	for p: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string("res://dati/mappe/midway.json")) as Dictionary)["piste"]:
		if p["nome"] == "sud":
			pista = p
	var qui: Ponte = Ponte.di_pista(pista)
	var asse: Vector3 = Secondo._asse(qui, 1.0)
	var via: Vector3 = qui.punto(0.0, 0.0) - asse * (qui.poppa + 2000.0)
	var m: Dictionary = _missione([], {"area": {"centro": [pista["centro"][0], pista["centro"][1]], "raggio_m": 20000, "tetto_m": 6500},
		"obiettivi": [{"id": "casa", "genere": "principale", "testo": "", "riesce": {"tipo": "tutte", "di": [{"tipo": "a_terra", "chi": "giocatore", "dove": "sud"}]},
			"fallisce": {"tipo": "vivi", "gruppo": "giocatore", "al_massimo": 0}}],
		"punti": {"sud": [pista["centro"][0], pista["quota"], pista["centro"][1]]}})
	m["ambiente"] = {"mappa": "midway", "ora": 9.0, "livello": 0.2, "foschia": 0.1, "vento": [0, 0, 0]}
	m["giocatore"].merge({"tipo": tipo, "pos": [via.x, qui.quota + 150.0, via.z], "rotta": rad_to_deg(Numeri.arcotan2(asse.x, -asse.z)), "velocita": 80}, true)
	return _apri(m)


## `davanti` = altre navi, prima della nostra nell'elenco
func _al_ponte(tipo: String, davanti: Array = []) -> Battaglia:
	var m: Dictionary = _missione([], {"navi": davanti + [CV], "giocatore": {"tipo": tipo, "parte": "usa", "ruolo": "caccia", "pos": [-1900, 140, 0], "rotta": 90, "velocita": 80}})
	return _apri(m)


## scende a dito fino a fermarsi e racconta com'è andata
func _atterra(b: Battaglia, nome: StringName) -> Dictionary:
	var io: Aereo = b.giocatore
	var p: Ponte = Portaerei.di(b, nome)
	var c: ComandiVolo = _dito()
	var r: Dictionary = {"tocchi": 0, "decolli": 0, "mancati": 0, "cavo": false, "forza": INF, "incidenza": 0.0, "muso_prima": -1.0, "vel_tocco": 0.0,
		"scatto": 0.0, "muso_min": INF, "frenata": 0.0, "fermo": false, "rimbalzo": 0.0}
	var muso: float = 0.0
	var v_prima: float = -1.0
	var v: PackedFloat64Array = PackedFloat64Array()
	for i: int in 150 * 60:
		_passo(b, c)
		for e: Evento in b.eventi:
			if e.chi != io.id:
				continue
			if e.tipo == Evento.Tipo.TOCCO:
				if e.nome == &"mancato":
					r["mancati"] += 1
				else:
					r["tocchi"] += 1
					r["forza"] = e.forza
					r["vel_tocco"] = (io.vel - p.velocita(0.0, 0.0)).length()
			elif e.tipo == Evento.Tipo.DECOLLO:
				r["decolli"] += 1
			elif e.tipo == Evento.Tipo.AGGANCIO:
				r["cavo"] = true
		if not io.vivo:
			break
		if r["tocchi"] == 0:
			if _su(io, p) < 8.0 and _su(io, p) > 0.5 and p.dentro(io.pos).z < p.poppa + 60.0:
				r["muso_prima"] = _muso(io)
				r["incidenza"] = _muso(io) - asin(clampf(io.vel.y / maxf(io.vel.length(), 1.0), -1.0, 1.0))
		else:
			var q: Rullaggio = io.modello as Rullaggio
			if q == null:
				break
			r["scatto"] = maxf(r["scatto"], absf(_muso(io) - muso))
			r["muso_min"] = minf(r["muso_min"], _muso(io))
			r["rimbalzo"] = maxf(r["rimbalzo"], q.sopra)
			v.append(q.v)
			if q.v < 0.3:
				r["fermo"] = true
				break
		muso = _muso(io)
	for k: int in maxi(0, v.size() - 30):                    # media su mezzo secondo
		r["frenata"] = maxf(r["frenata"], (v[k] - v[k + 30]) * 2.0)
	r["vivo"] = io.vivo
	return r


# ---- A, B, C, D: a dito ----

func prova_a_dito_su_una_pista() -> void:
	for tipo: String in ["sbd", "f6f", "p38"]:
		var r: Dictionary = _atterra(_midway(tipo), &"sud")
		nota("%s su pista: tocco %.2f m/s a %.0f m/s, muso %.2f (incidenza %.2f), scatto %.3f, frenata %.1f m/s2" %
			[tipo, r["forza"], r["vel_tocco"], r["muso_prima"], r["incidenza"], r["scatto"], r["frenata"]])
		verifica(r["vivo"] and r["fermo"], "%s: intero e fermo" % tipo)
		uguale(r["tocchi"], 1, "%s: un tocco solo" % tipo)
		uguale(r["decolli"], 0, "%s: non rimbalza in volo" % tipo)
		verifica(r["forza"] <= 1.5, "%s: richiamato, tocco a %.2f m/s" % [tipo, r["forza"]])
		verifica(r["incidenza"] > 0.1, "%s: in avvicinamento il muso è più su della traiettoria (%.2f rad)" % [tipo, r["incidenza"]])
		verifica(r["muso_prima"] > 0.03, "%s: e sopra l'orizzonte (%.2f rad)" % [tipo, r["muso_prima"]])
		verifica(r["scatto"] < 0.01, "%s: toccando il muso non scatta (%.3f rad in un passo)" % [tipo, r["scatto"]])
		verifica(r["muso_min"] > -0.01, "%s: e non va mai sotto l'orizzonte (%.2f)" % [tipo, r["muso_min"]])
		verifica(r["rimbalzo"] < 0.3, "%s: niente rimbalzi (%.2f m)" % [tipo, r["rimbalzo"]])
		verifica(r["frenata"] < 7.0, "%s: il freno non inchioda (%.1f m/s2)" % [tipo, r["frenata"]])


func prova_a_dito_sul_ponte() -> void:
	for tipo: String in ["sbd", "f6f", "tbf", "f4u"]:
		var r: Dictionary = _atterra(_al_ponte(tipo), &"cv")
		nota("%s sul ponte: tocco %.2f m/s a %.0f m/s, muso %.2f (incidenza %.2f), scatto %.3f" % [tipo, r["forza"], r["vel_tocco"], r["muso_prima"], r["incidenza"], r["scatto"]])
		verifica(r["vivo"] and r["cavo"] and r["mancati"] == 0, "%s: preso il cavo al primo colpo (%d mancati)" % [tipo, r["mancati"]])
		uguale(r["tocchi"], 1, "%s: un tocco solo" % tipo)
		uguale(r["decolli"], 0, "%s: non rimbalza in volo" % tipo)
		verifica(r["forza"] <= 3.0, "%s: tocco a %.2f m/s" % [tipo, r["forza"]])
		verifica(r["incidenza"] > 0.08, "%s: muso alto (%.2f rad)" % [tipo, r["incidenza"]])
		verifica(r["scatto"] < 0.02, "%s: toccando il muso non scatta (%.3f)" % [tipo, r["scatto"]])


func prova_il_freno_di_chi_gioca_resta_quello() -> void:
	var b: Battaglia = _midway("f6f")
	var io: Aereo = b.giocatore
	var p: Ponte = Portaerei.di(b, &"sud")
	var r: Rullaggio = Rullaggio.su(io, p, io.modello as ModelloVolo, 0.0, p.poppa - 100.0)
	r.v = 40.0
	var c: ComandiVolo = _dito()
	c.freno = true
	for i: int in 60:
		_passo(b, c)
	verifica(40.0 - r.v > 7.0, "col tasto del freno si inchioda come prima (%.1f m/s in un secondo)" % (40.0 - r.v))


# ---- A: l'incidenza ----

func prova_l_incidenza_di_chi_vola_piano_col_carrello() -> void:
	var m: Dictionary = _missione([], {})
	m["giocatore"]["pos"] = [0, 600, 0]
	var b: Battaglia = _apri(m)
	var io: Aereo = b.giocatore
	var c: ComandiVolo = ComandiVolo.new()
	for i: int in 3 * 60:
		_passo(b, c)
	vicino(_muso(io), 0.0, 0.01, "in crociera il muso è dove va l'aereo")
	c.freno = true
	c.carrello = true
	for i: int in 20 * 60:
		_passo(b, c)
	var quanto: float = _muso(io)
	verifica(io.tas < 58.0 and quanto > 0.1 and quanto < 0.17, "piano col carrello il muso si alza (%.2f rad a %.0f m/s)" % [quanto, io.tas])
	vicino(io.vel.y, 0.0, 0.3, "ma vola dritto come prima")
	vicino(asin(clampf((io.assetto_volo * Vector3.FORWARD).y, -1.0, 1.0)), 0.0, 0.01, "e la camera non se ne accorge")
	c.fuoco = true
	for i: int in 30:
		_passo(b, c)
	vicino(_muso(io), 0.0, 0.01, "sparando il muso torna sulla traiettoria")


# ---- B: a mano ----

## in volo verso la pista sud, a `lontano` metri dal punto dove arriverebbe, con la traiettoria che scende di `giu` m/s; il secondo pilota non lo
## porta lui (come con un nemico nei paraggi)
func _in_discesa(giu: float, sul_mare: bool = false) -> Battaglia:
	var b: Battaglia = _midway("f6f")
	var io: Aereo = b.giocatore
	var p: Ponte = Portaerei.di(b, &"sud")
	b.secondo._niente_fino = 1e9
	var vel: float = 60.0
	var sale: float = -asin(giu / vel)
	var lontano: float = 500.0
	var dove: Vector3 = p.punto(0.0, p.poppa - 200.0 + lontano, lontano * giu / vel + Rullaggio.ruote(io.tipo))
	if sul_mare:
		dove = p.punto(1500.0, p.poppa - 200.0 + lontano, lontano * giu / vel + Rullaggio.ruote(io.tipo))
		dove.y = lontano * giu / vel + 1.0
	var avanti: Vector3 = Secondo._asse(p, 1.0) * cos(sale) + Vector3(0.0, sin(sale), 0.0)
	io.metti(dove, avanti, vel)
	io.assetto_volo = Quaternion(0.0, 0.0, 0.0, 0.0)
	(io.modello as VoloArcade).inizia(io)
	io.carrello = 1.0
	return b


## lascia fare la barra (o la tiene in `barra`) fino al suolo: m/s di discesa al tocco o all'urto, e se è intero
func _fino_a_terra(b: Battaglia, barra: float = 0.0) -> Dictionary:
	var io: Aereo = b.giocatore
	var c: ComandiVolo = _dito()
	c.beccheggio = barra
	var giu: float = 0.0
	var tocchi: int = 0
	for i: int in 30 * 60:
		giu = -io.vel.y
		_passo(b, c)
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.TOCCO and e.chi == io.id:
				tocchi += 1
				giu = e.forza
		if io.a_terra or not io.vivo or io.pos.y < 0.5:
			break
	for i: int in 120:
		_passo(b, c)
	return {"giu": giu, "tocchi": tocchi, "vivo": io.vivo, "a_terra": io.a_terra, "salute": io.salute}


func prova_a_mano_su_una_pista() -> void:
	for giu: float in [3.5, 5.0, 7.0]:
		var r: Dictionary = _fino_a_terra(_in_discesa(giu))
		nota("a mano su pista, scendendo a %.1f: tocco %.2f m/s, salute %.2f" % [giu, r["giu"], r["salute"]])
		verifica(r["vivo"] and r["a_terra"] and r["tocchi"] == 1, "%.1f m/s: posato con un tocco solo (%s)" % [giu, r])
		verifica(r["giu"] <= 2.5, "%.1f m/s: il muso si alza da sé, tocco a %.2f m/s" % [giu, r["giu"]])
		vicino(r["salute"], 1.0, 0.001, "%.1f m/s: niente di rotto" % giu)


## come _in_discesa, ma verso il ponte della nave che corre; la barra resta ferma fino al cavo
func _a_mano_al_ponte(b: Battaglia, giu: float) -> Dictionary:
	var io: Aereo = b.giocatore
	var p: Ponte = Portaerei.di(b, &"cv")
	b.secondo._niente_fino = 1e9
	var sale: float = -asin(giu / 60.0)
	var lontano: float = 400.0
	var chiude: float = 60.0 - float(CV["nodi"]) * 0.5144     # la nave corre via; al primo passo è ancora ferma
	var dove: Vector3 = p.punto(p.corsia, p.contatto + 10.0 + lontano, lontano * giu / chiude + Rullaggio.ruote(io.tipo))
	io.metti(dove, Secondo._asse(p, 1.0) * cos(sale) + Vector3(0.0, sin(sale), 0.0), 60.0)
	io.assetto_volo = Quaternion(0.0, 0.0, 0.0, 0.0)
	(io.modello as VoloArcade).inizia(io)
	io.carrello = 1.0
	var c: ComandiVolo = _dito()
	var r: Dictionary = {"forza": INF, "cavo": false}
	for i: int in 20 * 60:
		_passo(b, c)
		for e: Evento in b.eventi:
			if e.chi == io.id and e.tipo == Evento.Tipo.TOCCO and e.nome != &"mancato":
				r["forza"] = e.forza
			r["cavo"] = r["cavo"] or (e.chi == io.id and e.tipo == Evento.Tipo.AGGANCIO)
		if r["cavo"] or not io.vivo:
			break
	r["vivo"] = io.vivo
	return r


## anche sul ponte, con la nave che corre: si tocca morbidi e il cavo prende
func prova_a_mano_sul_ponte() -> void:
	for giu: float in [4.0, 5.0, 7.0]:
		var r: Dictionary = _a_mano_al_ponte(_al_ponte("f6f"), giu)
		nota("a mano sul ponte, scendendo a %.1f: tocco %.2f m/s, cavo %s" % [giu, r["forza"], r["cavo"]])
		verifica(r["vivo"] and r["forza"] <= 2.5, "%.1f m/s: tocco a %.2f m/s" % [giu, r["forza"]])
		verifica(r["cavo"], "%.1f m/s: e il cavo prende" % giu)


## con due portaerei vicine la richiamata guarda quella sotto le ruote, non la prima dell'elenco
func prova_a_mano_con_un_altra_portaerei_accanto() -> void:
	var altra: Dictionary = CV.merged({"id": "altra", "pos": [0, 0, -100]}, true)
	var r: Dictionary = _a_mano_al_ponte(_al_ponte("f6f", [altra]), 5.0)
	verifica(r["vivo"] and r["cavo"] and r["forza"] <= 2.5, "richiamato anche così: tocco a %.2f m/s, cavo %s" % [r["forza"], r["cavo"]])


func prova_a_picco_non_lo_salva_nessuno() -> void:
	var r: Dictionary = _fino_a_terra(_in_discesa(13.0))
	nota("a picco su pista: tocco %.2f m/s, vivo %s" % [r["giu"], r["vivo"]])
	verifica(not r["vivo"], "a 13 m/s ci si schianta anche sulla pista (%s)" % r)


func prova_chi_spinge_apposta_non_lo_corregge_nessuno() -> void:
	var r: Dictionary = _fino_a_terra(_in_discesa(5.0), -1.0)
	verifica(not r["vivo"] or r["giu"] > 6.0, "con la barra tutta avanti va dove lo mandano (%s)" % r)


func prova_sul_mare_nessuna_protezione() -> void:
	var b: Battaglia = _in_discesa(5.0, true)
	var io: Aereo = b.giocatore
	var sentiero: float = asin(io.vel.y / io.vel.length())
	var ultimo: float = sentiero
	var c: ComandiVolo = _dito()
	for i: int in 30 * 60:
		if not io.vivo:
			break
		ultimo = asin(io.vel.y / io.vel.length())
		_passo(b, c)
	verifica(not io.vivo, "sull'acqua ci si schianta come prima")
	vicino(ultimo, sentiero, 0.01, "e nessuno gli ha alzato il muso")


# ---- E: il decollo ----

## parte a dito da fermo: quando si muove, i flap, la spinta dopo lo stacco, il carrello. `turbo` = chi gioca tiene TURBO dopo lo stacco
func _decolla(b: Battaglia, turbo: bool = false) -> Dictionary:
	var io: Aereo = b.giocatore
	var c: ComandiVolo = _dito()
	var r: Dictionary = {"fermo_a_tutta": 0.0, "flap_corsa": 0.0, "flap_salita": 0.0, "spinta": 0.0, "stacco": -1.0, "salito": 0.0, "rientra": false,
		"a_quota": -1.0, "vel_stacco": 0.0, "vel_5s": 0.0}
	var v: PackedFloat64Array = PackedFloat64Array()
	var quota_stacco: float = 0.0
	var fuori_prima: float = 1.0
	for i: int in 90 * 60:
		var q: Rullaggio = io.modello as Rullaggio
		c.beccheggio = 0.7 if q != null and b.secondo.fase == Secondo.Fase.A_TERRA else 0.0
		c.emergenza = turbo and r["stacco"] >= 0.0
		_passo(b, c)
		q = io.modello as Rullaggio
		if q != null and b.secondo.fase == Secondo.Fase.CORSA:
			if q.v < 0.05 and io.giri > 0.99:
				r["fermo_a_tutta"] += 1.0 / 60.0
			r["flap_corsa"] = io.comandi.flap
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.DECOLLO and e.chi == io.id:
				r["stacco"] = b.secondi()
				quota_stacco = io.pos.y
				r["vel_stacco"] = io.tas
		if r["stacco"] >= 0.0:
			var da: float = b.secondi() - r["stacco"]
			if da > 0.0:                       # dal primo passo in volo: nel passo dello stacco si legge ancora la velocità sulle ruote
				v.append(io.tas)
			if da > 0.1 and da < 2.0:
				r["flap_salita"] = io.comandi.flap
			if io.carrello < fuori_prima and not r["rientra"]:
				r["rientra"] = true
				r["a_quota"] = io.pos.y - quota_stacco
			fuori_prima = io.carrello
			if da >= 5.0:
				break
		if not io.vivo:
			break
	for k: int in maxi(0, v.size() - 30):
		r["spinta"] = maxf(r["spinta"], (v[k + 30] - v[k]) * 2.0)
	r["vel_5s"] = v[v.size() - 1] if not v.is_empty() else 0.0
	r["vivo"] = io.vivo
	return r


func _sul_posto(tipo: String, nome: StringName) -> Battaglia:
	if nome == &"cv":
		var m: Dictionary = _missione([], {"navi": [CV], "giocatore": {"tipo": tipo, "parte": "usa", "ruolo": "caccia", "pos": [0, 30, 0], "rotta": 90,
			"velocita": 80, "sul_ponte": {"nave": "cv", "posto": 0}}})
		return _apri(m)
	var b: Battaglia = _midway(tipo)
	var p: Ponte = Portaerei.di(b, &"sud")
	Rullaggio.su(b.giocatore, p, b.giocatore.modello as ModelloVolo, 0.0, p.poppa - 60.0)
	b.giocatore.carrello = 1.0
	return b


func prova_il_decollo_dal_ponte_e_dalla_pista() -> void:
	for dove: StringName in [&"cv", &"sud"]:
		for tipo: String in ["f6f", "sbd"]:
			var r: Dictionary = _decolla(_sul_posto(tipo, dove))
			nota("%s da %s: fermo a tutto motore %.2f s, stacco a %.0f m/s, %.0f m/s dopo 5 s, spinta massima %.1f m/s2, carrello da %.0f m" %
				[tipo, dove, r["fermo_a_tutta"], r["vel_stacco"], r["vel_5s"], r["spinta"], r["a_quota"]])
			verifica(r["vivo"] and r["stacco"] >= 0.0, "%s %s: in volo" % [tipo, dove])
			verifica(r["fermo_a_tutta"] > 1.0 and r["fermo_a_tutta"] < 1.5, "%s %s: motore su di giri coi freni tirati (%.2f s)" % [tipo, dove, r["fermo_a_tutta"]])
			vicino(r["flap_corsa"], 0.5, 0.01, "%s %s: flap a metà in corsa" % [tipo, dove])
			vicino(r["flap_salita"], 0.5, 0.01, "%s %s: e in prima salita" % [tipo, dove])
			verifica(r["spinta"] < 5.3, "%s %s: dopo lo stacco non schizza via (%.1f m/s2)" % [tipo, dove, r["spinta"]])
			verifica(r["rientra"] and r["a_quota"] > 7.0, "%s %s: il carrello rientra dopo che è salito (%.0f m)" % [tipo, dove, r["a_quota"]])


func prova_col_turbo_di_chi_gioca_si_va_di_piu() -> void:
	var r: Dictionary = _decolla(_sul_posto("f6f", &"sud"), true)
	verifica(r["spinta"] > 8.0, "col TURBO tenuto la spinta è quella di sempre (%.1f m/s2)" % r["spinta"])


func prova_la_catapulta_non_aspetta_due_volte() -> void:
	var m: Dictionary = _missione([], {"navi": [CV], "giocatore": {"tipo": "f6f", "parte": "usa", "ruolo": "caccia", "pos": [0, 30, 0], "rotta": 90,
		"velocita": 80, "sul_ponte": {"nave": "cv", "catapulta": true}}})
	var b: Battaglia = _apri(m)
	var c: ComandiVolo = _dito()
	var da: float = -1.0
	var via: float = -1.0
	for i: int in 60 * 60:
		c.beccheggio = 0.7 if b.secondo.fase == Secondo.Fase.A_TERRA else 0.0
		_passo(b, c)
		var q: Rullaggio = b.giocatore.modello as Rullaggio
		if q == null:
			break
		if da < 0.0 and b.secondo.fase == Secondo.Fase.CORSA:
			da = b.secondi()
		if via < 0.0 and q.v > 0.5:
			via = b.secondi()
			break
	vicino(via - da, Rullaggio.CAT_MOTORE, 0.1, "parte dopo il solito tempo della catapulta")


func prova_la_riattaccata_sale_con_calma() -> void:
	var b: Battaglia = _midway("f6f")
	var io: Aereo = b.giocatore
	var c: ComandiVolo = _dito()
	var v: PackedFloat64Array = PackedFloat64Array()
	for i: int in 90 * 60:
		_passo(b, c)
		if b.secondo.fase == Secondo.Fase.FINALE and Portaerei.di(b, &"sud").sentiero(io.pos).z < 300.0 and v.is_empty():
			b.secondo._passa(Secondo.Fase.SALITA, b.secondi())
			v.append(io.tas)
		elif not v.is_empty():
			v.append(io.tas)
			if v.size() > 4 * 60:
				break
	var spinta: float = 0.0
	for k: int in maxi(0, v.size() - 30):
		spinta = maxf(spinta, (v[k + 30] - v[k]) * 2.0)
	verifica(v.size() > 4 * 60 and spinta < 5.3 and v[v.size() - 1] > v[0] + 8.0, "riattacca senza schizzare (%.1f m/s2, da %.0f a %.0f m/s)" %
		[spinta, v[0] if not v.is_empty() else 0.0, v[v.size() - 1] if not v.is_empty() else 0.0])


# ---- F: appontato, ricomincia da poppa ----

## tutte le navi con un ponte di volo, anche quelle che usano il modello di un'altra
func _portaerei() -> Array[String]:
	var r: Array[String] = ["hornet", "enterprise"]
	for id: String in DirAccess.get_directories_at("res://mezzi/navi/"):
		var via: String = "res://mezzi/navi/%s/scheda.json" % id
		if FileAccess.file_exists(via) and ((JSON.parse_string(FileAccess.get_file_as_string(via)) as Dictionary).get("ponte", {}) as Dictionary).has("cavi_z"):
			r.append(id)
	return r


## il giocatore appena a poppa del punto di contatto, con le ruote a un dito dal ponte e in discesa: al passo dopo è sceso, e il cavo lo prende
func _sui_cavi(b: Battaglia) -> void:
	var io: Aereo = b.giocatore
	var p: Ponte = Portaerei.di(b, &"cv")
	var avanti: Vector3 = Ponte.verso(p.rotta) * Vector3.FORWARD
	io.metti(p.punto(p.corsia, p.contatto, Rullaggio.ruote(io.tipo) + 0.01), avanti, 44.0)
	io.assetto_volo = Quaternion(0.0, 0.0, 0.0, 0.0)
	(io.modello as VoloArcade).inizia(io)
	(io.modello as VoloArcade).dy = -0.04
	io.carrello = 1.0


func _appontato(nave: String, nodi: float, altro: Dictionary = {}, gruppi: Array = []) -> Battaglia:
	var m: Dictionary = _missione(gruppi, {"navi": [CV.merged({"tipo": nave, "nodi": nodi}, true)],
		"giocatore": {"tipo": "f6f", "parte": "usa", "ruolo": "caccia", "pos": [-600, 80, 0], "rotta": 90, "velocita": 44}})
	m.merge(altro, true)
	var b: Battaglia = _apri(m)
	_sui_cavi(b)
	return b


## i comandi di chi aspetta: a dito il secondo pilota rallenta e tiene, a mano la barra è ferma e il carrello giù
func _fermo(dito: bool) -> ComandiVolo:
	var c: ComandiVolo = _dito()
	c.automatico = dito
	c.carrello = true
	return c


## va avanti `secondi` (o fino al primo evento «fino») e raccoglie ciò che succede
func _va(b: Battaglia, c: ComandiVolo, secondi: float, fino: Callable = Callable()) -> Array[Evento]:
	var e: Array[Evento] = []
	for i: int in int(secondi * 60.0):
		_passo(b, c)
		e.append_array(b.eventi)
		if fino.is_valid() and fino.call():
			break
	return e


static func _veli(e: Array[Evento]) -> Array[float]:
	var r: Array[float] = []
	for x: Evento in e:
		if x.tipo == Evento.Tipo.SALTO and x.nome == &"ponte":
			r.append(x.forza)
	return r


## in cima: in fila più a poppa, in mezzeria, dritto, fermo, ruote giù, motore acceso
func _in_cima(b: Battaglia, chi: String) -> void:
	var io: Aereo = b.giocatore
	var r: Rullaggio = io.modello as Rullaggio
	verifica(r != null and io.vivo and io.a_terra, chi + ": è sul ponte, intero")
	if r == null:
		return
	var p: Ponte = r.ponte
	vicino(r.z, p.poppa - Portaerei.DALLA_POPPA, 0.05, chi + ": in cima al ponte")
	vicino(r.x, p.corsia, 0.05, chi + ": in mezzeria")
	verifica(absf(r.muso) < 0.001 and r.v < 0.01 and r.cavo == 0 and not r.atterra and not r.sceso, chi + ": dritto, fermo e pronto (muso %.3f, %.2f m/s)" % [r.muso, r.v])
	verifica(io.carrello >= 1.0 and io.giri >= 0.25, chi + ": ruote giù e motore acceso")
	vicino(p.dentro(io.pos).z, r.z, 0.05, chi + ": ed è lì che si vede")


## dà gas come chi gioca e guarda se si stacca e sale, senza che niente lo riporti indietro
func _riparte(b: Battaglia, dito: bool, chi: String) -> void:
	var io: Aereo = b.giocatore
	var c: ComandiVolo = _fermo(dito)
	var e: Array[Evento] = []
	for i: int in 25 * 60:
		var sopra: bool = io.modello is Rullaggio
		c.emergenza = not dito or i < 30                        # a dito basta un colpo: il resto lo fa il secondo pilota
		c.beccheggio = 0.5 if sopra else clampf((0.2 - io.avanti().y) * 8.0, -1.0, 1.0)
		_passo(b, c)
		e.append_array(b.eventi)
		if not io.vivo:
			break
	verifica(io.vivo and _quanti(e, Evento.Tipo.DECOLLO) == 1 and io.pos.y > 30.0, "%s: rifà la corsa e decolla (quota %.0f, vivo %s)" % [chi, io.pos.y, io.vivo])
	uguale(_veli(e).size(), 0, chi + ": e nel decollo niente lo rimette a posto")


func prova_appontato_si_ricomincia_da_poppa_su_ogni_portaerei() -> void:
	var navi: Array[String] = _portaerei()
	verifica(navi.size() >= 14, "tutte le portaerei (%d)" % navi.size())
	for n: int in navi.size():
		for nodi: float in [25.0, 0.0]:
			var dito: bool = (n + int(nodi)) % 2 == 0
			var chi: String = "%s a %.0f nodi %s" % [navi[n], nodi, "a dito" if dito else "a mano"]
			var b: Battaglia = _appontato(navi[n], nodi)
			var nave: Nave = b.per_nave[&"cv"]
			var fermo_a: Array[float] = [INF]
			var e: Array[Evento] = _va(b, _fermo(dito), 20.0, func() -> bool:
				if fermo_a[0] == INF and Rullaggio.velocita_a_terra(b.giocatore) < MotoreMissione.FERMO and b.giocatore.a_terra:
					fermo_a[0] = b.secondi()
				return _veli(b.eventi).has(1.0))
			uguale(_quanti(e, Evento.Tipo.AGGANCIO), 1, chi + ": preso il cavo")
			uguale(_veli(e), [0.0, 1.0] as Array[float], chi + ": prima il nero, poi in cima")
			verifica(b.secondi() - fermo_a[0] < 1.0, "%s: subito (%.2f s da quando è fermo)" % [chi, b.secondi() - fermo_a[0]])
			_in_cima(b, chi)
			var prima: Vector3 = nave.assetto.inverse() * (b.giocatore.pos - nave.pos)
			var da: Vector3 = nave.pos
			e = _va(b, _fermo(dito), 2.0)
			uguale(_veli(e).size(), 0, chi + ": una volta sola")
			verifica((nave.assetto.inverse() * (b.giocatore.pos - nave.pos) - prima).length() < 0.05 and (nodi == 0.0 or nave.pos.distance_to(da) > 10.0),
				chi + ": lassù aspetta, portato dalla nave")
			_riparte(b, dito, chi)


## la nave che vira mentre si apponta: in cima al suo ponte, non in quello di un attimo prima
func prova_appontato_con_la_nave_che_vira() -> void:
	var b: Battaglia = _appontato("enterprise", 25.0)
	var nave: Nave = b.per_nave[&"cv"]
	nave.rotta_ordinata = Navigazione._giro(nave.rotta + 2.0)
	_va(b, _fermo(true), 20.0, func() -> bool: return _veli(b.eventi).has(1.0))
	_in_cima(b, "virando")
	_va(b, _fermo(true), 3.0)
	_in_cima(b, "virando, tre secondi dopo")
	verifica(absf(nave.rotta - PI / 2.0) > 0.05, "la nave vira davvero (%.2f)" % nave.rotta)


## il secondo pilota, se chi gioca non fa niente, riparte lui dopo la solita sosta, contata da quando è in cima
func prova_appontato_a_dito_senza_toccare_niente() -> void:
	var b: Battaglia = _appontato("casablanca", 25.0)
	_va(b, _fermo(true), 20.0, func() -> bool: return _veli(b.eventi).has(1.0))
	var da: float = b.secondi()
	var e: Array[Evento] = _va(b, _fermo(true), 30.0, func() -> bool: return b.secondo.fase == Secondo.Fase.CORSA)
	vicino(b.secondi() - da, Secondo.SOSTA, 0.2, "parte dopo la sosta")
	e = _va(b, _fermo(true), 20.0)
	verifica(b.giocatore.vivo and _quanti(e, Evento.Tipo.DECOLLO) == 1 and _veli(e).is_empty(), "e decolla dal ponte corto (quota %.0f)" % b.giocatore.pos.y)


## nessun cavo (ponte chiuso), a mano e senza motore: prima di rotolare in mare si è di nuovo in cima. Frenando, lo stesso
func prova_appontato_senza_cavo_non_si_finisce_in_mare() -> void:
	var chiuso: Array = [{"id": "c", "se": {"tipo": "tempo", "secondi": 0}, "allora": [{"tipo": "ponte", "nave": "cv", "stato": "chiuso"}]}]
	for freno: bool in [false, true]:
		for nave: String in ["casablanca", "enterprise"]:
			var chi: String = "%s senza cavo%s" % [nave, ", frenando" if freno else ""]
			var b: Battaglia = _appontato(nave, 25.0, {"inneschi": chiuso})
			b.ponti[0].nave.ponte_chiuso = true
			var c: ComandiVolo = _fermo(false)
			c.freno = freno
			var e: Array[Evento] = _va(b, c, 30.0, func() -> bool: return _veli(b.eventi).has(1.0) or not b.giocatore.vivo)
			uguale([_quanti(e, Evento.Tipo.AGGANCIO), _veli(e)], [0, [0.0, 1.0] as Array[float]], chi + ": rimesso su")
			_in_cima(b, chi)


## partenza, attesa, accelerazione, catapulta, corsa interrotta: chi non è sceso dal cielo non si sposta
func prova_chi_parte_non_viene_riportato_indietro() -> void:
	for posto: int in [0, 6]:
		for dito: bool in [true, false]:
			var chi: String = "dal posto %d %s" % [posto, "a dito" if dito else "a mano"]
			var m: Dictionary = _missione([], {"navi": [CV], "giocatore": {"tipo": "f6f", "parte": "usa", "ruolo": "caccia", "pos": [0, 30, 0], "rotta": 90,
				"velocita": 80, "sul_ponte": {"nave": "cv", "posto": posto}}})
			var b: Battaglia = _apri(m)
			var c: ComandiVolo = _fermo(dito)
			var e: Array[Evento] = _va(b, c, 8.0)
			verifica(b.giocatore.a_terra and Rullaggio.velocita_a_terra(b.giocatore) < 0.01, chi + ": fermo in attesa")
			if not dito:                                           # un po' di motore, poi ci ripensa e frena
				c.emergenza = true
				e.append_array(_va(b, c, 1.5))
				c.emergenza = false
				c.freno = true
				e.append_array(_va(b, c, 6.0))
				verifica(b.giocatore.a_terra and Rullaggio.velocita_a_terra(b.giocatore) < 0.01, chi + ": corsa interrotta, fermo più avanti")
			uguale(_veli(e).size(), 0, chi + ": fermo, non si sposta")
			_riparte(b, dito, chi)
	var cat: Dictionary = _missione([], {"navi": [CV], "giocatore": {"tipo": "f6f", "parte": "usa", "ruolo": "caccia", "pos": [0, 30, 0], "rotta": 90,
		"velocita": 80, "sul_ponte": {"nave": "cv", "catapulta": true}}})
	var k: Battaglia = _apri(cat)
	uguale(_veli(_va(k, _fermo(true), 40.0)).size(), 0, "dalla catapulta niente")
	verifica(not k.giocatore.a_terra, "ed è partito")


func prova_sulla_pista_si_resta_dove_ci_si_ferma() -> void:
	var b: Battaglia = _midway("f6f")
	var r: Dictionary = _atterra(b, &"sud")
	verifica(r["vivo"] and r["fermo"], "fermo in pista")
	var dove: Vector3 = b.giocatore.pos
	var e: Array[Evento] = _va(b, _dito(), 3.0)
	verifica(_veli(e).is_empty() and b.giocatore.pos.distance_to(dove) < 1.0, "e lì resta")


## un aereo del computer sceso su un ponte e fermo non lo sposta nessuno
func prova_gli_aerei_del_computer_restano_dove_sono() -> void:
	var fermi: Dictionary = {"id": "altri", "tipo": "f6f", "parte": "usa", "ruolo": "caccia", "quanti": 1, "formazione": "colonna", "esperienza": "normale",
		"sul_ponte": {"nave": "cv", "posto": 0, "fermi": true}, "compito": {"tipo": "rotta", "punti": [[0, 300, 0]], "poi": "gira"}}
	var b: Battaglia = _apri(_missione([fermi], {"navi": [CV]}))
	var a: Aereo = b.primo_di(&"altri")
	(a.modello as Rullaggio).sceso = true
	var z: float = (a.modello as Rullaggio).z
	uguale(_veli(_va(b, _dito(), 5.0)).size(), 0, "niente per l'aereo del computer")
	vicino((a.modello as Rullaggio).z, z, 0.01, "è dov'era")


## in cima c'è già qualcuno: chi gioca va nel posto libero subito davanti, non addosso a lui
func prova_in_cima_occupata_ci_si_mette_davanti() -> void:
	var fermo: Dictionary = {"id": "altri", "tipo": "f6f", "parte": "usa", "ruolo": "caccia", "quanti": 1, "formazione": "colonna", "esperienza": "normale",
		"sul_ponte": {"nave": "cv", "posto": Portaerei.POSTI - 1, "fermi": true}, "compito": {"tipo": "rotta", "punti": [[0, 300, 0]], "poi": "gira"}}
	var b: Battaglia = _appontato("hornet", 25.0, {}, [fermo])
	_va(b, _fermo(false), 20.0, func() -> bool: return _veli(b.eventi).has(1.0))
	var r: Rullaggio = b.giocatore.modello as Rullaggio
	vicino(r.z, Portaerei.posto(r.ponte, Portaerei.POSTI - 2), 0.05, "un posto più avanti")
	verifica(b.giocatore.vivo and b.primo_di(&"altri").vivo, "interi tutti e due")


## ciò che dipende dall'essere fermi a bordo si registra prima, e lassù continua: l'obiettivo «fermo sul ponte» e il rifornimento
func prova_fermo_a_bordo_si_registra_prima_di_ripartire() -> void:
	var giu: Dictionary = {"tipo": "tutte", "di": [{"tipo": "evento", "evento": "AGGANCIO", "chi": "giocatore", "da": "cv", "almeno": 1},
		{"tipo": "a_terra", "chi": "giocatore", "dove": "cv"}]}
	var b: Battaglia = _appontato("enterprise", 25.0, {"regole": {"benzina": true},
		"obiettivi": [{"id": "giu", "genere": "dinamico", "testo": "giu", "riesce": giu, "fallisce": {"tipo": "vivi", "gruppo": "giocatore", "al_massimo": 0}}],
		"inneschi": [{"id": "ancora", "se": {"tipo": "tutte", "di": [{"tipo": "dopo", "innesco": "fermo", "secondi": 4}, {"tipo": "a_terra", "chi": "giocatore", "dove": "cv"}]},
			"allora": []}, {"id": "fermo", "se": giu, "allora": []}]})
	verifica(b.benzina.attiva, "la benzina conta")
	b.benzina.livello = 0.1
	var c: ComandiVolo = _fermo(true)
	var e: Array[Evento] = _va(b, c, 20.0, func() -> bool: return _veli(b.eventi).has(1.0))
	uguale(b.storia.stati.get("giu", &""), &"riuscito", "l'obiettivo di stare fermo a bordo è riuscito prima di spostarsi")
	verifica(b.benzina.in_servizio(), "e il rifornimento è cominciato")
	e.append_array(_va(b, c, Benzina.SOSTA_S[b.difficolta]))
	uguale([_quanti(e, Evento.Tipo.RADIO, &"comune.radio.rifornimento"), _quanti(e, Evento.Tipo.RADIO, &"comune.radio.rifornito")], [1, 1], "un rifornimento solo, finito lassù")
	vicino(b.benzina.livello, 1.0, 0.001, "col pieno")
	verifica(b.storia.scattati.has("ancora"), "e per la missione è ancora fermo a bordo")


## la missione che finisce con l'appontaggio non sposta niente: resta dov'è, sotto il resoconto
func prova_finita_la_missione_resta_dov_e() -> void:
	var giu: Dictionary = {"tipo": "a_terra", "chi": "giocatore", "dove": "cv"}
	var b: Battaglia = _appontato("hornet", 25.0, {"esito": {"vittoria": {"se": giu, "attesa_s": 3}, "sconfitta": {"se": {"tipo": "vivi", "gruppo": "giocatore", "al_massimo": 0}, "attesa_s": 3}}})
	var e: Array[Evento] = _va(b, _fermo(true), 25.0)
	uguale([_quanti(e, Evento.Tipo.FINE, &"vittoria"), _veli(e).size()], [1, 0], "vinta, e nessuno spostamento")
