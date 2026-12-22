extends Prova
## La battaglia infinita: va avanti da sola senza vuoti e senza crescere, chi torna lo fa dove nessuno guarda, le navi restano in acqua,
## lo scenario cambia con la data. Per tararla a mano: prove/modi/lunga.tscn.

const MINUTI: float = 4.0
const VUOTO_MAX: float = 15.0          ## s senza un nemico in vista, al massimo
const RICORDATI_MAX: int = 70          ## mezzi che la partita tiene a mente: chi è caduto e sostituito deve uscirne


func _apri(seme: int, scelte: Dictionary = {}) -> Battaglia:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": seme}.merged(scelte, true))
	m["difficolta"] = "medio"
	m["senza_danni"] = true
	var b: Battaglia = Battaglia.new()
	b.prepara(m, seme)
	return b


func _passo(b: Battaglia, c: ComandiVolo) -> void:
	b.eventi.clear()
	b.passo(c)
	b.passo_n += 1


func prova_va_avanti_da_sola() -> void:
	for seme: int in [2, 5]:
		var b: Battaglia = _apri(seme)
		var chi: PilotaFinto = PilotaFinto.new()
		var aperti: Dictionary = {}
		var noti: Dictionary[int, bool] = {}
		var vuoto: float = 0.0
		var vuoto_max: float = 0.0
		var in_aria: int = 0
		var comparsi: PackedStringArray = []
		var arenate: PackedStringArray = []
		while b.secondi() < MINUTI * 60.0:
			_passo(b, chi.decidi(b))
			for a: Aereo in b.aerei:
				if not noti.has(a.id):
					noti[a.id] = true
					if b.secondi() > 1.0 and not Riserve.fuori_vista(b, a.pos, Riserve.LONTANO_ARIA):
						comparsi.append("%s a %.0f s, %.0f m" % [b.gruppo_di(a.id), b.secondi(), a.pos.distance_to(b.giocatore.pos)])
			if b.passo_n % 6 != 0:
				continue
			for p: String in b.infinita.aperti:
				aperti[b.infinita.aperti[p]] = true
			in_aria = maxi(in_aria, b.infinita.in_aria(b))
			var vicino_a_me: bool = b.aerei.any(func(a: Aereo) -> bool: return a.vivo and a.squadra != b.giocatore.squadra and a.pos.distance_to(b.giocatore.pos) < Infinita.VUOTO_ENTRO)
			vuoto = 0.0 if vicino_a_me else vuoto + 0.1
			vuoto_max = maxf(vuoto_max, vuoto)
			for n: Nave in b.navi:
				if n.vivo and b.mondo.quota_suolo(n.pos.x, n.pos.z) > 0.5 and not arenate.has(n.nome):
					arenate.append(n.nome)
		verifica(not b.finita and b.giocatore.vivo, "seme %d: dopo %d minuti si gioca ancora" % [seme, int(MINUTI)])
		verifica(aperti.size() >= 3, "seme %d: le cose da fare cambiano (%s)" % [seme, aperti.keys()])
		verifica(vuoto_max <= VUOTO_MAX, "seme %d: mai più di %d s senza un nemico in vista (%.1f)" % [seme, int(VUOTO_MAX), vuoto_max])
		verifica(in_aria <= Infinita.ARIA_MAX, "seme %d: mai più di %d aerei insieme (%d)" % [seme, Infinita.ARIA_MAX, in_aria])
		verifica(noti.size() > in_aria + 5, "seme %d: ne sono arrivati di nuovi (%d)" % [seme, noti.size()])
		verifica(b._per_id.size() <= RICORDATI_MAX and b._gruppo_di.size() <= RICORDATI_MAX + 40, "seme %d: chi è stato sostituito esce dagli elenchi (%d, %d)" % [seme, b._per_id.size(), b._gruppo_di.size()])
		uguale(comparsi, PackedStringArray(), "seme %d: nessun aereo compare davanti agli occhi" % seme)
		uguale(arenate, PackedStringArray(), "seme %d: nessuna nave finisce sulla terra" % seme)


