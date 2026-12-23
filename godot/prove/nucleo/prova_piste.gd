extends "res://prove/nucleo/base_battaglia.gd"
## Le piste vere, per chi gioca a dito: si scende, ci si ferma e si riparte senza finire fuori dai capi o contro una collina. Carrello, flap,
## freno, corsa e discesa li fa il secondo pilota; ogni prova qui sotto è un difetto visto il 23/12.


func _dito() -> ComandiVolo:
	var c: ComandiVolo = ComandiVolo.new()
	c.automatico = true
	return c


func _scheda_pista(mappa: String, nome: String) -> Dictionary:
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/mappe/%s.json" % mappa))
	for p: Dictionary in dati["piste"]:
		if p["nome"] == nome:
			return p
	return {}


## il giocatore in volo su una mappa; con `scendi` la missione lo vuole fermo su quella pista
func _sopra(mappa: String, nome: String, tipo: String, scendi: bool, pos: Vector3, rotta: float) -> Battaglia:
	var pista: Dictionary = _scheda_pista(mappa, nome)
	var cx: float = pista["centro"][0]
	var cz: float = pista["centro"][1]
	var m: Dictionary = _missione([], {"area": {"centro": [cx, cz], "raggio_m": 20000, "tetto_m": 6500}})
	if scendi:
		m["obiettivi"] = [{"id": "casa", "genere": "principale", "testo": "", "riesce": {"tipo": "tutte", "di": [{"tipo": "a_terra", "chi": "giocatore", "dove": nome}]},
			"fallisce": {"tipo": "vivi", "gruppo": "giocatore", "al_massimo": 0}}]
		m["punti"] = {nome: [cx, pista["quota"], cz]}
	m["ambiente"] = {"mappa": mappa, "ora": 9.0, "livello": 0.2, "foschia": 0.1, "vento": [0, 0, 0]}
	m["giocatore"].merge({"tipo": tipo, "pos": [pos.x, pos.y, pos.z], "rotta": rotta, "velocita": 100}, true)
	return _apri(m)


## da 2600 m fuori dal capo `v` (1 = poppa, -1 = prua): si scende, ci si ferma e si riparte, senza toccare niente
func _andata_e_ritorno(mappa: String, nome: String, tipo: String, v: float) -> void:
	var p: Ponte = Ponte.di_pista(_scheda_pista(mappa, nome))
	var asse: Vector3 = Secondo._asse(p, v)
	var via: Vector3 = p.punto(0.0, 0.0) - asse * (p.poppa + 2600.0)
	var rotta: float = rad_to_deg(Numeri.arcotan2(asse.x, -asse.z))
	var b: Battaglia = _sopra(mappa, nome, tipo, true, Vector3(via.x, p.quota + 250.0, via.z), rotta)
	var io: Aereo = b.giocatore
	var sotto: float = b.mondo.quota_suolo(via.x, via.z)
	if sotto > p.quota + 150.0:                              # di là c'è un monte: si comincia più su
		io.pos.y = sotto + 250.0
		(io.modello as VoloArcade).inizia(io)
	var c: ComandiVolo = _dito()
	var fase: Secondo.Fase = Secondo.Fase.VOLO
	var riattaccate: int = 0
	var giu: bool = false
	var in_volo_da: float = -1.0
	var ripartito: bool = false
	for i: int in 320 * 60:
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		if fase == Secondo.Fase.FINALE and b.secondo.fase == Secondo.Fase.SALITA:
			riattaccate += 1
		fase = b.secondo.fase
		if not io.vivo:
			break
		if io.a_terra:
			giu = true
		elif giu and io.modello is VoloArcade:
			if in_volo_da < 0.0:
				in_volo_da = b.secondi()
			elif b.secondi() - in_volo_da > 30.0:
				ripartito = true
				break
	var chi: String = "%s su %s dal capo %s" % [tipo, nome, "di poppa" if v > 0.0 else "di prua"]
	verifica(io.vivo, "%s: intero (%s)" % [chi, p.dentro(io.pos).round()])
	verifica(giu, "%s: ha posato le ruote" % chi)
	verifica(ripartito, "%s: ed è ripartito" % chi)
	verifica(riattaccate <= 1, "%s: al più un giro in più, senza avanti e indietro (%d)" % [chi, riattaccate])


# ---- ogni aereo ----

## tutti quelli che si possono pilotare scendono a dito su una pista, si fermano e ripartono
func prova_ogni_aereo_scende_e_riparte_da_una_pista() -> void:
	for tipo: String in DirAccess.get_directories_at("res://mezzi/aerei/"):
		_andata_e_ritorno("midway", "sud", tipo, 1.0)


