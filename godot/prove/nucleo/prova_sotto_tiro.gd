extends Prova
## Battaglia aperta: chi viene inseguito e mitragliato reagisce subito, qualunque aereo sia; chi combatte da vicino resta raggiungibile.

const SEMI: Array[int] = [1, 2]
const PIEGA_MIN: float = 20.0       ## gradi di rotta cambiati nei primi due secondi
const SECONDI: float = 14.0


## si mette chi gioca 420 m dietro a un nemico di quel ruolo e lo si fa inseguire e sparare da un pilota finto
func _caccia(b: Battaglia, ruolo: StringName, visti: Dictionary[int, bool]) -> Dictionary:
	var io: Aereo = b.giocatore
	var a: Aereo = null
	for x: Aereo in b.aerei:
		if x.vivo and not x.a_terra and x.squadra != io.squadra and x.ruolo == ruolo and not visti.has(x.id) and not x.modello is Rullaggio \
				and x.carrello < 0.05 and x.pos.y > 60.0 and (a == null or x.pos.distance_to(io.pos) < a.pos.distance_to(io.pos)):
			a = x
	if a == null:
		return {}
	visti[a.id] = true
	var f: Vector3 = Vector3(a.vel.x, 0.0, a.vel.z).normalized()
	io.metti(a.pos - f * 420.0 + Vector3.UP * 20.0, f, 95.0)
	io.assetto_volo = Quaternion(0.0, 0.0, 0.0, 0.0)
	(io.modello as VoloArcade).inizia(io)
	var basso: bool = a.pos.y < 250.0        # sul mare il pilota finto pensa a non cadere, non a inseguire
	var chi: Pollice = Pollice.new()
	chi.preda = a
	var prima: Vector3 = a.vel.normalized()
	var spara_da: float = -1.0
	var piega: float = 0.0
	var minimo: float = INF
	var svelto: int = 0
	var davanti: int = 0
	var da: float = b.secondi()
	while b.secondi() - da < SECONDI and a.vivo and not b.finita:
		chi.preda = a          # il pilota finto ogni tre secondi ne sceglie un altro della stessa formazione
		var c: ComandiVolo = chi.decidi(b)
		# va come lui: la distanza si recupera col TURBO quando lo si ha davanti, e tagliando le curve a velocità normale
		c.emergenza = not basso and a.pos.distance_to(io.pos) > 200.0 and (a.pos - io.pos).normalized().dot(io.avanti()) > 0.94
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		# vicino al mare il pilota finto tira su e spara a vuoto: conta solo quando mira davvero lui
		if spara_da < 0.0 and c.fuoco and (a.pos - io.pos).normalized().dot(io.avanti()) > 0.975:
			spara_da = b.secondi()
			prima = a.vel.normalized()
		if spara_da >= 0.0 and b.secondi() - spara_da < 2.0:
			piega = maxf(piega, rad_to_deg(a.vel.normalized().angle_to(prima)))
		minimo = minf(minimo, a.pos.distance_to(io.pos))
		var q: DuelloVicino.Duellante = b.vicino.duellanti.get(a.id)
		if q != null and q.fase == DuelloVicino.Fase.FINESTRA and b.secondi() - da > 3.0:
			davanti += 1
			svelto += int(a.tas > Inseguimento._crociera(io) + 4.0 and a.vel.y > -8.0)      # in discesa si corre tutti
	return {"piega": piega, "sparato": spara_da >= 0.0 and (b.secondi() - spara_da > 1.5 or a.vivo), "minimo": minimo, "vivo": a.vivo, "davanti": davanti, "svelto": svelto, "tipo": a.tipo, "basso": basso}


