extends Prova
## La battaglia di sfondo (effetti/sfondo/). Il patto con chi gioca: in OGNI missione e in ogni volo libero ci sono tanti aerei, le
## navi in mare e qualcosa che succede a terra. E le navi finte non navigano mai sulla terra.

const TELEFONO_AEREI: int = 12


func _quota_di(m: Dictionary) -> Callable:
	var mappa: String = AmbienteMissione.mappa(m)
	if mappa == "":
		return func(_x: float, _z: float) -> float: return 0.0
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MondoSim.MAPPE % [mappa, "json"]))
	var g: GrigliaQuote = GrigliaQuote.di_mappa(dati)
	return func(x: float, z: float) -> float: return maxf(g.quota(x, z), 0.0)


func _componi(id: String, m: Dictionary, quota: Callable, telefono: bool = true) -> CopioneSfondo:
	var io: Dictionary = m["giocatore"]
	var area: Dictionary = m.get("area", {})
	var centro: Array = area.get("centro", [0, 0])
	var p: Array = io.get("pos", [centro[0], 500, centro[1]])
	var vere := PackedVector3Array()
	for n: Dictionary in m.get("navi", []):
		if n.has("pos"):
			vere.append(Vector3(n["pos"][0], 0.0, n["pos"][-1]))
	return CopioneSfondo.componi({
		"seme": hash([id, 1]), "centro": Vector3(centro[0], 0.0, centro[1]), "partenza": Vector3(p[0], p[1], p[2]), "quota": quota,
		"evita": vere, "epoca": CopioneSfondo.epoca(id, String(io["tipo"])), "telefono": telefono, "senza": CopioneSfondo.senza(id),
	})


func _tutte() -> Dictionary:
	var r: Dictionary = {}
	for id: StringName in Campagna.giocabili():
		r[String(id)] = Campagna.missione(id)
	for id: String in ["libera", "dogfight", "sopravvivenza", "scuola", "atollo"]:
		r[id] = Modi.missione(StringName(id), {"seme": 7, "aereo": "f6f"})
	return r


func prova_ogni_partita_ha_la_sua_battaglia() -> void:
	var missioni: Dictionary = _tutte()
	verifica(missioni.size() >= 79, "lette solo %d partite" % missioni.size())
	var poche_navi: PackedStringArray = []
	var con_terra: int = 0
	var con_carri: int = 0
	for id: String in missioni:
		var m: Dictionary = missioni[id]
		var quota: Callable = _quota_di(m)
		var c: CopioneSfondo = _componi(id, m, quota)
		var via: Array = CopioneSfondo.senza(id)
		var aerei: int = c.duelli.size() * 2
		for s: CopioneSfondo.Stormo in c.stormi:
			aerei += s.quanti
		verifica(aerei >= (TELEFONO_AEREI if not "duelli" in via else 8), "%s: solo %d aerei di sfondo" % [id, aerei])
		# senza mare attorno (pianure di Luzon, Tokyo) le navi non ci stanno: allora deve muoversi la terra
		if c.navi.size() < (10 if not "navi_nemiche" in via else 5) and c.fronte.size() < 10:
			poche_navi.append("%s %d" % [id, c.navi.size()])
		for n: CopioneSfondo.NaveSfondo in c.navi:
			for k: int in 48:
				var p: Vector3 = n.posa(k * TAU / absf(n.giro) / 48.0).origin
				if float(quota.call(p.x, p.z)) > 0.05:
					verifica(false, "%s: una nave di sfondo passa sulla terra in %s (%s, centro %s, raggio %.0f, flotte %s)" % [id, p, n.modello, n.centro, n.raggio, c.flotte])
					break
		for p: Vector3 in c.cannoni:
			verifica(float(quota.call(p.x, p.z)) > 1.0, "%s: un cannone di sfondo in mare" % id)
		if not c.fronte.is_empty():
			con_terra += 1
		if not c.colonne.is_empty():
			con_carri += 1
		for col: CopioneSfondo.Colonna in c.colonne:
			verifica(col.via.size() >= 7, "%s: una colonna con la strada troppo corta" % id)
			for k: int in (col.via.size() - 1) * 2 + 1:
				var p: Vector3 = col.posa(k * CopioneSfondo.PASSO_VIA * 0.5).origin
				if float(quota.call(p.x, p.z)) < 0.5:
					verifica(false, "%s: un carro di sfondo finisce in acqua in %s" % [id, p])
					break
			verifica(col.posa(col.strada(0, 3.0)).origin.distance_to(col.posa(col.strada(0, 5.0)).origin) > 4.0, "%s: i carri stanno fermi" % id)
		if not "sbarco" in via:
			for b: CopioneSfondo.Barca in c.barche:
				verifica(float(quota.call(b.da.x, b.da.z)) <= 0.05, "%s: un mezzo da sbarco parte dalla terra" % id)
	# qualche missione ha la mappa piena di coste e poco largo: poche si accettano, tante no
	verifica(poche_navi.size() <= 4, "troppe partite con poche navi: %s" % ", ".join(poche_navi))
	verifica(con_terra >= 30, "solo %d partite con scontri a terra" % con_terra)
	verifica(con_carri >= 20, "solo %d partite con carri e jeep sulle isole" % con_carri)
	nota("sfondo: %d partite, %d con scontri a terra, %d con carri; con poche navi: %s" % [missioni.size(), con_terra, con_carri, ", ".join(poche_navi)])


