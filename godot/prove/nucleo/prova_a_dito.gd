extends "res://prove/nucleo/base_battaglia.gd"
## Chi gioca col dito, dopo la prima partita di Davide (22/12): il nemico si lascia inseguire, i colpi escono dove punta il muso, con un
## aiuto minimo (24/12),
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
func _duello(seme: int, secondi: float, da_solo: bool) -> Dictionary:
	var b: Battaglia = _apri({"quanti": 4, "difficolta": "medio"}, seme)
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


## Davide, 24/12 12:52: l'aiuto al tiro torna, ma «un minimo», meno di com'era (fino al 23/12: tutto l'errore, fino a 8,6 gradi). Col nemico nel
## cerchio ma di lato i colpi girano verso di lui, mai oltre il massimo di tiro.json; fuori dal cerchio non gira niente
func prova_l_aiuto_e_un_minimo() -> void:
	var numeri: Dictionary = Armi.new().giocatore["aiuto"]
	var massimo: float = deg_to_rad(numeri["gradi"])
	# Davide, 25/12: con quota 0,7 e 3,5 gradi «va bene», ma ancora un poco più leggera
	verifica(numeri["quota"] > 0.0 and numeri["quota"] < 0.7 and numeri["gradi"] < 3.5, "l'aiuto c'è, ed è meno di quello del 24/12 (%s)" % numeri)
	for x: Array in [["medio", 12.0, true], ["medio", 90.0, false], ["difficile", 12.0, true]]:
		var g: Dictionary = _gruppo("davanti", "a6m", "giappone", 1, [x[1], 3000, -300], 0, {"tipo": "rotta", "punti": [[0, 3000, -30000]]})
		var m: Dictionary = _missione([g])
		m["difficolta"] = x[0]
		var b: Battaglia = _apri(m)
		var c: ComandiVolo = _dito()
		c.fuoco = true
		var colpi: int = 0
		var fuori: float = 0.0
		var a_destra: float = 0.0
		for i: int in 60:
			var muso: Vector3 = b.giocatore.avanti()
			b.eventi.clear()
			b.passo(c)
			b.passo_n += 1
			for e: Evento in b.eventi:
				if e.tipo == Evento.Tipo.SPARO and e.chi == b.giocatore.id:
					colpi += 1
					fuori = maxf(fuori, minf(e.verso.angle_to(muso), e.verso.angle_to(b.giocatore.avanti())))
					a_destra += e.verso.x - b.giocatore.avanti().x
		var detto: String = "%s, nemico %.0f m di lato" % [x[0], x[1]]
		uguale(b.presa.chi >= 0, x[2], "%s: nel cerchio?" % detto)
		verifica(colpi > 5, "%s: si spara (%d colpi)" % [detto, colpi])
		# 0,025 rad: convergenza delle armi sulle ali e dispersione, che ci sono sempre
		verifica(fuori < 0.025 + (massimo if x[2] else 0.0), "%s: nessun colpo gira più del massimo (%.3f rad)" % [detto, fuori])
		if x[2]:
			verifica(a_destra / maxi(colpi, 1) > 0.004, "%s: i colpi vanno un poco verso di lui (%.3f rad)" % [detto, a_destra / maxi(colpi, 1)])


## l'aiuto non scatta: sul bordo del cerchio vale zero, al centro è pieno, e gira solo una parte dell'errore
func prova_l_aiuto_si_spegne_piano() -> void:
	var v: Vector3 = Vector3.FORWARD
	var meta: Vector3 = Vector3(0.02, 0.0, -1.0).normalized()
	vicino(Presa.gira(v, meta, 0.0, 0.05).angle_to(v), 0.0, 1e-4, "aiuto spento: il colpo non si muove")
	vicino(Presa.gira(v, meta, 0.6, 0.05).angle_to(v), 0.012, 0.0005, "gira solo la sua parte dell'errore")
	vicino(Presa.gira(v, Vector3(0.12, 0.0, -1.0).normalized(), 0.6, 0.03).angle_to(v), 0.03, 0.0005, "e mai più del massimo")
	var prima: float = 1.0
	for lato: float in [0.0, 6.0, 12.0, 18.0, 24.0, 40.0]:
		var b: Battaglia = _apri(_missione([_gruppo("davanti", "a6m", "giappone", 1, [lato, 3000, -300], 0, {"tipo": "rotta", "punti": [[lato, 3000, -30000]]})]))
		_passa(b, Partita.DT, _dito())
		verifica(b.presa.aiuto <= prima + 0.02, "a %.0f m di lato l'aiuto non cresce (%.2f)" % [lato, b.presa.aiuto])
		if lato == 0.0:
			verifica(b.presa.aiuto > 0.95, "al centro è pieno (%.2f)" % b.presa.aiuto)
		elif lato == 40.0:
			uguale(b.presa.aiuto, 0.0, "fuori dal cerchio non c'è")
		prima = b.presa.aiuto