func prova_nessuno_tira_dritto_sotto_tiro() -> void:
	var provati: int = 0
	var davanti: int = 0
	var svelto: int = 0
	for seme: int in SEMI:
		var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": seme})
		m["difficolta"] = "medio"
		m["senza_danni"] = true
		var b: Battaglia = Battaglia.new()
		b.prepara(m, seme)
		var visti: Dictionary[int, bool] = {}
		for i: int in 1200:
			b.eventi.clear()
			b.passo(ComandiVolo.new())
			b.passo_n += 1
		for ruolo: StringName in [&"caccia", &"picchiatore", &"silurante", &"bombardiere"]:
			var e: Dictionary = _caccia(b, ruolo, visti)
			if e.is_empty() or not e["sparato"]:
				continue
			provati += 1
			davanti += int(e["davanti"])
			svelto += int(e["svelto"])
			verifica(float(e["piega"]) >= PIEGA_MIN, "seme %d, %s sotto tiro: in due secondi gira di soli %.0f gradi" % [seme, e["tipo"], e["piega"]])
			verifica(not e["vivo"] or e["basso"] or float(e["minimo"]) < 220.0, "seme %d, %s: in %d s non lo si raggiunge (%.0f m)" % [seme, e["tipo"], int(SECONDI), e["minimo"]])
	verifica(provati >= 5, "provati solo %d aerei" % provati)
	verifica(svelto * 10 <= davanti, "chi sta davanti va più svelto della crociera di chi gioca per %d passi su %d" % [svelto, davanti])


## chi va a cercare i nemici ne ha sempre uno addosso, lo vede e può sparargli; da vicino il suo aereo non si mette da solo al passo loro
func prova_chi_cerca_un_nemico_lo_trova() -> void:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": 2})
	m["difficolta"] = "medio"
	m["senza_danni"] = true
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 2)
	var chi: Pollice = Pollice.new()
	var da: float = 0.0
	var prima: int = -1
	var guardati: int = 0
	var vicini: int = 0
	var vuoto: float = 0.0
	var vuoto_max: float = 0.0
	var urti: int = 0
	var piano: float = INF
	var turbo: float = INF
	while b.secondi() < 90.0 and not b.finita:
		var io: Aereo = b.giocatore
		if chi.preda == null or not chi.preda.vivo or b.secondi() - da > 25.0:
			var voto: float = INF
			chi.preda = null
			for a: Aereo in b.aerei:
				var d: float = a.pos.distance_to(io.pos)
				if a.vivo and not a.a_terra and a.squadra != io.squadra and not a.modello is Rullaggio and a.pos.y > 120.0 and a.id != prima and d < voto:
					voto = d
					chi.preda = a
			prima = chi.preda.id if chi.preda != null else -1
			da = b.secondi()
		var c: ComandiVolo = chi.decidi(b)
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		for e: Evento in b.eventi:
			urti += int(e.tipo == Evento.Tipo.COLLISIONE and (e.chi == io.id or e.da == io.id))
		var volo: VoloArcade = io.modello as VoloArcade
		if b._davanti >= 0 and b.aereo_di(b._davanti) != null and b.aereo_di(b._davanti).pare_nemico(io):
			piano = minf(piano, volo.accanto - volo.crociera())
			turbo = minf(turbo, volo.tetto_turbo)
		if b.passo_n % 15 != 0 or b.secondi() < 15.0:
			continue
		var primo: float = INF
		for a: Aereo in b.aerei:
			if a.vivo and not a.a_terra and a.squadra != io.squadra:
				primo = minf(primo, a.pos.distance_to(io.pos))
		guardati += 1
		vicini += int(primo < 400.0)
		vuoto = 0.0 if primo < 700.0 else vuoto + 0.25
		vuoto_max = maxf(vuoto_max, vuoto)
	nota("un nemico entro 400 m per il %d%% del tempo, il vuoto più lungo %.0f s" % [vicini * 100 / guardati, vuoto_max])
	verifica(vicini * 10 >= guardati * 6, "ha un nemico entro 400 m solo per il %d%% del tempo" % (vicini * 100 / guardati))
	verifica(piano < INF and turbo == INF, "dietro a un nemico il TURBO è limitato (%.0f m/s)" % turbo)
	verifica(piano > -0.5, "dietro a un nemico l'aereo di chi gioca rallenta da solo di %.0f m/s" % -piano)
	verifica(urti <= 2, "in 90 s si va addosso a un nemico %d volte" % urti)
	verifica(vuoto_max <= 15.0, "resta senza nessuno attorno per %.0f s" % vuoto_max)


