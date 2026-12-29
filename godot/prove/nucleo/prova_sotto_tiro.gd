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
		var c: ComandiVolo = chi.decidi(b)
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		if spara_da < 0.0 and c.fuoco:
			spara_da = b.secondi()
			prima = a.vel.normalized()
		if spara_da >= 0.0 and b.secondi() - spara_da < 2.0:
			piega = maxf(piega, rad_to_deg(a.vel.normalized().angle_to(prima)))
		minimo = minf(minimo, a.pos.distance_to(io.pos))
		var q: DuelloVicino.Duellante = b.vicino.duellanti.get(a.id)
		if q != null and q.fase == DuelloVicino.Fase.FINESTRA and b.secondi() - da > 3.0:
			davanti += 1
			svelto += int(a.tas > io.tas + 3.0)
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
	verifica(svelto * 10 <= davanti, "chi sta davanti va più svelto di chi gioca per %d passi su %d" % [svelto, davanti])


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


## ogni figura dei dati si può eseguire: ha i tratti, ogni tratto finisce, i caratteri nominano solo figure che esistono
func prova_le_figure_sono_scritte_bene() -> void:
	var d: Dictionary = Battaglia.new().vicino.dati
	if d.is_empty():
		var x: DuelloVicino = DuelloVicino.new()
		x.prepara()
		d = x.dati
	var figure: Dictionary = d["manovre"]
	for nome: String in figure:
		if nome == "nota":
			continue
		for t: Dictionary in figure[nome]["tratti"]:
			verifica(t.has("gradi") or t.has("rolla") or t.has("s"), "%s: un tratto senza fine" % nome)
	for nome: String in d["rovesci"]:
		verifica(figure.has(nome), "rovescio sconosciuto: " + nome)
	for chi: String in d["caratteri"]:
		if chi != "nota":
			for nome: String in d["caratteri"][chi]:
				verifica(nome == "attacca" or figure.has(nome), "%s vuole una figura che non c'è: %s" % [chi, nome])