## guasto voluto: davanti e vicino si vede, dietro e lontano no
func prova_che_cosa_si_vede() -> void:
	var b: Battaglia = _apri(1)
	var io: Aereo = b.giocatore
	verifica(not Riserve.fuori_vista(b, io.pos + io.avanti() * 5000.0), "davanti a 5 km si vede")
	verifica(not Riserve.fuori_vista(b, io.pos - io.avanti() * 1000.0), "alle spalle ma addosso no: si girerebbe e lo troverebbe lì")
	verifica(Riserve.fuori_vista(b, io.pos - io.avanti() * 4000.0), "alle spalle a 4 km non si vede")
	verifica(Riserve.fuori_vista(b, io.pos + io.avanti() * 12000.0), "a 12 km non si distingue")
	verifica(not Riserve.fuori_vista(b, io.pos + io.avanti() * 3300.0, Riserve.LONTANO_ARIA) and Riserve.fuori_vista(b, io.pos + io.avanti() * 3700.0, Riserve.LONTANO_ARIA), "un aereo si vede fino a tre chilometri e mezzo")


## una nave affondata e una cosa distrutta tornano con lo stesso nome, un id nuovo e i loro cannoni, e il loro obiettivo ricomincia a valere
func prova_navi_e_basi_tornano() -> void:
	var b: Battaglia = _apri(3)
	_passo(b, ComandiVolo.new())
	var prima: Nave = b.per_nave[&"carico_1"]
	var mitragliere: Batteria = null
	for x: Batteria in b.batterie:
		if x.a_bordo == b.per_nave[&"loro_b"]:
			mitragliere = x
	verifica(mitragliere != null, "il cacciatorpediniere ha i suoi cannoni")
	for i: int in 12:
		b.colpisci(&"carico_1", b.giocatore.id)
		b.colpisci(&"loro_b", b.giocatore.id)
	var hangar: Installazione = b.installazioni[&"torre"]
	hangar.vivo = false
	b._cade(hangar, b.giocatore.id)
	b.passo(ComandiVolo.new())             # senza vuotare gli eventi: i colpi di sopra li deve sentire chi conta i punti
	b.passo_n += 1
	verifica(b.infinita.punti >= 800 * 2 + 250, "chi le ha colpite ha preso i suoi punti (%d)" % b.infinita.punti)
	var quante: int = b.navi.size()
	while b.secondi() < 300.0 and (b.per_nave[&"carico_1"] == prima or b.installazioni[&"torre"] == hangar or b.per_nave[&"loro_b"] != mitragliere.a_bordo or not b.per_nave[&"loro_b"].vivo):
		var c: ComandiVolo = ComandiVolo.new()
		b.tieni_dritto(c)
		_passo(b, c)
	verifica(b.per_nave[&"carico_1"] != prima and b.per_nave[&"carico_1"].vivo, "la nave da carico è tornata (%.0f s)" % b.secondi())
	verifica(b.per_nave[&"carico_1"].id != prima.id, "ed è un'altra nave")
	verifica(not b.navi.has(prima) and b.navi.size() <= quante, "quella affondata non resta in elenco")
	verifica(b.installazioni[&"torre"] != hangar and b.installazioni[&"torre"].vivo and not b.altri.has(hangar), "la torre è stata ricostruita")
	verifica(mitragliere.vivo and mitragliere.a_bordo == b.per_nave[&"loro_b"], "i cannoni sono sulla nave nuova")


## la giocata migliore rifà la partita da un ritratto: deve venire uguale anche qui, con chi muore e torna
func prova_un_ritratto_riparte_uguale() -> void:
	var b: Battaglia = _apri(4)
	var chi: PilotaFinto = PilotaFinto.new()
	while b.secondi() < 70.0:
		_passo(b, chi.decidi(b))
	var r: Battaglia = b.istantanea() as Battaglia
	for i: int in 60 * 25:
		var c: ComandiVolo = chi.decidi(b)
		_passo(b, c)
		_passo(r, c)
	uguale([r.infinita.punti, r.infinita.aperti, r.infinita.libero_da], [b.infinita.punti, b.infinita.aperti, b.infinita.libero_da], "stessi punti e stessi episodi")
	uguale(r.aerei.map(func(a: Aereo) -> Vector3: return a.pos), b.aerei.map(func(a: Aereo) -> Vector3: return a.pos), "e ognuno è nello stesso posto")


