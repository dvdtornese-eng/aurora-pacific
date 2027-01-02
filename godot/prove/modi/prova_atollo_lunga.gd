extends Prova
## Venti minuti di Battaglia aperta sulla mappa del 29/12: navi, isole e sbarchi tutti nel mezzo. Davide: «tutte queste cose le devi spostare più nel mezzo,
## tutto più vicino», «le navi devono stare in acqua». A parte da prova_atollo.gd: è una partita sola, ma lunga

const MINUTI: float = 20.0
const FONDO: float = -4.0              ## m: sotto una nave ci sta sempre almeno tanta acqua
const VUOTO_MAX: float = 20.0          ## s: mai di più senza un nemico entro Infinita.ADDOSSO
const STRETTO: float = 700.0           ## m: per metà del tempo il nemico più vicino è qui dentro («li voglio più vicini», Davide, 29/12)
const FRA_LORO: float = 250.0          ## m: un cacciatorpediniere può andare a silurare un trasporto, ma nessuno si viene addosso
const IN_ARIA_MIN: int = 8             ## aerei in volo: la battaglia non si spegne mai


func prova_venti_minuti_sulla_mappa_nuova() -> void:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": 21, "computer": false})
	m["difficolta"] = "medio"
	m["senza_danni"] = true
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 21)
	var chi: PilotaFinto = PilotaFinto.new()
	var secche: Dictionary[StringName, String] = {}
	var a_terra: Dictionary[StringName, Dictionary] = {&"sbarcati": {}, &"sbarcati_usa": {}}
	var da: float = 0.0
	var vuoto: float = 0.0
	var sguardi: int = 0
	var stretti: int = 0
	var fra: float = INF
	var chi_due: String = ""
	var fuori: float = 0.0
	var pochi: int = 99
	var area: Dictionary = m["area"]
	var centro: Vector3 = Vector3(area["centro"][0], 0.0, area["centro"][1])
	while b.secondi() < MINUTI * 60.0 and not b.finita:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
		if b.passo_n % 15 != 0:
			continue
		var primo: float = INF
		for a: Aereo in b.aerei:
			if a.vivo and a.squadra != b.giocatore.squadra:
				primo = minf(primo, a.pos.distance_to(b.giocatore.pos))
		if primo < Infinita.ADDOSSO:
			da = b.secondi()
		sguardi += 1
		stretti += int(primo < STRETTO)
		vuoto = maxf(vuoto, b.secondi() - da)
		if b.passo_n % 60 != 0:
			continue
		for n: Nave in b.navi:
			if not n.vivo or n.affonda:
				continue
			if b.mondo.fondale(n.pos.x, n.pos.z) > FONDO and not secche.has(n.nome):
				secche[n.nome] = "%.0f s [%d, %d]" % [b.secondi(), n.pos.x, n.pos.z]
			fuori = maxf(fuori, Compiti.piano(n.pos, centro))
			for x: Nave in b.navi:
				if x.vivo and not x.affonda and n.squadra < x.squadra and not n.immersa() and not x.immersa() and Compiti.piano(n.pos, x.pos) < fra:
					fra = Compiti.piano(n.pos, x.pos)
					chi_due = "%s e %s a %.0f s" % [n.nome, x.nome, b.secondi()]
		for x: Veicolo in b.schiera.veicoli:
			if a_terra.has(x.squadra_agenti):
				a_terra[x.squadra_agenti][x.id] = true
		if b.secondi() > 30.0:
			pochi = mini(pochi, b.infinita.in_aria(b))
	nota("nemico entro 700 m per il %d%% del tempo, vuoto più lungo %.1f s, flotte a %.0f m al minimo, in volo mai meno di %d, sbarcati %d e %d" % [stretti * 100 / sguardi, vuoto, fra, pochi, a_terra[&"sbarcati"].size(), a_terra[&"sbarcati_usa"].size()])
	verifica(not b.finita and b.giocatore.vivo, "dopo %d minuti si gioca ancora" % int(MINUTI))
	uguale(secche, {} as Dictionary[StringName, String], "ogni nave resta sempre in acqua profonda")
	verifica(fuori < float(area["raggio_m"]), "e dentro i confini (%.1f km dal centro)" % (fuori / 1000.0))
	verifica(fra > FRA_LORO, "le due flotte non si vengono addosso (%.0f m, %s)" % [fra, chi_due])
	verifica(vuoto <= VUOTO_MAX, "mai più di %d s senza un nemico vicino (%.1f)" % [int(VUOTO_MAX), vuoto])
	verifica(stretti * 2 >= sguardi, "per metà del tempo il nemico più vicino è entro %d m (%d%%)" % [int(STRETTO), stretti * 100 / sguardi])
	verifica(pochi >= IN_ARIA_MIN, "in cielo c'è sempre qualcuno (%d aerei)" % pochi)
	for chi_sbarca: StringName in a_terra:
		verifica(a_terra[chi_sbarca].size() >= 3, "%s: gli sbarchi arrivano a terra (%d mezzi)" % [chi_sbarca, a_terra[chi_sbarca].size()])