## e quelli col gancio lo stesso sulla portaerei: ruote fuori, cavo, di nuovo in volo
func prova_ogni_aereo_col_gancio_torna_a_bordo_e_riparte() -> void:
	var nave: Dictionary = {"id": "cv", "tipo": "hornet", "classe": "portaerei", "parte": "usa", "pos": [0, 0, 0], "rotta": 90, "nodi": 25,
		"compito": {"tipo": "naviga", "schiva_m": 0}}
	for tipo: String in DirAccess.get_directories_at("res://mezzi/aerei/"):
		if StringName(tipo) in Rullaggio.SENZA_GANCIO:
			continue
		var m: Dictionary = _missione([], {"navi": [nave], "obiettivi": [{"id": "casa", "genere": "principale", "testo": "",
			"riesce": {"tipo": "tutte", "di": [{"tipo": "a_terra", "chi": "giocatore", "dove": "cv"}]},
			"fallisce": {"tipo": "vivi", "gruppo": "giocatore", "al_massimo": 0}}]})
		m["giocatore"].merge({"tipo": tipo, "pos": [-2200, 160, 0], "rotta": 90, "velocita": 90}, true)
		var b: Battaglia = _apri(m)
		var io: Aereo = b.giocatore
		var c: ComandiVolo = _dito()
		var cavo: bool = false
		var ripartito: bool = false
		var ruote: float = 0.0
		for i: int in 200 * 60:
			b.eventi.clear()
			b.passo(c)
			b.passo_n += 1
			for e: Evento in b.eventi:
				if e.tipo == Evento.Tipo.AGGANCIO:
					cavo = true
					ruote = io.carrello
				ripartito = ripartito or (cavo and e.tipo == Evento.Tipo.DECOLLO)
			if not io.vivo or ripartito:
				break
		for i: int in (20 * 60 if ripartito else 0):
			b.eventi.clear()
			b.passo(c)
			b.passo_n += 1
		verifica(cavo and ruote >= 1.0, "%s: preso il cavo con le ruote fuori (%.1f)" % [tipo, ruote])
		var rientrate: bool = io.carrello < 1.0 or io.secondi_carrello <= 0.0       # a5m e d3a hanno le ruote fisse
		verifica(ripartito and io.vivo and io.pos.y > 30.0 and rientrate, "%s: ripartito, in volo a %.0f m con le ruote che rientrano (%.1f)" % [tipo, io.pos.y, io.carrello])


# ---- la corsa ----

## la stima con cui si sceglie dove partire non deve mai essere più corta della corsa vera
func prova_la_corsa_stimata_basta() -> void:
	var mondo: MondoSim = MondoSim.new()
	var p: Ponte = Ponte.di_pista({"nome": "x", "centro": [0, 0], "direzione": [0, -1], "lunghezza": 6000, "larghezza": 60, "quota": 3})
	for tipo: String in DirAccess.get_directories_at("res://mezzi/aerei/"):
		var a: Aereo = Aereo.new()
		a.tipo = StringName(tipo)
		a.modello = VoloArcade.new()
		var r: Rullaggio = Rullaggio.su(a, p, a.modello as ModelloVolo, 0.0, 2500.0)
		a.comandi.emergenza = true
		a.comandi.beccheggio = 0.5
		var corsa: float = INF
		for i: int in 90 * 60:
			r.passo(a, 1.0 / 60.0, mondo)
			if r.successo == &"vola":
				corsa = 2500.0 - a.pos.z
				break
		var stima: float = Rullaggio.corsa_di_stacco(StringName(tipo))
		verifica(corsa <= stima and stima < corsa * 1.3 + 100.0, "%s: corsa %.0f m, stima %.0f" % [tipo, corsa, stima])


## fermo in mezzo alla mezzeria con poca pista davanti: si torna in cima, ci si volta una volta sola e si parte
func prova_con_poca_pista_davanti_si_torna_in_cima() -> void:
	for caso: Array in [["saipan", "aslito_2", "tbd"], ["saipan", "aslito", "b29"]]:
		var p0: Ponte = Ponte.di_pista(_scheda_pista(caso[0], caso[1]))
		var b: Battaglia = _sopra(caso[0], caso[1], caso[2], false, p0.punto(0.0, 0.0) + Vector3(0.0, 500.0, 0.0), 0.0)
		var io: Aereo = b.giocatore
		var p: Ponte = Portaerei.di(b, StringName(caso[1]))
		Rullaggio.su(io, p, io.modello as ModelloVolo, 0.0, p.prua + 150.0)          # muso verso prua: davanti 150 m
		_parte(b, "%s su %s" % [caso[2], caso[1]])


## chi si è voltato e rivoltato ha il muso a un giro intero: guarda sempre verso prua e non deve voltarsi ancora
func prova_il_muso_che_ha_fatto_un_giro_non_inganna() -> void:
	var p0: Ponte = Ponte.di_pista(_scheda_pista("midway", "sud"))
	var b: Battaglia = _sopra("midway", "sud", "tbd", false, p0.punto(0.0, 0.0) + Vector3(0.0, 500.0, 0.0), 0.0)
	var io: Aereo = b.giocatore
	var p: Ponte = Portaerei.di(b, &"sud")
	var r: Rullaggio = Rullaggio.su(io, p, io.modello as ModelloVolo, 0.0, p.poppa - 100.0, Numeri.PIG * 2.0)
	var storto: float = 0.0
	var c: ComandiVolo = _dito()
	for i: int in 60 * 60:
		b.eventi.clear()
		c.beccheggio = 0.7 if b.secondo.fase != Secondo.Fase.CORSA else 0.0
		b.passo(c)
		b.passo_n += 1
		if io.modello == r and not r.in_aria:                # in aria il muso è la rotta, non più rispetto alla pista
			storto = maxf(storto, absf(Navigazione._giro(r.muso)))
	verifica(storto < 0.2, "parte dritto (%.2f rad)" % storto)
	verifica(io.vivo and not io.a_terra, "ed è in volo")


