extends "res://prove/nucleo/base_battaglia.gd"
## Chi gioca col dito, dopo la prima partita di Davide (22/12): i colpi arrivano a chi si tiene nel cerchio, il nemico si lascia inseguire,
## in fase di prova niente lo ferma, e carrello, flap, decollo, discesa e ripartenza li fa il secondo pilota.
## Le soglie stanno ben sotto le misure (scritte accanto): una prova rossa qui vuol dire che un difetto è tornato, non che un numero è mosso.

const CV: Dictionary = {"id": "cv", "tipo": "hornet", "classe": "portaerei", "parte": "usa", "pos": [0, 0, 0], "rotta": 90, "nodi": 25,
	"compito": {"tipo": "naviga", "schiva_m": 0}}


## la mano di chi gioca a dito: barra lasciata, tutto automatico
func _dito(rollio: float = 0.0, beccheggio: float = 0.0) -> ComandiVolo:
	var c: ComandiVolo = ComandiVolo.new()
	c.automatico = true
	c.fuoco_automatico = true
	c.rollio = rollio
	c.beccheggio = beccheggio
	return c


func _passa(b: Battaglia, secondi: float, c: ComandiVolo) -> Array[Evento]:
	var tutti: Array[Evento] = []
	for i: int in int(secondi * 60.0):
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		tutti.append_array(b.eventi)
	return tutti


# ---- i colpi ----

## {spari, segno, giu, lungo: s di fila dietro a un nemico, superati}: il pollice in volo libero contro quattro Zero
func _duello(seme: int, secondi: float, da_solo: bool, presa: bool = true) -> Dictionary:
	var b: Battaglia = _apri({"quanti": 4, "difficolta": "medio"}, seme)
	b.presa.acceso = presa
	var chi: Pollice = Pollice.new()
	chi._caso = Caso.new(900 + seme)
	var r: Dictionary = {"spari": 0, "segno": 0, "giu": 0, "lungo": 0.0, "superati": 0}
	var ora: float = 0.0
	var dietro: Dictionary[int, bool] = {}
	while b.secondi() < secondi and not b.finita and b.giocatore.vivo:
		b.eventi.clear()
		var c: ComandiVolo = chi.decidi(b)
		if da_solo:
			c.fuoco = false
			c.fuoco_automatico = true
		b.passo(c)
		b.passo_n += 1
		var io: Aereo = b.giocatore
		for e: Evento in b.eventi:
			r["spari"] += int(e.tipo == Evento.Tipo.SPARO and e.chi == io.id)
			r["segno"] += int(e.tipo == Evento.Tipo.COLPO_AEREO and e.da == io.id)
			r["giu"] += int(e.tipo == Evento.Tipo.ABBATTUTO and e.da == io.id)
		var in_coda: bool = false
		for a: Aereo in b.aerei:
			if a == io or not a.vivo or a.squadra == io.squadra:
				continue
			var d: Vector3 = a.pos - io.pos
			var lungo: float = d.length()
			var davanti: float = d.dot(io.avanti()) / maxf(lungo, 1.0)
			var insieme: bool = a.vel.dot(io.vel) > 0.0
			in_coda = in_coda or (lungo < 600.0 and davanti > 0.9 and insieme)
			if lungo < 250.0 and davanti > 0.5 and insieme:
				dietro[a.id] = true
			elif davanti < -0.3 or lungo > 500.0:
				r["superati"] += int(dietro.get(a.id, false) and davanti < -0.3 and lungo < 500.0 and insieme)
				dietro[a.id] = false
		ora = ora + Partita.DT if in_coda else 0.0
		r["lungo"] = maxf(r["lungo"], ora)
	return r


func prova_i_colpi_arrivano() -> void:
	var tot: Dictionary = {}
	for seme: int in 3:
		var r: Dictionary = _duello(seme + 1, 70.0, false)
		for k: String in r:
			tot[k] = tot.get(k, 0) + r[k]
	var quanti: float = 100.0 * tot["segno"] / maxf(tot["spari"], 1.0)
	nota("col pollice: %d spari, %.0f%% a segno, %d abbattuti in 3 partite" % [tot["spari"], quanti, tot["giu"]])   # senza presa: 2%
	verifica(tot["spari"] > 60 and quanti >= 20.0, "almeno un colpo su cinque arriva (%.0f%%)" % quanti)
	verifica(tot["giu"] >= 3, "e i nemici cadono (%d)" % tot["giu"])


