extends Prova
## Battaglia aperta, il duello ravvicinato (Davide, 29/12): volando dritto c'è quasi sempre un nemico addosso, chi aspetta gira lì attorno, chi è
## nel duello non se ne va.

const SEMI: Array[int] = [1, 2, 3]
const SECONDI: float = 240.0
const VICINO_M: float = 700.0
const SEMPRE_ENTRO_M: float = 1200.0
const ATTESE_MIN: int = 40          ## sguardi (uno ogni quarto di secondo): con meno, nessuno ha aspettato davvero il turno e la mediana non dice niente


func _apri(seme: int) -> Battaglia:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": seme})
	m["difficolta"] = "medio"
	m["senza_danni"] = true
	var b: Battaglia = Battaglia.new()
	b.prepara(m, seme)
	return b


## un volo senza toccare niente. {giro: m mediani di chi aspetta il turno, vicino: parte del tempo con un caccia nemico entro 700 m, vuoto: il buco più lungo senza nessuno entro 1,2 km,
## duelli, via_presto: chi era nel duello e se n'è andato vivo prima di 60 s, insieme: quanti nemici lo attaccano al massimo, giro: m mediani}
func _volo(seme: int) -> Dictionary:
	var b: Battaglia = _apri(seme)
	var c: ComandiVolo = ComandiVolo.new()
	var campioni: int = 0
	var vicino: int = 0
	var vuoto: float = 0.0
	var vuoto_max: float = 0.0
	var duelli: Dictionary[int, float] = {}
	var chiusi: Dictionary[int, bool] = {}
	var via_presto: int = 0
	var insieme: int = 0
	var aspetta: PackedFloat32Array = []
	var frontali: int = 0
	var di_fronte: Dictionary[int, bool] = {}
	while b.secondi() < SECONDI and not b.finita:
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		if b.passo_n % 15 != 0:
			continue
		var io: Aereo = b.giocatore
		var primo: float = INF
		var addosso: int = 0
		for a: Aereo in b.aerei:
			if a.squadra == io.squadra or a.pilota == null or a.ruolo != &"caccia":
				continue
			var d: float = a.pos.distance_to(io.pos)
			var vivo: bool = a.vivo and not a.a_terra and not (a.danni as Danni).fuori_combattimento()
			if duelli.has(a.id) and not chiusi.has(a.id):
				if not vivo:
					chiusi[a.id] = true
				elif d > SEMPRE_ENTRO_M * 1.5:
					chiusi[a.id] = true
					# chi è stato mezzo distrutto dalla contraerea non riesce più a virare e scivola via: non se n'è andato lui (29/12)
					via_presto += int(b.secondi() - duelli[a.id] < 60.0 and (a.danni as Danni).salute() > 0.6)
			if not vivo:
				continue
			primo = minf(primo, d)
			var testa: bool = d < 300.0 and a.avanti().dot(io.avanti()) < -0.5
			frontali += int(testa and not di_fronte.get(a.id, false))
			di_fronte[a.id] = testa
			var p: PilotaIA = a.pilota as PilotaIA
			if b.inseguimento.suoi.has(a.id) and p.vietato == io.id and d < SEMPRE_ENTRO_M and b.secondi() > 30.0:     # arrivato
				aspetta.append(d)
			if d < VICINO_M and p.bersaglio_corrente == io.id:
				addosso += 1
				if not duelli.has(a.id):
					duelli[a.id] = b.secondi()
		if b.secondi() < 15.0:
			continue
		campioni += 1
		vicino += int(primo < VICINO_M)
		vuoto = vuoto + 0.25 if primo > SEMPRE_ENTRO_M else 0.0
		vuoto_max = maxf(vuoto_max, vuoto)
		insieme = maxi(insieme, addosso)
	aspetta.sort()
	return {"giro": aspetta[aspetta.size() / 2] if aspetta.size() > 0 else 0.0, "vicino": float(vicino) / maxi(campioni, 1), "vuoto": vuoto_max, "duelli": duelli.size(), "via_presto": via_presto, "insieme": insieme, "frontali": frontali, "attese": aspetta.size()}


