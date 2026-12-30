extends Prova
## L'inquadratura di decollo e atterraggio: quando la camera scende, e quando resta quella di sempre.


func prova_quando_la_camera_scende() -> void:
	var a: Aereo = Aereo.new()
	a.vivo = true
	a.carrello = 1.0
	a.comandi.carrello = true
	a.vel = Vector3(0.0, -2.0, -50.0)
	verifica(Regia.al_suolo(a, 20.0), "col carrello fuori, piano e basso si sta atterrando")
	verifica(not Regia.al_suolo(a, 200.0), "alto sul mare no")
	a.vel = Vector3(0.0, 0.0, -95.0)
	verifica(not Regia.al_suolo(a, 20.0), "di corsa a volo radente no")
	a.vel = Vector3(0.0, -2.0, -50.0)
	a.comandi.fuoco = true
	verifica(not Regia.al_suolo(a, 20.0), "sparando si torna alla mira di sempre")
	a.comandi.fuoco = false
	a.comandi.carrello = false
	verifica(not Regia.al_suolo(a, 20.0), "a carrello dentro no")
	a.a_terra = true
	verifica(Regia.al_suolo(a, 0.0), "sulle ruote sì")


## a terra la camera scende ma non si gira da sé: guarda dove va l'aereo, come in volo
func prova_a_terra_si_guarda_dritto() -> void:
	var s: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	radice.add_child(s)
	Mondo.metti_origine(Vector3.ZERO)
	var b: Battaglia = Battaglia.new()
	Sessione.inizia(b, Modi.missione(&"atollo", {"aereo": "f6f", "seme": 1}), 1, null)
	var io: Aereo = b.giocatore
	var peggio: float = 0.0
	for i: int in 150:
		Sessione.un_passo()
		io.a_terra = true
		s._process(1.0 / 60.0)
		if i >= 90:
			var guarda: Vector3 = -s.regia.camera.global_basis.z * Vector3(1, 0, 1)
			peggio = maxf(peggio, rad_to_deg(guarda.angle_to(io.avanti() * Vector3(1, 0, 1))))
	verifica(peggio < 2.0, "a terra la camera guarda dritto (scarto %.1f°)" % peggio)
	Sessione.chiudi()
	s.queue_free()
	Mondo.metti_origine(Vector3.ZERO)