func prova_stesso_seme_stessa_scena() -> void:
	var m: Dictionary = Campagna.missione(&"op4-m1")
	var a: CopioneSfondo = _componi("op4-m1", m, _quota_di(m))
	var b: CopioneSfondo = _componi("op4-m1", m, _quota_di(m))
	uguale(a.navi.size(), b.navi.size(), "stesse navi")
	verifica(a.navi[0].posa(33.0).is_equal_approx(b.navi[0].posa(33.0)), "la stessa nave nello stesso posto")
	verifica(a.duelli[0].posto_preda(41.0).is_equal_approx(b.duelli[0].posto_preda(41.0)), "lo stesso duello")


func prova_la_ricognizione_non_ha_flotte_finte_nemiche() -> void:
	var m: Dictionary = Campagna.missione(&"op3-s1")
	for n: CopioneSfondo.NaveSfondo in _componi("op3-s1", m, _quota_di(m)).navi:
		uguale(n.squadra, CopioneSfondo.USA, "nella ricognizione solo navi nostre")


func prova_in_volo_si_muove_e_si_abbatte() -> void:
	Mondo.metti_origine(Vector3.ZERO)
	Mondo.scorre = false
	Mondo.tempo = 50.0
	var p := PartitaFinta.new()
	p.missione = &"libera"
	var io := Aereo.new()
	io.id = 1
	io.tipo = &"f6f"
	io.metti(Vector3(0.0, 600.0, 3000.0), Vector3(0.0, 0.0, -100.0), 100.0)
	p.giocatore = io
	var palco := Node3D.new()
	radice.add_child(palco)
	var e: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	palco.add_child(e)
	var camera := Camera3D.new()
	palco.add_child(camera)
	camera.position = io.pos         # senza vista dell'aereo, chi gioca è dov'è la camera
	e.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	e.imposta_camera(camera)
	var sfondo: BattagliaSfondo = e.sfondo
	sfondo.giocatore = 1
	sfondo.prepara(p, {"area": {"centro": [0, 0]}})
	var q: Dictionary = sfondo.quanti()
	verifica(q["aerei"] >= TELEFONO_AEREI and q["navi"] >= 10, "in volo libero %s" % q)
	for i: int in 600:
		Mondo.tempo += 1.0 / 60.0
		e.fotogramma(1.0 / 60.0)
	verifica(sfondo._mira.size() >= 8, "aerei in volo dopo dieci secondi: %d" % sfondo._mira.size())
	var vicini: int = 0
	for a_: Array in sfondo._mira:
		vicini += 1 if (a_[1] as Vector3).distance_to(io.pos) < 450.0 else 0
	verifica(vicini >= 1, "dopo dieci secondi non c'è nessun aereo a portata d'occhio")
	verifica(sfondo.nuvole_fatte >= 40, "contraerea in cielo: %d scoppi in dieci secondi" % sfondo.nuvole_fatte)
	# chi gioca spara dritto addosso a un giapponese: cade, e non sta più fra quelli in volo
	var bersaglio: Array = []
	for a: Array in sfondo._mira:
		if a[3] == CopioneSfondo.GIAPPONE:
			bersaglio = a
			break
	verifica(not bersaglio.is_empty(), "nessun giapponese di sfondo in volo")
	if bersaglio.is_empty():
		return
	var chiave: String = bersaglio[0]
	var dove: Vector3 = bersaglio[1]
	var sparo := Evento.new(Evento.Tipo.SPARO, dove - Vector3(0.0, 0.0, -200.0))
	sparo.chi = 1
	var poi: Vector3 = dove - sparo.pos + ((bersaglio[2] as Vector3) - Vector3(0.0, 0.0, -100.0)) * (200.0 / 850.0)
	sparo.verso = poi.normalized()
	for i: int in BattagliaSfondo.COLPI_PER_CADERE:
		e.evento(sparo)
	Mondo.tempo += 1.0 / 60.0
	e.fotogramma(1.0 / 60.0)
	verifica(sfondo._caduti.has(chiave), "quattro colpi a segno non l'hanno buttato giù")
	for a: Array in sfondo._mira:
		verifica(a[0] != chiave, "l'abbattuto risulta ancora in volo")
	# chi rivede la partita svuota gli effetti: la battaglia attorno resta; solo a partita finita se ne va
	e.svuota()
	Mondo.tempo += 1.0 / 60.0
	e.fotogramma(1.0 / 60.0)
	verifica(sfondo.quanti()["aerei"] >= TELEFONO_AEREI and sfondo._mira.size() >= 8, "dopo aver svuotato gli effetti la battaglia è sparita")
	sfondo.togli()
	uguale(sfondo.quanti()["aerei"], 0, "tolta")


