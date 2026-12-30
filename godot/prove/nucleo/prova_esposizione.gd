extends "res://prove/nucleo/base_battaglia.gd"
## Coi danni dei nemici accesi il fuoco di navi, terra e aeroporti non rompe subito: più ci si resta sotto, più è facile che un colpo
## faccia un piccolo danno. Spento, niente. I colpi dei caccia restano come sono.

const FLOTTA: Array = [["cv", "akagi", "portaerei", 0, 0], ["bb", "kongo", "corazzata", 500, 400], ["ca1", "tone", "incrociatore", -500, 300],
	["ca2", "tone", "incrociatore", 300, -600], ["dd1", "kagero", "cacciatorpediniere", 1000, 0], ["dd2", "kagero", "cacciatorpediniere", -1000, 0],
	["dd3", "kagero", "cacciatorpediniere", 0, 1000], ["dd4", "kagero", "cacciatorpediniere", 0, -1000]]


func _flotta(danni: bool, seme: int) -> Battaglia:
	var navi: Array = []
	var pezzi: Array = []
	for x: Array in FLOTTA:
		navi.append({"id": x[0], "tipo": x[1], "classe": x[2], "parte": "giappone", "pos": [x[3], 0, x[4]], "rotta": 90, "nodi": 0, "compito": {"tipo": "naviga", "schiva_m": 0}})
		for arma: String in ["flak_76", "mitragliere_25"]:
			pezzi.append({"id": "%s_%s" % [x[0], arma], "arma": arma, "nave": x[0], "parte": "giappone", "portata_m": 4200, "efficacia": 0.3})
	var m: Dictionary = _missione([], {"navi": navi, "contraerea": pezzi})
	m["giocatore"]["pos"] = [0, 400, 700]
	if not danni:
		m["senza_danni"] = true
	var b: Battaglia = _apri(m, seme)
	for x: Batteria in b.batterie:
		x.accesa = true
	return b


## gira in tondo sopra la flotta, a barra piegata; torna i secondi del primo danno, -1 nessuno
func _gira(b: Battaglia, secondi: float) -> float:
	var primo: float = -1.0
	var c: ComandiVolo = ComandiVolo.new()
	c.automatico = true
	c.rollio = 0.7
	for i: int in int(secondi * 60.0):
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		var d: Danni = b.giocatore.danni as Danni
		if primo < 0.0 and d.integ != d.pieni:
			primo = b.secondi()
	return primo


## quanti punti ha perso
func _persi(b: Battaglia) -> float:
	var d: Danni = b.giocatore.danni as Danni
	var t: float = 0.0
	for i: int in d.pieni.size():
		t += d.pieni[i] - d.integ[i]
	return t


func prova_spento_non_si_rompe() -> void:
	var b: Battaglia = _flotta(false, 1)
	_gira(b, 120.0)
	verifica(b.fuoco_bordo.presi > 0, "i colpi arrivano (%d)" % b.fuoco_bordo.presi)
	uguale(_persi(b), 0.0, "ma l'aereo è intero")
	uguale(b.esposizione.livello(), 0.0, "e l'esposizione non si accumula")


func prova_il_rischio_cresce_col_tempo_e_scende_uscendo() -> void:
	var primi: Array[float] = []
	var in_volo: int = 0
	var presto: float = 0.0
	var tardi: float = 0.0
	for seme: int in range(1, 9):
		var b: Battaglia = _flotta(true, seme)
		_gira(b, float(b.esposizione.grazia_s))
		uguale(_persi(b), 0.0, "seme %d: niente nei secondi di grazia" % seme)
		var primo: float = _gira(b, 37.0)
		var a_45: float = _persi(b)
		presto += a_45 / 45.0
		var poi: float = _gira(b, 75.0)
		primi.append(primo if primo > 0.0 else poi)
		tardi += (_persi(b) - a_45) / 75.0
		in_volo += int(b.giocatore.vivo and not (b.giocatore.danni as Danni).fuori_combattimento())
		nota("seme %d: primo danno a %.0f s, salute dopo 2 minuti %.2f, punti persi %.0f, colpi presi %d" % [seme, primi[-1], b.giocatore.salute, _persi(b), b.fuoco_bordo.presi])
	var media: float = primi.reduce(func(s: float, x: float) -> float: return s + x, 0.0) / float(primi.size())
	nota("primo danno in media a %.1f s; in volo %d su 8; punti al secondo %.2f all'inizio e %.2f dopo" % [media, in_volo, presto / 8.0, tardi / 8.0])
	verifica(not primi.has(-1.0) and media >= 18.0 and media <= 32.0, "il primo danno fra 20 e 30 secondi (%.1f)" % media)
	verifica(tardi > presto * 1.5, "col tempo i danni crescono")
	uguale(in_volo, 8, "dopo due minuti di fuoco si vola ancora")
	# uscendo dal tiro il rischio torna a zero
	var v: Battaglia = _flotta(true, 1)
	_gira(v, 60.0)
	vicino(v.esposizione.livello(), 1.0, 0.01, "dopo un minuto il rischio è pieno")
	v.fuoco_bordo.spento = true                  # nessuno gli tira più
	for x: Batteria in v.batterie:
		x.accesa = false
	_gira(v, v.esposizione.tiene_s + v.esposizione.zero_s + 6.0)
	uguale(v.esposizione.esposto_s, 0.0, "fuori dal tiro torna a zero")


## stesso seme, stessa partita; e dalla pausa la scelta vale subito
func prova_stesso_seme_e_interruttore_in_volo() -> void:
	var a: Battaglia = _flotta(true, 3)
	var z: Battaglia = _flotta(true, 3)
	_gira(a, 60.0)
	_gira(z, 60.0)
	uguale(_persi(a), _persi(z), "stesso seme, stessi danni")
	var rotti: float = _persi(a)
	a.metti_danni(false)
	_gira(a, 30.0)
	uguale(_persi(a), rotti, "spento in volo: non si rompe più")
	a.metti_danni(true)
	_gira(a, 60.0)
	verifica(_persi(a) > rotti, "riacceso: si torna a rischiare")


## un colpo di un caccia fa male subito, senza aspettare niente
func prova_i_caccia_come_prima() -> void:
	var gruppi: Array = [_gruppo("zero", "a6m", "giappone", 4, [0, 3050, 350], 0, {"tipo": "attacca", "gruppi": ["giocatore"]}, {"esperienza": "asso", "velocita": 90})]
	var b: Battaglia = _apri(_missione(gruppi, {"regole": {"attaccanti_sul_giocatore_max": 4}}))
	var c: ComandiVolo = ComandiVolo.new()
	for i: int in 60 * 60:
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
	uguale(b.esposizione.esposto_s, 0.0, "i caccia non contano come fuoco da terra")
	verifica(b.giocatore.salute < 1.0, "e rompono come sempre")