func prova_si_insegue() -> void:
	var lungo: float = 0.0
	var superati: int = 0
	var spari: int = 0
	var giu: int = 0
	for seme: int in 3:
		var r: Dictionary = _duello(seme + 1, 75.0, true)
		lungo += r["lungo"] / 3.0
		superati += r["superati"]
		spari += r["spari"]
		giu += r["giu"]
	nota("sparo automatico: inseguimento più lungo %.1f s in media, superati %d, spari %d, abbattuti %d" % [lungo, superati, spari, giu])
	verifica(lungo > 5.0, "si resta in coda (%.1f s)" % lungo)
	verifica(superati <= 3, "e non lo si passa (%d volte)" % superati)
	verifica(spari > 60, "e l'automatico spara da sé (%d colpi)" % spari)


func prova_il_turbo_resta_suo() -> void:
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
	verifica(piu > 30.0, "TURBO spinge tutto anche vicino a chi si insegue: la velocità la decide chi gioca (%.0f m/s in più di lui)" % piu)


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


## secondi di fuoco che servono per buttarne giù uno stando incollati alla sua coda, a 220 metri
## `margine` < 0: quello vero di dati/volo/tiro.json
func _quanto_regge(tipo: String, ruolo: String, difficolta: String, seme: int, margine: float = -1.0) -> float:
	var g: Dictionary = _gruppo("lui", tipo, "giappone", 1, [0, 3000, -220], 0, {"tipo": "rotta", "punti": [[0, 3000, -60000]]})
	g["ruolo"] = ruolo
	var m: Dictionary = _missione([g])
	m["difficolta"] = difficolta
	var b: Battaglia = _apri(m, seme)
	if margine >= 0.0:
		b.colpi.margine = margine
	var lui: Aereo = b.primo_di(&"lui")
	var c: ComandiVolo = _dito()
	var fuoco: int = 0
	while lui.vivo and b.secondi() < 40.0:
		var dove: Vector3 = lui.vel.normalized()
		b.giocatore.metti(lui.pos - dove * 220.0, dove, lui.vel.length())
		(b.giocatore.modello as VoloArcade).inizia(b.giocatore)     # il modello di volo tiene il suo stato: senza, resta dov'era
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		fuoco += int(b.giocatore.comandi.fuoco)
	return fuoco / 60.0


## op1-m4, 22/12: con la presa un bombardiere cadeva prima di averlo inseguito.
## 23/12, Davide: «bastano 2 o 3 colpi», prima ancora non cadevano mai: la via di mezzo sta fra questi limiti
func prova_un_bombardiere_non_cade_subito() -> void:
	for d: String in ["medio", "difficile"]:                  # il caccia sotto tiro scarta: 7 s in medio e 9 in difficile (1/1/2027), prima 3,5
		for x: Array in [["g4m", "bombardiere", 3.0, 7.0], ["a6m", "caccia", 2.5, 10.0]]:
			var t: float = 0.0
			var vero: float = 0.0
			for seme: int in [1, 2, 3]:
				t += _quanto_regge(x[0], x[1], d, seme, 0.0) / 3.0
				vero += _quanto_regge(x[0], x[1], d, seme) / 3.0
			# i danni per colpo non sono cambiati: con i soli colpi pieni si regge come prima
			verifica(t > x[2] and t < x[3], "%s, %s: cade dopo %.1f s di colpi pieni" % [x[1], d, t])
			# 24/12, i colpi di striscio a schermo contano: col pilota perfetto un caccia regge circa la metà
			# (misurati 1,7 s in medio invece di 3,7). Detto a Davide: decide lui se rialzare la resistenza
			nota("%s, %s: cade dopo %.1f s di colpi pieni, %.1f col margine" % [x[1], d, t, vero])
			verifica(vero > 1.2 and vero <= t + 0.2, "%s, %s: col margine cade dopo %.1f s di fuoco" % [x[1], d, vero])
	# nel «Realistico» senza dito si mira da soli: ne arrivano pochi e devono fare male come prima
	var m: Dictionary = _missione([])
	m["volo"] = {"profilo": "realistica"}
	var b: Battaglia = _apri(m)
	for x: Array in [[ComandiVolo.new(), b.armi.giocatore["senza_presa"]], [_dito(), b.armi.giocatore["presa"]]]:
		b.passo(x[0])
		b.passo_n += 1
		uguale(b.colpi.fattori[b.giocatore.id], (x[1] as Dictionary)[b.difficolta], "quanto fanno male i colpi nel Realistico")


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


