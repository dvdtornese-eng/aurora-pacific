extends Prova
## Scena campione, miglioria 5 (30/12): gli scoppi hanno misure in metri che vanno d'accordo fra loro e quattro tempi uguali per tutti:
## lampo di un fotogramma, palla di fuoco sotto il secondo, fumo che resta (nero quello di fuoco), pezzi con la loro scia.

const POSTO: Vector3 = Vector3(9000.0, 500.0, -7000.0)
const DAL_PICCOLO: Array[StringName] = [&"colpo_20mm", &"flak", &"aereo", &"bomba_terra", &"bomba_nave"]


# [lampo, fuoco, fumo] come sono scritte nella ricetta: il diametro disegnato della particella più grande di quel tempo
func _scritte(nome: StringName) -> Array[float]:
	var strati: Array = (RicetteScoppi.TUTTE[nome] if RicetteScoppi.TUTTE.has(nome) else RicetteScoppi.COLPETTI[nome])["strati"]
	var q: Array[float] = [0.0, 0.0, 0.0]
	for s: Dictionary in strati:
		var d: Variant = s["disegno"]
		var lampo: bool = d is Array and d == RicetteScoppi.LAMPO and float(s["vita"][1]) <= 0.15
		var quale: int = -1
		if lampo:
			quale = 0
		elif float(s.get("emissione", 0.0)) > 0.0 and (d is String or d is Array):
			quale = 1
		elif d is String and d == "b":
			quale = 2
		if quale >= 0:
			q[quale] = maxf(q[quale], 2.0 * float(s["r1"][1]) * RicetteScoppi.PIENO)
	return q


func prova_le_misure_in_metri_vanno_d_accordo() -> void:
	var prima: Array[float] = [0.0, 0.0, 0.0]
	for cosa: StringName in DAL_PICCOLO:
		var m: Dictionary = RicetteScoppi.MISURE[cosa]
		var q: Array[float] = _scritte(m["ricetta"])
		var attese: Array[float] = [m["lampo"], m["fuoco"], m["fumo"]]
		for i: int in 3:
			if attese[i] <= 0.0:
				continue
			var che: String = ["lampo", "fuoco", "fumo"][i]
			verifica(absf(q[i] / attese[i] - 1.0) <= 0.15, "%s, %s: %.1f m nella ricetta, %.1f in tabella" % [cosa, che, q[i], attese[i]])
			verifica(attese[i] > prima[i], "%s, %s: più grande di quello che lo precede" % [cosa, che])
			prima[i] = attese[i]


func prova_i_quattro_tempi() -> void:
	for nome: StringName in [&"flak", &"aereo", &"vampata", &"bomba_terra", &"bomba_nave"]:
		for s: Dictionary in RicetteScoppi.TUTTE[nome]["strati"]:
			var d: Variant = s["disegno"]
			var forza: float = s.get("emissione", 0.0)
			var vita: float = s["vita"][1]
			if d is Array and d == RicetteScoppi.LAMPO and vita <= 0.15:
				verifica(vita <= 0.061, "%s: il lampo è un fotogramma o poco più (%.3f s)" % [nome, vita])
			elif d is String and forza > 0.0:
				# il fuoco del filmato o muore entro il secondo con la particella, o si spegne da sé: non resta una palla accesa. Quanto se ne
				# vede davvero a 1,2 s lo contano le foto (inquadratura «aereo», --giudica)
				verifica(vita <= 1.0 or float(s.get("spegne", 0.0)) >= 1.4, "%s: la palla di fuoco si spegne (vita %.1f s, spegne %.1f)" % [nome, vita, s.get("spegne", 0.0)])
			elif d is String and d == "b" and nome != &"bomba_terra":
				verifica(Color(s["tinta"]).v < 0.25 and vita >= 1.5, "%s: poi resta il fumo nero" % nome)


## i pezzi grossi di chi salta in aria fumano, poi smettono
func prova_i_pezzi_hanno_la_scia() -> void:
	Mondo.metti_origine(POSTO)
	Mondo.scorre = false
	Mondo.tempo = 100.0
	var palco := Node3D.new()
	palco.position = -Mondo.origine
	radice.add_child(palco)
	var viste: Dictionary[int, VistaMezzo] = {}
	var e: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(e)
	var camera := Camera3D.new()
	palco.add_child(camera)
	camera.position = POSTO + Vector3(0.0, 0.0, 80.0)
	e.imposta_profilo(load("res://profili/web.tres") as ProfiloGrafico)
	e.imposta_camera(camera)
	e.metti_viste(viste)
	var a := Aereo.new()
	a.id = 1
	a.tipo = &"a6m"
	a.metti(POSTO, Vector3(0.0, 0.0, -110.0), 110.0)
	var v := VistaAereo.new()
	palco.add_child(v)
	v.prepara(a, load("res://profili/web.tres") as ProfiloGrafico)
	v.disegna(1.0, 0.016)
	viste[1] = v
	var scoppio := Evento.new(Evento.Tipo.ESPLOSIONE, POSTO)
	scoppio.chi = 1
	scoppio.nome = &"aereo"
	scoppio.forza = 1.0
	scoppio.vel = a.vel
	e.evento(scoppio)
	verifica(e._scie_pezzi.size() >= 2 and e._scie_pezzi.size() <= Effetti.SCIA_PEZZI.x, "qualche pezzo grosso, non tutti (%d)" % e._scie_pezzi.size())
	for i: int in 20:
		Mondo.tempo += 1.0 / 60.0
		e.fotogramma(1.0 / 60.0)
	uguale(e.nastri.vive(), e._scie_pezzi.size(), "ognuno si porta dietro il suo nastro")
	for i: int in roundi((Effetti.SCIA_PEZZI_S + 0.1) * 60.0):
		Mondo.tempo += 1.0 / 60.0
		e.fotogramma(1.0 / 60.0)
	uguale(e.nastri.vive(), 0, "e dopo un paio di secondi smette")
	uguale(e._scie_pezzi.size(), 0, "senza lasciare niente da seguire")
