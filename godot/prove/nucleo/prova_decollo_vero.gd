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