## il nemico del duello è un aereo come quello di chi gioca: stessa velocità, stessa virata, al massimo due strappi rapidi; resta nel quadro, e
## quando ha il mirino addosso cambia direzione
func prova_vola_come_chi_gioca() -> void:
	var b: Battaglia = _dentro_il_duello(1)
	var chi: Pollice = Pollice.new()
	var rotte: Dictionary[int, Array] = {}
	var ultimo: Dictionary[int, int] = {}
	var piu_girato: float = 0.0
	var somma: float = 0.0
	var veloci: float = 0.0
	var campioni: int = 0
	var visti: int = 0
	var guardati: int = 0
	var puntato: Dictionary[int, int] = {}
	var puntato_max: int = 0
	var strappi: int = 0
	var distanze: Array[float] = []        # di quello che chi gioca insegue, quando lo ha davanti e nel quadro
	while b.secondi() < 70.0 and not b.finita:
		var io: Aereo = b.giocatore
		chi.preda = b.aereo_di(b.vicino.primo) if b.vicino.primo >= 0 else null
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
		var suo: float = Inseguimento._crociera(io)
		for id: int in b.vicino.duellanti:
			var a: Aereo = b.aereo_di(id)
			var q: DuelloVicino.Duellante = b.vicino.duellanti[id]
			strappi = maxi(strappi, q.rapide)
			var sotto: bool = q.fase == DuelloVicino.Fase.FINESTRA and q.sotto > 0
			puntato[id] = puntato.get(id, 0) + 1 if sotto else 0
			puntato_max = maxi(puntato_max, puntato[id])
			if b.passo_n % 6 != 0:
				continue
			if b.passo_n - ultimo.get(id, -100) > 6:
				rotte.erase(id)
			ultimo[id] = b.passo_n
			var h: Array = rotte.get_or_add(id, [])
			h.append(a.avanti())
			if h.size() > 20:
				h.pop_front()
				piu_girato = maxf(piu_girato, rad_to_deg((h[0] as Vector3).angle_to(a.avanti())))
			campioni += 1
			somma += a.tas / suo
			veloci += float(a.tas > suo * 1.12)
		if b.passo_n % 6 == 0 and not b.vicino.duellanti.is_empty():
			guardati += 1
			if chi.preda != null and chi.preda.vivo and b.vicino.duellanti.has(chi.preda.id):
				var verso: Vector3 = chi.preda.pos - io.pos
				if verso.normalized().dot(io.avanti()) > 0.8 and chi.preda.avanti().dot(io.avanti()) > 0.0 and verso.length() < 400.0:
					distanze.append(verso.length())
			for id: int in b.vicino.duellanti:
				var l: Vector3 = io.assetto_volo.inverse() * (b.aereo_di(id).pos - io.pos)
				if l.z < 0.0 and absf(l.x) < -0.84 * l.z and absf(l.y) < -0.404 * l.z and l.length() < 600.0:      # il quadro del telefono di lato
					visti += 1
					break
	nota("velocità %d%% di quella di chi gioca, in 2 s gira al massimo %.0f gradi, nel quadro il %d%% del tempo, mirino addosso al massimo %.1f s" % \
			[int(somma * 100.0 / campioni), piu_girato, visti * 100 / guardati, puntato_max * Battaglia.DT])
	verifica(somma > 0.88 * campioni and somma < 1.04 * campioni, "vola al %d%% della velocità di chi gioca" % int(somma * 100.0 / campioni))
	verifica(veloci < 0.05 * campioni, "corre più di chi gioca nel %d%% dei casi" % int(veloci * 100.0 / campioni))
	verifica(piu_girato < 150.0, "in 2 secondi gira di %.0f gradi" % piu_girato)
	verifica(strappi <= 2, "%d strappi rapidi in un duello" % strappi)
	verifica(visti * 100 >= guardati * 60, "chi gioca ne ha uno nel quadro solo per il %d%% del tempo" % (visti * 100 / guardati))
	verifica(puntato_max * Battaglia.DT < 3.0, "col mirino addosso non cambia direzione per %.1f s" % (puntato_max * Battaglia.DT))
	# vicino, ma non addosso
	distanze.sort()
	verifica(distanze.size() > 100, "inseguito da vicino solo per %d sguardi" % distanze.size())
	var addosso: int = distanze.filter(func(m: float) -> bool: return m < 60.0).size()
	nota("inseguito a %.0f m, sotto i 60 m il %d%% del tempo" % [distanze[distanze.size() / 2], addosso * 100 / distanze.size()])
	verifica(distanze[distanze.size() / 2] > 93.0 and distanze[distanze.size() / 2] < 140.0, "inseguito sta a %.0f m" % distanze[distanze.size() / 2])
	verifica(addosso * 100 < distanze.size() * 3, "chi gioca gli finisce addosso il %d%% del tempo" % (addosso * 100 / distanze.size()))


