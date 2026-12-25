extends Prova
## Davide, 24/12: «conta ciò che si vede»: se il colpo passa sul nemico o appena accanto è a segno, almeno facile quanto nel vecchio gioco
## web (lì bastava passare a 8 metri dal centro di uno Zero). Dalle 12:52 ci pensano in due: il margine e l'aiuto minimo al tiro (Presa).

const DT: float = 1.0 / 60.0

var sagome: Sagome = Sagome.new()
var armi: Armi = Armi.new()


## un colpo sparato da dietro a uno Zero, spostato di (x, y) metri dal suo centro. `teso` = di chi gioca. Restituisce la balistica dopo il volo
func _colpo(x: float, y: float, margine: float, teso: bool = true, eventi: Eventi = null) -> Array:
	var bal: Balistica = Balistica.new(armi)
	bal.margine = margine
	var a := Aereo.new()
	a.id = 2
	a.tipo = &"a6m"
	a.squadra = Mezzo.GIAPPONE
	a.metti(Vector3(0.0, 500.0, -300.0), Vector3.FORWARD, 100.0)
	Danni.prepara(a, sagome, armi)
	var w: Armi.Arma = armi.arma(&"m2_50")
	bal.lancia(Vector3(x, 500.0 + y, 0.0), Vector3(0.0, 0.0, -w.velocita), w.indice, 1, Mezzo.USA, true, 0.0, teso)
	var mondo := MondoSim.new()
	var ev: Eventi = eventi if eventi != null else Eventi.new()
	var caso := Caso.new(7)
	var aerei: Array[Aereo] = [a]
	for i: int in 90:
		a.pos += a.vel * DT
		bal.passo(DT, aerei, mondo, ev, caso)
		if bal.quanti == 0:
			break
	return [bal, a]


func _a_segno(x: float, y: float, margine: float, teso: bool = true) -> bool:
	return (_colpo(x, y, margine, teso)[0] as Balistica).urti == 1


func prova_appena_accanto_e_a_segno() -> void:
	var margine: float = float(armi.giocatore.get("margine_m", 0.0))
	verifica(margine >= 2.0 and margine <= 5.0, "il margine sta in tiro.json (%.1f m)" % margine)
	verifica(not _a_segno(0.0, 3.0, 0.0), "senza margine tre metri sopra la fusoliera è un colpo mancato")
	verifica(_a_segno(0.0, 3.0, margine), "col margine è a segno")
	verifica(_a_segno(7.0, 0.0, margine), "anche appena oltre la punta dell'ala")
	verifica(not _a_segno(0.0, 11.0, margine), "undici metri sopra non è «appena accanto»")
	verifica(not _a_segno(16.0, 0.0, margine), "né sedici di lato")
	verifica(not _a_segno(0.0, 3.0, margine, false), "i colpi degli altri (non tesi) non hanno il margine")


## il segno si vede sull'aereo, non nel cielo accanto: il punto dell'evento sta sulla sagoma
func prova_il_segno_sta_sulla_lamiera() -> void:
	var ev := Eventi.new()
	var esito: Array = _colpo(0.0, 3.0, float(armi.giocatore["margine_m"]), true, ev)
	var a: Aereo = esito[1]
	var trovato: bool = false
	for i: int in ev.quanti():
		if ev.tipo[i] != Eventi.Tipo.IMPATTO:
			continue
		trovato = true
		var p: Vector3 = a.assetto.inverse() * (ev.posizione[i] - a.pos)
		var sag: Sagome.Sagoma = (a.danni as Danni).sagoma
		var meglio: float = INF
		for k: int in sag.quante:
			meglio = minf(meglio, sag.distanza(k, p))
		verifica(meglio < 0.3, "il punto colpito sta sull'aereo (a %.2f m)" % meglio)
	verifica(trovato, "il colpo accanto lascia il suo segno")


## chi mira giusto colpisce la stessa parte di prima: il margine vale solo per chi altrimenti mancherebbe
func prova_il_centro_pieno_non_cambia() -> void:
	var pieni: int = 0
	for x: int in range(-6, 7):
		for y: int in range(-2, 3):
			var senza: Array = _colpo(x * 0.5, y * 0.5, 0.0)
			if (senza[0] as Balistica).urti != 1:
				continue                                # lì senza margine si passa a vuoto: non è un centro pieno
			pieni += 1
			var con: Array = _colpo(x * 0.5, y * 0.5, 5.0)
			uguale((con[0] as Balistica).urti, 1, "(%.1f, %.1f): a segno anche col margine" % [x * 0.5, y * 0.5])
			uguale(((con[1] as Aereo).danni as Danni).integ, ((senza[1] as Aereo).danni as Danni).integ, "(%.1f, %.1f): stessi danni sulle stesse parti" % [x * 0.5, y * 0.5])
	verifica(pieni >= 5, "abbastanza centri pieni provati (%d)" % pieni)


## nel vecchio gioco il bersaglio di uno Zero era un disco di 8 m di raggio (201 m²): qui, a 300 metri e col nemico nel cerchio, margine e
## aiuto insieme non devono farne uno più piccolo, né uno così grande da colpire a caso
func prova_facile_almeno_quanto_il_vecchio_gioco() -> void:
	var margine: float = float(armi.giocatore["margine_m"])
	var aiuto: Dictionary = armi.giocatore["aiuto"]
	var piega: float = deg_to_rad(aiuto["gradi"])
	var lui: Vector3 = Vector3.FORWARD
	var area: float = 0.0
	for i: int in range(-24, 24):
		for j: int in range(-24, 24):
			var fuori: Vector2 = Vector2(i + 0.5, j + 0.5)
			var quanto: float = fuori.length() / 300.0 / (Presa.CONO["medio"] * Presa.A_DITO)
			if quanto < 1.0:                      # dentro il cerchio la canna gira di una parte dell'errore
				var canna: Vector3 = Vector3(fuori.x, fuori.y, -300.0).normalized()
				var v: Vector3 = Presa.gira(canna, lui, float(aiuto["quota"]) * (1.0 - smoothstep(Presa.SFUMA, 1.0, quanto)), piega)
				fuori = Vector2(v.x, v.y) / -v.z * 300.0
			if absf(fuori.x) < 14.0 and absf(fuori.y) < 14.0 and _a_segno(fuori.x, fuori.y, margine):
				area += 1.0
	nota("bersaglio da dietro a 300 m: %.0f m² (vecchio gioco 201)" % area)
	verifica(area >= 201.0, "da dietro lo Zero si prende almeno quanto nel vecchio gioco (%.0f m²)" % area)
	verifica(area <= 900.0, "ma non si colpisce a caso (%.0f m²)" % area)