## Davide, 22/12: «manca la dinamicità». Nei primi venti secondi, volando dritto, attorno deve succedere di tutto
func prova_nei_primi_venti_secondi_attorno_a_chi_gioca() -> void:
	var piatto := func(_x: float, _z: float) -> float: return 0.0
	for telefono: bool in [true, false]:
		for seme: int in [1, 77, 4096]:
			var bolla := BollaSfondo.new(seme, telefono)
			var qui := Vector3(0.0, 600.0, 0.0)
			var vel := Vector3(0.0, 0.0, -110.0)
			var conti: Dictionary = {"nuvola": 0, "vicina": 0, "terra": 0, "raffica": 0}
			var accanto: Dictionary = {}
			var abbattuti: Dictionary = {}
			var mai_addosso: bool = true
			for i: int in 1200:
				var t: float = 100.0 + i / 60.0
				qui += vel / 60.0
				for e: Dictionary in bolla.passo(t, qui, vel, piatto):
					var p: Vector3 = e["pos"]
					if e["tipo"] == "nuvola":
						conti["vicina" if e["vicina"] else "nuvola"] += 1 if p.distance_to(qui) < 900.0 else 0
						mai_addosso = mai_addosso and p.distance_to(qui) > 100.0
					elif p.distance_to(qui) < 1500.0:
						conti[e["tipo"]] += 1
				for v: BollaSfondo.Volo in bolla.voli:
					if t < v.cade_a and v.posto(t).distance_to(qui) < 250.0:
						accanto[v.chiave] = true
					if t >= v.cade_a and v.posto(v.cade_a).distance_to(qui) < 350.0:
						abbattuti[v.chiave] = true
			var chi: String = "seme %d telefono %s: %s, aerei accanto %d, abbattuti %d" % [seme, telefono, conti, accanto.size(), abbattuti.size()]
			verifica(conti["nuvola"] >= 70, "poca contraerea, " + chi)
			verifica(conti["vicina"] >= 5, "nessuno scoppio vicino, " + chi)
			verifica(conti["terra"] >= 20, "pochi scoppi sotto, " + chi)
			verifica(conti["raffica"] >= 20, "poche raffiche, " + chi)
			verifica(accanto.size() >= 8, "pochi aerei che passano accanto, " + chi)
			verifica(abbattuti.size() >= 3, "pochi caccia che vanno giù vicino, " + chi)
			verifica(mai_addosso, "uno scoppio addosso a chi gioca, " + chi)
	# in decollo e in appontaggio vicino non passa e non scoppia niente
	var basso := BollaSfondo.new(3, true)
	for i: int in 600:
		for e: Dictionary in basso.passo(i / 60.0, Vector3(0.0, 40.0, -i), Vector3(0.0, 0.0, -60.0), piatto):
			verifica(not (e["tipo"] == "nuvola" and e["vicina"]), "scoppio vicino in decollo")
	verifica(basso.voli.is_empty(), "aerei addosso in decollo")