func prova_senza_la_presa_si_torna_al_difetto() -> void:
	var senza: Dictionary = _duello(1, 60.0, false, false)
	verifica(100.0 * senza["segno"] / maxf(senza["spari"], 1.0) < 12.0, "questa mano da sola non ci arriva: la prova misura la presa (%d su %d)" % [senza["segno"], senza["spari"]])


func prova_si_insegue() -> void:
	var lungo: float = 0.0
	var superati: int = 0
	var giu: int = 0
	for seme: int in 3:
		var r: Dictionary = _duello(seme + 1, 75.0, true)
		lungo += r["lungo"] / 3.0
		superati += r["superati"]
		giu += r["giu"]
	nota("sparo automatico: inseguimento più lungo %.1f s in media, superati %d, abbattuti %d" % [lungo, superati, giu])   # 11,1 s; 1; 12
	verifica(lungo > 5.0, "si resta in coda (%.1f s)" % lungo)
	verifica(superati <= 3, "e non lo si passa (%d volte)" % superati)
	verifica(giu >= 5, "e l'automatico spara da sé (%d)" % giu)


func prova_col_turbo_non_lo_si_passa() -> void:
	var b: Battaglia = _apri(_missione([_gruppo("lepre", "b5n", "giappone", 1, [0, 3000, -200], 0, {"tipo": "rotta", "punti": [[0, 3000, -30000]]}, {"velocita": 80, "ruolo": "bombardiere"})]))
	var a: Aereo = b.primo_di(&"lepre")
	var c: ComandiVolo = ComandiVolo.new()
	c.emergenza = true
	var piu: float = 0.0
	for i: int in 8 * 60:
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		a.metti(Vector3(0, 3000, -200 - 80.0 * b.passo_n / 60.0), Vector3(0, 0, -1), 80.0)
		if b.giocatore.pos.distance_to(a.pos) < 150.0:
			piu = maxf(piu, b.giocatore.vel.length() - 80.0)
	verifica(piu < 26.0, "vicino a chi si insegue TURBO dà al massimo una spinta (%.0f m/s in più di lui)" % piu)


func prova_la_presa_sceglie_bene() -> void:
	for x: Array in [["giappone", true], ["usa", false]]:
		var b: Battaglia = _apri(_missione([_gruppo("davanti", "a6m" if x[0] == "giappone" else "sbd", x[0], 1, [6, 3000, -300], 0, {"tipo": "rotta", "punti": [[0, 3000, -30000]]})]))
		var e: Array[Evento] = _passa(b, 1.0, _dito())
		uguale(b.presa.chi >= 0, x[1], "%s nel cerchio" % x[0])
		uguale(_quanti(e, Evento.Tipo.SPARO) > 0, x[1], "%s: spara da solo?" % x[0])
	var m: Dictionary = _missione([_gruppo("davanti", "a6m", "giappone", 1, [6, 3000, -300], 0, {"tipo": "rotta", "punti": [[0, 3000, -30000]]})])
	m["volo"] = {"profilo": "realistica"}
	var vero: Battaglia = _apri(m)
	_passa(vero, 0.5, ComandiVolo.new())
	uguale(vero.presa.chi, -1, "nel Realistico si mira da soli")


# ---- la fase di prova ----

func prova_senza_danni_ma_si_sente() -> void:
	var gruppi: Array = [_gruppo("zero", "a6m", "giappone", 4, [0, 3050, 350], 0, {"tipo": "attacca", "gruppi": ["giocatore"]}, {"esperienza": "asso", "velocita": 90})]
	var m: Dictionary = _missione(gruppi, {"regole": {"attaccanti_sul_giocatore_max": 4}})
	m["senza_danni"] = true
	var b: Battaglia = _apri(m)
	var e: Array[Evento] = _passa(b, 60.0, ComandiVolo.new())
	var presi: int = e.filter(func(x: Evento) -> bool: return x.tipo == Evento.Tipo.COLPO_AEREO and x.chi == b.giocatore.id).size()
	nota("%d colpi presi in un minuto" % presi)
	verifica(presi > 5, "lo colpiscono e si sente (%d)" % presi)
	verifica(b.giocatore.vivo and b.giocatore.salute >= 1.0 and b.giocatore.menomazioni.spinta >= 1.0, "ma l'aereo è intero")
	# senza l'interruttore, gli stessi colpi rompono
	m.erase("senza_danni")
	var vero: Battaglia = _apri(m)
	_passa(vero, 60.0, ComandiVolo.new())
	verifica(vero.giocatore.salute < 1.0, "e spento l'interruttore si torna a rompersi")


