extends Prova
## Il lampo di sole negli occhi (mezzi/lampo): nasce dalla geometria di sole, telecamera e assetto, dura un attimo, non c'è di notte
## né col temporale, non sta sul centro dello schermo e sull'ala è più in fuori di stelle e tondi.

const PASSO: float = 1.0 / 60.0


## l'aereo vola a nord e vira: quanti lampi fa l'ala destra, a quale bancata, e per quanto restano accesi
func _virata(l: Vector3, da: float, a: float, secondi: float) -> Array[Vector2]:
	var p: LampoSole.Punto = LampoSole.Punto.new()
	p.asse = Vector3.RIGHT
	var v: Vector3 = Vector3(0.0, 0.2, 1.0).normalized()      # la telecamera è dietro e un poco sopra
	var lampi: Array[Vector2] = []                             # x = bancata in gradi, y = quanto è durato
	for i: int in int(secondi / PASSO):
		var rollio: float = lerpf(da, a, i * PASSO / secondi)
		var base: Basis = Basis(Vector3.BACK, rollio)
		var asse: Vector3 = base * p.asse
		if p.passa((v + l).normalized().dot(asse), PASSO):
			p.forza = LampoSole.resa(asse, base.y, v, l)
			if p.forza > 0.0:
				lampi.append(Vector2(rad_to_deg(rollio), 0.0))
		if p.luce() > 0.01 and not lampi.is_empty():
			var k: int = lampi.size() - 1
			lampi[k] = lampi[k] + Vector2(0.0, PASSO)
	return lampi


func prova_il_lampo_nasce_dall_angolo_fra_sole_e_telecamera() -> void:
	var v: Vector3 = Vector3(0.0, 0.2, 1.0).normalized()
	for l: Vector3 in [Vector3(0.6, 0.6, 0.53).normalized(), Vector3(-0.5, 0.45, 0.74).normalized()]:
		var h: Vector3 = (v + l).normalized()
		var atteso: float = rad_to_deg(atan(-h.x / h.y))
		var lampi: Array[Vector2] = _virata(l, deg_to_rad(-80.0), deg_to_rad(80.0), 2.0)
		verifica(lampi.size() == 1, "virando con il sole %s l'ala lampeggia una volta (%d)" % [l, lampi.size()])
		if lampi.size() == 1:
			verifica(absf(lampi[0].x - atteso) < 6.0, "alla bancata giusta: %.0f gradi, attesi %.0f" % [lampi[0].x, atteso])
			verifica(lampi[0].y > 0.08 and lampi[0].y <= LampoSole.DURATA, "si accende e si spegne in un attimo (%.2f s)" % lampi[0].y)
	verifica(_virata(Vector3(0.3, -0.5, 0.8).normalized(), -1.4, 1.4, 2.0).is_empty(), "sole sotto l'ala: niente")
	# sole dritto alle spalle e ali pari, con la mano che trema: uno, non una raffica
	var fermo: Array[Vector2] = _virata(Vector3(0.0, 0.6, 0.8), -0.03, 0.03, 8.0)
	verifica(fermo.size() <= 1, "a volo fermo non sfarfalla (%d)" % fermo.size())


func prova_niente_lampi_di_notte_ne_col_temporale() -> void:
	var prima: Array = [Mondo.ora, Mondo.livello, Mondo.foschia, Mondo.azimut]
	Mondo.imposta(11.0, 0.0)
	verifica(LampoSole.sole_utile() > 0.6, "di giorno col sereno sì")
	Mondo.imposta(23.0, 0.0)
	verifica(LampoSole.sole_utile() == 0.0, "di notte no")
	Mondo.imposta(11.0, 3.0)
	verifica(LampoSole.sole_utile() == 0.0, "col temporale no")
	Mondo.imposta(prima[0], prima[1], prima[2], prima[3])


## piccolo, e più piccolo da lontano; sull'ala oltre le insegne e appoggiato al modello vero
func prova_il_lampo_e_piccolo_e_non_copre_le_insegne() -> void:
	verifica(LampoSole.MEZZA <= 0.08, "il quadrato del lampo è al più un sesto dell'altezza dello schermo")
	verifica(LampoSole.grandezza(200.0) < LampoSole.grandezza(20.0) * 0.5, "gli aerei lontani fanno un lampo più piccolo")
	verifica(LampoSole.CENTRO >= LampoSole.MEZZA, "mai sopra il centro dello schermo, dove stanno mirino e bersaglio")
	for id: StringName in [&"p51", &"f4u", &"a6m", &"f6f"]:
		var a: Aereo = Aereo.new()
		a.tipo = id
		var vista: VistaAereo = VistaAereo.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(vista)
		vista.prepara(a, load("res://profili/mobile.tres") as ProfiloGrafico)
		var lampo: LampoSole = vista.get_node_or_null("LampoSole") as LampoSole
		verifica(lampo != null and lampo._punti.size() == 3, "%s: ha i suoi punti" % id)
		if lampo != null:
			for i: int in 2:
				var x: float = lampo._punti[i].dove.x / vista.scheda.misure.x
				verifica(absf(x) > 0.45 and absf(x) < 0.5 and signf(x) == (1.0 if i == 0 else -1.0), "%s: il punto dell'ala sta verso l'estremità (%.2f aperture)" % [id, x])
		vista.queue_free()