## nella fase di prova ogni quadro si deve poter finire: chi, perduto lui, fa perdere la missione regge tre volte tanto
func prova_chi_si_scorta_regge() -> void:
	for x: Array in [[&"op3-g1", &"kate"], [&"op2-g2", &"kate1"], [&"op6-m2", &"attacco"], [&"op7-g2", &"parte_1"]]:
		for prova: bool in [true, false]:
			var dati: Dictionary = Campagna.missione(x[0]).duplicate(true)
			dati["senza_danni"] = prova
			var b: Battaglia = _apri(dati)
			for a: Aereo in (b.gruppi[x[1]] as GruppoMissione).membri:
				uguale((a.danni as Danni).sconto, Battaglia.REGGONO if prova else 1.0, "%s, %s" % x)
			for g: GruppoMissione in b.gruppi.values():
				if g.squadra != b.giocatore.squadra:
					verifica((g.membri[0].danni as Danni).sconto == 1.0, "%s: i nemici restano come sono" % x[0])


## una perdita scritta nella missione è una sola: chi vola accanto resta protetto (prima ne cadevano altri due, e la scorta era persa)
func prova_una_perdita_scritta_e_una_sola() -> void:
	var b: Battaglia = _apri(Campagna.missione(&"op3-g1").duplicate(true))
	b.proteggi(&"kate", 100.0, 0.3)
	b.abbatti(&"kate", 1, false)
	_passa(b, 1.0, _dito())
	var kate: Array[Aereo] = (b.gruppi[&"kate"] as GruppoMissione).membri
	uguale((kate[kate.size() - 1].danni as Danni).minimo, 0.0, "chi deve cadere non è protetto")
	verifica(not kate[kate.size() - 1].vivo, "e cade")
	for i: int in kate.size() - 1:
		uguale((kate[i].danni as Danni).minimo, 0.3, "il compagno %d resta protetto" % i)


## chi resta indietro in un duello ritrova i compagni che deve proteggere: rallentano loro finché non li riprende, non oltre
func prova_chi_si_scorta_aspetta() -> void:
	for x: Array in [[&"op8-g1", &"jill"], [&"op7-g2", &"parte_2"]]:
		var b: Battaglia = _apri(Campagna.missione(x[0]).duplicate(true))
		var g: GruppoMissione = b.gruppi[x[1]]
		var c: Aereo = g.membri[0]
		verifica(b.si_scortano.has(x[1]), "%s: %s va riportato a casa" % x)
		var avanti: Vector3 = c.vel.normalized()
		for y: Array in [[-5000.0, 0.7, "5 km avanti a me: rallenta"], [5000.0, 1.0, "5 km dietro di me: tira dritto"], [-12000.0, 1.0, "12 km avanti: la missione non si ferma"]]:
			b.giocatore.pos = c.pos + avanti * (y[0] as float)
			vicino(Compiti._passo_col_giocatore(b, g, c), g.velocita * (y[1] as float), 0.1, "%s, %s" % [x[1], y[2]])
		b.giocatore.pos = c.pos - avanti * 5000.0
		b.si_scortano.clear()
		vicino(Compiti._passo_col_giocatore(b, g, c), g.velocita, 0.1, "%s: chi non è da proteggere non aspetta nessuno" % x[0])


## un posto solo per deciderlo, l'opzione «Danni dei nemici», e chi la legge la legge davvero
func prova_l_interruttore() -> void:
	uguale(Impostazioni.PARTENZA["gioco/danni_nemici"], false, "di partenza i nemici non rompono")
	var prima: bool = Impostazioni.leggi("gioco/danni_nemici")
	var m: Dictionary = {}
	for attivi: bool in [false, true, false]:
		Impostazioni.scrivi("gioco/danni_nemici", attivi)
		FaseProva.metti(m)
		uguale(m.get("senza_danni", false), not attivi, "la missione sa la scelta")
	var b: Battaglia = _apri(_missione([]))
	for attivi: bool in [false, true]:
		Impostazioni.scrivi("gioco/danni_nemici", attivi)
		FaseProva.applica(b)
		uguale((b.giocatore.danni as Danni).intoccabile, not attivi, "e vale anche a partita cominciata")
	Impostazioni.scrivi("gioco/danni_nemici", prima)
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