func prova_senza_danni_non_finisce_in_mare() -> void:
	for volo: String in ["arcade", "realistica"]:
		var m: Dictionary = _missione([], {"senza_danni": true, "volo": {"profilo": volo}})
		m["giocatore"]["pos"] = [0, 500, 0]
		var b: Battaglia = _apri(m)
		var giu: ComandiVolo = ComandiVolo.new()
		giu.beccheggio = -1.0
		_passa(b, 20.0, giu)
		verifica(b.giocatore.vivo and b.giocatore.pos.y > 0.0, "%s: barra tutta avanti per venti secondi, e si vola ancora (%.0f m)" % [volo, b.giocatore.pos.y])


## un posto solo per spegnerla, e chi la legge la legge davvero
func prova_l_interruttore() -> void:
	var m: Dictionary = {}
	FaseProva.metti(m)
	uguale(m.get("senza_danni", false), FaseProva.SENZA_DANNI, "la missione sa se è la fase di prova")
	for f: String in ["res://avvio/principale.gd", "res://interfaccia/attesa/preparazione.gd"]:
		verifica(FileAccess.get_file_as_string(f).contains("FaseProva.metti("), "%s lo mette nella missione" % f)


# ---- il secondo pilota ----

func _sul_ponte() -> Dictionary:
	return _missione([], {"navi": [CV], "giocatore": {"tipo": "sbd", "parte": "usa", "ruolo": "picchiatore", "sul_ponte": {"nave": "cv", "posto": 0}}})


func prova_decolla_da_solo() -> void:
	var b: Battaglia = _apri(_sul_ponte())
	var e: Array[Evento] = _passa(b, 45.0, _dito())
	uguale(_quanti(e, Evento.Tipo.DECOLLO), 1, "parte senza toccare niente")
	verifica(b.giocatore.vivo and b.giocatore.pos.y > 40.0, "e sale (%.0f m)" % b.giocatore.pos.y)
	verifica(b.giocatore.carrello < 0.05 and not b.giocatore.comandi.carrello, "con le ruote dentro")
	b = _apri(_sul_ponte())
	_passa(b, 1.0, _dito())
	verifica(b.giocatore.a_terra and b.secondo.fase == Secondo.Fase.A_TERRA, "prima aspetta")
	uguale(_quanti(_passa(b, 14.0, _dito(0.0, 0.8)), Evento.Tipo.DECOLLO), 1, "tirando la barra parte subito")


## in volo a poppa della nave, in fila o quasi; la missione non chiede niente
func _in_arrivo(tipo: String, dietro: float, lato: float, quota: float) -> Battaglia:
	var m: Dictionary = _missione([], {"navi": [CV]})
	m["giocatore"].merge({"tipo": tipo, "pos": [-dietro, quota, lato], "rotta": 90}, true)
	return _apri(m)


func prova_scende_e_riparte_da_solo() -> void:
	for x: Array in [["f4f", 1900.0, 0.0, 140.0], ["sbd", 2100.0, 160.0, 190.0], ["tbf", 1700.0, -120.0, 120.0], ["f6f", 1500.0, 60.0, 90.0]]:
		var b: Battaglia = _in_arrivo(x[0], x[1], x[2], x[3])
		var e: Array[Evento] = []
		var lenta: float = INF
		var ruote_a: float = -1.0
		for i: int in 200:
			e.append_array(_passa(b, 0.5, _dito()))
			if not b.giocatore.a_terra:
				lenta = minf(lenta, b.giocatore.tas)
			if ruote_a < 0.0 and b.giocatore.comandi.carrello:
				ruote_a = Compiti.piano(b.giocatore.pos, b.per_nave[&"cv"].pos)
			if _quanti(e, Evento.Tipo.AGGANCIO) > 0 or not b.giocatore.vivo:
				break
		verifica(b.giocatore.vivo and _quanti(e, Evento.Tipo.AGGANCIO) == 1, "%s da %.0f m: il cavo l'ha preso" % [x[0], x[1]])
		verifica(lenta < 60.0 and ruote_a > 300.0, "%s: ha rallentato (%.0f m/s) e messo giù le ruote a %.0f m" % [x[0], lenta, ruote_a])
		e = _passa(b, 40.0, _dito())
		uguale(_quanti(e, Evento.Tipo.DECOLLO), 1, "%s: si ferma e riparte da solo" % x[0])
		verifica(b.giocatore.vivo and b.giocatore.pos.y > 40.0, "%s: ed è di nuovo in volo" % x[0])


