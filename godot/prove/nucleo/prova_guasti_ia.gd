extends "res://prove/nucleo/base_battaglia.gd"
## I difetti dei piloti del computer trovati dal controllo del 22/12, uno per uno: nessuno di questi faceva fallire una prova.

const DT: float = 1.0 / 60.0


func _solo(id: int, tipo: StringName, squadra: int, p: Vector3, verso: Vector3, v: float) -> Aereo:
	var a: Aereo = Aereo.new()
	a.id = id
	a.tipo = tipo
	a.squadra = squadra
	a.metti(p, verso, v)
	return a


## chi viene colpito sa subito da chi, anche nei primi secondi della missione
func prova_colpito_nei_primi_secondi() -> void:
	for quando: float in [1.0, 5.0, 15.0]:
		var a: Aereo = _solo(3, &"f4f", Aereo.USA, Vector3(0, 2000, 0), Vector3.FORWARD, 95.0)
		var p: PilotaIA = PilotaIA.new(a, 0, 5)
		p.tempo = quando
		p.colpito(4)
		verifica(p._visto[4] >= 0.0, "colpito dopo %.0f s: sa chi è stato" % quando)
		verifica(quando < 3.0 or quando - p._visto[4] >= p.profilo.t_reazione, "e reagisce già (dopo %.0f s)" % quando)


## con un nemico in coda il gregario esce dalla formazione e ci resta fuori: non entra ed esce ogni mezzo secondo
func prova_il_gregario_decide_una_volta() -> void:
	var cambi: int = 0
	var fuori: int = 0
	for seme: int in 4:
		var b: Battaglia = _apri(_missione([
				_gruppo("g", "f4f", "usa", 2, [0, 2500, -9000], 0, {"tipo": "rotta", "punti": [[0, 2500, -90000]], "poi": "gira"}, {"formazione": "sezione", "esperienza": "veterano"}),
				_gruppo("n", "a6m", "giappone", 1, [40, 2520, -8580], 0, {"tipo": "attacca", "gruppi": ["g"]}, {"esperienza": "veterano"})]), 20 + seme)
		var a: Aereo = b.gruppi[&"g"].membri[1]
		var p: PilotaIA = a.pilota as PilotaIA
		var prima: bool = p.libero
		for k: int in 60 * 25:
			_vola(b, 0.017)
			if not a.vivo:
				break
			cambi += int(p.libero != prima)
			prima = p.libero
			fuori += int(p.libero)
	nota("in quattro agguati di 25 s: %.0f s fuori formazione, %d cambi" % [fuori / 60.0, cambi])
	verifica(fuori > 60, "chi ha un nemico in coda esce")
	verifica(cambi <= 16, "e non cambia idea di continuo: %d cambi in quattro agguati" % cambi)


## chi è rimasto lontano ritrova il suo capo, non l'amico più vicino
func prova_ritrova_il_capo() -> void:
	var b: Battaglia = _apri(_missione([_gruppo("g", "a6m", "giappone", 4, [0, 1500, -9000], 0, {"tipo": "libero"}, {"esperienza": "veterano"})]), 3)
	_senza_duello(b)
	var m: Array[Aereo] = b.gruppi[&"g"].membri
	for i: int in [1, 2, 3]:
		m[i].metti(Vector3(2200.0, 1500.0, -9000.0 + 200.0 * i), Vector3.RIGHT, 95.0)
	_vola(b, 40.0)
	for i: int in [1, 2, 3]:
		var d: float = (m[i].pos - m[0].pos).length()
		verifica(d < 500.0, "il numero %d è a %.0f m dal capo dopo quaranta secondi" % [i + 1, d])


## anche un relitto che cade si schiva
func prova_si_schivano_i_relitti() -> void:
	var sagome: Sagome = Sagome.new()
	var armi: Armi = Armi.new()
	for vivo: bool in [true, false]:
		var a: Aereo = _solo(1, &"f4f", Aereo.USA, Vector3(0, 2000, 0), Vector3.FORWARD, 90.0)
		var o: Aereo = _solo(2, &"f4f", Aereo.USA, Vector3(2, 2000, -120), Vector3.BACK, 60.0)
		Danni.prepara(o, sagome, armi)
		o.vivo = vivo
		verifica(Formazione.evita(a, [a, o], 11.0) > 0.0, "si scansa da chi gli viene addosso%s" % ("" if vivo else ", anche se è un relitto"))
		(o.danni as Danni).stato = Danni.Stato.ESPLOSO
		if not vivo:
			uguale(Formazione.evita(a, [a, o], 11.0), 0.0, "ma non da chi è già esploso")


## finita la velocità un aereo non resta appeso a salire
func prova_nessuno_resta_appeso() -> void:
	var mare: MondoSim = MondoSim.new()
	for tipo: StringName in [&"a6m", &"f4f", &"f6f", &"b17", &"g4m"]:
		var a: Aereo = _solo(1, tipo, Aereo.USA, Vector3(0, 2000, 0), Vector3.FORWARD, VoloLontano.vel_massima(tipo))
		a.modello = VoloLontano.new()
		var minima: float = VoloLontano.scheda(tipo)[5]
		var appeso: float = 0.0
		for k: int in 60 * 60:
			a.intento.dir = Vector3(0.0, 0.8, -0.6)
			a.intento.vel = VoloLontano.vel_limite(tipo)
			a.intento.virata_max = 1.3
			a.modello.passo(a, DT, mare)
			if a.tas <= minima + 0.01 and a.vel.y > 1.25 * VoloLontano.salita(tipo, a.pos.y) + 1.0:
				appeso += DT
		verifica(appeso < 1.5, "%s: %.1f s a velocità minima salendo più di quanto regga il motore" % [tipo, appeso])


## col volo realistico chi arriva forte sull'acqua si schianta, non ci scivola sopra
func prova_l_acqua_non_e_una_pista() -> void:
	var mare: MondoSim = MondoSim.new()
	for caso: Array in [[-20.0, true], [-1.0, false]]:
		var a: Aereo = _solo(1, &"f4f", Aereo.USA, Vector3(0, 0.6, 0), Vector3.FORWARD, 60.0)
		a.vel = Vector3(0.0, caso[0], -60.0)
		Danni.prepara(a, Sagome.new(), Armi.new())
		var volo: VoloFisico = VoloFisico.new()
		a.modello = volo
		volo.passo(a, DT, mare)
		if a.pos.y > 0.0:
			volo.passo(a, DT, mare)
		(a.danni as Danni).passo(a, DT, Eventi.new(), Caso.new(1), mare)
		if caso[1]:
			uguale((a.danni as Danni).stato, Danni.Stato.SCHIANTATO, "a 20 m/s di discesa è uno schianto")


## le formazioni conoscono il terreno della loro partita
func prova_le_formazioni_vedono_i_monti() -> void:
	var b: Battaglia = _apri(_missione([_gruppo("g", "f4f", "usa", 3, [0, 2500, -9000], 0, {"tipo": "libero"})]))
	verifica(is_same(b.gruppi[&"g"].sq.mondo, b.mondo), "lo stesso mondo")
	verifica(is_same((b.istantanea() as Battaglia).gruppi[&"g"].sq.mondo, b.mondo) or (b.istantanea() as Battaglia).gruppi[&"g"].sq.mondo != null, "anche nella copia")