## op4-m3, 22/12: la freccia dice di andare alla portaerei, chi gioca la segue con la barra piena, e così si toglieva da solo l'atterraggio
func prova_l_atterraggio_della_missione_non_si_toglie() -> void:
	var casa: Dictionary = {"id": "casa", "genere": "principale", "testo": "", "riesce": {"tipo": "tutte", "di": [{"tipo": "a_terra", "chi": "giocatore", "dove": "cv"}]},
		"fallisce": {"tipo": "vivi", "gruppo": "giocatore", "al_massimo": 0}}
	for x: Array in [[-3300, 400, 300, 90], [3300, -300, 260, 270], [500, 3200, 500, 0], [-1500, -2600, 200, 150]]:
		var m: Dictionary = _missione([], {"navi": [CV], "obiettivi": [casa]})
		m["giocatore"].merge({"tipo": "f4f", "pos": [x[0], x[2], x[1]], "rotta": x[3], "velocita": 108}, true)
		var b: Battaglia = _apri(m)
		var io: Aereo = b.giocatore
		var ruote_a: float = -1.0
		var giu: int = 0
		for i: int in 200 * 10:
			var c: ComandiVolo = _dito()
			var la: Vector3 = io.assetto.inverse() * (b.per_nave[&"cv"].pos - io.pos)
			c.rollio = 1.0 if la.x > 0.0 else -1.0            # il pollice tutto da una parte, sempre verso la nave
			c.beccheggio = 0.5 if la.y > 0.0 else -0.5
			c.emergenza = la.length() > 1500.0                 # e il TURBO tenuto finché la nave non è vicina
			giu += _quanti(_passa(b, 0.1, c), Evento.Tipo.AGGANCIO)
			if ruote_a < 0.0 and io.carrello > 0.95:
				ruote_a = Compiti.piano(io.pos, b.per_nave[&"cv"].pos)
			if giu > 0 or not io.vivo:
				break
		nota("da %s: sul ponte dopo %.0f s, ruote fuori a %.0f m" % [x, b.secondi(), ruote_a])
		verifica(giu == 1 and io.vivo, "da %s: è sul ponte dopo %.0f s" % [x, b.secondi()])
		verifica(ruote_a > 1500.0, "con le ruote già fuori a %.0f m" % ruote_a)
	# se invece la missione non lo chiede, col TURBO si tira dritto
	var b2: Battaglia = _in_arrivo("f4f", 1900.0, 0.0, 140.0)
	_passa(b2, 3.0, _dito())
	uguale(b2.secondo.fase, Secondo.Fase.FINALE, "sta scendendo")
	var turbo: ComandiVolo = _dito()
	turbo.emergenza = true
	_passa(b2, 1.0, turbo)
	uguale(b2.secondo.fase, Secondo.Fase.VOLO, "col TURBO rinuncia")


