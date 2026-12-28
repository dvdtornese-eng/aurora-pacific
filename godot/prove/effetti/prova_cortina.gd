extends Prova
## Davide, 24/12: la contraerea «si deve vedere anche in lontananza», una cortina di scoppi sopra le navi. Con un effetto intero per scoppio i
## posti del telefono (14) finivano in due secondi e i lontani sparivano appena nati.


func prova_la_cortina_lontana_si_vede_tutta() -> void:
	Mondo.metti_origine(Vector3.ZERO)
	Mondo.scorre = false
	Mondo.tempo = 100.0
	var e: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(e)
	var camera := Camera3D.new()
	radice.add_child(camera)
	e.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	e.imposta_camera(camera)
	for i: int in 120:
		var lontano := Evento.new()
		lontano.tipo = Evento.Tipo.SCOPPIO_FLAK
		lontano.pos = Vector3(float(i % 12) * 60.0, 600.0, -3000.0 - float(i) * 10.0)
		lontano.forza = Batteria.RAGGIO_SCOPPIO
		e.evento(lontano)
	uguale(e.scoppi.vivi(), 0, "gli scoppi lontani non occupano i posti degli effetti interi")
	uguale(e.scoppi._cortina_n, 1080, "una salva di tre per scoppio lontano, tre particelle ognuno")
	uguale(e.scoppi._cortina.visible_instance_count, 1080, "e sono tutte in cielo, anche 120 salve insieme")
	var vicino := Evento.new()
	vicino.tipo = Evento.Tipo.SCOPPIO_FLAK
	vicino.pos = Vector3(30.0, 5.0, -120.0)
	vicino.forza = Batteria.RAGGIO_SCOPPIO
	e.evento(vicino)
	uguale(e.scoppi.vivi(), 1, "quello vicino resta l'effetto intero, con fiamma e schegge")
	uguale(e.scoppi._cortina_n, 1080, "e non entra nella cortina")
	e.svuota()
	uguale(e.scoppi._cortina.visible_instance_count, 0, "svuota toglie anche la cortina")