func prova_il_nemico_resta_addosso() -> void:
	var vicino: float = 0.0
	var frontali: int = 0
	var giri: PackedFloat32Array = []
	for seme: int in SEMI:
		var r: Dictionary = _volo(seme)
		print("DUELLO seme %d: %s" % [seme, r])
		vicino += r["vicino"] / SEMI.size()
		frontali += r["frontali"]
		verifica(r["vuoto"] <= 20.0, "seme %d: nessun vuoto più lungo di 20 s (%.0f)" % [seme, r["vuoto"]])
		uguale(r["via_presto"], 0, "seme %d: chi è nel duello non se ne va prima di 60 s" % seme)
		verifica(r["insieme"] <= 2, "seme %d: ti attaccano al massimo in due (%d)" % [seme, r["insieme"]])
		verifica(r["duelli"] >= 2, "seme %d: ci sono duelli (%d)" % [seme, r["duelli"]])
		# una partita sola balla molto (sette semi, 29/12: da 397 a 753 m, con la mappa di prima e con quella nuova): il giro si giudica sulla media
		if r["attese"] < ATTESE_MIN:
			continue
		giri.append(r["giro"])
		verifica(r["giro"] > 350.0 and r["giro"] < 850.0, "seme %d: chi aspetta il turno non si perde (%.0f m)" % [seme, r["giro"]])
	verifica(giri.size() >= 2, "in quasi tutte le partite c'è chi aspetta il turno (%d su %d)" % [giri.size(), SEMI.size()])
	var giro: float = Array(giri).reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxi(giri.size(), 1)
	verifica(giro > 400.0 and giro < 700.0, "chi aspetta il turno gira lì attorno (%.0f m)" % giro)
	# come nel vecchio gioco (0,8 al minuto): anche volando dritto qualcuno ti viene incontro
	verifica(frontali >= 5, "in %d minuti solo %d nemici ti vengono incontro" % [int(SEMI.size() * SECONDI / 60.0), frontali])
	verifica(vicino >= 0.5, "volando dritto un caccia nemico è entro 700 m per metà del tempo (%.0f%%)" % (vicino * 100.0))


## col pollice che va a cercarli (senza sparare): quando chi gioca è in coda a un caccia, lo ha fra 120 e 250 m
func prova_lo_si_insegue_da_vicino() -> void:
	var distanze: PackedFloat32Array = []
	for seme: int in SEMI:
		var b: Battaglia = _apri(seme)
		var chi: Pollice = Pollice.new()
		chi._caso = Caso.new(900 + seme)
		while b.secondi() < SECONDI and not b.finita:
			b.eventi.clear()
			var c: ComandiVolo = chi.decidi(b)
			c.fuoco = false
			c.fuoco_automatico = false
			b.passo(c)
			b.passo_n += 1
			if b.passo_n % 15 != 0:
				continue
			var io: Aereo = b.giocatore
			for a: Aereo in b.aerei:
				if a.vivo and a.pilota != null and (a.pilota as PilotaIA).dietro == io and (a.pos - io.pos).dot(io.avanti()) > 0.0:
					distanze.append(a.pos.distance_to(io.pos))
	distanze.sort()
	var n: int = distanze.size()
	verifica(n > 200, "lo si insegue abbastanza a lungo da misurarlo (%d campioni)" % n)
	if n == 0:
		return
	print("DUELLO coda: %d campioni, quartili %.0f %.0f %.0f m" % [n, distanze[n / 4], distanze[n / 2], distanze[3 * n / 4]])
	verifica(distanze[n / 2] > 120.0 and distanze[n / 2] < 250.0, "di solito è fra 120 e 250 m (%.0f)" % distanze[n / 2])


## la campagna lo accende con la sua regola: stessi caccia addosso, senza la regia della Battaglia aperta
func prova_una_missione_lo_accende_con_la_sua_regola() -> void:
	for acceso: bool in [false, true]:
		var m: Dictionary = Modi.missione(&"dogfight", {"aereo": "f6f", "seme": 1})
		m["senza_danni"] = true
		m["regole"] = (m.get("regole", {}) as Dictionary).merged({"duello_ravvicinato": acceso}, true)
		var b: Battaglia = Battaglia.new()
		b.prepara(m, 1)
		for k: int in 60 * 30:
			b.eventi.clear()
			b.passo(ComandiVolo.new())
			b.passo_n += 1
		verifica(b.infinita == null and b.duello_ravvicinato == acceso, "la regola non accende il duello ravvicinato")
		verifica(b.inseguimento.suoi.is_empty() != acceso, "regola %s: i caccia addosso sono %d" % [acceso, b.inseguimento.suoi.size()])