## op4-m4, 22/12: col pollice a quota di siluro non ci si sta. Ci pensa il secondo pilota; a chi gioca restano destra, sinistra e lo sgancio
func prova_il_siluro_lo_porta_giu_lui() -> void:
	var nemica: Dictionary = {"id": "loro", "tipo": "akagi", "classe": "portaerei", "parte": "giappone", "pos": [0, 0, 0], "rotta": 90, "nodi": 20,
		"compito": {"tipo": "naviga", "schiva_m": 0}}
	for x: Array in [[-300, 480, 6000, 0], [500, 1220, 7500, 0], [-200, 120, 3500, 10]]:
		var m: Dictionary = _missione([], {"navi": [nemica], "contraerea": []})
		m["giocatore"].merge({"tipo": "tbf", "ruolo": "silurante", "carico": "siluro_mk13", "pos": x.slice(0, 3), "rotta": x[3], "velocita": 90}, true)
		var b: Battaglia = _apri(m)
		var io: Aereo = b.giocatore
		var nave: Nave = b.per_nave[&"loro"]
		var c: ComandiVolo = _dito()
		var tutti: Array[Evento] = []
		var pronto_a: float = -1.0                              # da quanto lontano si può già mollare
		while b.secondi() < 110.0 and io.carico_rimasto > 0 and io.vivo:
			var d: float = Compiti.piano(io.pos, nave.pos)
			var la: Vector3 = io.assetto.inverse() * (nave.pos + nave.vel * (d / 17.0) - io.pos)
			c.rollio = clampf(la.x / maxf(absf(la.z), 1.0) * 4.0, -1.0, 1.0)
			c.beccheggio = clampf(la.y / maxf(absf(la.z), 1.0) * 6.0, -1.0, 0.5)      # il pollice segue il segno sulla nave, che è in basso
			var buono: bool = io.pos.y < 45.0 and io.tas < 90.0
			if buono and pronto_a < 0.0:
				pronto_a = d
			c.sgancio = buono and d < 900.0
			tutti.append_array(_passa(b, 0.1, c))
		verifica(pronto_a > 1200.0, "da %s: pronto a lanciare a %.0f m" % [x, pronto_a])
		c = _dito()                                             # e lascia la barra: se tenesse giù finirebbe in mare
		var alto: float = 0.0
		for i: int in 16:
			tutti.append_array(_passa(b, 0.5, c))
			alto = maxf(alto, io.pos.y)
		uguale(_quanti(tutti, Evento.Tipo.SILURO_IN_ACQUA), 1, "il siluro entra in acqua intero")
		verifica(io.vivo and alto > 60.0, "poi si sale sopra la nave (%.0f m)" % alto)
	# senza siluro, o con la nave amica, nessuno lo porta giù; tirando a fondo si rinuncia
	for x: Array in [["", "giappone"], ["siluro_mk13", "usa"]]:
		var n: Dictionary = nemica.duplicate()
		n["parte"] = x[1]
		var m: Dictionary = _missione([], {"navi": [n], "contraerea": []})
		m["giocatore"].merge({"tipo": "tbf", "ruolo": "silurante", "carico": x[0], "pos": [0, 400, 3400], "rotta": 0}, true)
		var b: Battaglia = _apri(m)
		_passa(b, 2.0, _dito())
		uguale(b.secondo.fase, Secondo.Fase.VOLO, "carico «%s», nave %s: resta com'è" % x)
	var via: Dictionary = _missione([], {"navi": [nemica], "contraerea": []})
	via["giocatore"].merge({"tipo": "tbf", "ruolo": "silurante", "carico": "siluro_mk13", "pos": [0, 400, 3400], "rotta": 0}, true)
	var b2: Battaglia = _apri(via)
	_passa(b2, 1.0, _dito())
	verifica(b2.secondo.fase == Secondo.Fase.LANCIO and b2.basso_apposta(), "sta scendendo, e nessuno grida di tirare su")
	_passa(b2, 1.0, _dito(0.0, 1.0))
	uguale(b2.secondo.fase, Secondo.Fase.VOLO, "tirando a fondo si rinuncia")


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


## il secondo pilota c'è solo se lo si chiede: chi gioca con la tastiera fa da sé
## op7-g2, 22/12: finita una virata con le ali oltre la verticale, l'orizzonte restava in verticale per tre minuti
func prova_l_orizzonte_non_resta_in_verticale() -> void:
	for gradi: float in [95.0, 110.0, -110.0, 150.0]:
		var b: Battaglia = _apri({"quanti": 0})
		var io: Aereo = b.giocatore
		io.pos.y = 1500.0
		io.assetto = Quaternion(Vector3.FORWARD, deg_to_rad(gradi))
		(io.modello as VoloArcade).inizia(io)
		_passa(b, 4.0, _dito(0.2, 0.18))
		verifica(absf(rad_to_deg(io.bancata)) < 40.0, "ali a %.0f°, poca leva: dopo 4 s sono a %.0f°" % [gradi, rad_to_deg(io.bancata)])
	# chi tira a fondo fa la sua gran volta, identica
	var dove: Array[Vector3] = []
	for automatico: bool in [true, false]:
		var b: Battaglia = _apri({"quanti": 0})
		b.giocatore.pos.y = 1500.0
		(b.giocatore.modello as VoloArcade).inizia(b.giocatore)
		for i: int in 360:
			var m: VoloArcade = b.giocatore.modello
			m.raddrizza = automatico
			m.passo_grezzo(0, 100, 0)
		var fine: VoloArcade = b.giocatore.modello
		dove.append(Vector3(fine.px, fine.py, fine.pz))
	verifica(dove[0].is_equal_approx(dove[1]), "la gran volta a leva piena non cambia")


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
