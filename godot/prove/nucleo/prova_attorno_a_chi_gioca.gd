extends "res://prove/nucleo/base_battaglia.gd"
## 22/12, Davide: «maggiore esperienza di gioco per l'inseguimento, più caos, più movimento». La battaglia sta attorno a chi gioca:
## qualcuno gli taglia la strada, il compagno combatte e poi torna in ala, chi manovra non se ne va a chilometri. E nessuno lo tocca.
## Le soglie stanno ben sotto le misure (scritte accanto).

const SEMI: Array[int] = [1, 2, 3, 4]
const DA: float = 15.0          ## s: prima i nemici stanno ancora arrivando
const A: float = 65.0


## due amici e sei Zero attorno a chi gioca col pollice.
## {incroci: al minuto, vuoto: % di tempo senza nemici entro 1500 m, vicino: m, tagli, davanti: tagli passati bene}
func _mischia(accesa: bool) -> Dictionary:
	var r: Dictionary = {"incroci": 0.0, "vuoto": 0.0, "vicino": INF, "tagli": 0, "davanti": 0, "passi": 0}
	for seme: int in SEMI:
		var m: Dictionary = VoloLibero.dati({"quanti": 6, "difficolta": "medio"})
		m["senza_danni"] = true
		m["gruppi"][0]["quanti"] = 2
		var b: Battaglia = _apri(m, seme)
		_senza_duello(b)      # i caccia nel duello non fanno tagli: si guarda chi non ci è ancora dentro
		b.mischia.accesa = accesa
		var chi: Pollice = Pollice.new()
		chi._caso = Caso.new(900 + seme)
		var prima: Dictionary[int, Vector3] = {}
		var visto: Dictionary[int, float] = {}
		var taglia: Dictionary[int, float] = {}
		while b.secondi() < A and not b.finita:
			b.eventi.clear()
			var c: ComandiVolo = chi.decidi(b)
			c.fuoco = false
			c.fuoco_automatico = true
			b.passo(c)
			b.passo_n += 1
			if b.secondi() < DA:
				continue
			var io: Aereo = b.giocatore
			var nemici: int = 0
			for a: Aereo in b.aerei:
				if a == io or not a.vivo:
					continue
				var d: Vector3 = a.pos - io.pos
				var l: float = maxf(d.length(), 0.1)
				var u: Vector3 = d / l
				var fronte: float = u.dot(io.avanti())
				r["vicino"] = minf(r["vicino"], l)
				nemici += int(a.squadra != io.squadra and l < 1500.0)
				# un incrocio: vicino, nel quadro, e si sposta svelto
				if l < 500.0 and fronte > 0.6 and prima.has(a.id) and (u - prima[a.id]).length() * 60.0 > 0.45 and b.secondi() - visto.get(a.id, -9.0) > 3.0:
					r["incroci"] += 1.0
					visto[a.id] = b.secondi()
				prima[a.id] = u
				if (a.pilota as PilotaIA).manovra == Manovre.Tipo.TAGLIO:
					taglia[a.id] = minf(taglia.get(a.id, INF), l if fronte > 0.0 else INF)
				elif taglia.has(a.id):
					r["tagli"] += 1
					r["davanti"] += int(taglia[a.id] < 300.0)
					taglia.erase(a.id)
			r["vuoto"] += float(nemici == 0)
			r["passi"] += 1
	r["incroci"] *= 3600.0 / r["passi"]
	r["vuoto"] *= 100.0 / r["passi"]
	return r


func prova_c_e_movimento() -> void:
	var si: Dictionary = _mischia(true)
	var no: Dictionary = _mischia(false)
	nota("con: %s" % si)
	nota("senza: %s" % no)
	uguale(no["tagli"], 0, "spenta non fa niente")
	verifica(si["incroci"] >= 7.0, "almeno sette incroci al minuto davanti a chi gioca")
	verifica(si["vuoto"] <= 25.0, "il cielo resta vuoto al massimo un quarto del tempo")
	verifica(si["tagli"] >= 6 and si["davanti"] * 2 >= si["tagli"], "chi taglia la strada passa davvero davanti")
	verifica(si["vicino"] > 9.0, "nessuno passa così vicino da toccarlo")


