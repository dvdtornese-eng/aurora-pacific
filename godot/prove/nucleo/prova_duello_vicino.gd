extends Prova
## Il duello ravvicinato: chi va verso i nemici ne ha sempre uno addosso, chi aspetta gira lì attorno, chi è nel duello non se ne va.
## I nemici vanno alla velocità di chi gioca: volando dritto non lo raggiungono, perciò la prova li va a cercare come fa chi gioca.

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


## un volo verso il caccia più vicino, senza sparare. {giro: m mediani di chi aspetta il turno, vicino: parte del tempo con un caccia nemico entro 700 m, vuoto: il buco più lungo senza nessuno entro 1,2 km,
## duelli, via_presto: chi era nel duello e se n'è andato vivo prima di 60 s, insieme: quanti nemici lo attaccano al massimo, giro: m mediani}
func _volo(seme: int) -> Dictionary:
	var b: Battaglia = _apri(seme)
	var chi: Pollice = Pollice.new()
	var cercato: float = 0.0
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
		if b.passo_n % 60 == 0 and (chi.preda == null or not chi.preda.vivo or b.secondi() - cercato > 30.0):
			chi.preda = _il_piu_vicino(b)
			cercato = b.secondi()
		var c: ComandiVolo = chi.decidi(b)
		c.fuoco = false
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


## il caccia nemico in volo più vicino a chi gioca
static func _il_piu_vicino(b: Battaglia) -> Aereo:
	var meglio: Aereo = null
	for a: Aereo in b.aerei:
		if a.vivo and not a.a_terra and a.squadra != b.giocatore.squadra and a.ruolo == &"caccia" and not a.modello is Rullaggio \
				and (meglio == null or a.pos.distance_squared_to(b.giocatore.pos) < meglio.pos.distance_squared_to(b.giocatore.pos)):
			meglio = a
	return meglio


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
	# come nel vecchio gioco (0,8 al minuto): qualcuno ti viene incontro
	verifica(frontali >= 5, "in %d minuti solo %d nemici ti vengono incontro" % [int(SEMI.size() * SECONDI / 60.0), frontali])
	verifica(vicino >= 0.5, "andando a cercarli un caccia nemico è entro 700 m per metà del tempo (%.0f%%)" % (vicino * 100.0))


## col pollice che va a cercarli (senza sparare): quando chi gioca è in coda a un caccia, lo ha attorno ai 115 m, davanti entro 150 m per buona parte del volo, e non
## ci si tampona
func prova_lo_si_insegue_da_vicino() -> void:
	var distanze: PackedFloat32Array = []
	var campioni: int = 0
	var addosso: int = 0
	var urti: int = 0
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
			var io: Aereo = b.giocatore
			for e: Evento in b.eventi:
				urti += int(e.tipo == Evento.Tipo.COLLISIONE and (e.chi == io.id or e.da == io.id))
			if b.passo_n % 15 != 0 or b.secondi() < 15.0:
				continue
			campioni += 1
			var primo: float = INF
			for a: Aereo in b.aerei:
				if not a.vivo or a.a_terra or a.pilota == null or a.ruolo != &"caccia" or a.squadra == io.squadra:
					continue
				var r: Vector3 = a.pos - io.pos
				var d: float = r.length()
				if (a.pilota as PilotaIA).dietro == io and r.dot(io.avanti()) > 0.0:
					distanze.append(d)
				if r.dot(io.avanti()) > 0.819 * d:        # entro 35 gradi dal muso: si vede
					primo = minf(primo, d)
			addosso += int(primo < 150.0)
	distanze.sort()
	var n: int = distanze.size()
	verifica(n > 200, "lo si insegue abbastanza a lungo da misurarlo (%d campioni)" % n)
	if n == 0:
		return
	var vicinissimo: float = float(addosso) / maxi(campioni, 1)
	print("DUELLO coda: %d campioni, quartili %.0f %.0f %.0f m; un caccia davanti entro 150 m il %.0f%% del tempo; urti %d" % [n, distanze[n / 4], distanze[n / 2], distanze[3 * n / 4], vicinissimo * 100.0, urti])
	verifica(distanze[n / 2] > 90.0 and distanze[n / 2] < 140.0, "di solito è fra 90 e 140 m (%.0f)" % distanze[n / 2])
	verifica(vicinissimo >= 0.65, "un caccia davanti entro 150 m per almeno il 65%% del tempo (%.0f%%; coi numeri di prima il 40)" % (vicinissimo * 100.0))
	verifica(urti <= 1, "non tampona chi gioca (%d urti)" % urti)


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
		verifica(not b.duello_vivo, "nella campagna il duello vivo resta spento: ha i suoi numeri di prima")
		verifica(b.inseguimento.suoi.is_empty() != acceso, "regola %s: i caccia addosso sono %d" % [acceso, b.inseguimento.suoi.size()])


