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
	a.modello = Rullaggio.new()
	verifica(Regia.al_suolo(a, 0.0), "sulle ruote sì")