## chiede di partire con la barra indietro e la lascia fare tutto il resto
func _parte(b: Battaglia, chi: String) -> void:
	var io: Aereo = b.giocatore
	var c: ComandiVolo = _dito()
	for i: int in 180 * 60:
		b.eventi.clear()
		c.beccheggio = 0.7 if b.secondo.fase != Secondo.Fase.CORSA and io.a_terra else 0.0
		b.passo(c)
		b.passo_n += 1
		if not io.vivo or (not io.a_terra and io.modello is VoloArcade and b.secondo.fase == Secondo.Fase.VOLO):
			break
	verifica(io.vivo and not io.a_terra, "%s: in volo intero (a terra %s, vivo %s, %.0f s)" % [chi, io.a_terra, io.vivo, b.secondi()])


# ---- le colline e le pendenze ----

## a Wau si scende in salita e si riparte in discesa, da qualunque parte si arrivi
func prova_a_wau_si_sale_e_si_scende_dal_capo_giusto() -> void:
	for v: float in [1.0, -1.0]:
		_andata_e_ritorno("wau", "wau", "tbd", v)


## a But il sentiero da poppa passa nella collina: si gira, si scende di là, e non si decolla contro il monte
func prova_con_la_collina_da_una_parte_si_usa_l_altra() -> void:
	for v: float in [1.0, -1.0]:
		_andata_e_ritorno("wewak", "but", "tbd", v)


## a Berry da prua si arriva alti la prima volta: un giro solo, poi giù
func prova_chi_arriva_alto_riattacca_una_volta() -> void:
	_andata_e_ritorno("moresby", "berry", "tbd", -1.0)


## a Kila le colline stanno da tutte e due le parti: il secondo pilota non ce lo porta, e l'aereo resta a chi gioca
func prova_fra_due_colline_l_aereo_resta_a_chi_gioca() -> void:
	var p: Ponte = Ponte.di_pista(_scheda_pista("moresby", "kila"))
	for v: float in [1.0, -1.0]:
		var asse: Vector3 = Secondo._asse(p, v)
		var via: Vector3 = p.punto(0.0, 0.0) - asse * (p.poppa + 2600.0)
		var b: Battaglia = _sopra("moresby", "kila", "tbd", true, Vector3(via.x, p.quota + 600.0, via.z), rad_to_deg(Numeri.arcotan2(asse.x, -asse.z)))
		var c: ComandiVolo = _dito()
		for i: int in 5 * 60:
			b.eventi.clear()
			b.passo(c)
			b.passo_n += 1
		uguale(b.secondo.fase, Secondo.Fase.VOLO, "dal capo %.0f non prende i comandi" % v)


# ---- il carrello automatico ----

## basso e in fila con la propria nave ma dietro a un nemico: si combatte, le ruote restano dentro
func prova_dietro_a_un_nemico_il_carrello_resta_chiuso() -> void:
	var nave: Dictionary = {"id": "cv", "tipo": "hornet", "classe": "portaerei", "parte": "usa", "pos": [0, 0, 0], "rotta": 90, "nodi": 25,
		"compito": {"tipo": "naviga", "schiva_m": 0}}
	var zero: Dictionary = _gruppo("zero", "a6m", "giappone", 1, [0, 2000, 6000], 90, {"tipo": "rotta", "punti": [[30000, 2000, 6000]]})
	var m: Dictionary = _missione([zero], {"navi": [nave]})
	m["giocatore"]["tipo"] = "f6f"
	m["giocatore"]["rotta"] = 90
	var b: Battaglia = _apri(m)
	var io: Aereo = b.giocatore
	var lui: Aereo = b.primo_di(&"zero")
	var p: Ponte = Portaerei.di(b, &"cv")
	var asse: Vector3 = Secondo._asse(p, 1.0)
	io.pos = p.punto(0.0, p.poppa) - asse * 800.0 + Vector3(0.0, 50.0, 0.0)
	io.vel = asse * 70.0 + Vector3(0.0, -3.0, 0.0)
	var c: ComandiVolo = _dito()
	lui.pos = io.pos + io.avanti() * 500.0
	uguale(b.secondo._a_mano(b, io, c), INF, "in caccia non atterra")
	b.secondo._posando = true
	verifica(b.secondo._a_mano(b, io, c) < INF, "chi stava già posandosi non cambia idea")
	b.secondo._posando = false
	lui.pos = io.pos - io.avanti() * 500.0
	verifica(b.secondo._a_mano(b, io, c) < INF, "col nemico alle spalle atterra, e le ruote escono")