## Davide, 22/12: «quello scenario è più o meno sempre lo stesso, poi lo cambieremo periodicamente, magari nel periodo di Natale»
func prova_lo_scenario_cambia_con_la_data() -> void:
	var elenco: Dictionary = {"di_sempre": "laguna", "occasioni": [{"scenario": "feste", "dal": "12-20", "al": "01-06"}, {"scenario": "estate", "dal": "08-01", "al": "08-20"}]}
	for v: Array in [["2026-12-19", "laguna"], ["2026-12-20", "feste"], ["2027-01-06", "feste"], ["2027-01-07", "laguna"], ["2027-08-10", "estate"]]:
		uguale(ModoAtollo.scenario_di(v[0], elenco), v[1], "il %s" % v[0])
	var base: Dictionary = ModoAtollo.scenario("laguna")
	var sopra: Dictionary = ModoAtollo._sopra(base, {"ambiente": {"ora": 21.0}, "cieli": [{"ora": 21.0}]})
	uguale([sopra["ambiente"]["ora"], sopra["ambiente"]["mappa"], sopra["cieli"].size(), sopra["navi"]], [21.0, base["ambiente"]["mappa"], 1, base["navi"]], "un'occasione scrive solo ciò che cambia")
	var veri: Dictionary = ModoAtollo._leggi("scenari")
	for nome: String in [veri["di_sempre"]] + (veri["occasioni"] as Array).map(func(o: Dictionary) -> String: return o["scenario"]):
		verifica(FileAccess.file_exists(ModoAtollo.CARTELLA + nome + ".json"), "lo scenario %s c'è" % nome)
		_in_acqua(nome)


## ogni tratto delle rotte passa sull'acqua, con spazio per chi naviga accanto
func _in_acqua(nome: String) -> void:
	var b: Battaglia = _apri(1, {"scenario": nome})
	var secche: PackedStringArray = []
	for r: Dictionary in b._dati["infinita"]["navi"]:
		var g: Array = r["giro"]
		for i: int in g.size():
			var da: Vector2 = Vector2(g[i][0], g[i][1])
			var a: Vector2 = Vector2(g[(i + 1) % g.size()][0], g[(i + 1) % g.size()][1])
			for k: int in int(da.distance_to(a) / 60.0) + 1:
				var p: Vector2 = da.move_toward(a, k * 60.0)
				for lato: float in ([-150.0, 0.0, 150.0] if r["nave"] != "carico_1" else [-480.0, -150.0, 0.0, 150.0, 480.0]):
					var q: Vector2 = p + (a - da).normalized().orthogonal() * lato
					if b.mondo.quota_suolo(q.x, q.y) > 0.0 and not secche.has(r["nave"]):
						secche.append(r["nave"])
	uguale(secche, PackedStringArray(), "%s: rotte tutte in acqua" % nome)


## la finisce chi gioca: i punti restano, le stelle sono gli obiettivi riusciti
func prova_basta_cosi() -> void:
	var b: Battaglia = _apri(6)
	for i: int in 60:
		_passo(b, ComandiVolo.new())
	b.infinita.punti = 1234
	b.infinita.fatti = 9
	b.infinita.smetti(b)
	_passo(b, ComandiVolo.new())
	verifica(b.finita and b.smessa and b.esito == &"vittoria", "finisce subito")
	uguale([b.resoconto()["infinita"]["punti"], b.resoconto()["infinita"]["episodi"]], [1234, 9], "e il rapporto ha i suoi numeri")
	uguale(ModoAtollo.stelle(9), [true, true, false], "due stelle su tre")


## i punti: di più in fila, meno se si aspetta
func prova_i_punti_si_moltiplicano() -> void:
	var i: Infinita = Infinita.new()
	i._punti("caccia", 100, 10.0)
	i._punti("caccia", 100, 11.0)
	i._punti("caccia", 100, 12.0)
	uguale([i.punti, i.molt], [100 + 200 + 300, 4], "tre in fila")
	uguale([i.appena_fatti(12.5, 1.0), i.appena_fatti(20.0, 1.0)], [300, 0], "sullo schermo solo quelli appena fatti")
	i._punti("siluranti", 1200, 13.0, false)
	uguale(i.punti, 1800, "un obiettivo vale il suo, senza moltiplicatore")