func prova_una_spinta_se_lo_riprende() -> void:
	var b: Battaglia = _in_arrivo("f4f", 1900.0, 0.0, 140.0)
	_passa(b, 3.0, _dito())
	uguale(b.secondo.fase, Secondo.Fase.FINALE, "sta scendendo")
	_passa(b, 1.0, _dito(0.0, 1.0))
	uguale(b.secondo.fase, Secondo.Fase.VOLO, "chi gioca tira, e l'aereo è suo")
	_passa(b, 2.0, _dito(0.0, 0.3))
	verifica(not b.giocatore.comandi.freno and not b.giocatore.comandi.carrello and b.giocatore.pos.y > 150.0, "motore e ruote su")


func prova_non_atterra_dove_non_deve() -> void:
	# una portaerei nemica, e la propria con un nemico addosso
	var nemica: Dictionary = CV.duplicate()
	nemica.merge({"parte": "giappone", "tipo": "akagi"}, true)
	var m: Dictionary = _missione([], {"navi": [nemica], "contraerea": []})
	m["giocatore"].merge({"pos": [-1900, 140, 0], "rotta": 90}, true)
	var b: Battaglia = _apri(m)
	_passa(b, 6.0, _dito())
	uguale(b.secondo.fase, Secondo.Fase.VOLO, "non sul ponte nemico")
	m = _missione([_gruppo("zero", "a6m", "giappone", 1, [-900, 300, 900], 90, {"tipo": "attacca", "gruppi": ["giocatore"]})], {"navi": [CV]})
	m["giocatore"].merge({"pos": [-1900, 140, 0], "rotta": 90}, true)
	b = _apri(m)
	_passa(b, 3.0, _dito())
	uguale(b.secondo.fase, Secondo.Fase.VOLO, "e non mentre si combatte")


func prova_tiene_il_muso_fuori_dall_acqua() -> void:
	for quota: float in [120.0, 400.0, 1500.0]:
		var m: Dictionary = _missione([])
		m["giocatore"]["pos"] = [0, quota, 0]
		var b: Battaglia = _apri(m)
		var basso: float = INF
		for i: int in 25 * 4:
			_passa(b, 0.25, _dito(0.3 if i % 8 < 4 else -0.3, -1.0))
			basso = minf(basso, b.giocatore.pos.y)
		verifica(b.giocatore.vivo and basso > 3.0, "da %.0f m con la barra tutta avanti: vivo, mai sotto %.0f m" % [quota, basso])


## il secondo pilota c'è solo se lo si chiede: chi gioca con la tastiera fa da sé
func prova_senza_automatico_non_tocca_niente() -> void:
	var b: Battaglia = _in_arrivo("f4f", 1900.0, 0.0, 140.0)
	_passa(b, 5.0, ComandiVolo.new())
	verifica(b.secondo.fase == Secondo.Fase.VOLO and not b.giocatore.comandi.carrello and not b.giocatore.comandi.freno, "comandi come li dà la mano")


## replay e server rifanno la partita dai comandi: i due interruttori ci devono stare, senza toccare gli altri
func prova_nella_registrazione() -> void:
	var r: Registrazione = Registrazione.new()
	for n: int in 4:
		var c: ComandiVolo = _dito(0.5, -0.25)
		c.automatico = n & 1 != 0
		c.fuoco_automatico = n & 2 != 0
		c.freni_picchiata = n == 1
		c.ordine = 5
		c.flap = 1.0
		r.aggiungi(c)
	for n: int in 4:
		var c: ComandiVolo = ComandiVolo.new()
		r.leggi(n, c)
		uguale([c.automatico, c.fuoco_automatico, c.freni_picchiata, c.ordine, c.flap], [n & 1 != 0, n & 2 != 0, n == 1, 5, 1.0], "passo %d" % n)