## il duello vivo è della Battaglia aperta; una missione lo chiede con la sua regola, e porta con sé quello ravvicinato
func prova_il_duello_vivo_ha_la_sua_regola() -> void:
	var aperta: Battaglia = _apri(1)
	verifica(aperta.duello_vivo and aperta.duello_ravvicinato, "nella Battaglia aperta è acceso")
	var m: Dictionary = Modi.missione(&"dogfight", {"aereo": "f6f", "seme": 1})
	m["regole"] = (m.get("regole", {}) as Dictionary).merged({"duello_vivo": true}, true)
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 1)
	verifica(b.duello_vivo and b.duello_ravvicinato, "con regole.duello_vivo è acceso")
	var v: float = VoloArcade.VEL_CROCIERA
	b.giocatore.tas = v
	verifica(Inseguimento.passo_per(b, 190.0) < v, "col duello vivo a 190 m il nemico aspetta")
	b.duello_vivo = false
	verifica(is_equal_approx(Inseguimento.passo_per(b, 190.0), Inseguimento._crociera(b.giocatore)), "senza, a 190 m tiene il passo di chi gioca")


## Inquadrare un caccia o sparargli fa partire il duello. Si controlla: reagisce subito (30 gradi entro un secondo e mezzo), cambia
## direzione di colpo più volte, va alla velocità di chi gioca, e chi gioca gli arriva vicino. Parte di muso o da davanti, in fuga
func prova_inquadrando_o_sparando_parte_il_duello() -> void:
	for caso: Array in [["guardando, di muso", false, 700.0, -1.0], ["sparando, di muso", true, 700.0, -1.0], ["guardando, in fuga", false, 600.0, 1.0]]:
		var b: Battaglia = _apri(1)
		var c: ComandiVolo = ComandiVolo.new()
		for i: int in 600:
			b.passo(c)
			b.passo_n += 1
		var io: Aereo = b.giocatore
		var lui: Aereo = null
		for a: Aereo in b.aerei:
			if a.vivo and not a.a_terra and a.squadra != io.squadra and a.ruolo == &"caccia" and a.pilota != null and not a.modello is Rullaggio:
				lui = a
				break
		verifica(lui != null, "c'è un caccia nemico in volo")
		var muso: Vector3 = io.avanti()
		var spara: bool = caso[1]
		# 4 gradi di lato: nello sguardo. 18: fuori dallo sguardo, dentro il tiro
		lui.metti(io.pos + muso.rotated(Vector3.UP, deg_to_rad(18.0 if spara else 4.0)) * float(caso[2]), muso * float(caso[3]), 100.0)
		var comandi: ComandiVolo = ComandiVolo.new()
		comandi.fuoco = spara
		var come: String = caso[0]
		var prima: Vector3 = lui.avanti()      # da qui: reagisce appena lo si guarda, non quando finisce lo sguardo
		var subito: float = 0.0
		for i: int in (2 if spara else 40):
			b.passo(comandi)
			b.passo_n += 1
			subito = maxf(subito, prima.angle_to(lui.avanti()))
		verifica(b.inseguimento.ingaggiati.has(lui.id), "%s: entra nel duello" % come)
		var colpi_di_scena: int = 0
		var un_secondo_fa: Vector3 = prima
		var minima: float = INF
		var uguale_a_lui: int = 0
		var guardati: int = 0
		for i: int in 20 * 60:
			b.passo(comandi)
			b.passo_n += 1
			var d: float = lui.pos.distance_to(b.giocatore.pos)
			if i < 90:
				subito = maxf(subito, prima.angle_to(lui.avanti()))
			if i % 60 == 59:
				colpi_di_scena += int(un_secondo_fa.angle_to(lui.avanti()) > deg_to_rad(35.0))
				un_secondo_fa = lui.avanti()
			minima = minf(minima, d)
			if i >= 6 * 60 and i % 60 == 0:        # il tempo di arrivarci
				guardati += 1
				var crociera: float = Inseguimento._crociera(b.giocatore)
				uguale_a_lui += int(lui.tas > crociera * 0.75 and lui.tas < crociera * 1.2)      # in curva e in salita si perde, in discesa si guadagna
		nota("%s: subito %.0f gradi, %d cambi secchi in 20 s, al più vicino %.0f m, alla velocità di lui il %d%% del tempo" % [come, rad_to_deg(subito), colpi_di_scena, minima, uguale_a_lui * 100 / maxi(guardati, 1)])
		verifica(subito > deg_to_rad(30.0), "%s: reagisce subito (%.0f gradi in 1,5 s)" % [come, rad_to_deg(subito)])
		verifica(colpi_di_scena >= 5, "%s: cambia direzione di colpo (%d volte in 20 s)" % [come, colpi_di_scena])
		verifica(minima < 350.0, "%s: chi gioca gli arriva vicino (%.0f m)" % [come, minima])
		verifica(uguale_a_lui * 100 >= guardati * 90, "%s: ingaggiato va alla velocità di chi gioca (%d su %d)" % [come, uguale_a_lui, guardati])