## in uno stesso passo uno esce e un altro entra: il conto torna, ma chi disegna lo deve sapere, se no il nuovo resta invisibile
func prova_chi_entra_si_vede() -> void:
	var b: Battaglia = _apri(4)
	for i: int in 30:
		_passo(b, ComandiVolo.new())
	var prima: int = b.rinnovi
	Riserve.rifai(b, &"siluranti", {"quanti": 2})
	verifica(b.rinnovi > prima, "aerei nuovi")
	prima = b.rinnovi
	Riserve.nave(b, StringName(ModoAtollo.NOSTRA), Vector3(9000.0, 0.0, -9000.0), 90.0)
	verifica(b.rinnovi > prima, "una nave nuova")
	prima = b.rinnovi
	Riserve.terra(b, &"torre")
	verifica(b.rinnovi > prima, "un edificio nuovo")


## sulle isole si combatte da soli: carri e jeep delle due parti si muovono, si colpiscono e tornano; chi gioca li può colpire e valgono
func prova_la_guerra_sulle_isole() -> void:
	var b: Battaglia = _apri(5)
	var tutti: Array[Veicolo] = b.schiera.veicoli.duplicate()
	verifica(tutti.size() >= 16 and tutti.size() <= 24, "tanti, ma nel tetto dell'iPhone (%d)" % tutti.size())
	var bagnati: PackedStringArray = []
	var dove: Dictionary[int, Vector3] = {}
	for x: Veicolo in tutti:
		dove[x.id] = x.pos
		if x.pos.y < 0.5:
			bagnati.append(x.nome)
	uguale(bagnati, PackedStringArray(), "nascono tutti all'asciutto")
	var c: ComandiVolo = ComandiVolo.new()
	var mossi: int = 0
	var caduti: Dictionary[int, bool] = {}
	while b.secondi() < 90.0:
		_passo(b, c)
		for x: Veicolo in b.schiera.veicoli:
			if not x.vivo:
				caduti[x.id] = true
	for x: Veicolo in tutti:
		mossi += int(x.pos.distance_to(dove[x.id]) > 30.0)
	verifica(mossi >= 8, "si muovono (%d)" % mossi)
	verifica(caduti.size() >= 2, "e si combattono da soli (%d caduti in 90 secondi)" % caduti.size())
	var preda: Veicolo = null
	for x: Veicolo in b.schiera.veicoli:
		if x.vivo and x.squadra != b.giocatore.squadra:
			preda = x
	var prima: int = b.infinita.punti
	b.colpisci(preda.nome, b.giocatore.id)
	b.passo(c)
	b.passo_n += 1
	verifica(not preda.vivo and b.infinita.punti > prima, "chi gioca li colpisce, e valgono punti")


## Davide, 22/12: niente momenti vuoti. Chi gioca seguendo i segni non resta mai più di sei secondi senza un nemico entro due chilometri e mezzo,
## e la battaglia sta sotto le nuvole (base a 650 m), attorno alle isole
func prova_mai_un_momento_vuoto() -> void:
	for seme: int in [1, 2, 3]:
		var b: Battaglia = _apri(seme, {"aereo": ["f6f", "f4u", "a6m"][seme - 1]})
		var chi: PilotaFinto = PilotaFinto.new()
		var da: float = 0.0
		var peggio: float = 0.0
		var alti: int = 0
		var sguardi: int = 0
		var lontano: float = 0.0
		while b.secondi() < 180.0:
			_passo(b, chi.decidi(b))
			if b.passo_n % 15 != 0:
				continue
			for a: Aereo in b.aerei:
				if a.vivo and a.squadra != b.giocatore.squadra and a.pos.distance_to(b.giocatore.pos) < 2500.0:
					da = b.secondi()
					break
			peggio = maxf(peggio, b.secondi() - da)
			sguardi += 1
			alti += int(b.giocatore.pos.y > 700.0)
			lontano = maxf(lontano, Compiti.piano(b.giocatore.pos, b.luogo(&"mischia")))
		nota("seme %d: vuoto più lungo %.1f s, sopra le nuvole %d%%, al più a %.1f km dal centro" % [seme, peggio, alti * 100 / sguardi, lontano / 1000.0])
		verifica(peggio <= 6.0, "seme %d: %.1f secondi senza nemici" % [seme, peggio])