## il compagno in ala: con dei nemici lì si stacca e ne attacca uno, non se ne va lontano, e quando è finita torna
func prova_il_compagno_combatte_e_torna() -> void:
	var b: Battaglia = _apri(_missione([
		_gruppo("ala", "f6f", "usa", 1, [-60, 3000, 60], 0, {"tipo": "segui", "capo": "giocatore"}, {"esperienza": "veterano"}),
		_gruppo("loro", "a6m", "giappone", 2, [300, 3100, -1100], 180, {"tipo": "pattuglia", "centro": "giocatore", "raggio_m": 900, "ingaggia_m": 0}),
	], {"senza_danni": true}))
	var ala: Aereo = b.gruppi[&"ala"].membri[0]
	var staccato: bool = false
	var lontano: float = 0.0
	var fermi: ComandiVolo = ComandiVolo.new()
	for i: int in 40 * 60:
		b.eventi.clear()
		b.passo(fermi)
		b.passo_n += 1
		staccato = staccato or (ala.pilota as PilotaIA).libero
		lontano = maxf(lontano, ala.pos.distance_to(b.giocatore.pos))
	verifica(staccato, "con i nemici lì attorno lascia l'ala e combatte")
	verifica(lontano < 2400.0, "ma non se ne va lontano: %.0f m" % lontano)
	for a: Aereo in b.gruppi[&"loro"].membri:
		a.vivo = false
	_vola(b, 40.0)
	verifica(not (ala.pilota as PilotaIA).libero, "senza più nemici torna in ala")
	verifica(ala.pos.distance_to(b.giocatore.pos) < 400.0, "e ci arriva: %.0f m" % ala.pos.distance_to(b.giocatore.pos))


## chi si insegue non scappa e basta: in tredici secondi cambia quota, qualunque numero gli sia toccato
func prova_la_preda_cambia_quota() -> void:
	for quale: int in 4:
		var b: Battaglia = _apri(_missione([_gruppo("loro", "a6m", "giappone", 4, [0, 3000, -350], 0, {"tipo": "rotta", "punti": [[0, 3000, -9000]], "poi": "gira"})]))
		_senza_duello(b)
		var a: Aereo = b.gruppi[&"loro"].membri[quale]
		var p: PilotaIA = a.pilota as PilotaIA
		var su: float = -INF
		var giu: float = INF
		_vola(b, 1.0)
		Manovre.avvia(p, a, Manovre.Tipo.DANZA)
		for i: int in 12 * 60:
			p.tempo += 1.0 / 60.0
			Manovre._danza(p, a, i / 60.0, a.pos.y, VoloLontano.vel_crociera(a.tipo))
			a.modello.passo(a, 1.0 / 60.0, b.mondo)
			su = maxf(su, a.pos.y)
			giu = minf(giu, a.pos.y)
		verifica(su - giu > 60.0, "la figura %d cambia quota: %.0f m" % [quale, su - giu])


## il «Realistico» resta com'era, e la copia di una mischia a metà va avanti uguale
func prova_realistico_e_copia() -> void:
	var m: Dictionary = VoloLibero.dati({"quanti": 4})
	m["volo"] = {"profilo": "realistica"}
	var r: Battaglia = _apri(m)
	_vola(r, 20.0)
	for a: Aereo in r.aerei:
		if a.pilota != null:
			verifica((a.pilota as PilotaIA).centro == null and (a.pilota as PilotaIA).manovra != Manovre.Tipo.TAGLIO, "col volo fisico nessuno gli taglia la strada")
	var b: Battaglia = _apri(VoloLibero.dati({"quanti": 4}), 5)
	var c: Battaglia = null
	for i: int in 40 * 60:
		_vola(b, 1.0 / 60.0)
		if b.aerei.any(func(a: Aereo) -> bool: return a.pilota != null and (a.pilota as PilotaIA).manovra == Manovre.Tipo.TAGLIO):
			c = b.istantanea() as Battaglia
			break
	verifica(c != null, "in quaranta secondi qualcuno taglia la strada")
	if c != null:
		_vola(b, 15.0)
		_vola(c, 15.0)
		uguale(_impronta(c), _impronta(b), "la copia fatta a metà di un taglio va avanti uguale")