## col FRENO e col TURBO di chi gioca il nemico non cambia velocità
func prova_freno_e_turbo_sono_solo_suoi() -> void:
	for turbo: bool in [false, true]:
		var b: Battaglia = _dentro_il_duello(2)
		var chi: Pollice = Pollice.new()
		var somma: float = 0.0
		var quanti: int = 0
		for i: int in 900:
			chi.preda = b.aereo_di(b.vicino.primo) if b.vicino.primo >= 0 else null
			var c: ComandiVolo = chi.decidi(b)
			c.emergenza = turbo
			c.freno = not turbo
			c.fuoco = false
			b.eventi.clear()
			b.passo(c)
			b.passo_n += 1
			for id: int in b.vicino.duellanti:
				if i > 180:
					somma += b.aereo_di(id).tas / Inseguimento._crociera(b.giocatore)
					quanti += 1
		verifica(quanti > 0 and absf(somma / maxi(quanti, 1) - 0.96) < 0.1, "con %s il nemico va al %d%% della crociera di chi gioca" % ["TURBO" if turbo else "FRENO", int(somma * 100.0 / maxi(quanti, 1))])


## più è bravo più è pericoloso, mai più agile di chi gioca
func prova_piu_difficile_piu_pericoloso() -> void:
	var x: DuelloVicino = DuelloVicino.new()
	x.prepara()
	var n: Dictionary = x.dati["duello"]
	for i: int in 3:
		for nome: String in ["errore_mira", "accorge_s", "turno_ogni_s"]:
			verifica(float(n[nome][i + 1]) < float(n[nome][i]), "%s non scende dal livello %d al %d" % [nome, i, i + 1])
		for nome: String in ["attacca_s", "in_coda_p"]:
			verifica(float(n[nome][i + 1]) > float(n[nome][i]), "%s non sale dal livello %d al %d" % [nome, i, i + 1])
	for p: float in x.dati["volo"]["parte"]:
		verifica(p <= 1.0, "un nemico vira più stretto di chi gioca: %.2f" % p)
	for p: float in x.dati["volo"]["rollio"]:
		verifica(p <= 5.72, "un nemico rolla più in fretta di chi gioca: %.2f" % p)


## la Battaglia aperta dopo i primi 12 secondi, danni spenti
func _dentro_il_duello(seme: int) -> Battaglia:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": seme})
	m["difficolta"] = "medio"
	m["senza_danni"] = true
	var b: Battaglia = Battaglia.new()
	b.prepara(m, seme)
	var chi: Pollice = Pollice.new()
	while b.secondi() < 12.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	return b


## ogni figura dei dati si può eseguire: ha i tratti, ogni tratto finisce, i caratteri nominano solo figure che esistono
func prova_le_figure_sono_scritte_bene() -> void:
	var d: Dictionary = Battaglia.new().vicino.dati
	if d.is_empty():
		var x: DuelloVicino = DuelloVicino.new()
		x.prepara()
		d = x.dati
	var figure: Dictionary = d["manovre"]
	for nome: String in figure:
		if nome.begins_with("nota"):
			continue
		for t: Dictionary in figure[nome]["tratti"]:
			verifica(t.has("gradi") or t.has("rolla") or t.has("s"), "%s: un tratto senza fine" % nome)
	for nome: String in d["rovesci"]:
		verifica(figure.has(nome), "rovescio sconosciuto: " + nome)
	for chi: String in d["caratteri"]:
		if chi != "nota":
			for nome: String in d["caratteri"][chi]:
				verifica(figure.has(nome), "%s vuole una figura che non c'è: %s" % [chi, nome])