## Colpito o sotto il fuoco, chiunque scarta subito: anche un bombardiere e chi sta eseguendo un compito (mitraglia, scorta)
func prova_sotto_tiro_scartano_tutti() -> void:
	for caso: Array in [["un bombardiere sotto tiro", false, true], ["un bombardiere colpito", false, false], ["un caccia col suo compito", true, true]]:
		var b: Battaglia = _apri(1)
		var c: ComandiVolo = ComandiVolo.new()
		var lui: Aereo = null
		for i: int in 200 * 60:
			b.passo(c)
			b.passo_n += 1
			if i < 600 or i % 60 != 0:
				continue
			for a: Aereo in b.aerei:
				if a.vivo and not a.a_terra and a.squadra != b.giocatore.squadra and a.pilota != null and not a.modello is Rullaggio \
						and (a.ruolo == &"caccia") == bool(caso[1]) and (not caso[1] or not (a.pilota as PilotaIA).libero) and a.pos.y > 150.0:
					lui = a
					break
			if lui != null:
				break
		verifica(lui != null, "%s: c'è" % caso[0])
		if lui == null:
			continue
		var io: Aereo = b.giocatore
		var muso: Vector3 = io.avanti()
		lui.metti(io.pos + muso * 400.0, muso, 90.0)
		var prima: Vector3 = lui.avanti()
		var comandi: ComandiVolo = ComandiVolo.new()
		comandi.fuoco = caso[2]
		var quanto: float = 0.0
		for i: int in 90:
			if not caso[2] and i == 1:
				(lui.pilota as PilotaIA).colpito(io.id)
			b.passo(comandi)
			b.passo_n += 1
			quanto = maxf(quanto, prima.angle_to(lui.avanti()))
		nota("%s: %.0f gradi in 1,5 s" % [caso[0], rad_to_deg(quanto)])
		verifica(quanto > deg_to_rad(20.0), "%s: scarta subito (%.0f gradi)" % [caso[0], rad_to_deg(quanto)])
